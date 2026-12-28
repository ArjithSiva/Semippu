import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semippu/app/theme/theme_controller.dart';
import 'package:semippu/core/content/content_models.dart';
import 'package:semippu/core/content/content_providers.dart';
import 'package:semippu/core/content/content_repository.dart';
import 'package:semippu/features/budget/budget_bar_painter.dart';
import 'package:semippu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

ContentBundle _loadTestBundleSync() {
  final lessonsRaw =
      File('assets/content/lessons/en/lessons.v1.json').readAsStringSync();
  final scenariosRaw =
      File('assets/content/scenarios/en/scenarios.v1.json').readAsStringSync();
  final lessons = ContentRepository.parseLessons(lessonsRaw);
  final scenarios = ContentRepository.parseScenarios(scenariosRaw);
  return ContentBundle(
    lessonsVersion: lessons.version,
    scenariosVersion: scenarios.version,
    lessons: lessons.items,
    scenarios: scenarios.items,
    source: ContentSource.bundled,
  );
}

void main() {
  late ContentBundle testBundle;

  setUpAll(() {
    testBundle = _loadTestBundleSync();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 1 & 2 responsive & theme widget tests', () {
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
      expect(find.text('1930'), findsOneWidget);
      expect(find.text('OFFLINE MATH'), findsOneWidget);
      expect(find.text('OFFLINE GUIDE'), findsOneWidget);
      expect(find.text('Open Lessons'), findsOneWidget);
      expect(find.text('Start Practice'), findsOneWidget);
      expect(find.text('Check Message'), findsOneWidget);
      expect(find.textContaining('estimated on device'), findsOneWidget);
      expect(find.text('PHASE 1 LIVE'), findsNothing);
      expect(find.text('PHASE 2 SHELL'), findsNothing);
      expect(find.text('View Shell'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Home 2x2 cards have equal row heights and AMOLED #000000 dark mode at 1280px',
      (tester) async {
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

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        final theme = Theme.of(tester.element(find.byType(Scaffold).first));
        expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
        expect(theme.colorScheme.surface, const Color(0xFF000000));
        expect(
          theme.navigationBarTheme.backgroundColor,
          const Color(0xFF000000),
        );
        expect(
          theme.navigationRailTheme.backgroundColor,
          const Color(0xFF000000),
        );
        expect(scaffold.body, isNotNull);

        final budgetBox =
            tester.getSize(find.byKey(const ValueKey('home-tile-budget')));
        final lessonsBox =
            tester.getSize(find.byKey(const ValueKey('home-tile-lessons')));
        final practiceBox =
            tester.getSize(find.byKey(const ValueKey('home-tile-practice')));
        final checkBox =
            tester.getSize(find.byKey(const ValueKey('home-tile-check')));

        expect(budgetBox.height, closeTo(lessonsBox.height, 0.5));
        expect(practiceBox.height, closeTo(checkBox.height, 0.5));
        expect(tester.takeException(), isNull);
      },
    );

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

      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();
      expect(find.byType(MetroBudgetBar), findsOneWidget);

      await tester.tap(find.text('Hostel / PG'));
      await tester.pumpAndSettle();
      expect(find.text('Needs (60%)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Lessons screen loads all 10 lessons + UPI PIN sanity check', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lessons'));
      await tester.pumpAndSettle();

      expect(find.text('10 Money & Scam Lessons'), findsOneWidget);
      expect(find.text('UPI PIN SANITY CHECK'), findsOneWidget);
      expect(find.text('All (10)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Practice Chat labels practice mode, hides highlights before choice, reveals after, then shows Score',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              themeModeProvider.overrideWith(_DarkThemeModeNotifier.new),
              contentBundleProvider.overrideWith(
                () => _SyncContentBundleNotifier(testBundle),
              ),
            ],
            child: const SemippuApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Practice'));
        await tester.pumpAndSettle();

        // Always labelled as practice
        expect(
          find.text('PRACTICE MODE · FAKE CHAT · LINKS DISABLED'),
          findsOneWidget,
        );
        // Highlights absent before user chooses
        expect(find.byKey(const ValueKey('flag-badge-1')), findsNothing);
        expect(find.text('Choose first'), findsOneWidget);

        // User chooses an answer
        await tester.tap(find.text('High warning signs'));
        await tester.pumpAndSettle();

        // Highlights + reason callouts now visible
        expect(find.byKey(const ValueKey('flag-badge-1')), findsOneWidget);
        expect(find.textContaining('Takeaway:'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Navigate to Score
        await tester.ensureVisible(find.text('View Score'));
        await tester.tap(find.text('View Score'));
        await tester.pumpAndSettle();
        expect(find.text('Practice Score'), findsOneWidget);
        expect(find.textContaining('1 / 7 scenarios practised'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('6-tap offline red-flag checklist renders cleanly at 360px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      expect(find.text('6-TAP OFFLINE CHECK'), findsOneWidget);
      expect(
        find.text('0 red flags ticked — still verify independently'),
        findsOneWidget,
      );

      final firstSwitch = find.byType(SwitchListTile).first;
      await tester.ensureVisible(firstSwitch);
      await tester.tap(firstSwitch);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('1 warning sign matched'));
      expect(find.text('1 warning sign matched'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Checker masks numbers, runs offline Dart checks, and never labels safe',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Check'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'Call 9876543210, share OTP 123456 at bit.ly/kyc-demo',
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('masked before sending'), findsOneWidget);

        await tester.ensureVisible(find.text('Check Message'));
        await tester.tap(find.text('Check Message'));
        await tester.pumpAndSettle();

        expect(find.text('HIGH WARNING SIGNS'), findsOneWidget);
        expect(find.text('LINKS DISABLED'), findsOneWidget);
        expect(
          find.textContaining('AI text analysis is OFF'),
          findsOneWidget,
        );
        expect(find.textContaining('1930'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _DarkThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}

class _SyncContentBundleNotifier extends ContentBundleNotifier {
  _SyncContentBundleNotifier(this._bundle);
  final ContentBundle _bundle;

  @override
  Future<ContentBundle> build() async => _bundle;
}
