// Renders the real screens at phone sizes and writes them to test/shots/ so
// the layout, the Arabic text and the nav bar can be looked at as images.
//
//   flutter test test/shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:forma_gym/shot.dart';
import 'package:forma_gym/ui.dart';


Future<void> _loadFonts() async {
  final home = Platform.environment['HOME'] ?? '';
  final material = '$home/sdk/flutter/bin/cache/artifacts/material_fonts';
  const noto = '/usr/share/fonts/truetype/noto';

  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var any = false;
    for (final path in paths) {
      final file = File(path);
      if (!file.existsSync()) continue;
      any = true;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    if (any) await loader.load();
  }

  await load('Roboto', [
    '$material/Roboto-Regular.ttf',
    '$material/Roboto-Medium.ttf',
    '$material/Roboto-Bold.ttf',
    '$material/Roboto-Black.ttf',
  ]);
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await load('NotoKufiArabic', [
    '$noto/NotoKufiArabic-Regular.ttf',
    '$noto/NotoKufiArabic-Medium.ttf',
    '$noto/NotoKufiArabic-Bold.ttf',
    '$noto/NotoKufiArabic-Black.ttf',
  ]);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  for (final width in [360.0, 320.0]) {
    for (final arabic in [true, false]) {
      final tag = '${width.toInt()}_${arabic ? 'ar' : 'en'}';

      testWidgets('start screen $tag', (tester) async {
        await _pump(tester, 'start', arabic, width);
        await _shot(tester, 'start_$tag');
      });

      testWidgets('owner register $tag', (tester) async {
        await _pump(tester, 'owner_register', arabic, width);
        await _shot(tester, 'owner_register_$tag');
      });

      testWidgets('owner sign-in $tag', (tester) async {
        await _pump(tester, 'owner_login', arabic, width);
        await _shot(tester, 'owner_login_$tag');
      });

      testWidgets('staff pin $tag', (tester) async {
        await _pump(tester, 'staff_pin', arabic, width);
        await _shot(tester, 'staff_pin_$tag');
      });

      testWidgets('member sign-in $tag', (tester) async {
        await _pump(tester, 'member_login', arabic, width);
        await _shot(tester, 'member_login_$tag');
      });

      testWidgets('member first time $tag', (tester) async {
        await _pump(tester, 'member_first', arabic, width);
        await _shot(tester, 'member_first_$tag');
      });

      for (final tab in ['member_home', 'member_code', 'member_me', 'member_plan', 'member_more']) {
        testWidgets('$tab $tag', (tester) async {
          await _pump(tester, tab, arabic, width);
          await _shot(tester, '${tab}_$tag');
        });
      }

      for (final tab in ['staff_home', 'staff_pair', 'staff_member_file', 'staff_scan', 'staff_inside', 'staff_members']) {
        testWidgets('$tab $tag', (tester) async {
          await _pump(tester, tab, arabic, width);
          await _shot(tester, '${tab}_$tag');
        });
      }
    }
  }

  // Error states, driven through the real form so what is rendered is what a
  // person actually sees after a bad submit.
  testWidgets('member first time errors 360_ar', (tester) async {
    await _pump(tester, 'member_first', true, 360);
    await tester.enterText(find.byType(TextField).at(1), '123');
    await tester.enterText(find.byType(TextField).at(2), '12');
    await tester.ensureVisible(find.byType(BigButton).last);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(BigButton).last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await _shot(tester, 'member_first_errors_360_ar');
  });

  testWidgets('owner register errors 360_ar', (tester) async {
    await _pump(tester, 'owner_register', true, 360);
    await tester.enterText(find.byType(TextField).at(0), 'ab');
    await tester.enterText(find.byType(TextField).at(1), '123');
    await tester.enterText(find.byType(TextField).at(2), '456');
    await tester.ensureVisible(find.byType(BigButton).last);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(BigButton).last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await _shot(tester, 'owner_register_errors_360_ar');
  });

  testWidgets('owner sign-in errors 360_en', (tester) async {
    await _pump(tester, 'owner_login', false, 360);
    await tester.ensureVisible(find.byType(BigButton).last);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(BigButton).last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await _shot(tester, 'owner_login_errors_360_en');
  });
}

Future<void> _pump(WidgetTester tester, String screen, bool arabic, double width) async {
  tester.view.physicalSize = Size(width * 2, 800 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(ShotApp(screen: screen, arabic: arabic));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
}
