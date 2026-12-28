import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/locale/locale_controller.dart';
import '../../app/theme/metro_tokens.dart';
import '../../app/theme/theme_controller.dart';
import 'help_sheet.dart';

/// Responsive Metro Poster navigation shell:
/// - `<600px`: bottom [NavigationBar]
/// - `>=600px`: side [NavigationRail]
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final brightness = Theme.of(context).brightness;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final destinations = [
      (label: s.navHome, icon: Icons.home_outlined, activeIcon: Icons.home),
      (
        label: s.navBudget,
        icon: Icons.pie_chart_outline,
        activeIcon: Icons.pie_chart,
      ),
      (
        label: s.navLessons,
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book,
      ),
      (
        label: s.navPractice,
        icon: Icons.chat_bubble_outline,
        activeIcon: Icons.chat_bubble,
      ),
      (
        label: s.navCheck,
        icon: Icons.shield_outlined,
        activeIcon: Icons.shield,
      ),
    ];

    final appBar = AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: MetroTokens.cobaltSignal,
              borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
              border: Border.all(
                color: c.border,
                width: MetroTokens.borderWidthThin,
              ),
            ),
            child: const Text(
              '₹',
              style: TextStyle(
                fontFamily: MetroTokens.displayFont,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: MetroTokens.marigold,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(s.appTitle, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: s.langToggleTooltip,
          onPressed: () => ref.read(localeProvider.notifier).toggle(),
          icon: Text(
            s.langToggleLabel,
            style: TextStyle(
              fontFamily: MetroTokens.displayFont,
              fontSize: s.isTamil ? 16 : 20,
              fontWeight: FontWeight.w800,
              height: 1.0,
              color: c.ink,
            ),
          ),
        ),
        IconButton(
          tooltip: brightness == Brightness.dark
              ? 'Switch to light mode'
              : 'Switch to dark mode',
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggle(brightness),
          icon: Icon(
            brightness == Brightness.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: c.alert,
              foregroundColor: c.onAlert,
              minimumSize: const Size(48, 38),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: () => showHelpSheet(context),
            icon: const Icon(Icons.phone_in_talk_outlined, size: 18),
            label: const Text('1930'),
          ),
        ),
      ],
    );

    if (isWide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: c.border,
                    width: MetroTokens.borderWidth,
                  ),
                ),
              ),
              child: NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.activeIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: c.border,
              width: MetroTokens.borderWidth,
            ),
          ),
        ),
        child: NavigationBar(
          animationDuration: reducedMotion
              ? Duration.zero
              : MetroTokens.fastMotion,
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onSelect,
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.activeIcon),
                label: d.label,
              ),
          ],
        ),
      ),
    );
  }
}
