import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semippu/app/theme/theme_controller.dart';
import 'package:semippu/features/budget/budget_bar_painter.dart';
import 'package:semippu/main.dart';

void main() {
  group('Phase 1 responsive & theme widget tests', () {
    testWidgets('Home + Help sheet at 360px light mode with zero overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      expect(find.text('Semippu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Plan every rupee. Spot traps first.'), findsOneWidget);
      expect(find.text('1930'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('1930'));
      await tester.pumpAndSettle();
      expect(find.text('cybercrime.gov.in'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Budget presets, CustomPainter, and tools at 1280px dark mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeProvider.overrideWith(_DarkThemeModeNotifier.new),
          ],
          child: const SemippuApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);

      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();
      expect(find.text('Budget & Money Tools'), findsOneWidget);
      expect(find.byType(MetroBudgetBar), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch preset to Hostel / PG (60 / 25 / 15)
      await tester.tap(find.text('Hostel / PG'));
      await tester.pumpAndSettle();
      expect(find.text('Needs (60%)'), findsOneWidget);
      expect(find.text('₹7,200'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open EMI True Cost compact tool
      await tester.ensureVisible(find.text('EMI True Cost'));
      await tester.tap(find.text('EMI True Cost'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Total paid:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Onboarding consent toggle and offline-only flow at 360px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Consent & Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Continue in Offline-Only Mode'), findsOneWidget);

      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('Continue to Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Help 60-minute checklist toggles and resets cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('60-Min Checklist'));
      await tester.tap(find.text('60-Min Checklist'));
      await tester.pumpAndSettle();

      expect(find.text('First 60 Minutes If Scammed'), findsOneWidget);
      expect(find.textContaining('(0/6 done)'), findsOneWidget);

      await tester.tap(find.text('Pause and stop replying'));
      await tester.pumpAndSettle();
      expect(find.textContaining('(1/6 done)'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.textContaining('(0/6 done)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _DarkThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}
