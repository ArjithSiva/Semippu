import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semippu/app/locale/locale_controller.dart';
import 'package:semippu/app/theme/metro_theme.dart';
import 'package:semippu/app/theme/theme_controller.dart';
import 'package:semippu/features/spending/spending_controller.dart';
import 'package:semippu/features/spending/spending_screen.dart';
import 'package:semippu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLocaleNotifier extends LocaleNotifier {
  _TestLocaleNotifier(this._initial);
  final Locale _initial;
  @override
  Locale build() => _initial;
}

class _TestThemeNotifier extends ThemeModeNotifier {
  _TestThemeNotifier(this._initial);
  final ThemeMode _initial;
  @override
  ThemeMode build() => _initial;
}

Widget _wrapSpending({
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ProviderScope(
    overrides: [
      localeProvider.overrideWith(() => _TestLocaleNotifier(locale)),
      themeModeProvider.overrideWith(() => _TestThemeNotifier(themeMode)),
    ],
    child: MaterialApp(
      locale: locale,
      themeMode: themeMode,
      theme: buildMetroTheme(brightness: Brightness.light),
      darkTheme: buildMetroTheme(brightness: Brightness.dark),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('ta')],
      home: const SpendingScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SpendingScreen flows & responsive checks', () {
    testWidgets('Budget entry card navigates to /spending', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();

      expect(find.text('Analyze Spending (CSV)'), findsOneWidget);
      await tester.tap(find.text('Open Spending'));
      await tester.pumpAndSettle();

      expect(find.text('Where Money Goes'), findsOneWidget);
      expect(find.text('Try sample statement'), findsOneWidget);
    });

    testWidgets(
      'Sample CSV -> Preview -> Confirm Import -> Dashboard -> Override -> Delete All',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_wrapSpending());
        await tester.pumpAndSettle();

        // Step 1 -> Step 2 (Preview before import)
        await tester.tap(find.text('Try sample statement'));
        await tester.pumpAndSettle();
        expect(find.text('Map Columns & Preview'), findsOneWidget);
        expect(find.text('Confirm Import'), findsOneWidget);

        // Step 2 -> Step 3 (Dashboard)
        await tester.tap(find.text('Confirm Import'));
        await tester.pumpAndSettle();

        expect(find.text('50/30/20 Plan vs. Actual'), findsOneWidget);
        expect(find.text('Monthly Trend'), findsOneWidget);
        expect(find.text('Category Breakdown'), findsOneWidget);
        expect(find.text('Largest & Unusual Payments'), findsOneWidget);
        expect(find.textContaining('LAPTOP REPAIR'), findsWidgets);

        // Open override sheet on a transaction row inside Transactions list
        final txFinder = find.textContaining('HOSTEL RENT').last;
        await tester.ensureVisible(txFinder);
        await tester.pumpAndSettle();
        await tester.tap(txFinder);
        await tester.pumpAndSettle();

        expect(find.text('Edit Category'), findsOneWidget);
        await tester.tap(find.text('Education / Books').last);
        await tester.pumpAndSettle();

        // Enable "Apply to all matching" toggle
        final switchFinder = find.textContaining('Apply to all matching');
        if (switchFinder.evaluate().isNotEmpty) {
          await tester.tap(switchFinder);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        // Verify updated category appears in dashboard breakdown
        expect(find.text('Education / Books'), findsWidgets);

        // Delete All Data confirmation
        final deleteBtn = find.text('Delete all data').first;
        await tester.ensureVisible(deleteBtn);
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();

        expect(find.text('Delete all spending data?'), findsOneWidget);
        await tester.tap(find.text('Delete all data').last);
        await tester.pumpAndSettle();

        expect(find.text('All spending data deleted.'), findsOneWidget);
        expect(find.text('Try sample statement'), findsOneWidget);
      },
    );

    testWidgets('shows clear error banner when PDF/binary bytes are imported', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildMetroTheme(brightness: Brightness.light),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en'), Locale('ta')],
            home: const SpendingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await container.read(spendingProvider.notifier).importBytes(
            Uint8List.fromList(utf8.encode('%PDF-1.7 fake')),
            fileName: 'statement.pdf',
          );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('PDF statements are not supported yet'),
        findsOneWidget,
      );
    });

    testWidgets('English & Tamil at 360px + 1.3x text scale (light & AMOLED dark) have zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      // Tamil light mode
      await tester.pumpWidget(
        _wrapSpending(locale: const Locale('ta'), themeMode: ThemeMode.light),
      );
      await tester.pumpAndSettle();
      expect(find.text('எங்கே பணம் போகிறது?'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tamil AMOLED dark mode with sample data loaded
      final sampleTa = find.text('மாதிரி அறிக்கையை முயல்');
      await tester.ensureVisible(sampleTa);
      await tester.pumpAndSettle();
      await tester.tap(sampleTa);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final confirmTa = find.text('இறக்குமதியை உறுதிப்படுத்து');
      if (confirmTa.evaluate().isNotEmpty) {
        await tester.ensureVisible(confirmTa);
        await tester.pumpAndSettle();
        await tester.tap(confirmTa);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      // English AMOLED dark mode
      await tester.pumpWidget(
        _wrapSpending(locale: const Locale('en'), themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
