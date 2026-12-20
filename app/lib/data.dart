import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'remote.dart';

enum Goal { cut, maintain, bulk }

class Member {
  String id;
  /// The member's own code (F-XXXX). This is what the desk sees and what the
  /// pairing QR carries; [id] is the database key and stays internal.
  String code;
  String name;
  String phone;
  int planMonths;
  DateTime start;
  String secret;
  double weight;
  double height;
  int age;
  Goal goal;
  double activity;
  List<DateTime> checkIns;
  List<DateTime> renewals;
  DateTime? insideSince;
  DateTime? endOverride;

  Member({
    required this.id,
    String? code,
    required this.name,
    required this.phone,
    required this.planMonths,
    required this.start,
    required this.secret,
    this.weight = 78,
    this.height = 176,
    this.age = 24,
    this.goal = Goal.cut,
    this.activity = 1.375,
    List<DateTime>? checkIns,
    List<DateTime>? renewals,
    this.insideSince,
    this.endOverride,
  })  : code = (code == null || code.isEmpty) ? id : code,
        checkIns = checkIns ?? <DateTime>[],
        renewals = renewals ?? <DateTime>[];

  DateTime get end => endOverride ?? start.add(Duration(days: planMonths * 30));
  int daysLeft() => end.difference(DateTime.now()).inDays;
  bool get active => daysLeft() >= 0;

  int get bmr => (10 * weight + 6.25 * height - 5 * age + 5).round();
  int get withActivity => (bmr * activity).round();
  int get target {
    switch (goal) {
      case Goal.cut:
        return withActivity - 300;
      case Goal.bulk:
        return withActivity + 300;
      case Goal.maintain:
        return withActivity;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'phone': phone,
        'planMonths': planMonths,
        'start': start.toIso8601String(),
        'secret': secret,
        'weight': weight,
        'height': height,
        'age': age,
        'goal': goal.index,
        'activity': activity,
        'checkIns': checkIns.map((e) => e.toIso8601String()).toList(),
        'renewals': renewals.map((e) => e.toIso8601String()).toList(),
        'insideSince': insideSince?.toIso8601String(),
        'endOverride': endOverride?.toIso8601String(),
      };

  static Member fromJson(Map<String, dynamic> j) => Member(
        id: j['id'] as String,
        code: j['code'] as String?,
        name: j['name'] as String,
        phone: j['phone'] as String,
        planMonths: j['planMonths'] as int,
        start: DateTime.parse(j['start'] as String),
        secret: j['secret'] as String,
        weight: (j['weight'] as num).toDouble(),
        height: (j['height'] as num).toDouble(),
        age: j['age'] as int,
        goal: Goal.values[j['goal'] as int],
        activity: (j['activity'] as num).toDouble(),
        checkIns: (j['checkIns'] as List).map((e) => DateTime.parse(e as String)).toList(),
        renewals: (j['renewals'] as List?)?.map((e) => DateTime.parse(e as String)).toList(),
        insideSince: j['insideSince'] == null ? null : DateTime.parse(j['insideSince'] as String),
        endOverride: j['endOverride'] == null ? null : DateTime.parse(j['endOverride'] as String),
      );
}

class Store extends ChangeNotifier {
  int capacity = 32;
  int sessionMinutes = 90;
  bool arabic = true;
  bool paired = false;
  String staffPin = '';
  String? myId;

  // ---- owner account (username + password, server-side) ----
  bool ownerSignedIn = false;
  String ownerUsername = '';
  /// Which side of the app is open: the member side or the reception side.
  /// Both can be signed in at once, so the app has to know which one to show.
  bool memberMode = false;

  List<Member> members = [];
  bool loaded = false;

  // ---- reception home: the live crowd and the in/out log ----
  /// How many members the server says are inside right now.
  int insideLive = 0;
  /// The newest check-in and check-out lines, straight from the server.
  List<Activity> feed = [];
  /// Screenshot harness only (lib/shot.dart): render the screen with the data
  /// already loaded instead of waiting on the network.
  bool preview = false;

  /// One pull behind the reception home: the crowd count, the in/out log, and
  /// the real time each member inside came in (so the desk sees actual times
  /// instead of "now").
  Future<void> pullReception() async {
    if (preview) return;
    try {
      final occ = await api.occupancy();
      capacity = occ.capacity;
      insideLive = occ.inside;
      feed = await api.receptionFeed();
      final open = await api.receptionInside();
      for (final m in members) {
        m.insideSince = null;
      }
      for (final o in open) {
        final m = findById(o.memberId);
        if (m != null) m.insideSince = o.startedAt;
      }
      online = true;
      lastError = null;
    } on ApiException catch (e) {
      online = false;
      lastError = e.code;
    }
    notifyListeners();
  }

  /// The crowd figure the home ring shows: the server's count while online,
  /// the phone's own list when there is no connection.
  int get insideLiveCount => online ? insideLive : insideNow.length;

  // ---- live backend (Supabase) ----
  final RemoteApi api = RemoteApi();
  bool online = false;
  bool syncing = false;
  String? lastError;
  MemberPairing? pairing;
  bool needsProfile = false;

  /// Whether the gym has its owner account yet: false on first run, true after
  /// registration. null while unknown (offline or not asked yet).
  bool? hasAccount;

  Future<void> refreshHasAccount() async {
    try {
      hasAccount = await api.staffHasAccount();
      online = true;
    } on ApiException catch (e) {
      lastError = e.code;
    }
    notifyListeners();
  }

  /// First run: create the owner account. Returns null on success, else the
  /// server's error code.
  Future<String?> ownerRegister(String username, String password) async {
    try {
      final acc = await api.staffRegister(username.trim(), password);
      _applyOwner(acc);
      return null;
    } on ApiException catch (e) {
      lastError = e.code;
      return e.code;
    }
  }

  Future<String?> ownerLogin(String username, String password) async {
    try {
      final acc = await api.staffLogin(username.trim(), password);
      _applyOwner(acc);
      return null;
    } on ApiException catch (e) {
      lastError = e.code;
      return e.code;
    }
  }

  void _applyOwner(OwnerAccount acc) {
    ownerSignedIn = true;
    ownerUsername = acc.username;
    staffPin = acc.pin;
    hasAccount = true;
    online = true;
    lastError = null;
    save();
    notifyListeners();
  }

  /// Reception entry from the keypad: the desk PIN is checked against the gym
  /// PIN on the server, and a correct one opens the staff screens.
  Future<bool> staffPinLogin(String pin) async {
    // The desk PIN lives on the server, so a fresh install can open reception
    // with the code alone. A wrong PIN raises bad_pin before any write.
    final bool ok;
    try {
      ok = await api.checkPin(pin);
    } on ApiException {
      return false;
    }
    if (!ok) return false;
    staffPin = pin;
    memberMode = false;
    ownerSignedIn = true;
    ownerUsername = ownerUsername.isEmpty ? 'reception' : ownerUsername;
    online = true;
    save();
    notifyListeners();
    return true;
  }

  /// Leaves the owner side and returns to the start screen.
  void ownerSignOut() {
    memberMode = false;
    ownerSignedIn = false;
    ownerUsername = '';
    staffPin = '';
    save();
    notifyListeners();
  }

  /// True when the app is talking to the database rather than only the phone.
  Future<bool> probe() async {
    try {
      final occ = await api.occupancy();
      capacity = occ.capacity;
      online = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      online = false;
      lastError = e.code;
      notifyListeners();
      return false;
    }
  }

  Future<void> pullStaff() async {
    syncing = true;
    notifyListeners();
    try {
      final rs = await api.members();
      members = rs.map((r) => _fromRemote(r)).toList();
      online = true;
      lastError = null;
    } on ApiException catch (e) {
      online = false;
      lastError = e.code;
    }
    syncing = false;
    notifyListeners();
  }


  Member _fromRemote(RemoteMember r, {String secret = ''}) => Member(
        id: r.id,
        code: r.code,
        name: r.fullName,
        phone: r.phone ?? '',
        planMonths: r.planMonths,
        start: r.startedOn,
        secret: secret,
        endOverride: r.endsOn,
        height: (r.heightCm ?? 175).toDouble(),
        weight: (r.weightKg ?? 75).toDouble(),
        age: r.birthYear == null ? 25 : (DateTime.now().year - r.birthYear!),
        goal: r.goal == 'bulk' || r.goal == 'gain'
            ? Goal.bulk
            : (r.goal == 'maintain' ? Goal.maintain : Goal.cut),
        insideSince: r.inside ? DateTime.now() : null,
      );

  /// Creates the member on the server when online; returns null if it could not
  /// reach the backend so the caller can fall back to a local account.
  Future<Member?> createMemberRemote(String name, String phone, int months) async {
    try {
      final c = await api.createMember(pin: staffPin, name: name, phone: phone, months: months);
      final m = Member(
        id: c.id,
        code: c.code,
        name: name,
        phone: phone,
        planMonths: months,
        start: c.startedOn,
        secret: c.codeSecret,
        endOverride: c.endsOn,
      );
      members.insert(0, m);
      online = true;
      notifyListeners();
      return m;
    } on ApiException catch (e) {
      lastError = e.code;
      return null;
    }
  }

  Future<void> renewRemote(Member m, int months) async {
    try {
      final r = await api.renew(pin: staffPin, memberId: m.id, months: months);
      m.endOverride = r.endsOn;
      m.planMonths = r.planMonths;
      m.renewals.add(DateTime.now());
      notifyListeners();
      save();
    } on ApiException {
      renew(m, months);
    }
  }

  Future<bool> toggleRemote(Member m) async {
    try {
      final r = await api.toggle(pin: staffPin, memberId: m.id);
      m.insideSince = r.direction == 'in' ? DateTime.now() : null;
      notifyListeners();
      return true;
    } on ApiException {
      return false;
    }
  }

  void cancelLocal(Member m) {
    m.endOverride = DateTime.now();
    notifyListeners();
    save();
  }

  Future<bool> cancelRemote(Member m, String reason, String? note) async {
    try {
      await api.api.rpc('staff_cancel', {
        'p_pin': staffPin,
        'p_member_id': m.id,
        'p_reason': reason,
        'p_note': note,
      });
      m.endOverride = DateTime.now();
      notifyListeners();
      save();
      return true;
    } on ApiException catch (e) {
      lastError = e.code;
      return false;
    }
  }

  /// Member phone: refresh from the server using the stored pairing.
  Future<void> refreshMember() async {
    final p = pairing;
    if (p == null) return;
    try {
      final snap = await api.memberSelf(p);
      final m = snap.member;
      myId = m.id;
      final existing = findById(m.id);
      final fresh = _fromRemote(m, secret: p.codeSecret);
      if (existing == null) {
        members.add(fresh);
      } else {
        existing
          ..code = fresh.code
          ..name = fresh.name
          ..planMonths = fresh.planMonths
          ..start = fresh.start
          ..endOverride = fresh.endOverride
          ..insideSince = fresh.insideSince
          ..height = fresh.height
          ..weight = fresh.weight
          ..age = fresh.age
          ..goal = fresh.goal;
      }
      capacity = snap.occupancy.capacity;
      needsProfile = m.heightCm == null || m.weightKg == null || m.birthYear == null;
      paired = true;
      online = true;
      notifyListeners();
      save();
    } on ApiException catch (e) {
      lastError = e.code;
      online = false;
      notifyListeners();
    }
  }

  // ---- member auth (phone + password) ----
  bool get loggedIn => pairing != null;

  Future<String?> activate(String code, String phone, String password) async {
    try {
      final res = await api.api.rpc('member_activate', {
        'p_code': code.trim().toUpperCase(),
        'p_phone': phone.trim(),
        'p_password': password,
      });
      await _applyLogin(res);
      return null;
    } on ApiException catch (e) {
      return e.code;
    }
  }

  Future<String?> login(String phone, String password) async {
    try {
      final res = await api.api.rpc('member_login', {
        'p_phone': phone.trim(),
        'p_password': password,
      });
      await _applyLogin(res);
      return null;
    } on ApiException catch (e) {
      return e.code;
    }
  }

  Future<void> _applyLogin(dynamic res) async {
    final map = (res as Map).cast<String, dynamic>();
    final member = RemoteMember.fromJson((map['member'] as Map).cast<String, dynamic>());
    pairing = MemberPairing(code: member.code, codeSecret: map['code_secret'] as String);
    myId = member.id;
    final fresh = _fromRemote(member, secret: pairing!.codeSecret);
    members.removeWhere((x) => x.id == fresh.id);
    members.add(fresh);
    capacity = (map['capacity'] as num?)?.toInt() ?? capacity;
    needsProfile = member.heightCm == null || member.weightKg == null || member.birthYear == null;
    paired = true;
    online = true;
    memberMode = true;
    lastError = null;
    notifyListeners();
    save();
  }

  Future<void> logout() async {
    pairing = null;
    paired = false;
    memberMode = false;
    ownerSignedIn = false;
    ownerUsername = '';
    myId = null;
    needsProfile = false;
    notifyListeners();
    save();
  }

  /// Saves the member's own numbers to the server (and locally as a fallback).
  Future<bool> saveProfileRemote({double? weight, int? height, int? age, String? goal}) async {
    updateMe(weight: weight, height: height?.toDouble(), age: age, goal: goal == null ? null : _goalFrom(goal));
    final p = pairing;
    if (p == null) return false;
    try {
      await api.api.rpc('member_update', {
        'p_code': p.code,
        'p_otp': RotatingCode.current(p.codeSecret),
        'p_weight': weight,
        'p_height': height,
        'p_birth_year': age == null ? null : DateTime.now().year - age,
        'p_goal': goal,
      });
      needsProfile = false;
      await refreshMember();
      return true;
    } on ApiException {
      return false;
    }
  }

  Goal _goalFrom(String g) => g == 'bulk' || g == 'gain'
      ? Goal.bulk
      : (g == 'maintain' ? Goal.maintain : Goal.cut);

  /// Makes sure this member carries the code and secret behind their pairing
  /// QR, fetching them from the server when the phone does not have them yet
  /// (a member pulled from the directory arrives without the secret).
  Future<String?> ensurePairing(Member m) async {
    if (m.secret.isNotEmpty) return null;
    try {
      final info = await api.pairCode(pin: staffPin, memberId: m.id);
      m.code = info.code.isEmpty ? m.code : info.code;
      m.secret = info.codeSecret;
      if (info.phone.isNotEmpty) m.phone = info.phone;
      if (info.fullName.isNotEmpty) m.name = info.fullName;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      lastError = e.code;
      return e.code;
    }
  }

  Future<void> setPairing(MemberPairing p) async {
    pairing = p;
    memberMode = true;
    await refreshMember();
  }

  Member? get me {
    if (myId == null) return null;
    for (final m in members) {
      if (m.id == myId) return m;
    }
    return null;
  }

  List<Member> get insideNow {
    _prune();
    final list = members.where((m) => m.insideSince != null).toList();
    list.sort((a, b) => a.insideSince!.compareTo(b.insideSince!));
    return list;
  }

  int get insideCount => insideNow.length;
  int get crowdPercent => ((insideCount / capacity) * 100).round().clamp(0, 100);

  void _prune() {
    final now = DateTime.now();
    for (final m in members) {
      final since = m.insideSince;
      if (since != null && now.difference(since).inMinutes >= sessionMinutes) {
        m.insideSince = null;
      }
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('forma_state');
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        arabic = j['arabic'] as bool? ?? true;
        capacity = j['capacity'] as int? ?? 32;
        sessionMinutes = j['sessionMinutes'] as int? ?? 90;
        ownerSignedIn = j['ownerSignedIn'] as bool? ?? false;
        memberMode = j['memberMode'] as bool? ?? (paired && !ownerSignedIn);
        ownerUsername = j['ownerUsername'] as String? ?? '';
        staffPin = j['staffPin'] as String? ?? '';
        // The member session is never restored: entering the member side asks
        // for the phone number and password every time.
        myId = null;
        paired = false;
        pairing = null;
        members = (j['members'] as List).map((e) => Member.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {
        members = seed();
        myId = members.first.id;
        paired = true;
      }
    } else {
      // First run: no account yet. The member side must sign in; the staff side
      // gets its list from the database once the PIN is entered.
      members = seed();
      myId = null;
      paired = false;
      await save();
    }
    // An install from before accounts existed can have paired=true with no
    // pairing behind it; that would open the app inside a demo member.
    if (pairing == null) {
      paired = false;
      myId = null;
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'forma_state',
        jsonEncode({
          'arabic': arabic,
          'capacity': capacity,
          'sessionMinutes': sessionMinutes,
          'myId': myId,
          'paired': paired,
          'memberMode': memberMode,
          'ownerSignedIn': ownerSignedIn,
          'ownerUsername': ownerUsername,
          'staffPin': staffPin,
          'pairCode': pairing?.code,
          'pairSecret': pairing?.codeSecret,
          'members': members.map((e) => e.toJson()).toList(),
        }));
  }

  void setArabic(bool v) {
    arabic = v;
    save();
    notifyListeners();
  }

  void setPin(String pin) {
    staffPin = pin;
    save();
    notifyListeners();
  }

  bool checkPin(String pin) => staffPin.isNotEmpty && staffPin == pin;

  /// Renews [m] for [months] more months from today (or from the current end
  /// date when the plan is still running), and records the payment date.
  void renew(Member m, int months) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final base = m.end.isAfter(today) ? m.end : today;
    m.endOverride = DateTime(base.year, base.month + months, base.day);
    m.planMonths = m.planMonths + months;
    m.renewals.add(now);
    save();
    notifyListeners();
  }

  void setSession(int minutes) {
    sessionMinutes = minutes;
    save();
    notifyListeners();
  }

  void setCapacity(int c) {
    capacity = c;
    save();
    notifyListeners();
  }

  Member? findByCode(String six) {
    final now = DateTime.now();
    for (final m in members) {
      if (totp(m.secret, now) == six || totp(m.secret, now.subtract(const Duration(minutes: 1))) == six) {
        return m;
      }
    }
    return null;
  }

  Member? findById(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  void checkIn(Member m) {
    if (m.insideSince != null) return;
    m.insideSince = DateTime.now();
    m.checkIns.add(DateTime.now());
    save();
    notifyListeners();
  }

  void checkOut(Member m) {
    m.insideSince = null;
    save();
    notifyListeners();
  }

  Member addMember(String name, String phone, int months) {
    final m = Member(
      id: 'F-${1100 + members.length}',
      name: name,
      phone: phone,
      planMonths: months,
      start: DateTime.now(),
      secret: randomSecret(),
    );
    members.add(m);
    save();
    notifyListeners();
    return m;
  }

  void updateMe({double? weight, double? height, int? age, Goal? goal}) {
    final m = me;
    if (m == null) return;
    if (weight != null) m.weight = weight;
    if (height != null) m.height = height;
    if (age != null) m.age = age;
    if (goal != null) m.goal = goal;
    save();
    notifyListeners();
  }

  List<int> hourHistogram() {
    final h = List<int>.filled(24, 0);
    final cutoff = DateTime.now().subtract(const Duration(days: 56));
    for (final m in members) {
      for (final c in m.checkIns) {
        if (c.isAfter(cutoff)) h[c.hour]++;
      }
    }
    return h;
  }

  int get busiestHour {
    final h = hourHistogram();
    var best = 6;
    for (var i = 6; i < 23; i++) {
      if (h[i] > h[best]) best = i;
    }
    return best;
  }

  int get quietestHour {
    final h = hourHistogram();
    var worst = 6;
    for (var i = 6; i < 23; i++) {
      if (h[i] < h[worst]) worst = i;
    }
    return worst;
  }

  static String randomSecret() {
    final r = Random.secure();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }

  static List<Member> seed() {
    final now = DateTime.now();
    final r = Random(11);
    const names = [
      'أحمد سيد', 'محمود عبد الله', 'كريم فتحي', 'يوسف حسن', 'عمر طارق',
      'منة الله رأفت', 'حسام الدين عمر', 'طارق سمير', 'سارة إبراهيم', 'نورا عادل',
      'مصطفى كامل', 'هبة مجدي', 'عمرو صلاح', 'دينا فؤاد', 'شريف منير',
      'إسلام رجب', 'مي عبد العزيز', 'بلال أشرف', 'رامي نبيل', 'سلمى خالد',
      'خالد سعيد', 'فاطمة الزهراء', 'يوسف الشريف', 'دينا سمير', 'أمير وجدي',
      'نهى سميح', 'حازم عبد الرحمن', 'لمياء فوزي', 'سيف الدين', 'جنى مصطفى',
      'أنس حمدي', 'روان علي',
    ];
    final list = <Member>[];
    for (var i = 0; i < names.length; i++) {
      final months = [1, 3, 3, 6, 12][i % 5];
      final startedDaysAgo = 10 + r.nextInt(120);
      final checkIns = <DateTime>[];
      final visits = 4 + r.nextInt(26);
      for (var v = 0; v < visits; v++) {
        final daysAgo = r.nextInt(56);
        final hour = [7, 8, 9, 17, 18, 19, 20, 21][r.nextInt(8)];
        checkIns.add(DateTime(now.year, now.month, now.day, hour, r.nextInt(60))
            .subtract(Duration(days: daysAgo)));
      }
      checkIns.sort();
      list.add(Member(
        id: 'F-${1040 + i}',
        name: names[i],
        phone: '01${[0, 1, 2, 5][r.nextInt(4)]}${(r.nextInt(90000000) + 10000000)}',
        planMonths: months,
        start: now.subtract(Duration(days: startedDaysAgo)),
        secret: randomSecret(),
        weight: 60 + r.nextInt(40).toDouble(),
        height: 160 + r.nextInt(25).toDouble(),
        age: 18 + r.nextInt(25),
        goal: Goal.values[r.nextInt(3)],
        checkIns: checkIns,
      ));
    }
    // The phone's own member always has a running plan, so the app opens on a
    // healthy subscription instead of an expired demo account.
    list[0].planMonths = 3;
    list[0].start = now.subtract(const Duration(days: 23));
    list[0].endOverride = null;
    for (var i = 0; i < 4; i++) {
      list[i].insideSince = now.subtract(Duration(minutes: 12 + r.nextInt(50)));
      list[i].checkIns.add(list[i].insideSince!);
    }
    return list;
  }
}

String totp(String secret, DateTime at) {
  final counter = at.millisecondsSinceEpoch ~/ 1000 ~/ 60;
  final key = _base32Decode(secret);
  final msg = <int>[];
  var c = counter;
  for (var i = 0; i < 8; i++) {
    msg.insert(0, c & 0xff);
    c >>= 8;
  }
  final h = Hmac(sha1, key).convert(msg).bytes;
  final off = h[h.length - 1] & 0x0f;
  final bin = ((h[off] & 0x7f) << 24) | (h[off + 1] << 16) | (h[off + 2] << 8) | h[off + 3];
  return (bin % 1000000).toString().padLeft(6, '0');
}

List<int> _base32Decode(String s) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  var bits = 0;
  var value = 0;
  final out = <int>[];
  for (final ch in s.toUpperCase().split('')) {
    final idx = alphabet.indexOf(ch);
    if (idx < 0) continue;
    value = (value << 5) | idx;
    bits += 5;
    if (bits >= 8) {
      out.add((value >> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return out;
}

int secondsLeftInStep(DateTime at) => 60 - (at.second % 60);
