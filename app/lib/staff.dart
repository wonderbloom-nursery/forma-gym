import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'data.dart';
import 'strings.dart';
import 'main.dart' show CrowdCard, Header, RootShellState;
import 'ui.dart';
import 'remote.dart';

class StaffScanPage extends StatefulWidget {
  final Store store;
  final S s;
  const StaffScanPage({super.key, required this.store, required this.s});
  @override
  State<StaffScanPage> createState() => _StaffScanPageState();
}

class _StaffScanPageState extends State<StaffScanPage> {
  final MobileScannerController controller = MobileScannerController();
  Member? found;
  bool busy = false;

  void _onDetect(BarcodeCapture cap) {
    if (busy || found != null) return;
    for (final b in cap.barcodes) {
      final raw = b.rawValue;
      if (raw == null) continue;
      final parts = raw.split(':');
      if (parts.length >= 3 && parts[0] == 'forma') {
        final id = parts[1];
        final code = parts[2];
        final m = widget.store.findByCode(code);
        if (m != null && m.id == id) {
          setState(() => found = m);
          return;
        }
        setState(() => busy = true);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.s.codeWrong)));
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => busy = false);
        });
      }
    }
  }

  void _manualEntry() {
    final s = widget.s;
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.enterCode, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofocus: true,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(counterText: '', border: OutlineInputBorder()),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (v) => _submitCode(ctx, v),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.accent),
              onPressed: () => _submitCode(ctx, ctrl.text),
              child: Text(s.done),
            ),
          ),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  void _submitCode(BuildContext ctx, String code) {
    final m = widget.store.findByCode(code.trim());
    if (m == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.s.codeWrong)));
      return;
    }
    Navigator.pop(ctx);
    setState(() => found = m);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final store = widget.store;
    return Column(children: [
      Header(store: store, s: s, title: 'Forma Gym', subtitle: s.frontDesk),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(children: [
              // The camera preview only exists on a phone; the screenshot
              // harness runs on a desktop VM, where there is no camera.
              if (Platform.isAndroid || Platform.isIOS)
                Positioned.fill(child: MobileScanner(controller: controller, onDetect: _onDetect))
              else
                Positioned.fill(
                  child: Container(
                    color: C.card2,
                    alignment: Alignment.center,
                    child: const Icon(Ic.scan, size: 56, color: C.muted),
                  ),
                ),
              Center(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white70, width: 3),
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: Colors.black45,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(s.scanHint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13)),
                ),
              ),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SizedBox(
          height: 50,
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _manualEntry,
            icon: const Icon(Icons.dialpad),
            label: Text(s.enterCode),
          ),
        ),
      ),
      if (found != null)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: C.card, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: C.soft,
                child: Text(found!.name.characters.first, style: const TextStyle(fontWeight: FontWeight.w800, color: C.accent, fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(found!.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${found!.code} · ${s.months(found!.planMonths)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(20)),
                child: Text(found!.active ? s.active : s.expired, style: const TextStyle(color: C.accent, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _stat(s.leftOnPlan, s.days(found!.daysLeft()))),
              const SizedBox(width: 10),
              Expanded(child: _stat(s.lastVisit, found!.checkIns.isEmpty ? s.neverVisited : '${found!.checkIns.last.day}/${found!.checkIns.last.month}')),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.accent),
                onPressed: () {
                  if (found!.insideSince == null) {
                    store.checkIn(found!);
                  } else {
                    store.checkOut(found!);
                  }
                  setState(() => found = null);
                },
                child: Text(found!.insideSince == null ? s.checkIn : s.checkOut, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
            TextButton(onPressed: () => setState(() => found = null), child: Text(s.cancelBtn)),
          ]),
        ),
    ]);
  }

  Widget _stat(String a, String b) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a, style: const TextStyle(color: C.muted, fontSize: 11.5)),
          const SizedBox(height: 4),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        ]),
      );
}

class StaffInsidePage extends StatelessWidget {
  final Store store;
  final S s;
  const StaffInsidePage({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final list = store.insideNow;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Header(store: store, s: s, title: s.insideNow, subtitle: 'Forma Gym · ${s.branch}'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            CrowdCard(store: store, s: s, dark: false),
            const SizedBox(height: 16),
            Row(children: [
              Text('${s.insideNow} · ${s.memberCount(list.length)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ]),
            const SizedBox(height: 8),
            if (list.isEmpty)
              Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.noOneInside, style: const TextStyle(color: C.muted))))
            else
              Container(
                decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  for (final m in list) ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: C.soft,
                        child: Text(m.name.characters.first, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w800)),
                      ),
                      title: Text(
                        m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: C.ink),
                      ),
                      subtitle: Text(
                        '${s.inFor(_elapsed(m))} · ${s.months(m.planMonths)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: C.muted),
                      ),
                      trailing: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => store.checkOut(m),
                        child: Text(s.checkOut, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ]),
              ),
          ]),
        ),
      ],
    );
  }

  String _elapsed(Member m) {
    final d = DateTime.now().difference(m.insideSince!);
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final hh = d.inHours.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class StaffMembersPage extends StatefulWidget {
  final Store store;
  final S s;
  const StaffMembersPage({super.key, required this.store, required this.s});
  @override
  State<StaffMembersPage> createState() => _StaffMembersPageState();
}

class _StaffMembersPageState extends State<StaffMembersPage> {
  String query = '';

  @override
  void initState() {
    super.initState();
    widget.store.probe().then((ok) {
      if (ok) widget.store.pullStaff();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final store = widget.store;
    final list = store.members.where((m) => query.isEmpty || m.name.contains(query) || m.phone.contains(query)).toList();
    return Column(children: [
      Header(
        store: store,
        s: s,
        title: s.members,
        trailing: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.accent, padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => showAddMemberSheet(context, store, s),
            child: Text('+ ${s.newMember}', style: const TextStyle(fontSize: 12.5)),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          decoration: InputDecoration(
            hintText: s.searchHint,
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: C.card2,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
          onChanged: (v) => setState(() => query = v),
        ),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final m = list[i];
            return PressScale(
              onTap: () => showMemberFileSheet(context, store, s, m),
              child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.line),
                boxShadow: const [BoxShadow(color: Color(0x080E1512), blurRadius: 12, offset: Offset(0, 6))],
              ),
              child: Row(children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: C.soft,
                  child: Text(m.name.characters.first, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w800, fontSize: 15)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      m.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: C.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.phone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.muted, fontSize: 12),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: m.active ? C.soft : const Color(0xFF2A1512),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: m.active ? C.accent.withOpacity(0.35) : C.red.withOpacity(0.45)),
                  ),
                  child: Text(
                    (m.active && m.daysLeft() > 0) ? s.days(m.daysLeft()) : s.expired,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: m.active ? C.accent : C.red,
                    ),
                  ),
                ),
              ]),
              ),
            );
          },
        ),
      ),
    ]);
  }


}

void showAddMemberSheet(BuildContext context, Store store, S s) {
  final nameC = TextEditingController();
  final phoneC = TextEditingController();
  int months = 3;
  String? err;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.newMember, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(controller: nameC, decoration: InputDecoration(labelText: s.name, filled: true, fillColor: C.card2, border: const OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: phoneC, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: s.mobile, filled: true, fillColor: C.card2, border: const OutlineInputBorder())),
          const SizedBox(height: 10),
          Row(children: [
            Text(s.planLabel, style: const TextStyle(color: C.muted)),
            const Spacer(),
            DropdownButton<int>(
              value: months,
              items: [1, 3, 6, 12].map((m) => DropdownMenuItem(value: m, child: Text(s.months(m)))).toList(),
              onChanged: (v) => setSheet(() => months = v ?? 3),
            ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.accent),
              onPressed: () async {
                if (nameC.text.trim().isEmpty) return;
                final remote = await store.createMemberRemote(nameC.text.trim(), phoneC.text.trim(), months);
                final m = remote ?? store.addMember(nameC.text.trim(), phoneC.text.trim(), months);
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                showPairSheet(context, store, s, m);
              },
              child: Text(s.createAccount, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 10),
        ]),
      ),
    ),
  );
}

void showPairSheet(BuildContext context, Store store, S s, Member m) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: PairCodeSheet(store: store, s: s, member: m),
      ),
    ),
  );
}

/// A label and a selectable value, so the desk can copy the code or the number.
Widget _pairLine(String label, String value) => Row(children: [
      Text(label, style: const TextStyle(fontSize: 12, color: C.muted)),
      const SizedBox(width: 10),
      Expanded(
        child: SelectableText(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: C.ink, letterSpacing: 0.5),
        ),
      ),
    ]);

/// The sheet wrapper: fetches the code and secret when this phone does not have
/// them yet (a member pulled from the directory has no secret), then shows the
/// same card the create flow shows.
class PairCodeSheet extends StatefulWidget {
  final Store store;
  final S s;
  final Member member;
  const PairCodeSheet({super.key, required this.store, required this.s, required this.member});
  @override
  State<PairCodeSheet> createState() => _PairCodeSheetState();
}

class _PairCodeSheetState extends State<PairCodeSheet> {
  bool loading = true;
  String? failed;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = null;
    });
    final err = await widget.store.ensurePairing(widget.member);
    if (!mounted) return;
    setState(() {
      loading = false;
      failed = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(s.pairLoading, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ]),
      );
    }
    if (failed != null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, color: C.muted, size: 30),
        const SizedBox(height: 10),
        Text(s.pairLoadFailed, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.5)),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.accent),
            onPressed: _load,
            child: Text(s.retryWord),
          ),
        ),
      ]);
    }
    return PairCodeCard(store: widget.store, s: s, member: widget.member);
  }
}

/// The pairing step at the desk. The member's own code sits on a solid white
/// card so any phone camera reads it against a dark screen, and the only text
/// under it is their name and their code, never the database id.
class PairCodeCard extends StatelessWidget {
  final Store store;
  final S s;
  final Member member;
  const PairCodeCard({super.key, required this.store, required this.s, required this.member});

  @override
  Widget build(BuildContext context) {
    final m = member;
    final hasSecret = m.secret.isNotEmpty;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(s.pairTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(
        s.pairInstr,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12.5, height: 1.5, color: C.muted),
      ),
      const SizedBox(height: 16),
      if (hasSecret)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: QrImageView(
            // The code the member's phone pairs with: their own code plus the
            // secret behind their rotating code. The database id stays out.
            data: MemberPairing(code: m.code, codeSecret: m.secret).qrPayload,
            size: 200,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
            gapless: true,
          ),
        )
      else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)),
          child: Text(s.pairNoCode, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ),
      const SizedBox(height: 14),
      Text(
        m.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.ink),
      ),
      const SizedBox(height: 10),
      // The same two things the QR carries, as text the desk can read out or
      // the member can type: nobody needs a working camera to get in.
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: C.card2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.line),
        ),
        child: Column(children: [
          _pairLine(s.pairCodeLabel, m.code),
          const SizedBox(height: 8),
          _pairLine(s.pairPhoneLabel, m.phone.isEmpty ? '—' : m.phone),
        ]),
      ),
      const SizedBox(height: 10),
      Text(
        s.pairTypeInstead,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11.5, height: 1.45, color: C.muted),
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: C.accent),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.done),
        ),
      ),
    ]);
  }
}

/// The reception home: the crowd ring, the three desk actions and the live
/// check-in / check-out log. Everything on it comes from the server.
class StaffHomePage extends StatefulWidget {
  final Store store;
  final S s;
  const StaffHomePage({super.key, required this.store, required this.s});
  @override
  State<StaffHomePage> createState() => _StaffHomePageState();
}

class _StaffHomePageState extends State<StaffHomePage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.store.pullReception();
    // The desk leaves this screen open all day, so it refreshes itself.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => widget.store.pullReception());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final inside = store.insideLiveCount;
        final cap = store.capacity <= 0 ? 1 : store.capacity;
        final pct = ((inside / cap) * 100).round().clamp(0, 100);
        final shell = context.findAncestorStateOfType<RootShellState>();
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Header(store: store, s: s, title: s.greetTeam, subtitle: s.receptionBoard),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                ReceptionCrowdCard(inside: inside, capacity: store.capacity, pct: pct, s: s),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: DeskTile(
                      icon: Ic.scan,
                      label: s.tileScan,
                      highlighted: true,
                      onTap: () => shell?.goTo(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DeskTile(
                      icon: Ic.members,
                      label: s.tileMembers,
                      onTap: () => shell?.goTo(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DeskTile(
                      icon: Ic.addPerson,
                      label: s.tileAdd,
                      onTap: () => showAddMemberSheet(context, store, s),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                ReceptionFeedCard(store: store, s: s),
              ]),
            ),
          ],
        );
      },
    );
  }
}

/// Ring on one side, the two numbers on the other: "نسبة الزحمة الآن",
/// "34 / 50" and "عضو داخل النادي".
class ReceptionCrowdCard extends StatelessWidget {
  final int inside;
  final int capacity;
  final int pct;
  final S s;
  const ReceptionCrowdCard({
    super.key,
    required this.inside,
    required this.capacity,
    required this.pct,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: C.line),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.groups_rounded, size: 14, color: C.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.crowdNow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$inside',
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, height: 1, letterSpacing: -1, color: C.ink),
                  ),
                  Text(
                    ' / $capacity',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.insideClub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: C.muted, fontSize: 11.5),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        GaugeRing(
          percent: pct / 100,
          size: 96,
          stroke: 11,
          track: const Color(0x1FFFFFFF),
          center: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$pct', style: const TextStyle(color: C.ink, fontSize: 24, fontWeight: FontWeight.w900, height: 1, letterSpacing: -1)),
                const Text('%', style: TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// One of the three desk actions. The highlighted one is the scanner.
class DeskTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback? onTap;
  const DeskTile({
    super.key,
    required this.icon,
    required this.label,
    this.highlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      radius: BorderRadius.circular(18),
      child: Container(
        height: 92,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: highlighted ? C.accent : C.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: highlighted ? C.accent : C.line),
          boxShadow: highlighted
              ? [BoxShadow(color: C.accent.withOpacity(0.32), blurRadius: 18, offset: const Offset(0, 8))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: highlighted ? Colors.white : C.ink2),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: highlighted ? Colors.white : C.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The live log under the tiles: who just came in and who just left.
class ReceptionFeedCard extends StatelessWidget {
  final Store store;
  final S s;
  const ReceptionFeedCard({super.key, required this.store, required this.s});

  @override
  Widget build(BuildContext context) {
    final rows = store.feed;
    return Container(
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(children: [
            Pill(s.live, bg: C.mint, fg: C.greenDeep),
            const SizedBox(width: 8),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                const Icon(Ic.clock, size: 14, color: C.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    s.inOutLog,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.ink2),
                  ),
                ),
              ]),
            ),
          ]),
        ),
        const Divider(height: 1, color: C.line),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: Text(s.feedEmpty, style: const TextStyle(color: C.muted, fontSize: 12.5)),
          )
        else
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: C.line, indent: 12, endIndent: 12),
            _FeedRow(a: rows[i], s: s),
          ],
      ]),
    );
  }
}

class _FeedRow extends StatelessWidget {
  final Activity a;
  final S s;
  const _FeedRow({required this.a, required this.s});

  @override
  Widget build(BuildContext context) {
    final inNow = a.isIn;
    final tint = inNow ? C.green : C.accent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      child: Row(children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: C.card2,
          child: Text(
            a.name.isEmpty ? '?' : a.name.characters.first,
            style: const TextStyle(color: C.ink2, fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w700, color: C.ink),
            ),
            const SizedBox(height: 2),
            Text(
              a.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, height: 1.2, color: C.muted),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Text(s.clock(a.ts), style: const TextStyle(fontSize: 11.5, color: C.muted)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            color: inNow ? C.mint : C.soft,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: tint.withOpacity(0.35)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(inNow ? Ic.login : Ic.logout, size: 12, color: tint),
            const SizedBox(height: 2),
            Text(
              inNow ? s.inShort : s.outShort,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: tint),
            ),
          ]),
        ),
      ]),
    );
  }
}

void showMemberFileSheet(BuildContext context, Store store, S s, Member m) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final days = m.daysLeft();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: C.soft,
                child: Text(m.name.characters.first, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w800, fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.name, style: T.h2),
                  Text('${s.member} ${m.code} · ${m.phone}', style: T.small),
                ]),
              ),
              Pill(
                m.active ? '${s.active} · ${s.days(days)}' : s.expired,
                bg: m.active ? C.soft : C.soft,
                fg: m.active ? C.accent : C.red,
              ),
            ]),
            const SizedBox(height: 14),
            PressScale(
              onTap: () => showPairSheet(context, store, s, m),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: C.card2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: C.line),
                ),
                child: Row(children: [
                  const Icon(Icons.qr_code_2_rounded, size: 18, color: C.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.pairCodeAction,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: C.ink),
                    ),
                  ),
                  Icon(s.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18, color: C.muted),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Card3D(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              radius: 18,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Text(s.startsOn, style: T.small),
                    const Spacer(),
                    Text('${m.start.day}/${m.start.month}/${m.start.year}', style: T.h2),
                  ]),
                ),
                const Divider(height: 1, color: C.line),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Text(s.endsOn, style: T.small),
                    const Spacer(),
                    Text('${m.end.day}/${m.end.month}/${m.end.year}', style: T.h2),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            SectionLabel(s.renewal),
            BigButton(
              label: s.renewNow,
              icon: Icons.autorenew,
              onTap: () async {
                final done = await showRenewSheet(context, store, s, m);
                if (done) setSheet(() {});
              },
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: BigButton(
                  label: m.insideSince == null ? s.checkIn : s.checkOut,
                  icon: m.insideSince == null ? Icons.login : Icons.logout,
                  ghost: true,
                  onTap: () async {
                    final done = await store.toggleRemote(m);
                    if (!done) {
                      if (m.insideSince == null) {
                        store.checkIn(m);
                      } else {
                        store.checkOut(m);
                      }
                    }
                    setSheet(() {});
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
            PressScale(
              onTap: () => showCancelSheet(context, store, s, m),
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: C.soft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: C.line),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.cancel_outlined, size: 18, color: C.red),
                  const SizedBox(width: 8),
                  Text(s.cancelPlan, style: const TextStyle(color: C.red, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 6),
          ]),
        );
      },
    ),
  );
}


/// Renewal as a picker with a real preview: pick a length, see the date the
/// plan will end, then confirm.
Future<bool> showRenewSheet(BuildContext context, Store store, S s, Member m) async {
  int months = 3;
  final today = DateTime.now();
  final base = m.end.isAfter(today) ? m.end : DateTime(today.year, today.month, today.day);
  DateTime endsFor(int mo) => DateTime(base.year, base.month + mo, base.day);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.renewNow, style: T.h2),
          const SizedBox(height: 2),
          Text('${m.name} · ${m.code}', style: T.small),
          const SizedBox(height: 16),
          ...([1, 3, 6, 12].map((mo) {
            final on = months == mo;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PressScale(
                onTap: () => setSheet(() => months = mo),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: on ? C.accent : C.card2,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: on ? C.ink : C.line),
                  ),
                  child: Row(children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? C.accent : Colors.transparent,
                        border: Border.all(color: on ? C.accent : C.line, width: 2),
                      ),
                      child: on ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                    ),
                    const SizedBox(width: 12),
                    Text(s.months(mo), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: on ? Colors.white : C.ink)),
                    if (mo == 12) ...[
                      const SizedBox(width: 8),
                      Pill(s.bestValue, bg: C.lime, fg: C.ink),
                    ],
                    const Spacer(),
                    Text(
                      s.until(endsFor(mo)),
                      style: TextStyle(fontSize: 12.5, color: on ? Colors.white70 : C.muted),
                    ),
                  ]),
                ),
              ),
            );
          })),
          const SizedBox(height: 6),
          BigButton(
            label: s.confirmRenew(months),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: ctx,
                builder: (d) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  backgroundColor: C.card,
                  title: Text(s.confirmRenewTitle(months), style: T.h2),
                  content: Text('${m.name}\n${s.until(endsFor(months))}', style: T.body),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false), child: Text(s.cancelBtn)),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: C.accent),
                      onPressed: () => Navigator.pop(d, true),
                      child: Text(s.confirmWord),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
              await store.renewRemote(m, months);
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
          ),
        ]),
      ),
    ),
  );
  return result == true;
}

void showCancelSheet(BuildContext context, Store store, S s, Member m) {
  final noteC = TextEditingController();
  String? reason;
  const reasons = <String>['travel', 'busy', 'price', 'relocated', 'injury', 'unsatisfied', 'other'];
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.cancelPlan, style: T.h2),
          const SizedBox(height: 4),
          Text('${m.name} · ${m.code}', style: T.small),
          const SizedBox(height: 14),
          Text(s.cancelReason, style: T.label),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: reasons.map((r) {
            final on = reason == r;
            return PressScale(
              onTap: () => setSheet(() => reason = r),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: on ? C.accent : C.card2,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: on ? C.ink : C.line),
                ),
                child: Text(s.cancelReasonLabel(r),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Colors.white : C.ink)),
              ),
            );
          }).toList()),
          if (reason == 'other') ...[
            const SizedBox(height: 12),
            TextField(
              controller: noteC,
              decoration: InputDecoration(
                hintText: s.cancelNote,
                filled: true,
                fillColor: C.paper,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: BigButton(
              label: s.cancelConfirm,
              color: C.red,
              onTap: reason == null
                  ? null
                  : () async {
                      final sure = await showDialog<bool>(
                        context: ctx,
                        builder: (d) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          backgroundColor: C.card,
                          title: Text(s.cancelPlan, style: T.h2),
                          content: Text('${m.name}\n${s.cancelSure}', style: T.body),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: Text(s.cancelBtn)),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: C.red),
                              onPressed: () => Navigator.pop(d, true),
                              child: Text(s.confirmWord),
                            ),
                          ],
                        ),
                      );
                      if (sure != true) return;
                      final ok = await store.cancelRemote(m, reason!, noteC.text.trim().isEmpty ? null : noteC.text.trim());
                      if (!ok) {
                        store.cancelLocal(m);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(s.cancelDone),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: C.ink,
                        ));
                      }
                    },
            ),
          ),
        ]),
      ),
    ),
  );
}

