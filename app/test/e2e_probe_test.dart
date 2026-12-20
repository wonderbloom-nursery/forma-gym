import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:forma_gym/api.dart';
import 'package:forma_gym/data.dart';
import 'package:forma_gym/remote.dart';

// End-to-end probe of every flow against the live project.
void main() {
  setUpAll(() {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
  });

  void log(String s) => print('E2E $s');

  /// A mobile nobody has used yet, so repeated runs do not collide with the
  /// duplicate-phone rule.
  String freshPhone() {
    final n = DateTime.now().microsecondsSinceEpoch % 100000000;
    return '010${n.toString().padLeft(8, '0')}';
  }

  test('1 owner register refuses a second owner, owner sign-in works', () async {
    final api = RemoteApi();
    expect(await api.staffHasAccount(), isTrue);
    log('owner account exists=true');

    var refused = false;
    try {
      await api.staffRegister('secondowner', 'Second@2026');
    } catch (e) {
      refused = true;
      log('second owner register refused: $e');
    }
    expect(refused, isTrue);

    final acc = await api.staffLogin('formagym', 'FormaGym@2026');
    log('owner sign-in ok username=${acc.username}');

    var wrong = false;
    try {
      await api.staffLogin('formagym', 'wrong-password');
    } catch (_) {
      wrong = true;
    }
    log('owner wrong password refused=$wrong');
    expect(wrong, isTrue);
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('2 staff PIN 1234 opens reception, wrong PIN does not', () async {
    final good = Store();
    expect(await good.staffPinLogin('1234'), isTrue);
    log('pin 1234 ok ownerSignedIn=${good.ownerSignedIn} memberMode=${good.memberMode}');

    final bad = Store();
    expect(await bad.staffPinLogin('9999'), isFalse);
    expect(await bad.staffPinLogin('1381'), isFalse);
    log('old pin 1381 and 9999 both refused');
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('3 member sign-in, sign-out clears every session', () async {
    final store = Store();
    final err = await store.login('01000000001', 'Member@2026');
    log('member sign-in err=$err memberMode=${store.memberMode} me=${store.me?.name} needsProfile=${store.needsProfile}');
    expect(err, isNull);
    expect(store.memberMode, isTrue);

    await store.logout();
    log('after sign-out paired=${store.paired} memberMode=${store.memberMode} ownerSignedIn=${store.ownerSignedIn}');
    expect(store.paired, isFalse);
    expect(store.memberMode, isFalse);
    expect(store.ownerSignedIn, isFalse);
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('4 reception creates a member, activation with the fresh code works', () async {
    final api = RemoteApi();
    final phone = freshPhone();
    final made = await api.createMember(pin: '1234', name: 'عضو اختبار', phone: phone, months: 1);
    log('created code=${made.code}');

    final store = Store();
    final err = await store.activate(made.code, phone, 'Test@2026');
    log('activation err=$err paired=${store.paired}');
    expect(err, isNull);

    var wrongPin = false;
    try {
      await api.createMember(pin: '1381', name: 'x', phone: '01000000098', months: 1);
    } catch (_) {
      wrongPin = true;
    }
    log('create with the old PIN refused=$wrongPin');
    expect(wrongPin, isTrue);

    await api.api.rpc('staff_cancel', {
      'p_pin': '1234',
      'p_member_id': made.id,
      'p_reason': 'other',
      'p_note': 'end-to-end probe cleanup',
    });
    log('test member cancelled');
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('5 check-in and check-out move the crowd count', () async {
    final api = RemoteApi();
    final dir = await api.members(search: '01000000001');
    expect(dir.isNotEmpty, isTrue, reason: 'phone search must find the demo member');
    final id = dir.first.id;
    log('directory search by phone found ${dir.first.fullName}');

    final before = await api.occupancy();
    final a = await api.toggle(pin: '1234', memberId: id);
    final after = await api.occupancy();
    log('check-in direction=${a.direction} inside ${before.inside} -> ${after.inside}');
    expect(a.direction, 'in');
    expect(after.inside, before.inside + 1);

    final b = await api.toggle(pin: '1234', memberId: id);
    final back = await api.occupancy();
    log('check-out direction=${b.direction} inside ${after.inside} -> ${back.inside}');
    expect(b.direction, 'out');
    expect(back.inside, before.inside);
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('6 reception home reads the live crowd and the in/out log', () async {
    final store = Store();
    expect(await store.staffPinLogin('1234'), isTrue);
    await store.pullStaff();
    await store.pullReception();
    log('reception online=${store.online} feed=${store.feed.length} inside=${store.insideLiveCount}/${store.capacity}');
    expect(store.online, isTrue);
    expect(store.feed, isNotEmpty);
    expect(store.capacity, greaterThan(0));

    final demo = store.members.firstWhere((m) => m.name.contains('تجريبي'));
    if (demo.insideSince != null) {
      await store.toggleRemote(demo);
      await store.pullReception();
    }
    final before = store.insideLiveCount;
    final okIn = await store.toggleRemote(demo);
    await store.pullReception();
    final afterIn = store.insideLiveCount;
    final top = store.feed.first;
    log('toggle in ok=$okIn inside $before -> $afterIn; top=${top.name} ${top.code} ${top.direction} ${top.ts}');
    expect(afterIn, before + 1);
    expect(top.memberId, demo.id);
    expect(top.isIn, isTrue);
    expect(store.findById(demo.id)!.insideSince, isNotNull);

    final okOut = await store.toggleRemote(demo);
    await store.pullReception();
    final afterOut = store.insideLiveCount;
    log('toggle out ok=$okOut inside $afterIn -> $afterOut; top=${store.feed.first.direction}');
    expect(afterOut, before);
    expect(store.feed.first.isIn, isFalse);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('7 the desk QR pairs a member phone and the rotating code works', () async {
    final store = Store();
    expect(await store.staffPinLogin('1234'), isTrue);
    final created = await store.api.createMember(
      pin: '1234',
      name: 'عضو ربط تجريبي',
      phone: freshPhone(),
      months: 1,
    );
    log('created code=${created.code} id=${created.id}');

    // The exact payload the desk QR carries (no database id anywhere in it).
    final payload = MemberPairing(code: created.code, codeSecret: created.codeSecret).qrPayload;
    expect(payload.contains(created.id), isFalse);
    final p = MemberPairing.fromQr(payload);
    expect(p, isNotNull);
    expect(p!.code, created.code);

    // What the member phone does after a scan or a gallery pick.
    final phone = Store();
    await phone.setPairing(p);
    log('paired memberMode=${phone.memberMode} paired=${phone.paired} me=${phone.me?.name} code=${phone.me?.code}');
    expect(phone.paired, isTrue);
    expect(phone.memberMode, isTrue);
    expect(phone.me?.code, created.code);
    expect(phone.myId, created.id);

    // A fresh rotating code from the secret the QR carried is accepted.
    final snap = await RemoteApi().memberSelf(p);
    expect(snap.member.id, created.id);
    expect(snap.member.code, created.code);
    log('member_self ok name=${snap.member.fullName} code=${snap.member.code} inside=${snap.occupancy.inside}/${snap.occupancy.capacity}');

    // Clean up the test member so the directory stays as it was.
    await store.api.api.rpc('staff_cancel', {
      'p_pin': '1234',
      'p_member_id': created.id,
      'p_reason': 'other',
      'p_note': 'pairing test',
    });
    log('test member cancelled');
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('8 the mobile rule holds on the server: bad, duplicate, clean', () async {
    final store = Store();
    expect(await store.staffPinLogin('1234'), isTrue);

    var bad = '';
    try {
      await store.api.createMember(pin: '1234', name: 'تست رقم غلط', phone: '12345', months: 1);
    } on ApiException catch (e) {
      bad = e.code;
    }
    log('bad number refused: $bad');
    expect(bad, 'bad_phone');

    final demo = (await store.api.members(search: 'عضو تجريبي')).first;
    var dup = '';
    try {
      await store.api.createMember(pin: '1234', name: 'تست مكرر', phone: demo.phone ?? '', months: 1);
    } on ApiException catch (e) {
      dup = e.code;
    }
    log('duplicate number refused: $dup (phone ${demo.phone})');
    expect(dup, 'phone_taken');

    final created = await store.api.createMember(pin: '1234', name: 'عضو رقم نضيف', phone: freshPhone(), months: 1);
    log('clean number accepted: ${created.code}');
    expect(created.code, isNotEmpty);
    await store.api.api.rpc('staff_cancel', {
      'p_pin': '1234',
      'p_member_id': created.id,
      'p_reason': 'other',
      'p_note': 'phone rule test',
    });
    log('clean test member cancelled');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
