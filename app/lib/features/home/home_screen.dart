import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/budget/budget_math.dart';
import '../../shared/widgets/help_sheet.dart';
import '../../shared/widgets/poster_card.dart';
import '../budget/budget_controller.dart';
import '../onboarding/onboarding_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.metro;
    final budget = ref.watch(budgetProvider);
    final onboarding = ref.watch(onboardingProvider);
    final alloc = budget.allocation;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PosterCard(
                color: c.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PosterTag(
                          label: onboarding.onlineAiConsent
                              ? 'AI CONSENT ON · GROQ ZDR'
                              : 'OFFLINE-ONLY MODE',
                        ),
                        PosterTag(
                          label: onboarding.role.label.toUpperCase(),
                          backgroundColor: c.surfaceAlt,
                          textColor: c.ink,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.of(context).homeHeroTitle,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.of(context).homeHeroSub,
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () => context.go('/budget'),
                          icon: const Icon(Icons.pie_chart_outline),
                          label: const Text('Open Budget'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/onboarding'),
                          icon: const Icon(Icons.tune),
                          label: const Text('Consent & Profile'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PosterCard(
                color: c.highlight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Safe to spend today (estimated on device)',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: c.onHighlight),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alloc.shortfall > 0
                          ? '₹0 / day (bills exceed income by ${formatInr(alloc.shortfall)})'
                          : '${formatInr(alloc.safeToSpendPerDay)} / day',
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(color: c.onHighlight),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatInr(alloc.remainingAfterBills)} left after bills ÷ ${alloc.daysLeftInMonth} days left',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: c.onHighlight),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 560;
                  final tiles = [
                    _QuickTile(
                      key: const ValueKey('home-tile-budget'),
                      badge: 'OFFLINE MATH',
                      title: 'Budget & Tools',
                      body:
                          '50/30/20, Hostel/PG, Custom split, Impulse Check, EMI true cost, Sinking Fund & Buffer.',
                      cta: 'Open Budget',
                      stretch: twoCol,
                      onTap: () => context.go('/budget'),
                    ),
                    _QuickTile(
                      key: const ValueKey('home-tile-lessons'),
                      badge: 'OFFLINE GUIDE',
                      title: '10 Lessons',
                      body: 'Short offline-first budgeting & scam-literacy guides.',
                      cta: 'Open Lessons',
                      stretch: twoCol,
                      onTap: () => context.go('/lessons'),
                    ),
                    _QuickTile(
                      key: const ValueKey('home-tile-practice'),
                      badge: 'NO LIVE LINKS',
                      title: 'Practice Chat',
                      body:
                          'Labelled scam message practice with post-answer highlights.',
                      cta: 'Start Practice',
                      stretch: twoCol,
                      onTap: () => context.go('/practice'),
                    ),
                    _QuickTile(
                      key: const ValueKey('home-tile-check'),
                      badge: 'OFFLINE-READY',
                      title: 'Check a Message',
                      body:
                          'Never labels a message "safe". On-device link checks always on.',
                      cta: 'Check Message',
                      stretch: twoCol,
                      onTap: () => context.go('/check'),
                    ),
                  ];

                  if (!twoCol) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          tiles[i],
                          if (i < tiles.length - 1) const SizedBox(height: 14),
                        ],
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: tiles[0]),
                            const SizedBox(width: 14),
                            Expanded(child: tiles[1]),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: tiles[2]),
                            const SizedBox(width: 14),
                            Expanded(child: tiles[3]),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              PosterCard(
                color: c.alertBg,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need urgent cyber help?',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: c.alertText),
                        ),
                        Text(
                          '1930 · cybercrime.gov.in · First 60 Minutes checklist',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: c.alertText),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.alert,
                            foregroundColor: c.onAlert,
                          ),
                          onPressed: () => context.push('/help'),
                          child: const Text('60-Min Checklist'),
                        ),
                        OutlinedButton(
                          onPressed: () => showHelpSheet(context),
                          child: const Text('Quick Sheet'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    super.key,
    required this.badge,
    required this.title,
    required this.body,
    required this.cta,
    required this.onTap,
    this.stretch = false,
  });

  final String badge;
  final String title;
  final String body;
  final String cta;
  final VoidCallback onTap;
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return PosterCard(
      shadowOffset: MetroTokens.shadowOffsetSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterTag(
            label: badge,
            backgroundColor: c.surfaceAlt,
            textColor: c.ink,
          ),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            body,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: c.inkMuted),
          ),
          if (stretch) const Spacer(),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onTap, child: Text(cta)),
        ],
      ),
    );
  }
}
