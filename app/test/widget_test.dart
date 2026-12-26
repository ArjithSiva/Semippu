import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semippu/app/theme/theme_controller.dart';
import 'package:semippu/main.dart';

void main() {
  group('Foundation shell smoke tests', () {
    testWidgets('renders bottom nav at 360px light mode with 1930 help', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: SemippuApp()));
      await tester.pumpAndSettle();

      expect(find.text('Semippu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text('1930'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open quick help sheet
      await tester.tap(find.text('1930'));
      await tester.pumpAndSettle();
      expect(find.text('cybercrime.gov.in'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders NavigationRail at 1280px desktop dark mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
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
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Welcome to Semippu (சேமிப்பு)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Navigate to Practice tab
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();
      expect(find.text('PRACTICE ONLY · NO LIVE LINKS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _DarkThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}
