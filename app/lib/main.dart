import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/locale/locale_controller.dart';
import 'app/router/app_router.dart';
import 'app/theme/metro_theme.dart';
import 'app/theme/theme_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SemippuApp()));
}

class SemippuApp extends ConsumerStatefulWidget {
  const SemippuApp({super.key});

  @override
  ConsumerState<SemippuApp> createState() => _SemippuAppState();
}

class _SemippuAppState extends ConsumerState<SemippuApp> {
  late final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'Semippu',
      debugShowCheckedModeBanner: false,
      theme: buildMetroTheme(brightness: Brightness.light),
      darkTheme: buildMetroTheme(brightness: Brightness.dark),
      themeMode: themeMode,
      locale: locale,
      routerConfig: _router,
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
