import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/content/content_providers.dart';
import '../../shared/widgets/poster_card.dart';
import 'practice_controller.dart';
import 'scam_highlighter.dart';

class PracticeChatScreen extends ConsumerWidget {
  const PracticeChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.metro;
    final bundleAsync = ref.watch(contentBundleProvider);
    final session = ref.watch(practiceProvider);
    final notifier = ref.read(practiceProvider.notifier);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return bundleAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: PosterCard(child: Text('Loading practice scenarios...')),
        ),
      ),
      error: (err, _) => Center(child: Text('Error loading scenarios: $err')),
      data: (bundle) {
        final scenarios = bundle.scenarios;
        final safeIndex = session.currentIndex.clamp(0, scenarios.length - 1);
        final scenario = scenarios[safeIndex];
        final chosenId = session.selectedChoices[scenario.id];
        final revealed = chosenId != null;
        final isLast = safeIndex == scenarios.length - 1;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Permanent unmistakable practice banner
                  PosterCard(
                    color: c.highlight,
                    shadowOffset: MetroTokens.shadowOffsetSm,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          AppStrings.of(context).practiceBanner,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: c.onHighlight),
                        ),
                        Text(
                          'Scenario ${safeIndex + 1} / ${scenarios.length}',
                          style: TextStyle(
                            fontFamily: MetroTokens.bodyFont,
                            fontWeight: FontWeight.w700,
                            color: c.onHighlight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Chat frame
                  PosterCard(
                    color: c.surfaceAlt,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              '${scenario.channel} · ${scenario.senderLabel}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: c.inkMuted,
                              ),
                            ),
                            PosterTag(
                              label: revealed
                                  ? '${scenario.flags.length} flag${scenario.flags.length == 1 ? '' : 's'} shown'
                                  : 'Choose first',
                              backgroundColor: revealed ? c.alert : c.surface,
                              textColor: revealed ? c.onAlert : c.ink,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        PosterCard(
                          color: c.surface,
                          shadowOffset: MetroTokens.shadowOffsetSm,
                          child: ScamMessageText(
                            message: scenario.message,
                            flags: scenario.flags,
                            revealHighlights: revealed,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppStrings.of(context).practiceQuestion,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final choice in scenario.choices)
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: chosenId == choice.id
                                      ? (choice.id == 'likely_scam'
                                            ? c.alert
                                            : c.primary)
                                      : c.surface,
                                  foregroundColor: chosenId == choice.id
                                      ? (choice.id == 'likely_scam'
                                            ? c.onAlert
                                            : c.onPrimary)
                                      : c.ink,
                                ),
                                onPressed: () =>
                                    notifier.selectChoice(scenario.id, choice.id),
                                child: Text(choice.label),
                              ),
                          ],
                        ),
                        if (revealed) ...[
                          const SizedBox(height: 16),
                          if (scenario.flags.isEmpty)
                            PosterCard(
                              color: c.surface,
                              shadowOffset: MetroTokens.shadowOffsetSm,
                              child: Text(
                                scenario.takeaway,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < scenario.flags.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _ReasonCallout(
                                      number: i + 1,
                                      match: scenario.flags[i].match,
                                      reason: scenario.flags[i].reason,
                                    ).animate(
                                      target: reducedMotion ? 0 : 1,
                                    ).fadeIn(
                                      duration: reducedMotion
                                          ? Duration.zero
                                          : MetroTokens.fastMotion,
                                      delay: reducedMotion
                                          ? Duration.zero
                                          : Duration(milliseconds: 50 * i),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  '${AppStrings.of(context).takeawayPrefix} ${scenario.takeaway}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        onPressed: safeIndex > 0
                            ? () => notifier.goToIndex(safeIndex - 1)
                            : null,
                        icon: const Icon(Icons.arrow_back),
                        label: Text(AppStrings.of(context).previousLabel),
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton(
                            onPressed: () => context.push('/score'),
                            child: Text(AppStrings.of(context).viewScoreLabel),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              if (isLast) {
                                context.push('/score');
                              } else {
                                notifier.goToIndex(safeIndex + 1);
                              }
                            },
                            icon: Icon(
                              isLast ? Icons.assessment : Icons.arrow_forward,
                            ),
                            label: Text(
                              isLast
                                  ? AppStrings.of(context).seeScoreLabel
                                  : AppStrings.of(context).nextLabel,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReasonCallout extends StatelessWidget {
  const _ReasonCallout({
    required this.number,
    required this.match,
    required this.reason,
  });

  final int number;
  final String match;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.alertBg,
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        border: Border.all(color: c.alertText, width: MetroTokens.borderWidthThin),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.alert,
              borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.onAlert,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '"$match"',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.alertText,
                  ),
                ),
                Text(
                  reason,
                  style: TextStyle(color: c.alertText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
