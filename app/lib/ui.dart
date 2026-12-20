import 'dart:math' as math;
import 'package:flutter/material.dart';

// ---------- palette: black & red ----------
class C {
  static const bg = Color(0xFF0B0B0C);        // app background
  static const card = Color(0xFF141416);      // surfaces
  static const card2 = Color(0xFF1C1C20);     // raised surface
  static const ink = Color(0xFFFFFFFF);       // primary text
  static const ink2 = Color(0xFFEDEDF0);
  static const paper = Color(0xFF0A0A0B);
  static const accent = Color(0xFFFF3B30);    // red
  static const accentDeep = Color(0xFFC62828);
  static const lime = Color(0xFFFFD166);
  static const green = Color(0xFF22C55E);     // live
  static const greenDeep = Color(0xFF15803D);
  static const mint = Color(0xFF13261B);
  static const muted = Color(0xFF9AA0A6);
  static const line = Color(0xFF26262B);
  static const amber = Color(0xFFF59E0B);
  static const red = Color(0xFFFF5A5A);
  static const soft = Color(0xFF2A1512);
}

// ---------- type ----------
class T {
  static const display = TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.08, letterSpacing: -1.2, color: C.ink);
  static const h1 = TextStyle(fontSize: 23, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.6, color: C.ink);
  static const h2 = TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.25, letterSpacing: -0.3, color: C.ink);
  static const body = TextStyle(fontSize: 14.5, height: 1.5, color: C.ink2);
  static const small = TextStyle(fontSize: 12.5, height: 1.4, color: C.muted);
  static const label = TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: C.muted);
  static const num = TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1, letterSpacing: -1.6, color: C.ink);
}

// ---------- icons: one rounded family everywhere ----------
/// The stat card from the reference: a dark card with a thin border, a small
/// muted label with a small icon, and one big bold value.
class StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const StatCard({super.key, required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Icon(icon, size: 14, color: C.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: C.muted, fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: valueColor ?? C.ink, height: 1.1),
          ),
        ],
      ),
    );
  }
}

class Ic {
  static const home = Icons.home_rounded;
  static const code = Icons.qr_code_2_rounded;
  static const plan = Icons.credit_card_rounded;
  static const me = Icons.person_rounded;
  static const scan = Icons.qr_code_scanner_rounded;
  static const inside = Icons.groups_rounded;
  static const members = Icons.people_alt_rounded;
  static const settings = Icons.settings_rounded;
  static const renew = Icons.autorenew_rounded;
  static const cancel = Icons.cancel_rounded;
  static const check = Icons.check_rounded;
  static const back = Icons.arrow_back_rounded;
  static const chevron = Icons.chevron_left_rounded;
  static const login = Icons.login_rounded;
  static const logout = Icons.logout_rounded;
  static const bolt = Icons.bolt_rounded;
  static const clock = Icons.schedule_rounded;
  static const fire = Icons.local_fire_department_rounded;
  static const add = Icons.add_rounded;
  static const addPerson = Icons.person_add_alt_1_rounded;
  static const search = Icons.search_rounded;
  static const person = Icons.person_rounded;
}

// ---------- surfaces ----------
class Card3D extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double radius;
  final bool dark;
  const Card3D({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = C.card,
    this.radius = 26,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.98), Color.lerp(color, Colors.black, 0.18)!],
        ),
        border: Border.all(color: const Color(0x14FFFFFF), width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 12)),
        ],
      ),
      child: child,
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Row(children: [
          Text(text.toUpperCase(), style: T.label),
          const Spacer(),
          if (trailing != null) trailing!,
        ]),
      );
}

// ---------- motion ----------
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  final double dy;
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.dy = 18});

  @override
  Widget build(BuildContext context) {
    // No timers: the stagger is a curve interval, so the content is always
    // visible even if frames are throttled.
    final begin = (index * 0.12).clamp(0.0, 0.6);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Interval(begin, 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * dy), child: c),
      ),
      child: child,
    );
  }
}

class CountUp extends StatelessWidget {
  final int value;
  final TextStyle style;
  final Duration duration;
  const CountUp(this.value, {super.key, required this.style, this.duration = const Duration(milliseconds: 900)});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (_, v, __) => Text(v.round().toString(), style: style),
    );
  }
}

class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? radius;
  const PressScale({super.key, required this.child, this.onTap, this.radius});
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: down ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Ring that fills from 0 to [percent] on first build and animates on change.
class GaugeRing extends StatelessWidget {
  final double percent; // 0..1
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Widget? center;
  const GaugeRing({
    super.key,
    required this.percent,
    this.size = 118,
    this.stroke = 11,
    this.color = C.accent,
    this.track = const Color(0x22FFFFFF),
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: percent.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, color, track, stroke),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  final Color track;
  final double stroke;
  _RingPainter(this.v, this.color, this.track, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    if (v <= 0) return;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [color.withOpacity(0.55), color],
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.color != color;
}

/// Small animated bar chart used for the busy-hours strip.
class Bars extends StatelessWidget {
  final List<int> values;
  final int highlight;
  final Color color;
  final double height;
  const Bars({super.key, required this.values, required this.highlight, this.color = C.accent, this.height = 44});

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(1, (a, b) => math.max(a, b));
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final h = (values[i] / maxV) * height;
          final on = i == highlight;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: math.max(3, h)),
                duration: Duration(milliseconds: 450 + i * 28),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Container(
                  height: v,
                  decoration: BoxDecoration(
                    color: on ? color : color.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;
  const Pill(this.text, {super.key, this.bg = C.mint, this.fg = C.greenDeep, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
        ]),
      );
}

/// Button with a soft press animation and an optional loading state.
class BigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool ghost;
  final Color? color;
  const BigButton({super.key, required this.label, this.icon, this.onTap, this.ghost = false, this.color});

  @override
  Widget build(BuildContext context) {
    final bg = color ?? C.accent;
    return PressScale(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: ghost ? null : LinearGradient(colors: [bg, Color.lerp(bg, Colors.black, 0.25)!]),
          color: ghost ? Colors.transparent : null,
          borderRadius: BorderRadius.circular(20),
          border: ghost ? Border.all(color: C.line) : null,
          boxShadow: ghost
              ? null
              : [BoxShadow(color: bg.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: ghost ? C.ink : Colors.white),
            const SizedBox(width: 8),
          ],
          Text(label,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ghost ? C.ink : Colors.white)),
        ]),
      ),
    );
  }
}

// ---------- theme: one dark scheme, every component pinned ----------
// ColorScheme.fromSeed without brightness yields a LIGHT scheme; painting dark
// surfaces under it is what made the nav bar pale and left un-styled text
// nearly invisible. Everything below is derived from one dark scheme.
ThemeData formaTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.accent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: C.accent,
    onPrimary: Colors.white,
    secondary: C.accent,
    onSecondary: Colors.white,
    surface: C.card,
    onSurface: C.ink,
    onSurfaceVariant: C.muted,
    outline: C.line,
    error: C.red,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    // Roboto carries no Arabic glyphs; on a phone the platform supplies one.
    // Naming the family here also lets the screenshot harness load the same
    // face, so what is reviewed is what ships.
    fontFamilyFallback: const ['NotoKufiArabic'],
    scaffoldBackgroundColor: C.bg,
    colorScheme: scheme,
    textTheme: Typography.whiteMountainView.apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.card,
      foregroundColor: C.ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.card,
      elevation: 0,
      height: 70,
      indicatorColor: C.accent.withOpacity(0.18),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected) ? C.accent : C.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          height: 1.2,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? C.accent : C.muted,
        ),
      ),
    ),
    dialogTheme: const DialogTheme(
      backgroundColor: C.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: T.h2,
      contentTextStyle: T.body,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.card,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: C.card2,
      contentTextStyle: TextStyle(color: C.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: const TextStyle(color: C.muted),
      floatingLabelStyle: const TextStyle(color: C.accent, fontWeight: FontWeight.w700),
      hintStyle: const TextStyle(color: C.muted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: C.accent, width: 1.4),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: C.accent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: C.accent, foregroundColor: Colors.white),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.accent),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 22),
  );
}

// ---------- bottom navigation: one component for both sides ----------
class FormaTab {
  final IconData icon;
  final String label;
  const FormaTab(this.icon, this.label);
}

/// Dark bar with rounded top corners and a hairline on top. The active tab is a
/// filled red tile holding its icon and label; the rest are outline icons with
/// muted labels underneath. No Material indicator pill and no ripple.
class FormaNavBar extends StatelessWidget {
  final int index;
  final List<FormaTab> tabs;
  final ValueChanged<int> onTap;
  const FormaNavBar({super.key, required this.index, required this.tabs, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: C.line, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 9, 6, 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(tabs.length, (i) {
              final on = i == index;
              final tab = tabs[i];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        height: 46,
                        width: on ? 74 : 46,
                        decoration: on
                            ? BoxDecoration(
                                color: C.accent,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: C.accent.withOpacity(0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              )
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(tab.icon, size: on ? 19 : 21, color: on ? Colors.white : C.muted),
                            if (on)
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Text(
                                  tab.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (!on)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 10.5,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
                              color: C.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
