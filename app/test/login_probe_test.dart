import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:forma_gym/data.dart';

// Probes the app's own member sign-in path against the live project.
void main() {
  test('member login through Store.login', () async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    final err = await store.login('01000000001', 'Member@2026');
    // ignore: avoid_print
    print('PROBE err=$err paired=${store.paired} loggedIn=${store.loggedIn} '
        'myId=${store.myId} needsProfile=${store.needsProfile} '
        'members=${store.members.length}');
    final mine = store.members.where((m) => m.id == store.myId).toList();
    if (mine.isNotEmpty) {
      // ignore: avoid_print
      print('PROBE name=${mine.first.name}');
    }
    expect(err, isNull);
  }, timeout: const Timeout(Duration(seconds: 40)));
}
