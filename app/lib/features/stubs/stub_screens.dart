import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/metro_tokens.dart';
import '../../shared/widgets/help_sheet.dart';
import '../../shared/widgets/poster_card.dart';

class _StubPage extends StatelessWidget {
  const _StubPage({
    required this.badge,
    required this.title,
    required this.summary,
    this.badgeColor,
    this.badgeTextColor,
    this.actions = const [],
  });

  final String badge;
  final String title;
  final String summary;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: PosterCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PosterTag(
                  label: badge,
                  backgroundColor: badgeColor,
                  textColor: badgeTextColor,
                ),
                const SizedBox(height: 14),
                Text(title, style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(height: 10),
                Text(
                  summary,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: c.inkMuted),
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Wrap(spacing: 10, runSpacing: 10, children: actions),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeStubScreen extends StatelessWidget {
  const HomeStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _StubPage(
      badge: 'FOUNDATION SHELL · PHASE 0 DONE',
      title: 'Welcome to Semippu (சேமிப்பு)',
      summary:
          'Metro Poster design tokens, bundled Baloo Thambi 2 & Hind Madurai fonts, '
          'responsive navigation shell, and zero-DB foundation are wired. '
          'Phase 1 will build Onboarding, Home, Budget (50/30/20 Dart math), and Help.',
      actions: [
        FilledButton(
          onPressed: () => context.push('/onboarding'),
          child: const Text('Preview Onboarding'),
        ),
        OutlinedButton(
          onPressed: () => context.push('/score'),
          child: const Text('Preview Score'),
        ),
        OutlinedButton(
          onPressed: () => context.push('/help'),
          child: const Text('Open Help Screen'),
        ),
      ],
    );
  }
}

class BudgetStubScreen extends StatelessWidget {
  const BudgetStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _StubPage(
      badge: 'PURE DART MATH · PHASE 1',
      title: 'Budget (50 / 30 / 20 Preset)',
      summary:
          'Editable Needs, Wants, and Savings buckets with student-friendly categories '
          'and a CustomPainter animated allocation bar. Zero AI math, zero cloud storage.',
    );
  }
}

class LessonsStubScreen extends StatelessWidget {
  const LessonsStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _StubPage(
      badge: 'VERSIONED JSON · PHASE 2',
      title: '10 Money & Scam Lessons',
      summary:
          'Offline-first lessons loaded from bundled JSON and updated cleanly when online.',
    );
  }
}

class PracticeChatStubScreen extends StatelessWidget {
  const PracticeChatStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return _StubPage(
      badge: 'PRACTICE ONLY · NO LIVE LINKS',
      badgeColor: c.alert,
      badgeTextColor: c.onAlert,
      title: 'Practice Chat & Scam Highlighter',
      summary:
          'Every practice scenario is clearly labelled and has zero clickable links. '
          'Red-flag highlights animate onto the message only after you choose.',
    );
  }
}

class CheckerStubScreen extends StatelessWidget {
  const CheckerStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _StubPage(
      badge: 'OFFLINE-READY · PHASE 3',
      title: 'Check a Message',
      summary:
          'Masks sensitive numbers client-side before optional Groq ZDR analysis. '
          'If AI consent is declined or you are offline, deterministic Dart URL/link checks '
          'still run and clearly note that AI text analysis is off. Never labels a message "safe".',
    );
  }
}

class OnboardingStubScreen extends StatelessWidget {
  const OnboardingStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Onboarding')),
      body: _StubPage(
        badge: 'CONSENT & PROFILE · PHASE 1',
        title: 'No accounts. No database.',
        summary:
            'Consent flow disclosing optional online AI checks (Groq ZDR on) plus '
            'device-only student/first-earner profile setup.',
        actions: [
          FilledButton(
            onPressed: () => context.go('/home'),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}

class ScoreStubScreen extends StatelessWidget {
  const ScoreStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Score')),
      body: _StubPage(
        badge: 'REASONS & TAKEAWAYS · PHASE 2',
        title: 'Practice Score',
        summary:
            'Shows your practice choices alongside clear, numbered reasons for every warning sign.',
        actions: [
          OutlinedButton(
            onPressed: () => context.go('/practice'),
            child: const Text('Back to Practice'),
          ),
        ],
      ),
    );
  }
}

class HelpStubScreen extends StatelessWidget {
  const HelpStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: _StubPage(
        badge: 'ALWAYS REACHABLE',
        badgeColor: c.alert,
        badgeTextColor: c.onAlert,
        title: 'Cybercrime Help: 1930',
        summary:
            'If you lost money or shared an OTP/PIN, call 1930 or report at cybercrime.gov.in immediately.',
        actions: [
          FilledButton(
            onPressed: () => showHelpSheet(context),
            child: const Text('Open Quick Help Sheet'),
          ),
        ],
      ),
    );
  }
}
