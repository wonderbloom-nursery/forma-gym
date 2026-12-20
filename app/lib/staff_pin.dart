import 'package:flutter/material.dart';

import 'data.dart';
import 'strings.dart';
import 'ui.dart';

/// Reception entry: the desk PIN on a keypad, for staff who do not hold the
/// owner account. The PIN is checked against the gym PIN on the server.
class StaffPinPage extends StatefulWidget {
  final Store store;
  final S s;
  const StaffPinPage({super.key, required this.store, required this.s});
  @override
  State<StaffPinPage> createState() => _StaffPinPageState();
}

class _StaffPinPageState extends State<StaffPinPage> {
  String pin = '';
  bool busy = false;
  String? error;

  void _tap(String d) {
    if (busy || pin.length >= 4) return;
    setState(() {
      pin += d;
      error = null;
    });
    if (pin.length == 4) _submit();
  }

  void _back() {
    if (busy) return;
    setState(() {
      if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
      error = null;
    });
  }

  Future<void> _submit() async {
    if (pin.length != 4 || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final ok = await widget.store.staffPinLogin(pin);
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) {
      setState(() {
        error = widget.s.staffPinWrong;
        pin = '';
      });
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      backgroundColor: C.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
          children: [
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
              Pill(s.staffMode, bg: C.soft, fg: C.accent, icon: Icons.lock_outline_rounded),
            ]),
            const SizedBox(height: 26),
            FadeSlideIn(
              index: 0,
              child: Column(children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(18)),
                  alignment: Alignment.center,
                  child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 18),
                Text(s.staffPinTitle, style: T.display, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(s.staffPinSubtitle, style: T.small, textAlign: TextAlign.center),
              ]),
            ),
            const SizedBox(height: 24),
            FadeSlideIn(
              index: 1,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < pin.length;
                  return Container(
                    width: 54,
                    height: 54,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: filled ? C.soft : C.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: filled ? C.accent : C.line,
                        width: filled ? 1.6 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: filled
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
                          )
                        : null,
                  );
                }),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 14),
              Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.red, fontSize: 13, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 20),
            FadeSlideIn(index: 2, child: _keypad()),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 3,
              child: PressScale(
                onTap: (pin.length == 4 && !busy) ? _submit : null,
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: pin.length == 4
                        ? const LinearGradient(colors: [C.accent, C.accentDeep])
                        : null,
                    color: pin.length == 4 ? null : C.card2,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(
                            s.authLogin,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: pin.length == 4 ? Colors.white : C.muted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.arrow_back_rounded, size: 18, color: pin.length == 4 ? Colors.white : C.muted),
                        ]),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FadeSlideIn(
              index: 4,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.person_outline_rounded, size: 17, color: C.muted),
                label: Text(
                  s.backToMembers,
                  style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keypad() {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '<', '0', ''];
    // A number pad keeps 1 top-left in both languages.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: _grid(keys),
    );
  }

  Widget _grid(List<String> keys) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: keys.map((k) {
        if (k.isEmpty) return const SizedBox.shrink();
        final isBack = k == '<';
        return PressScale(
          onTap: isBack ? _back : () => _tap(k),
          child: Container(
            decoration: BoxDecoration(
              color: isBack ? C.card : C.card2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            alignment: Alignment.center,
            child: isBack
                ? const Icon(Icons.arrow_back_rounded, size: 22, color: C.ink2)
                : Text(
                    k,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: C.ink),
                  ),
          ),
        );
      }).toList(),
    );
  }
}
