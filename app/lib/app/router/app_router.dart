import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/budget/budget_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/stubs/stub_screens.dart';
import '../../shared/widgets/app_shell.dart';
import '../theme/metro_tokens.dart';

Page<void> _metroPage(
  GoRouterState state,
  Widget child,
  BuildContext context,
) {
  final reducedMotion = MediaQuery.disableAnimationsOf(context);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: reducedMotion
        ? Duration.zero
        : MetroTokens.fastMotion,
    reverseTransitionDuration: reducedMotion
        ? Duration.zero
        : MetroTokens.fastMotion,
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      if (reducedMotion) return pageChild;
      return FadeTransition(opacity: animation, child: pageChild);
    },
  );
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) =>
                    _metroPage(state, const HomeScreen(), context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budget',
                pageBuilder: (context, state) =>
                    _metroPage(state, const BudgetScreen(), context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lessons',
                pageBuilder: (context, state) =>
                    _metroPage(state, const LessonsStubScreen(), context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                pageBuilder: (context, state) =>
                    _metroPage(state, const PracticeChatStubScreen(), context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/check',
                pageBuilder: (context, state) =>
                    _metroPage(state, const CheckerStubScreen(), context),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) =>
            _metroPage(state, const OnboardingScreen(), context),
      ),
      GoRoute(
        path: '/score',
        pageBuilder: (context, state) =>
            _metroPage(state, const ScoreStubScreen(), context),
      ),
      GoRoute(
        path: '/help',
        pageBuilder: (context, state) =>
            _metroPage(state, const HelpScreen(), context),
      ),
    ],
  );
}
