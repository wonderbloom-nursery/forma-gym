import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'ui.dart';

/// Bump this with every published build. It is compared against the
/// versionCode in update.json on the demo host.
const int kVersionCode = 17;
const String kUpdateUrl = 'https://wonderbloom-nursery.github.io/forma-gym/update.json';
const String kApkUrl = 'https://wonderbloom-nursery.github.io/forma-gym/FormaGym.apk';

/// Looks for a newer build on launch and offers it. Silent when offline, when
/// the check fails, or when this build is already the newest.
Future<void> checkForUpdate(BuildContext context, {required bool ar}) async {
  try {
    final res = await http.get(Uri.parse(kUpdateUrl)).timeout(const Duration(seconds: 7));
    if (res.statusCode != 200) return;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final remote = (data['versionCode'] as num?)?.toInt() ?? 0;
    final notes = data['notes'] as String? ?? '';
    if (remote <= kVersionCode) return;
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: C.card,
        title: Text(ar ? 'فيه نسخة جديدة' : 'A new build is out', style: T.h2),
        content: Text(
          notes.isNotEmpty
              ? notes
              : (ar ? 'نزّل التحديث عشان تلاقي آخر التعديلات.' : 'Install the update to get the latest fixes.'),
          style: T.body,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'بعدين' : 'Later')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.green),
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse(kApkUrl);
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: Text(ar ? 'نزّل التحديث' : 'Download'),
          ),
        ],
      ),
    );
  } catch (_) {
    // offline or the host is unreachable: nothing to do, the app keeps working
  }
}
