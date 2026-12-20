// lib/remote.dart
// Mapping layer between the Supabase API (lib/api.dart) and the app's models
// (lib/data.dart). The local store stays the offline fallback: every call here
// can throw ApiException with code == 'network', and the caller then renders
// from local storage instead.

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'api.dart';

// ---------------------------------------------------------------------------
// Rotating code: HOTP over a 30 second step, identical to otp_at() in Postgres.
//   step   = floor(epoch / 30)
//   mac    = HMAC-SHA1(hex_decode(secret), 8-byte big-endian step)
//   digits = (first 4 bytes as int, top bit masked) % 1_000_000, padded to 6
// ---------------------------------------------------------------------------
class RotatingCode {
  static const int stepSeconds = 30;

  /// Steps a code stays acceptable: the current one plus one either side.
  static const List<int> tolerance = [-1, 0, 1];

  static int stepFor(DateTime at) =>
      (at.toUtc().millisecondsSinceEpoch ~/ 1000) ~/ stepSeconds;

  /// The code to show on the member screen right now.
  static String current(String secretHex, {DateTime? at}) =>
      atStep(secretHex, stepFor(at ?? DateTime.now()));

  /// Seconds until the displayed code changes.
  static int secondsLeft({DateTime? at}) {
    final now = (at ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ 1000;
    return stepSeconds - (now % stepSeconds);
  }

  static String atStep(String secretHex, int step) {
    final key = _hexToBytes(secretHex);
    final mac = Hmac(sha1, key).convert(_int64be(step)).bytes;
    final bin = ((mac[0] & 0x7f) << 24) |
        ((mac[1] & 0xff) << 16) |
        ((mac[2] & 0xff) << 8) |
        (mac[3] & 0xff);
    return (bin % 1000000).toString().padLeft(6, '0');
  }

  static List<int> _hexToBytes(String hex) {
    final clean = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    final out = <int>[];
    for (var i = 0; i + 1 < clean.length; i += 2) {
      out.add(int.parse(clean.substring(i, i + 2), radix: 16));
    }
    return out;
  }

  static List<int> _int64be(int value) {
    final b = List<int>.filled(8, 0);
    var v = value;
    for (var i = 7; i >= 0; i--) {
      b[i] = v & 0xff;
      v = v >> 8;
    }
    return b;
  }
}

// ---------------------------------------------------------------------------
// DTOs. Field names mirror the SQL views exactly.
// ---------------------------------------------------------------------------
class RemoteMember {
  final String id;
  final String code;
  final String fullName;
  final String? phone;
  final int planMonths;
  final DateTime startedOn;
  final DateTime endsOn;
  final bool active;
  final int daysLeft;
  final String status; // active | expiring | expired (staff_directory only)
  final int visitsTotal;
  final DateTime? lastVisit;
  final bool inside;
  final int? heightCm;
  final num? weightKg;
  final int? birthYear;
  final String? goal;
  final int? calorieTarget;

  const RemoteMember({
    required this.id,
    required this.code,
    required this.fullName,
    this.phone,
    required this.planMonths,
    required this.startedOn,
    required this.endsOn,
    this.active = true,
    this.daysLeft = 0,
    this.status = 'active',
    this.visitsTotal = 0,
    this.lastVisit,
    this.inside = false,
    this.heightCm,
    this.weightKg,
    this.birthYear,
    this.goal,
    this.calorieTarget,
  });

  factory RemoteMember.fromJson(Map<String, dynamic> j) => RemoteMember(
        id: j['id'] as String,
        code: j['code'] as String,
        fullName: j['full_name'] as String? ?? '',
        phone: j['phone'] as String?,
        planMonths: (j['plan_months'] as num?)?.toInt() ?? 1,
        startedOn: _date(j['started_on']),
        endsOn: _date(j['ends_on']),
        active: j['active'] as bool? ?? true,
        daysLeft: (j['days_left'] as num?)?.toInt() ?? 0,
        status: j['status'] as String? ??
            (((j['days_left'] as num?)?.toInt() ?? 0) <= 0
                ? 'expired'
                : ((j['days_left'] as num?)?.toInt() ?? 0) <= 7
                    ? 'expiring'
                    : 'active'),
        visitsTotal: (j['visits_total'] as num?)?.toInt() ?? 0,
        lastVisit: _dateOrNull(j['last_visit']),
        inside: j['inside'] as bool? ?? false,
        heightCm: (j['height_cm'] as num?)?.toInt(),
        weightKg: j['weight_kg'] as num?,
        birthYear: (j['birth_year'] as num?)?.toInt(),
        goal: j['goal'] as String?,
        calorieTarget: (j['calorie_target'] as num?)?.toInt(),
      );

  static DateTime _date(dynamic v) =>
      _dateOrNull(v) ?? DateTime.fromMillisecondsSinceEpoch(0);

  static DateTime? _dateOrNull(dynamic v) {
    if (v == null) return null;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

class Occupancy {
  final int inside;
  final int capacity;
  final int pct;
  const Occupancy({this.inside = 0, this.capacity = 32, this.pct = 0});

  factory Occupancy.fromJson(Map<String, dynamic> j) => Occupancy(
        inside: (j['inside'] as num?)?.toInt() ?? 0,
        capacity: (j['capacity'] as num?)?.toInt() ?? 32,
        pct: (j['pct'] as num?)?.toInt() ?? 0,
      );
}

class HourBucket {
  final int dow; // 1 = Monday ... 7 = Sunday
  final int hour;
  final int checkins;
  const HourBucket({required this.dow, required this.hour, required this.checkins});

  factory HourBucket.fromJson(Map<String, dynamic> j) => HourBucket(
        dow: (j['dow'] as num?)?.toInt() ?? 1,
        hour: (j['hour'] as num?)?.toInt() ?? 0,
        checkins: (j['checkins'] as num?)?.toInt() ?? 0,
      );
}

class TodayStats {
  final int inside, capacity, pct, visitsToday, uniqueToday, expiring7d, expired;
  const TodayStats({
    this.inside = 0,
    this.capacity = 32,
    this.pct = 0,
    this.visitsToday = 0,
    this.uniqueToday = 0,
    this.expiring7d = 0,
    this.expired = 0,
  });

  factory TodayStats.fromJson(Map<String, dynamic> j) => TodayStats(
        inside: (j['inside'] as num?)?.toInt() ?? 0,
        capacity: (j['capacity'] as num?)?.toInt() ?? 32,
        pct: (j['pct'] as num?)?.toInt() ?? 0,
        visitsToday: (j['visits_today'] as num?)?.toInt() ?? 0,
        uniqueToday: (j['unique_today'] as num?)?.toInt() ?? 0,
        expiring7d: (j['expiring_7d'] as num?)?.toInt() ?? 0,
        expired: (j['expired'] as num?)?.toInt() ?? 0,
      );
}

class CreatedMember {
  final String id, code, codeSecret;
  final DateTime startedOn, endsOn;
  const CreatedMember({
    required this.id,
    required this.code,
    required this.codeSecret,
    required this.startedOn,
    required this.endsOn,
  });

  factory CreatedMember.fromJson(Map<String, dynamic> j) => CreatedMember(
        id: j['id'] as String,
        code: j['code'] as String,
        codeSecret: j['code_secret'] as String,
        startedOn: DateTime.tryParse('${j['started_on']}') ?? DateTime.now(),
        endsOn: DateTime.tryParse('${j['ends_on']}') ?? DateTime.now(),
      );
}

class RenewResult {
  final DateTime endsOn;
  final int planMonths;
  const RenewResult({required this.endsOn, required this.planMonths});

  factory RenewResult.fromJson(Map<String, dynamic> j) => RenewResult(
        endsOn: DateTime.tryParse('${j['ends_on']}') ?? DateTime.now(),
        planMonths: (j['plan_months'] as num?)?.toInt() ?? 1,
      );
}

class ToggleResult {
  final String direction; // in | out
  final String memberId;
  final String name;
  const ToggleResult({required this.direction, required this.memberId, required this.name});

  bool get isCheckIn => direction == 'in';

  factory ToggleResult.fromJson(Map<String, dynamic> j) => ToggleResult(
        direction: j['direction'] as String? ?? 'in',
        memberId: j['member_id'] as String? ?? '',
        name: j['name'] as String? ?? '',
      );
}

/// One line of the reception log: a member's check-in or check-out.
class Activity {
  final String memberId;
  final String code;
  final String name;
  final String direction; // in | out
  final DateTime ts;
  const Activity({
    required this.memberId,
    required this.code,
    required this.name,
    required this.direction,
    required this.ts,
  });

  bool get isIn => direction == 'in';

  factory Activity.fromJson(Map<String, dynamic> j) => Activity(
        memberId: j['member_id'] as String? ?? '',
        code: j['code'] as String? ?? '',
        name: j['full_name'] as String? ?? '',
        direction: j['direction'] as String? ?? 'in',
        ts: DateTime.tryParse('${j['ts']}')?.toLocal() ?? DateTime.now(),
      );
}

/// What the desk needs to hand a member their pairing code again: the code,
/// the secret behind their rotating code, and the number on file.
class MemberPairingInfo {
  final String code;
  final String codeSecret;
  final String fullName;
  final String phone;
  const MemberPairingInfo({required this.code, required this.codeSecret, required this.fullName, required this.phone});

  factory MemberPairingInfo.fromJson(Map<String, dynamic> j) => MemberPairingInfo(
        code: j['code'] as String? ?? '',
        codeSecret: j['code_secret'] as String? ?? '',
        fullName: j['full_name'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
      );
}

/// A member who is inside right now, and the time they came in.
class OpenSession {
  final String memberId;
  final DateTime startedAt;
  const OpenSession({required this.memberId, required this.startedAt});

  factory OpenSession.fromJson(Map<String, dynamic> j) => OpenSession(
        memberId: j['member_id'] as String? ?? '',
        startedAt: DateTime.tryParse('${j['started_at']}')?.toLocal() ?? DateTime.now(),
      );
}

class VerifyResult {
  final bool ok;
  final String? memberId;
  final String? name;
  final DateTime? endsOn;
  final bool expired;
  const VerifyResult({
    required this.ok,
    this.memberId,
    this.name,
    this.endsOn,
    this.expired = false,
  });

  factory VerifyResult.fromJson(Map<String, dynamic> j) => VerifyResult(
        ok: j['ok'] as bool? ?? false,
        memberId: j['member_id'] as String?,
        name: j['name'] as String?,
        endsOn: j['ends_on'] == null ? null : DateTime.tryParse('${j['ends_on']}'),
        expired: j['expired'] as bool? ?? false,
      );
}

/// The gym owner's account: what staff_register / staff_login hand back.
/// [pin] is the gym PIN the existing staff_* RPCs still validate.
class OwnerAccount {
  final String username;
  final String role;
  final String pin;
  const OwnerAccount({required this.username, required this.role, required this.pin});

  factory OwnerAccount.fromJson(Map<String, dynamic> j) => OwnerAccount(
        username: j['username'] as String? ?? '',
        role: j['role'] as String? ?? 'owner',
        pin: j['pin'] as String? ?? '',
      );
}

/// What the member phone holds after pairing: its code and the HOTP secret.
class MemberPairing {
  final String code;
  final String codeSecret;
  const MemberPairing({required this.code, required this.codeSecret});

  String get qrPayload => jsonEncode({'c': code, 's': codeSecret});

  static MemberPairing? fromQr(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final c = j['c'] as String?;
      final s = j['s'] as String?;
      if (c == null || s == null) return null;
      return MemberPairing(code: c, codeSecret: s);
    } catch (_) {
      return null;
    }
  }
}

// ---------------------------------------------------------------------------
// The API surface the app talks to. Every method maps straight onto one
// endpoint from api_contract.md.
// ---------------------------------------------------------------------------
class RemoteApi {
  final Api api;
  RemoteApi([Api? api]) : api = api ?? Api();

  /// Member phone: pair / refresh. Returns the member plus live crowd.
  Future<MemberSnapshot> memberSelf(MemberPairing pairing) async {
    final otp = RotatingCode.current(pairing.codeSecret);
    final res = await api.rpc('member_self', {'p_code': pairing.code, 'p_otp': otp});
    final map = (res as Map).cast<String, dynamic>();
    final member = (map['member'] as Map).cast<String, dynamic>();
    return MemberSnapshot(
      member: RemoteMember.fromJson(member),
      occupancy: Occupancy(
        inside: (map['inside'] as num?)?.toInt() ?? 0,
        capacity: (map['capacity'] as num?)?.toInt() ?? 32,
        pct: (map['pct'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  Future<Occupancy> occupancy() async {
    final row = await api.viewOne('occupancy_now', columns: 'inside,capacity,pct');
    return row == null ? const Occupancy() : Occupancy.fromJson(row);
  }

  Future<List<HourBucket>> crowdByHour() async {
    final rows = await api.view(
      'crowd_by_hour',
      columns: 'dow,hour,checkins',
      query: {'order': 'dow.asc,hour.asc'},
    );
    return rows.map(HourBucket.fromJson).toList();
  }

  Future<TodayStats> todayStats() async {
    final res = await api.rpc('today_stats');
    return TodayStats.fromJson((res as Map).cast<String, dynamic>());
  }

  /// Desk: the members list. [filter] is one of all | inside | expiring | expired.
  Future<List<RemoteMember>> members({String filter = 'all', String search = ''}) async {
    final query = <String, String>{'order': 'full_name.asc'};
    switch (filter) {
      case 'inside':
        query['inside'] = 'eq.true';
        break;
      case 'expiring':
        query['status'] = 'eq.expiring';
        break;
      case 'expired':
        query['status'] = 'eq.expired';
        break;
    }
    if (search.trim().isNotEmpty) {
      // The search box says name or phone, so it has to search both.
      final q = search.trim().replaceAll('*', '');
      query['or'] = '(full_name.ilike.*$q*,phone.ilike.*$q*)';
    }
    final rows = await api.view(
      'staff_directory',
      // staff_directory carries exactly these columns; asking for the profile
      // fields here made the whole reception list fail with a 400.
      columns: 'id,code,full_name,phone,plan_months,started_on,ends_on,active,'
          'days_left,status,visits_total,last_visit,inside',
      query: query,
    );
    return rows.map(RemoteMember.fromJson).toList();
  }

  Future<CreatedMember> createMember({
    required String pin,
    required String name,
    required String phone,
    required int months,
    int? heightCm,
    num? weightKg,
    int? birthYear,
    String? goal,
    int? calorieTarget,
  }) async {
    final res = await api.rpc('staff_create_member', {
      'p_pin': pin,
      'p_name': name,
      'p_phone': phone,
      'p_months': months,
      'p_height': heightCm,
      'p_weight': weightKg,
      'p_birth_year': birthYear,
      'p_goal': goal,
      'p_calorie': calorieTarget,
    });
    return CreatedMember.fromJson((res as Map).cast<String, dynamic>());
  }

  Future<RenewResult> renew({
    required String pin,
    required String memberId,
    required int months,
    num? amount,
  }) async {
    final res = await api.rpc('staff_renew', {
      'p_pin': pin,
      'p_member_id': memberId,
      'p_months': months,
      'p_amount': amount,
    });
    return RenewResult.fromJson((res as Map).cast<String, dynamic>());
  }

  Future<ToggleResult> toggle({required String pin, required String memberId}) async {
    final res = await api.rpc('staff_toggle', {'p_pin': pin, 'p_member_id': memberId});
    return ToggleResult.fromJson((res as Map).cast<String, dynamic>());
  }

  /// The live in/out log at reception, newest first.
  Future<List<Activity>> receptionFeed({int limit = 24}) async {
    final rows = await api.view(
      'reception_feed',
      columns: 'member_id,code,full_name,direction,ts',
      query: {'order': 'ts.desc', 'limit': '$limit'},
    );
    return rows.map(Activity.fromJson).toList();
  }

  /// The pairing code for a member who already exists, PIN-checked server side.
  Future<MemberPairingInfo> pairCode({required String pin, required String memberId}) async {
    final res = await api.rpc('staff_pair_code', {'p_pin': pin, 'p_member_id': memberId});
    return MemberPairingInfo.fromJson((res as Map).cast<String, dynamic>());
  }

  /// Who is inside right now, with the real time each one came in.
  Future<List<OpenSession>> receptionInside() async {
    final rows = await api.view('reception_inside', columns: 'member_id,started_at');
    return rows.map(OpenSession.fromJson).toList();
  }

  Future<VerifyResult> verifyCode({required String code, required String otp}) async {
    final res = await api.rpc('member_verify', {'p_code': code, 'p_otp': otp});
    return VerifyResult.fromJson((res as Map).cast<String, dynamic>());
  }

  /// First run (currentPin == null) or a change.
  Future<void> setPin(String newPin, {String? currentPin}) async {
    await api.rpc('staff_set_pin', {'p_new_pin': newPin, 'p_current_pin': currentPin});
  }

  // ---- owner account (username + password) ----

  /// Whether the gym already has its owner account. Drives which form the
  /// owner side opens on: register on first run, sign in afterwards.
  Future<bool> staffHasAccount() async {
    final res = await api.rpc('staff_has_account');
    return res == true;
  }

  Future<OwnerAccount> staffRegister(String username, String password) async {
    final res = await api.rpc('staff_register', {
      'p_username': username,
      'p_password': password,
    });
    return OwnerAccount.fromJson((res as Map).cast<String, dynamic>());
  }

  Future<OwnerAccount> staffLogin(String username, String password) async {
    final res = await api.rpc('staff_login', {
      'p_username': username,
      'p_password': password,
    });
    return OwnerAccount.fromJson((res as Map).cast<String, dynamic>());
  }

  /// Cheap PIN probe used by the gate: a wrong PIN raises bad_pin before any write.
  /// staff_set_pin with the same value is the only no-op write available, so the
  /// gate instead re-checks on the first real action and locks the UI after
  /// [maxAttempts] failures (see integration note).
  Future<bool> checkPin(String pin) async {
    try {
      await api.rpc('staff_toggle', {'p_pin': pin, 'p_member_id': '00000000-0000-0000-0000-000000000000'});
      return true;
    } on ApiException catch (e) {
      if (e.code == 'bad_pin') return false;
      if (e.code == 'not_found') return true; // PIN accepted, member id was dummy
      rethrow;
    }
  }
}

class MemberSnapshot {
  final RemoteMember member;
  final Occupancy occupancy;
  const MemberSnapshot({required this.member, required this.occupancy});
}

// ---------------------------------------------------------------------------
// Offline-first helper: try remote, fall back to whatever is local.
// ---------------------------------------------------------------------------
Future<T> remoteOrLocal<T>(
  Future<T> Function() remote,
  T Function() local, {
  void Function(bool online)? onStatus,
}) async {
  try {
    final value = await remote();
    onStatus?.call(true);
    return value;
  } on ApiException catch (e) {
    if (!e.isNetwork) rethrow;
    onStatus?.call(false);
    return local();
  }
}

// ---------------------------------------------------------------------------
// ==== adapter to lib/data.dart ====
// Everything above is independent of the app's models. These two functions are
// the only place that touches them: if Member/Store in lib/data.dart use
// different constructor names, this is the single spot to adjust.
// ---------------------------------------------------------------------------
// Member memberFromRemote(RemoteMember r) => Member(
//       code: r.code,
//       name: r.fullName,
//       phone: r.phone ?? '',
//       planMonths: r.planMonths,
//       startedOn: r.startedOn,
//       endsOn: r.endsOn,
//       visits: r.visitsTotal,
//       lastVisit: r.lastVisit,
//       inside: r.inside,
//       heightCm: r.heightCm,
//       weightKg: r.weightKg,
//       birthYear: r.birthYear,
//       goal: r.goal,
//       calorieTarget: r.calorieTarget,
//     );
//
// List<Member> membersFromRemote(List<RemoteMember> rs) =>
//     rs.map(memberFromRemote).toList();
