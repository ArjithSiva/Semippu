import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semippu/app/locale/locale_controller.dart';
import 'package:semippu/app/theme/theme_controller.dart';
import 'package:semippu/core/content/content_models.dart';
import 'package:semippu/core/content/content_providers.dart';
import 'package:semippu/core/content/content_repository.dart';
import 'package:semippu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

ContentBundle _loadTamilBundleSync() {
  final lessonsRaw =
      File('assets/content/lessons/ta/lessons.v1.json').readAsStringSync();
  final scenariosRaw =
      File('assets/content/scenarios/ta/scenarios.v1.json').readAsStringSync();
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
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Tamil (ta) versioned content validation', () {
    test('manifest lists ta, 10 lessons & 7 scenarios parse with valid Tamil spans', () {
      final manifestRaw = File('assets/content/manifest.json').readAsStringSync();
      final manifest = ContentRepository.parseManifest(manifestRaw);
      final ta = manifest.locales['ta'];
      expect(ta, isNotNull);

      final lessonsRaw =
          File('assets/content/${ta!.lessonsFile}').readAsStringSync();
      final lessons = ContentRepository.parseLessons(lessonsRaw);
      expect(lessons.items.length, 10);

      final scenariosRaw =
          File('assets/content/${ta.scenariosFile}').readAsStringSync();
      final scenarios = ContentRepository.parseScenarios(scenariosRaw);
      expect(scenarios.items.length, 7);

      for (final s in scenarios.items) {
        for (final f in s.flags) {
          final span = f.resolveIn(s.message);
          expect(span, isNotNull);
          expect(span!.start, greaterThanOrEqualTo(0));
          expect(span.end, lessThanOrEqualTo(s.message.length));
        }
      }
      // Verify the verify-first scenario never claims "safe"
      final verifyScenario =
          scenarios.items.firstWhere((s) => s.expectedChoice == 'verify_first');
      expect(verifyScenario.takeaway, contains('பாதுகாப்பானது எனக் கூறாது'));
    });

    test('ContentRepository loads Tamil bundle when locale is ta', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = ContentRepository(prefs: prefs);
      final bundle = await repo.loadBundledOrCached(locale: 'ta');
      expect(bundle.lessons.length, 10);
      expect(bundle.scenarios.length, 7);
      expect(bundle.lessons.first.title, contains('பட்ஜெட்'));
    });
  });

  group('Tamil (ta) glyph & overflow audit at 360px + 1.3x text scale', () {
    testWidgets('Home & Practice render in Tamil light mode with zero overflow', (
      tester,
    ) async {
      final taBundle = _loadTamilBundleSync();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localeProvider.overrideWith(_TamilLocaleNotifier.new),
            contentBundleProvider.overrideWith(
              () => _StaticBundleNotifier(taBundle),
            ),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: SemippuApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('சேமிப்பு'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('பயிற்சி'));
      await tester.pumpAndSettle();
      expect(
        find.text('பயிற்சி முறை · போலி உரையாடல் · இணைப்புகள் செயல்படா'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Lessons render in Tamil dark mode at 360px with zero overflow', (
      tester,
    ) async {
      final taBundle = _loadTamilBundleSync();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localeProvider.overrideWith(_TamilLocaleNotifier.new),
            themeModeProvider.overrideWith(_DarkModeNotifier.new),
            contentBundleProvider.overrideWith(
              () => _StaticBundleNotifier(taBundle),
            ),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: SemippuApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('பாடங்கள்'));
      await tester.pumpAndSettle();
      expect(find.text('10 பணம் & மோசடிப் பாடங்கள்'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Budget, Checker, and Help render in Tamil at 360px + 1.3x scale with zero overflow',
      (tester) async {
        final taBundle = _loadTamilBundleSync();
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localeProvider.overrideWith(_TamilLocaleNotifier.new),
              contentBundleProvider.overrideWith(
                () => _StaticBundleNotifier(taBundle),
              ),
            ],
            child: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: SemippuApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Budget in Tamil
        await tester.tap(find.text('பட்ஜெட்'));
        await tester.pumpAndSettle();
        expect(find.text('பட்ஜெட் & பணக் கருவிகள்'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Checker in Tamil
        await tester.tap(find.text('சரிபார்'));
        await tester.pumpAndSettle();
        expect(find.text('செய்தியைச் சரிபார்'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Help sheet in Tamil
        await tester.tap(find.text('1930'));
        await tester.pumpAndSettle();
        expect(find.text('உடனடி உதவி'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _TamilLocaleNotifier extends LocaleNotifier {
  @override
  Locale build() => const Locale('ta');
}

class _DarkModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}

class _StaticBundleNotifier extends ContentBundleNotifier {
  _StaticBundleNotifier(this._bundle);
  final ContentBundle _bundle;

  @override
  Future<ContentBundle> build() async => _bundle;
}
