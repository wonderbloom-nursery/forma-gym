import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'data.dart';
import 'flags.dart';
import 'strings.dart';
import 'staff.dart';
import 'staff_pin.dart';
import 'ui.dart';
import 'updater.dart';
import 'remote.dart';

const kInk = Color(0xFF1F1F25);
const kPaper = Color(0xFF16161A);
const kGreen = Color(0xFF1FA97F);
const kMuted = Color(0xFF6B7772);

void main() => runApp(const FormaApp());

class FormaApp extends StatefulWidget {
  const FormaApp({super.key});
  @override
  State<FormaApp> createState() => _FormaAppState();
}

class _FormaAppState extends State<FormaApp> {
  final Store store = Store();

  @override
  void initState() {
    super.initState();
    store.init().then((_) async {
      store.refreshHasAccount();
      if (!Flags.demoAutoLogin) return;
      // Demo entry: land on the member home already signed in, so the app can
      // be handed over without a login step. A failure here falls back to the
      // normal start screen instead of blocking the app.
      if (store.paired || store.ownerSignedIn) return;
      try {
        await store.login(Flags.demoPhone, Flags.demoPassword);
      } catch (_) {
        // no network: the start screen is still there
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkForUpdate(context, ar: store.arabic);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = S(store.arabic);
        return MaterialApp(
          title: 'Forma Gym',
          debugShowCheckedModeBanner: false,
          locale: store.arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: formaTheme(),
          home: store.loaded
              ? RootShell(store: store, s: s)
              : const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}

class RootShell extends StatefulWidget {
  final Store store;
  final S s;
  final int initialIndex;
  const RootShell({super.key, required this.store, required this.s, this.initialIndex = 0});
  @override
  State<RootShell> createState() => RootShellState();
}

class RootShellState extends State<RootShell> {
  int index = 0;
  /// Tabs that have been opened at least once (see the staff branch of build).
  final Set<int> _opened = <int>{};

  @override
  void initState() {
    super.initState();
    index = widget.initialIndex;
    _opened.add(index);
  }
  int _lastIndex = 0;
  void goTo(int i) => setState(() {
        _lastIndex = index;
        index = i;
      });

  Widget _pageFor(int i, Store store, S s) {
    switch (i) {
      case 1:
        return MemberCodePage(store: store, s: s);
      case 2:
        return MemberMePage(store: store, s: s);
      case 3:
        return MemberPlanPage(store: store, s: s);
      case 4:
        return MorePage(store: store, s: s);
      default:
        return MemberHomePage(store: store, s: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = widget.s;

    final onMember = store.memberMode && store.paired && store.me != null;
    if (store.ownerSignedIn && !onMember) {
      final idx = index.clamp(0, 4);
      final pages = <Widget>[
        StaffHomePage(store: store, s: s),
        StaffScanPage(store: store, s: s),
        StaffInsidePage(store: store, s: s),
        StaffMembersPage(store: store, s: s),
        MorePage(store: store, s: s),
      ];
      // A tab is built the first time it is opened, so the camera only starts
      // when the desk actually goes to the scanner.
      _opened.add(idx);
      return Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: idx,
            children: [
              for (var i = 0; i < pages.length; i++)
                _opened.contains(i) ? pages[i] : const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: FormaNavBar(
          index: idx,
          onTap: (i) => setState(() => index = i),
          tabs: [
            FormaTab(Ic.home, s.home),
            FormaTab(Ic.scan, s.scan),
            FormaTab(Ic.inside, s.inside),
            FormaTab(Ic.members, s.members),
            FormaTab(Icons.more_horiz_rounded, s.more),
          ],
        ),
      );
    }

    if (!store.paired || store.me == null) {
      return StartPage(store: store, s: s);
    }
    if (!store.memberMode) {
      return StartPage(store: store, s: s);
    }

    if (store.needsProfile) {
      return OnboardingPage(store: store, s: s);
    }

    final midx = index.clamp(0, 4);
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) {
            final dir = midx >= _lastIndex ? 1.0 : -1.0;
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: Offset(0.10 * dir, 0), end: Offset.zero).animate(anim),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey(midx),
            child: _pageFor(midx, store, s),
          ),
        ),
      ),
      bottomNavigationBar: FormaNavBar(
        index: midx,
        onTap: (i) => setState(() {
          _lastIndex = midx;
          index = i;
        }),
        tabs: [
          FormaTab(Ic.home, s.home),
          FormaTab(Ic.code, s.myCode),
          FormaTab(Ic.me, s.me),
          FormaTab(Ic.plan, s.plan),
          FormaTab(Icons.more_horiz_rounded, s.more),
        ],
      ),
    );
  }
}

class SettingsButton extends StatelessWidget {
  final Store store;
  final S s;
  const SettingsButton({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Ic.settings, color: C.ink2),
      onPressed: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: C.card,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (ctx) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(s.language),
                trailing: Text(store.arabic ? 'العربية' : 'English', style: const TextStyle(color: kMuted)),
                onTap: () {
                  store.setArabic(!store.arabic);
                  Navigator.pop(ctx);
                },
              ),
              if (store.ownerSignedIn) ...[
                ListTile(
                  leading: const Icon(Icons.pin_outlined, color: C.muted),
                  title: Text(s.ownerPinTitle),
                  subtitle: Text(s.ownerPinHint, style: T.small),
                  trailing: Text(
                    store.staffPin,
                    style: const TextStyle(color: C.ink, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 4),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(s.sessionLength),
                  trailing: Text('${store.sessionMinutes} ${s.minutes}', style: const TextStyle(color: kMuted)),
                  onTap: () {
                    final opts = [45, 60, 90, 120];
                    final next = opts[(opts.indexOf(store.sessionMinutes) + 1) % opts.length];
                    store.setSession(next);
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.swap_horiz_rounded, color: C.accent),
                title: Text(s.switchAccount, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  if (store.ownerSignedIn) {
                    store.ownerSignOut();
                  } else {
                    store.logout();
                  }
                },
              ),
              const SizedBox(height: 8),
            ]),
          ),
        );
      },
    );
  }
}

class CrowdCard extends StatelessWidget {
  final Store store;
  final S s;
  final bool dark;
  const CrowdCard({super.key, required this.store, required this.s, this.dark = true});

  @override
  Widget build(BuildContext context) {
    final pct = store.crowdPercent;
    final label = pct < 34 ? s.busyLow : (pct < 67 ? s.busyMid : s.busyHigh);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1C18), Color(0xFF0B0B0C)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33101512), blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0x1AFF3B30),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: const Color(0x33FF3B30)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(s.live, style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
          const Spacer(),
          Text(s.gymNow, style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.4)),
              const SizedBox(height: 8),
              Text(s.insideCount(store.insideCount, store.capacity),
                  style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.4)),
              const SizedBox(height: 2),
              Text(s.equipmentFree, style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          GaugeRing(
            percent: pct / 100,
            size: 116,
            stroke: 11,
            track: const Color(0x1FFFFFFF),
            center: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  CountUp(pct, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1, letterSpacing: -1)),
                  const Text('%', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 3),
              Text(s.ofCapacity, style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ]),
          ),
        ]),
      ]),
    );
  }
}


String fmtHour(int h, S s) {
  final isPm = h >= 12;
  var hh = h % 12;
  if (hh == 0) hh = 12;
  // isolate the digits so Arabic right-to-left text keeps "9 م" together
  return s.ar ? '\u2066$hh\u2069 ${isPm ? "م" : "ص"}' : '$hh ${isPm ? "PM" : "AM"}';
}

class Header extends StatelessWidget {
  final Store store;
  final S s;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const Header({super.key, required this.store, required this.s, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: C.accent,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: C.accent.withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          alignment: Alignment.center,
          child: const Text('F', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: T.h1),
            if (subtitle != null) ...[
              const SizedBox(height: 1),
              Text(subtitle!, style: T.small),
            ],
          ]),
        ),
        if (trailing != null) trailing!,
        SettingsButton(store: store, s: s),
      ]),
    );
  }
}


class MemberHomePage extends StatelessWidget {
  final Store store;
  final S s;
  const MemberHomePage({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final m = store.me!;
    final last = m.checkIns.isEmpty ? null : m.checkIns.reduce((a, b) => a.isAfter(b) ? a : b);
    final hours = store.hourHistogram();
    final days = m.daysLeft();
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Header(store: store, s: s, title: 'Forma Gym', subtitle: s.branch),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FadeSlideIn(index: 0, child: CrowdCard(store: store, s: s)),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 1,
              child: Row(children: [
                Expanded(
                  child: _statCard(
                    s.busiestToday,
                    fmtHour(store.busiestHour, s),
                    Icons.trending_up_rounded,
                    const Color(0xFF2A1512),
                    const Color(0xFFFF7A6B),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    s.quietestToday,
                    fmtHour(store.quietestHour, s),
                    Icons.trending_down_rounded,
                    const Color(0xFF1A1A1D),
                    const Color(0xFFB9C0C9),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 2,
              child: BigButton(
                label: s.showMyCode,
                icon: Ic.code,
                onTap: () => context.findAncestorStateOfType<RootShellState>()?.goTo(1),
              ),
            ),
            const SizedBox(height: 22),
            FadeSlideIn(
              index: 3,
              child: Card3D(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(s.yourPlan, style: T.small),
                    const Spacer(),
                    Pill(s.months(m.planMonths), bg: C.soft, fg: C.accent),
                  ]),
                  const SizedBox(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('\u2066$days\u2069', style: T.num),
                    const SizedBox(width: 6),
                    Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(s.days(0).replaceAll(RegExp(r'[0-9\u2066\u2069]'), '').trim(), style: T.small)),
                    const Spacer(),
                    Text('${m.end.day}/${m.end.month}/${m.end.year}', style: T.small),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: (1 - (days / (m.planMonths * 30)).clamp(0.0, 1.0)).toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 7,
                        backgroundColor: const Color(0xFF23232A),
                        valueColor: const AlwaysStoppedAnimation(C.accent),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            FadeSlideIn(
              index: 4,
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.local_fire_department_outlined,
                      label: s.dailyTarget,
                      value: '${m.target}',
                      valueColor: C.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      icon: Icons.event_available_outlined,
                      label: s.lastVisit,
                      value: last == null
                          ? '—'
                          : (last.day == DateTime.now().day && last.month == DateTime.now().month
                              ? '${last.hour.toString().padLeft(2, '0')}:${last.minute.toString().padLeft(2, '0')}'
                              : '${last.day}/${last.month}'),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color bg, Color fg) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fg.withOpacity(0.18)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 15, color: fg),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: T.small.copyWith(fontSize: 11.5, height: 1.25),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
        ]),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(children: [
          Text(label, style: T.small),
          const Spacer(),
          Text(value, style: T.h2),
        ]),
      );
}


class MemberCodePage extends StatefulWidget {
  final Store store;
  final S s;
  const MemberCodePage({super.key, required this.store, required this.s});
  @override
  State<MemberCodePage> createState() => _MemberCodePageState();
}

class _MemberCodePageState extends State<MemberCodePage> {
  Timer? timer;
  String code = '------';
  int left = 60;

  @override
  void initState() {
    super.initState();
    _tick();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final now = DateTime.now();
    final p = widget.store.pairing;
    final m = widget.store.me;
    String c;
    int l;
    if (p != null) {
      // paired with the database: the code is the one the server accepts
      c = RotatingCode.current(p.codeSecret, at: now);
      l = RotatingCode.secondsLeft(at: now);
    } else if (m != null) {
      c = totp(m.secret, now);
      l = secondsLeftInStep(now);
    } else {
      return;
    }
    if (c != code || l != left) {
      setState(() {
        code = c;
        left = l;
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final m = widget.store.me!;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Header(store: widget.store, s: s, title: s.yourCode),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: C.soft,
                  child: Text(m.name.characters.first, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.accent)),
                ),
                const SizedBox(height: 10),
                Text(m.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${s.member} ${m.code} · ${s.months(m.planMonths)}', style: const TextStyle(color: kMuted, fontSize: 12.5)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(16)),
                  child: QrImageView(data: 'forma:${m.id}:$code', size: 200, backgroundColor: Colors.white),
                ),
                const SizedBox(height: 14),
                Text(code, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 8)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: C.card2,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: C.line),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.refresh_rounded, size: 15, color: C.accent),
                    const SizedBox(width: 8),
                    Text(s.codeRefreshes, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text(
                      '00:${left.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: StatCard(
                  icon: Icons.event_available_outlined,
                  label: s.lastVisit,
                  value: m.checkIns.isEmpty
                      ? '—'
                      : (() {
                          final v = m.checkIns.reduce((a, b) => a.isAfter(b) ? a : b);
                          return '${v.day}/${v.month}';
                        })(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  icon: Icons.timelapse_rounded,
                  label: s.remainingShort,
                  value: '${m.daysLeft()} ${s.ar ? 'يوم' : 'days'}',
                  valueColor: C.accent,
                ),
              ),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 18, color: C.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(s.codeHint, style: const TextStyle(fontSize: 12.5, color: Color(0xFFFFB4AB)))),
              ]),
            ),
          ]),
        ),
      ],
    );
  }
}

class MemberPlanPage extends StatelessWidget {
  final Store store;
  final S s;
  const MemberPlanPage({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final m = store.me!;
    final d = m.daysLeft();
    final total = m.planMonths * 30;
    final passed = (total - d).clamp(0, total);
    final visits = m.checkIns.where((c) => c.month == DateTime.now().month && c.year == DateTime.now().year).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Header(
          store: store,
          s: s,
          title: s.yourPlan,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(20)),
            child: Text(m.active ? s.active : s.expired, style: const TextStyle(color: C.accent, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.leftOnPlan, style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${d < 0 ? 0 : d}', style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800, height: 1)),
                  const SizedBox(width: 6),
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(s.ar ? 'يوم' : 'days', style: const TextStyle(color: kMuted))),
                ]),
                const SizedBox(height: 8),
                Text('${s.endsOn} ${m.end.day}/${m.end.month}/${m.end.year}', style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : passed / total,
                    minHeight: 8,
                    backgroundColor: C.line,
                    valueColor: const AlwaysStoppedAnimation(C.accent),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Text('${m.start.day}/${m.start.month}/${m.start.year}', style: const TextStyle(color: kMuted, fontSize: 11.5)),
                  const Spacer(),
                  Text('${m.end.day}/${m.end.month}/${m.end.year}', style: const TextStyle(color: kMuted, fontSize: 11.5)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                _row(s.planLabel, s.months(m.planMonths)),
                const Divider(height: 22),
                _row(s.visitsThisMonth, '$visits'),
                const Divider(height: 22),
                _row(s.renewal, '${m.end.day}/${m.end.month}/${m.end.year}'),
              ]),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _row(String a, String b) => Row(children: [
        Text(a, style: const TextStyle(color: kMuted, fontSize: 13)),
        const Spacer(),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
      ]);
}

class MemberMePage extends StatelessWidget {
  final Store store;
  final S s;
  const MemberMePage({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final m = store.me!;
    final goalLabel = m.goal == Goal.cut ? s.lose : (m.goal == Goal.bulk ? s.gain : s.maintain);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Header(store: store, s: s, title: s.myData),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                _row(s.weight, '${m.weight.round()} ${s.ar ? "كجم" : "kg"}'),
                const Divider(height: 22),
                _row(s.height, '${m.height.round()} ${s.ar ? "سم" : "cm"}'),
                const Divider(height: 22),
                _row(s.age, '${m.age}'),
                const Divider(height: 22),
                _row(s.goal, goalLabel),
                const Divider(height: 22),
                _row(s.activity, s.light),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(22)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.dailyTarget, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${m.target}', style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, height: 1)),
                  const SizedBox(width: 8),
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(s.kcalDay, style: const TextStyle(color: Colors.white54, fontSize: 12))),
                ]),
                const SizedBox(height: 14),
                _calcRow(s.bmr, '${m.bmr}'),
                _calcRow(s.withActivity, '${m.withActivity}'),
                _calcRow(s.forGoal, m.goal == Goal.cut ? '-300' : (m.goal == Goal.bulk ? '+300' : '0')),
              ]),
            ),
            const SizedBox(height: 10),
            Text(s.calcNote, style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ),
      ],
    );
  }

  Widget _row(String a, String b) => Row(children: [
        Text(a, style: const TextStyle(color: kMuted, fontSize: 13)),
        const Spacer(),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
      ]);

  Widget _calcRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700)),
        ]),
      );
}



/// First run after pairing: the member enters their own numbers, the server
/// computes the calorie target from them.
class OnboardingPage extends StatefulWidget {
  final Store store;
  final S s;
  const OnboardingPage({super.key, required this.store, required this.s});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final weightC = TextEditingController();
  final heightC = TextEditingController();
  final ageC = TextEditingController();
  Goal goal = Goal.cut;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    weightC.dispose();
    heightC.dispose();
    ageC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      backgroundColor: C.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          children: [
            FadeSlideIn(
              index: 0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.onboardTitle, style: T.display),
                const SizedBox(height: 8),
                Text(s.onboardBody, style: T.small),
              ]),
            ),
            const SizedBox(height: 22),
            FadeSlideIn(index: 1, child: _field(s.weight, weightC, s.ar ? 'كجم' : 'kg')),
            const SizedBox(height: 12),
            FadeSlideIn(index: 2, child: _field(s.height, heightC, s.ar ? 'سم' : 'cm')),
            const SizedBox(height: 12),
            FadeSlideIn(index: 3, child: _field(s.age, ageC, s.ar ? 'سنة' : 'yrs')),
            const SizedBox(height: 18),
            FadeSlideIn(index: 4, child: Text(s.goal.toUpperCase(), style: T.label)),
            const SizedBox(height: 8),
            FadeSlideIn(
              index: 5,
              child: Row(children: [
                _goalChip(Goal.cut, s.lose),
                const SizedBox(width: 8),
                _goalChip(Goal.maintain, s.maintain),
                const SizedBox(width: 8),
                _goalChip(Goal.bulk, s.gain),
              ]),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: C.red, fontSize: 13)),
            ],
            const SizedBox(height: 24),
            FadeSlideIn(
              index: 6,
              child: BigButton(
                label: saving ? s.saving : s.saveAndStart,
                icon: Icons.check,
                onTap: saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c, String unit) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          filled: true,
          fillColor: C.card2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        ),
      );

  Widget _goalChip(Goal g, String label) {
    final on = goal == g;
    return Expanded(
      child: PressScale(
        onTap: () => setState(() => goal = g),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? C.accent : C.card2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? C.ink : C.line),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? Colors.white : C.ink)),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final w = double.tryParse(weightC.text.trim());
    final h = int.tryParse(heightC.text.trim());
    final a = int.tryParse(ageC.text.trim());
    if (w == null || h == null || a == null) {
      setState(() => error = widget.s.fillAll);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    await widget.store.saveProfileRemote(
      weight: w,
      height: h,
      age: a,
      goal: goal == Goal.cut ? 'lose' : (goal == Goal.bulk ? 'gain' : 'maintain'),
    );
    if (mounted) setState(() => saving = false);
  }
}

/// One of the two ways in on the first-time screen: the camera, or a photo of
/// the same code from the gallery.
class PairPathCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool rtl;
  const PairPathCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.rtl,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.accent.withOpacity(0.55)),
        ),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(13)),
            alignment: Alignment.center,
            child: Icon(icon, color: C.accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, style: const TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w800, color: C.ink)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: C.muted)),
            ]),
          ),
          Icon(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.muted),
        ]),
      ),
    );
  }
}

class MemberAuthPage extends StatefulWidget {
  final Store store;
  final S s;
  /// Opens on the first-time tab (used by the screenshot harness).
  final bool startFirstTime;
  const MemberAuthPage({super.key, required this.store, required this.s, this.startFirstTime = false});
  @override
  State<MemberAuthPage> createState() => _MemberAuthPageState();
}

class _MemberAuthPageState extends State<MemberAuthPage> {
  bool activating = false;
  String? codeErr;
  String? phoneErr;
  String? passErr;

  @override
  void initState() {
    super.initState();
    activating = widget.startFirstTime;
  }

  /// The camera path: scan the code the desk shows and pair this phone.
  void _openScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _PairScannerPage(store: widget.store, s: widget.s)),
    );
  }

  /// Both pairing paths end here: a scanned or decoded payload pairs the phone
  /// and lands on the member's own screens.
  Future<void> _applyPairing(String raw) async {
    final s = widget.s;
    final p = MemberPairing.fromQr(raw);
    if (p == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pairBadImage)));
      }
      return;
    }
    await widget.store.setPairing(p);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  /// The gallery path: pick a photo of the desk code and decode it with the
  /// same scanner the camera uses, so a phone with a broken camera still pairs.
  Future<void> _pickFromGallery() async {
    final s = widget.s;
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final capture = await MobileScannerController().analyzeImage(file.path);
      for (final b in capture?.barcodes ?? const <Barcode>[]) {
        final raw = b.rawValue;
        if (raw != null && MemberPairing.fromQr(raw) != null) {
          await _applyPairing(raw);
          return;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pairBadImage)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pairPickFailed)));
      }
    }
  }

  bool busy = false;
  String? error;
  final phoneC = TextEditingController();
  final passC = TextEditingController();
  final codeC = TextEditingController();

  @override
  void dispose() {
    phoneC.dispose();
    passC.dispose();
    codeC.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = widget.s;
    final store = widget.store;
    final phone = phoneC.text.trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final pass = passC.text;

    // Every field says what is wrong with it, in its own line.
    String? ce;
    String? pe;
    String? pw;
    if (activating && codeC.text.trim().isEmpty) ce = s.errCodeEmpty;
    if (phone.isEmpty) {
      pe = s.errPhoneEmpty;
    } else if (!RegExp(r'^01[0125]\d{8}$').hasMatch(digits)) {
      pe = s.errPhoneFormat;
    }
    if (pass.isEmpty) {
      pw = s.errPassEmpty;
    } else if (pass.length < 6) {
      pw = s.errPassShort;
    }
    if (ce != null || pe != null || pw != null) {
      setState(() {
        codeErr = ce;
        phoneErr = pe;
        passErr = pw;
        error = null;
      });
      return;
    }

    setState(() {
      busy = true;
      error = null;
      codeErr = null;
      phoneErr = null;
      passErr = null;
    });
    final err = activating
        ? await store.activate(codeC.text.trim(), phone, pass)
        : await store.login(phone, pass);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    setState(() {
      busy = false;
      switch (err) {
        case 'not_found':
          if (activating) {
            codeErr = s.errCodeNotFound;
          } else {
            phoneErr = s.errNoAccount;
          }
          break;
        case 'phone_mismatch':
          phoneErr = s.errPhoneMismatch;
          break;
        case 'weak_password':
          passErr = s.errPassShort;
          break;
        case 'already_activated':
          codeErr = s.errAlreadyActivated;
          break;
        case 'bad_password':
          passErr = s.errBadCreds;
          break;
        case 'network':
          error = s.errNetwork;
          break;
        default:
          error = s.authError(err);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      backgroundColor: C.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
          children: [
            FadeSlideIn(
              index: 0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  PressScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(14)),
                      alignment: Alignment.center,
                      child: const Icon(Ic.back, size: 20, color: C.ink),
                    ),
                  ),
                  const Spacer(),
                  Pill(s.memberRole, bg: C.soft, fg: C.accent, icon: Ic.person),
                ]),
                const SizedBox(height: 22),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(18)),
                  alignment: Alignment.center,
                  child: const Text('F', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24)),
                ),
                const SizedBox(height: 22),
                Text(s.memberSignInTitle, style: T.display),
                const SizedBox(height: 6),
                Text(s.authTagline, style: T.small),
              ]),
            ),
            const SizedBox(height: 26),
            FadeSlideIn(
              index: 1,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  _tab(s.authLogin, !activating, () => setState(() {
                        activating = false;
                        error = null;
                      })),
                  _tab(s.authFirstTime, activating, () => setState(() {
                        activating = true;
                        error = null;
                      })),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            if (activating) ...[
              FadeSlideIn(
                index: 2,
                child: PairPathCard(
                  icon: Ic.scan,
                  title: s.pairScanTitle,
                  subtitle: s.pairScanSub,
                  onTap: _openScanner,
                  rtl: s.ar,
                ),
              ),
              const SizedBox(height: 10),
              FadeSlideIn(
                index: 2,
                child: PairPathCard(
                  icon: Icons.photo_library_rounded,
                  title: s.pairGalleryTitle,
                  subtitle: s.pairGallerySub,
                  onTap: _pickFromGallery,
                  rtl: s.ar,
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                index: 2,
                child: Row(children: [
                  const Expanded(child: Divider(color: C.line, height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(s.orTypeCode, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: C.muted)),
                  ),
                  const Expanded(child: Divider(color: C.line, height: 1)),
                ]),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(index: 2, child: _field(s.memberCode, codeC, TextInputType.text, error: codeErr)),
              const SizedBox(height: 18),
            ],
            FadeSlideIn(index: 3, child: _field(s.mobile, phoneC, TextInputType.phone, error: phoneErr)),
            const SizedBox(height: 18),
            FadeSlideIn(index: 4, child: _field(s.password, passC, TextInputType.text, secret: true, error: passErr)),
            if (error != null) ...[
              const SizedBox(height: 18),
              Text(error!, style: const TextStyle(color: C.red, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 22),
            FadeSlideIn(
              index: 5,
              child: BigButton(
                label: busy ? s.authWorking : (activating ? s.authActivate : s.authLogin),
                icon: activating ? Ic.check : Ic.login,
                onTap: busy ? null : _submit,
              ),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 6,
              child: Text(
                activating ? s.authFirstTimeHint : s.authLoginHint,
                style: T.small,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 22),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool on, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? C.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              boxShadow: on ? const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))] : null,
            ),
            child: Text(label,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: on ? Colors.white : C.muted)),
          ),
        ),
      );

  Widget _field(String label, TextEditingController c, TextInputType kb, {bool secret = false, String? error}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: c,
            obscureText: secret,
            keyboardType: kb,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: C.card2,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              enabledBorder: error == null
                  ? null
                  : OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.red, width: 1.2)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
              child: Text(error, style: const TextStyle(color: C.red, fontSize: 12, height: 1.35, fontWeight: FontWeight.w600)),
            ),
        ],
      );
}

/// Scans the square the front desk shows, which carries the member code and the
/// secret the rotating code is built from.
class _PairScannerPage extends StatefulWidget {
  final Store store;
  final S s;
  const _PairScannerPage({required this.store, required this.s});
  @override
  State<_PairScannerPage> createState() => _PairScannerPageState();
}

class _PairScannerPageState extends State<_PairScannerPage> {
  bool handled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.s.pairMine, style: const TextStyle(fontSize: 16)),
      ),
      body: MobileScanner(
        onDetect: (capture) async {
          if (handled) return;
          for (final b in capture.barcodes) {
            final raw = b.rawValue;
            if (raw == null) continue;
            final p = MemberPairing.fromQr(raw);
            if (p != null) {
              handled = true;
              await widget.store.setPairing(p);
              if (context.mounted) Navigator.of(context).pop();
              return;
            }
          }
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Start screen: the one place both sides begin. Nothing here signs anyone in.
// Each side asks for its own credentials, and switching sides comes back here.
// ---------------------------------------------------------------------------
class StartPage extends StatelessWidget {
  final Store store;
  final S s;
  const StartPage({super.key, required this.store, required this.s});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          children: [
            Row(children: [
              const Spacer(),
              PressScale(
                onTap: () => store.setArabic(!store.arabic),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(100)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.language, size: 15, color: C.muted),
                    const SizedBox(width: 6),
                    Text(store.arabic ? 'English' : 'العربية',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.ink2)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 26),
            FadeSlideIn(
              index: 0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: C.accent,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: C.accent.withOpacity(0.35), blurRadius: 28, offset: const Offset(0, 12))],
                  ),
                  alignment: Alignment.center,
                  child: const Text('F', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28)),
                ),
                const SizedBox(height: 22),
                Text('Forma Gym', style: T.display),
                const SizedBox(height: 8),
                Text(s.startTagline, style: T.small),
              ]),
            ),
            const SizedBox(height: 30),
            FadeSlideIn(index: 1, child: SectionLabel(s.startWho)),
            FadeSlideIn(
              index: 2,
              child: _ChoiceCard(
                icon: Icons.storefront_rounded,
                title: s.gymOwner,
                subtitle: s.gymOwnerHint,
                primary: true,
                onTap: () => _open(context, OwnerAuthPage(store: store, s: s)),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 3,
              child: _ChoiceCard(
                icon: Ic.person,
                title: s.memberRole,
                subtitle: s.memberHint,
                onTap: () => _open(context, MemberAuthPage(store: store, s: s)),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 4,
              child: Center(
                child: TextButton.icon(
                  onPressed: () => _open(context, StaffPinPage(store: store, s: s)),
                  icon: const Icon(Icons.lock_outline_rounded, size: 17, color: C.muted),
                  label: Text(s.staffEntry, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FadeSlideIn(
              index: 5,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: store.online ? C.green : C.muted, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  store.online
                      ? (s.ar ? 'متصل بالسيرفر' : 'Connected')
                      : (s.ar ? 'بيحاول يتصل بالسيرفر...' : 'Connecting...'),
                  style: T.small,
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [primary ? C.soft : C.card, C.card],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: primary ? C.accent.withOpacity(0.40) : C.line),
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: primary ? C.accent : C.card2, borderRadius: BorderRadius.circular(16)),
            alignment: Alignment.center,
            child: Icon(icon, color: primary ? Colors.white : C.ink, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: T.h2),
              const SizedBox(height: 3),
              Text(subtitle, style: T.small),
            ]),
          ),
          const SizedBox(width: 6),
          Icon(
            Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: C.muted,
            size: 22,
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The gym owner: username + password held on the server. First run creates the
// account; after that it is a sign-in. The session stays until sign-out.
// ---------------------------------------------------------------------------
class OwnerAuthPage extends StatefulWidget {
  final Store store;
  final S s;
  const OwnerAuthPage({super.key, required this.store, required this.s});
  @override
  State<OwnerAuthPage> createState() => _OwnerAuthPageState();
}

class _OwnerAuthPageState extends State<OwnerAuthPage> {
  final userC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  bool busy = false;
  String? error;
  String? userErr;
  String? passErr;
  String? confirmErr;
  late bool register;

  @override
  void initState() {
    super.initState();
    register = widget.store.hasAccount != true;
    if (widget.store.hasAccount == null) widget.store.refreshHasAccount();
  }

  @override
  void dispose() {
    userC.dispose();
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = widget.s;
    final store = widget.store;
    final user = userC.text.trim();
    final pass = passC.text;
    String? ue;
    String? pw;
    String? cf;
    if (user.isEmpty) {
      ue = s.errUserEmpty;
    } else if (register && user.length < 3) {
      ue = s.errUserShort;
    }
    if (pass.isEmpty) {
      pw = s.errPassEmpty;
    } else if (register && pass.length < 6) {
      pw = s.errPassShort;
    }
    if (register && pass != confirmC.text) cf = s.errConfirm;
    if (ue != null || pw != null || cf != null) {
      setState(() {
        userErr = ue;
        passErr = pw;
        confirmErr = cf;
        error = null;
      });
      return;
    }
    setState(() {
      busy = true;
      error = null;
      userErr = null;
      passErr = null;
      confirmErr = null;
    });
    final err = register ? await store.ownerRegister(user, pass) : await store.ownerLogin(user, pass);
    if (!mounted) return;
    setState(() => busy = false);
    if (err != null) {
      setState(() {
        switch (err) {
          case 'already_registered':
            error = s.errAlreadyRegistered;
            register = false;
            break;
          case 'bad_username':
            userErr = s.errUserShort;
            break;
          case 'weak_password':
            passErr = s.errPassShort;
            break;
          case 'bad_credentials':
            passErr = s.errBadCreds;
            break;
          case 'network':
            error = s.errNetwork;
            break;
          default:
            error = s.ownerError(err);
        }
      });
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final store = widget.store;
    return Scaffold(
      backgroundColor: C.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          children: [
            FadeSlideIn(
              index: 0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  PressScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(14)),
                      alignment: Alignment.center,
                      child: const Icon(Ic.back, size: 20, color: C.ink),
                    ),
                  ),
                  const Spacer(),
                  Pill(s.gymOwner, bg: C.soft, fg: C.accent, icon: Icons.storefront_rounded),
                ]),
                const SizedBox(height: 22),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(18)),
                  alignment: Alignment.center,
                  child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 22),
                Text(register ? s.ownerSignUpTitle : s.ownerSignInTitle, style: T.display),
                const SizedBox(height: 6),
                Text(register ? s.ownerFirstTimeHint : s.ownerSignInHint, style: T.small),
              ]),
            ),
            const SizedBox(height: 24),
            FadeSlideIn(index: 1, child: _field(s.username, userC, TextInputType.text, error: userErr)),
            const SizedBox(height: 18),
            FadeSlideIn(index: 2, child: _field(s.password, passC, TextInputType.text, secret: true, error: passErr)),
            if (register) ...[
              const SizedBox(height: 18),
              FadeSlideIn(index: 3, child: _field(s.confirmPassword, confirmC, TextInputType.text, secret: true, error: confirmErr)),
            ],
            if (error != null) ...[
              const SizedBox(height: 14),
              Text(error!, style: const TextStyle(color: C.red, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 22),
            FadeSlideIn(
              index: 4,
              child: BigButton(
                label: busy
                    ? s.authWorking
                    : (register ? s.ownerCreate : s.authLogin),
                icon: register ? Ic.add : Ic.login,
                onTap: busy ? null : _submit,
              ),
            ),
            if (store.hasAccount != true) ...[
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                            register = !register;
                            error = null;
                          }),
                  child: Text(register ? s.ownerGoSignIn : s.ownerGoSignUp,
                      style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c, TextInputType kb, {bool secret = false, String? error}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: c,
            obscureText: secret,
            keyboardType: kb,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: C.card2,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              enabledBorder: error == null
                  ? null
                  : OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.red, width: 1.2)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
              child: Text(error, style: const TextStyle(color: C.red, fontSize: 12, height: 1.35, fontWeight: FontWeight.w600)),
            ),
        ],
      );
}


/// The fifth member tab: everything that is not one of the four main screens.
class MorePage extends StatelessWidget {
  final Store store;
  final S s;
  const MorePage({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final m = store.me;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Header(store: store, s: s, title: s.more, subtitle: s.branch),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Card3D(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded, color: C.muted),
                  title: Text(s.staffEntry, style: T.body),
                  trailing: const Icon(Icons.chevron_left_rounded, color: C.muted),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => StaffPinPage(store: store, s: s)),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language, color: C.muted),
                  title: Text(s.language, style: T.body),
                  trailing: Text(store.arabic ? 'العربية' : 'English', style: T.small),
                  onTap: () => store.setArabic(!store.arabic),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: C.muted),
                  title: Text(s.member, style: T.body),
                  trailing: Text(m?.code ?? '—', style: T.small),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: C.muted),
                  title: Text(s.appVersion, style: T.body),
                  trailing: const Text('2.2.8', style: TextStyle(fontSize: 12.5, color: C.muted)),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            PressScale(
              onTap: store.logout,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: C.soft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: C.accent.withOpacity(0.35)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.logout_rounded, color: C.accent, size: 19),
                  const SizedBox(width: 8),
                  Text(s.switchAccount, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}
