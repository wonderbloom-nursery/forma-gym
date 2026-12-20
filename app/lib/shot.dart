// Screenshot harness: renders one screen for visual review.
// Not used by the shipped app; the release entrypoint is lib/main.dart.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data.dart';
import 'main.dart';
import 'staff_pin.dart';
import 'remote.dart';
import 'strings.dart';
import 'ui.dart';

void main() {
  final screen = Uri.base.queryParameters['screen'] ?? 'start';
  runApp(ShotApp(screen: screen));
}

/// Builds a store that is in the state the given screen expects, so the screen
/// can be rendered on its own for review.
Future<Store> preparedStore(String screen, {bool arabic = true}) async {
  final store = Store();
  await store.init();
  store.arabic = arabic;
  store.online = true;
  store.hasAccount = screen != 'owner_register';
  if (screen == 'owner_register') {
    store.hasAccount = false;
  }
  if (screen.startsWith('staff')) {
    store.memberMode = false;
    store.ownerSignedIn = true;
    store.ownerUsername = 'formagym';
    store.staffPin = '1234';
  }
  if (screen == 'staff_home') {
    // Representative desk data, so the screen renders the way the desk sees it.
    final today = DateTime.now();
    store.preview = true;
    store.online = true;
    store.capacity = 50;
    store.insideLive = 34;
    store.feed = [
      Activity(memberId: '1', code: 'F-1042', name: 'أحمد سعيد', direction: 'out', ts: DateTime(today.year, today.month, today.day, 18, 28)),
      Activity(memberId: '2', code: 'F-1187', name: 'مصطفى علي', direction: 'in', ts: DateTime(today.year, today.month, today.day, 18, 24)),
      Activity(memberId: '3', code: 'F-1065', name: 'يوسف محمد', direction: 'in', ts: DateTime(today.year, today.month, today.day, 18, 21)),
      Activity(memberId: '4', code: 'F-1003', name: 'كريم فتحي', direction: 'in', ts: DateTime(today.year, today.month, today.day, 17, 58)),
    ];
  }
  if (screen.startsWith('member_') && screen != 'member_login') {
    store.memberMode = true;
    store.ownerSignedIn = false;
    store.paired = true;
    store.myId = store.members.isNotEmpty ? store.members.first.id : null;
    store.needsProfile = false;
    store.pairing = store.myId == null
        ? null
        : const MemberPairing(code: 'F-1040', codeSecret: '00112233445566778899aabbccddeeff00112233');
  }
  return store;
}

class ShotApp extends StatefulWidget {
  final String screen;
  final bool arabic;
  const ShotApp({super.key, required this.screen, this.arabic = true});
  @override
  State<ShotApp> createState() => _ShotAppState();
}

class _ShotAppState extends State<ShotApp> {
  Store? store;

  @override
  void initState() {
    super.initState();
    preparedStore(widget.screen, arabic: widget.arabic).then((s) {
      if (mounted) setState(() => store = s);
    });
  }

  Widget _home(Store st, S s) {
    switch (widget.screen) {
      case 'owner_register':
      case 'owner_login':
        return OwnerAuthPage(store: st, s: s);
      case 'member_login':
        return MemberAuthPage(store: st, s: s);
      case 'staff_pin':
        return StaffPinPage(store: st, s: s);
      case 'member_home':
        return RootShell(store: st, s: s);
      case 'member_code':
        return RootShell(store: st, s: s, initialIndex: 1);
      case 'member_me':
        return RootShell(store: st, s: s, initialIndex: 2);
      case 'member_plan':
        return RootShell(store: st, s: s, initialIndex: 3);
      case 'member_more':
        return RootShell(store: st, s: s, initialIndex: 4);
      case 'staff_home':
        return RootShell(store: st, s: s);
      case 'staff_scan':
        return RootShell(store: st, s: s, initialIndex: 1);
      case 'staff_inside':
        return RootShell(store: st, s: s, initialIndex: 2);
      case 'staff_members':
        return RootShell(store: st, s: s, initialIndex: 3);
      default:
        return StartPage(store: st, s: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = store;
    final s = S(st?.arabic ?? widget.arabic);
    return MaterialApp(
      title: 'Forma Gym',
      debugShowCheckedModeBanner: false,
      locale: s.ar ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: formaTheme(),
      home: st == null
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _home(st, s),
    );
  }
}
