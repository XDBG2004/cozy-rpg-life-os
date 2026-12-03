import 'package:cozy_rpg_life_os/app.dart';
import 'package:cozy_rpg_life_os/core/theme/rpg_theme.dart';
import 'package:cozy_rpg_life_os/core/widgets/mini_character_hud.dart';
import 'package:cozy_rpg_life_os/core/widgets/sync_status_gem.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    RpgTheme.useGoogleFonts = false;
  });

  tearDown(() {
    RpgTheme.useGoogleFonts = true;
  });

  testWidgets(
    'Desktop (>= 800px): full end-to-end navigation across Milestones 1–5',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: CozyRpgLifeOsApp()));
      await tester.pumpAndSettle();

      // 1. Auth Gate -> Local Demo Mode
      expect(find.text('COZY PIXEL LIFE OS'), findsOneWidget);
      await tester.tap(find.text('ENTER GUILD (LOCAL DEMO)'));
      await tester.pumpAndSettle();

      // 2. Status Screen + Desktop Sidebar Mini HUD
      expect(find.byType(MiniCharacterHud), findsOneWidget);
      expect(find.byType(SyncStatusGem), findsOneWidget);
      expect(find.text('AGE STATUS BAR'), findsOneWidget);
      expect(find.text('RPG ATTRIBUTES (4)'), findsOneWidget);
      expect(find.text('185G'), findsOneWidget);

      // 3. Navigate to Tasks & Shop (Milestone 3)
      await tester.tap(find.text('Tasks & Shop'));
      await tester.pumpAndSettle();
      expect(find.text('DAILY HABITS & QUESTS'), findsOneWidget);

      // Switch to Reward Shop & redeem an affordable reward (60G)
      await tester.tap(find.text('REWARD SHOP'));
      await tester.pumpAndSettle();
      expect(find.text('185 GOLD AVAILABLE'), findsOneWidget);
      await tester.tap(find.text('REDEEM (60G)'));
      await tester.pumpAndSettle();
      expect(find.text('125 GOLD AVAILABLE'), findsOneWidget);

      // 4. Navigate to Diary (Milestone 4) — two-column PC workspace with Completed Tasks
      await tester.tap(find.text('Diary & 复盘'));
      await tester.pumpAndSettle();
      expect(find.text('3件好事 • THREE GOOD THINGS'), findsOneWidget);
      expect(find.text('复盘 • DAILY REVIEW'), findsOneWidget);
      expect(find.text('COMPLETED TASKS (2)'), findsOneWidget);

      // 5. Navigate to Health (Milestone 5)
      await tester.tap(find.text('Health'));
      await tester.pumpAndSettle();
      expect(find.text('VACCINES'), findsOneWidget);
      expect(find.text('Seasonal Flu Shot'), findsOneWidget);

      await tester.tap(find.text('WEIGHT CHART'));
      await tester.pumpAndSettle();
      expect(find.text('WEIGHT TRACKING TREND'), findsOneWidget);

      // 6. Navigate to Unified Calendar (Milestone 5)
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.text('APPOINTMENTS'), findsOneWidget);
      expect(find.text('BIRTHDAYS'), findsOneWidget);
      expect(find.text('ADD EVENT'), findsOneWidget);
    },
  );

  testWidgets(
    'Mobile (< 800px): bottom navigation switches cleanly across all 5 modules',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: CozyRpgLifeOsApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ENTER GUILD (LOCAL DEMO)'));
      await tester.pumpAndSettle();

      expect(find.byType(MiniCharacterHud), findsNothing);
      expect(find.text('AGE STATUS BAR'), findsOneWidget);

      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(find.text('DAILY HABITS & QUESTS'), findsOneWidget);

      await tester.tap(find.text('Diary'));
      await tester.pumpAndSettle();
      expect(find.text('3件好事 • THREE GOOD THINGS'), findsOneWidget);

      await tester.tap(find.text('Health'));
      await tester.pumpAndSettle();
      expect(find.text('Seasonal Flu Shot'), findsOneWidget);

      await tester.tap(find.text('Cal'));
      await tester.pumpAndSettle();
      expect(find.text('APPOINTMENTS'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('ADD EVENT'), findsOneWidget);
    },
  );
}
