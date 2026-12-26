import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/content/content_providers.dart';
import '../../shared/widgets/help_sheet.dart';
import '../../shared/widgets/poster_card.dart';
import '../practice/practice_controller.dart';

class ScoreScreen extends ConsumerWidget {
  const ScoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final bundleAsync = ref.watch(contentBundleProvider);
    final session = ref.watch(practiceProvider);
    final notifier = ref.read(practiceProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(s.scoreTitle)),
      body: bundleAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: PosterCard(child: Text('Loading practice score...')),
          ),
        ),
        error: (err, _) => Center(child: Text('Error loading score: $err')),
        data: (bundle) {
          final summary = computePracticeScore(
            scenarios: bundle.scenarios,
            selectedChoices: session.selectedChoices,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PosterCard(
                      color: c.highlight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${summary.answeredCount} / ${summary.totalScenarios} scenarios practised',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: c.onHighlight),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${summary.warningSignsSpotted} signs spotted · ${summary.warningSignsMissed} missed',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(color: c.onHighlight),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.scoreNoSafeNote,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: c.onHighlight),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final s in bundle.scenarios) ...[
                      PosterCard(
                        shadowOffset: MetroTokens.shadowOffsetSm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                PosterTag(
                                  label: s.channel,
                                  backgroundColor: c.surfaceAlt,
                                  textColor: c.ink,
                                ),
                                PosterTag(
                                  label: session.selectedChoices[s.id] == null
                                      ? 'NOT ANSWERED'
                                      : (session.selectedChoices[s.id] ==
                                                s.expectedChoice
                                            ? 'ALIGNED'
                                            : 'REVIEW REASONS'),
                                  backgroundColor:
                                      session.selectedChoices[s.id] ==
                                          s.expectedChoice
                                      ? c.savings
                                      : c.alert,
                                  textColor:
                                      session.selectedChoices[s.id] ==
                                          s.expectedChoice
                                      ? c.onSavings
                                      : c.onAlert,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.takeaway,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (s.flags.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              for (final f in s.flags)
                                Text(
                                  '• "${f.match}" — ${f.reason}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: c.inkMuted),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton(
                          onPressed: () {
                            notifier.resetSession();
                            context.go('/practice');
                          },
                          child: Text(s.practiceAgainLabel),
                        ),
                        OutlinedButton(
                          onPressed: () => context.go('/lessons'),
                          child: Text(s.reviewLessonsLabel),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => showHelpSheet(context),
                          icon: const Icon(Icons.phone_in_talk_outlined),
                          label: const Text('1930 / Help'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
