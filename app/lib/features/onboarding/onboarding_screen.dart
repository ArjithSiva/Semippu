import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/locale_controller.dart';
import '../../app/theme/metro_tokens.dart';
import '../../shared/widgets/poster_card.dart';
import 'onboarding_controller.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.metro;
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Setup Semippu')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PosterCard(
                  color: c.surface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PosterTag(label: 'NO ACCOUNTS · NO DATABASE'),
                      const SizedBox(height: 12),
                      Text(
                        'Your money stays on your device.',
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Semippu never creates accounts or stores personal input on a server. '
                        'Budget maths and link checks run purely in Dart code.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PosterCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1. Who are you?',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final role in UserRole.values)
                            ChoiceChip(
                              label: Text(role.label),
                              selected: state.role == role,
                              onSelected: (_) => notifier.setRole(role),
                              selectedColor: c.highlight,
                              labelStyle: TextStyle(
                                fontFamily: MetroTokens.bodyFont,
                                fontWeight: FontWeight.w700,
                                color: state.role == role
                                    ? c.onHighlight
                                    : c.ink,
                              ),
                              side: BorderSide(
                                color: c.border,
                                width: MetroTokens.borderWidthThin,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Currency: INR (₹) · Language prep (Phase 4 full Tamil):',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: c.inkMuted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('English'),
                            selected: ref.watch(localeProvider).languageCode == 'en',
                            onSelected: (_) {
                              notifier.setLocale('en');
                              ref.read(localeProvider.notifier).setLocaleCode('en');
                            },
                            selectedColor: c.highlight,
                            side: BorderSide(
                              color: c.border,
                              width: MetroTokens.borderWidthThin,
                            ),
                          ),
                          ChoiceChip(
                            label: const Text('தமிழ்'),
                            selected: ref.watch(localeProvider).languageCode == 'ta',
                            onSelected: (_) {
                              notifier.setLocale('ta');
                              ref.read(localeProvider.notifier).setLocaleCode('ta');
                            },
                            selectedColor: c.highlight,
                            side: BorderSide(
                              color: c.border,
                              width: MetroTokens.borderWidthThin,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PosterCard(
                  color: c.surfaceAlt,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PosterTag(label: 'OPTIONAL ONLINE AI · GROQ ZDR'),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Allow optional AI text analysis',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          state.onlineAiConsent
                              ? 'When you check a message online, sensitive digits/numbers are masked client-side first before sending to our Worker (Groq Zero Data Retention ON).'
                              : 'Offline-only mode: AI text analysis is OFF. Deterministic Dart URL, look-alike, and shortened-link checks still work.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: c.inkMuted),
                        ),
                        value: state.onlineAiConsent,
                        onChanged: notifier.setOnlineAiConsent,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    notifier.complete();
                    context.go('/home');
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    state.onlineAiConsent
                        ? 'Continue to Home'
                        : 'Continue in Offline-Only Mode',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
