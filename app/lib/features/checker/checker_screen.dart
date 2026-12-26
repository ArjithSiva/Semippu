import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/metro_tokens.dart';
import '../../core/content/content_models.dart';
import '../../core/scam/checker_api_client.dart';
import '../../core/scam/message_masker.dart';
import '../../core/scam/scam_eval_engine.dart';
import '../../shared/widgets/help_sheet.dart';
import '../../shared/widgets/poster_card.dart';
import '../onboarding/onboarding_controller.dart';
import '../practice/scam_highlighter.dart';
import 'red_flag_checklist_card.dart';

final checkerApiClientProvider = Provider<CheckerApiClient>(
  (ref) => CheckerApiClient(),
);

class CheckerScreen extends ConsumerStatefulWidget {
  const CheckerScreen({super.key});

  @override
  ConsumerState<CheckerScreen> createState() => _CheckerScreenState();
}

class _CheckerScreenState extends ConsumerState<CheckerScreen> {
  final _inputController = TextEditingController();
  bool _loadingAi = false;
  String? _aiStatusNote;
  OfflineHeuristicResult? _offlineResult;
  AiCheckResult? _aiResult;
  MaskedMessageResult? _maskedPreview;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _clear() {
    _inputController.clear();
    setState(() {
      _loadingAi = false;
      _aiStatusNote = null;
      _offlineResult = null;
      _aiResult = null;
      _maskedPreview = null;
    });
  }

  Future<void> _analyze() async {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return;

    final masked = maskSensitiveData(raw);
    final offline = evaluateMessageOffline(raw);
    final aiConsent = ref.read(onboardingProvider).onlineAiConsent;

    setState(() {
      _maskedPreview = masked;
      _offlineResult = offline;
      _aiResult = null;
      _aiStatusNote = aiConsent
          ? null
          : 'AI text analysis is OFF (offline-only mode). Showing deterministic Dart link & pattern checks.';
      _loadingAi = aiConsent;
    });

    if (!aiConsent) return;

    try {
      final api = ref.read(checkerApiClientProvider);
      final ai = await api.checkMaskedMessage(maskedMessage: masked.maskedText);
      if (!mounted) return;
      setState(() {
        _aiResult = ai;
        _aiStatusNote = 'Online AI check complete (masked text only · Groq ZDR).';
        _loadingAi = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _aiStatusNote =
            'AI text analysis unavailable right now — showing deterministic Dart link & pattern checks.';
        _loadingAi = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final aiConsent = ref.watch(onboardingProvider).onlineAiConsent;
    final liveMasked = _inputController.text.isEmpty
        ? null
        : maskSensitiveData(_inputController.text);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PosterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        PosterTag(
                          label: aiConsent
                              ? 'AI CONSENT ON · GROQ ZDR'
                              : 'OFFLINE-ONLY · AI TEXT OFF',
                          backgroundColor: aiConsent ? c.primary : c.highlight,
                          textColor: aiConsent ? c.onPrimary : c.onHighlight,
                        ),
                        PosterTag(
                          label: 'NEVER LABELS "SAFE"',
                          backgroundColor: c.surfaceAlt,
                          textColor: c.ink,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Check a Message',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      aiConsent
                          ? 'Numbers, OTPs, UPI IDs, and amounts are masked in Dart BEFORE sending to our Groq ZDR Worker.'
                          : 'Paste a suspicious message to run deterministic Dart link & rule checks locally. AI text analysis is off.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _inputController,
                      minLines: 4,
                      maxLines: 8,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Paste SMS, WhatsApp, or email text here (never stored)...',
                        filled: true,
                        fillColor: c.surfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(MetroTokens.radiusSm),
                          borderSide: BorderSide(
                            color: c.border,
                            width: MetroTokens.borderWidthThin,
                          ),
                        ),
                      ),
                    ),
                    if (liveMasked != null && liveMasked.hasReplacements) ...[
                      const SizedBox(height: 10),
                      PosterCard(
                        color: c.surfaceAlt,
                        padding: const EdgeInsets.all(10),
                        shadowOffset: MetroTokens.shadowOffsetSm,
                        child: Text(
                          'Privacy preview (${liveMasked.totalMasked} sensitive item${liveMasked.totalMasked == 1 ? '' : 's'} masked before sending): '
                          '${liveMasked.counts.entries.map((e) => '[${e.key}]×${e.value}').join(', ')}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: _inputController.text.trim().isEmpty
                              ? null
                              : _analyze,
                          icon: const Icon(Icons.shield_outlined),
                          label: Text(
                            _loadingAi ? 'Checking...' : 'Check Message',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _clear,
                          icon: const Icon(Icons.clear),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_offlineResult != null) ...[
                const SizedBox(height: 16),
                _ResultCard(
                  rawMessage: _inputController.text,
                  offline: _offlineResult!,
                  ai: _aiResult,
                  masked: _maskedPreview,
                  statusNote: _aiStatusNote,
                ),
              ],
              const SizedBox(height: 16),
              const RedFlagChecklistCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.rawMessage,
    required this.offline,
    required this.ai,
    required this.masked,
    required this.statusNote,
  });

  final String rawMessage;
  final OfflineHeuristicResult offline;
  final AiCheckResult? ai;
  final MaskedMessageResult? masked;
  final String? statusNote;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final hasWarning =
        offline.flagged || (ai != null && ai!.riskLevel != 'no_obvious_flags');
    final isHigh =
        offline.riskLevel == 'high_warning' || ai?.riskLevel == 'high_warning';

    final combinedReasons = <String>[
      ...offline.reasons,
      if (ai != null)
        for (final r in ai!.reasons)
          if (!offline.reasons.contains(r)) r,
    ];

    final flags = <ScenarioFlag>[
      for (final p in offline.matchedPhrases)
        if (rawMessage.contains(p))
          ScenarioFlag(match: p, reason: 'Matched deterministic rule/link check.'),
      if (ai != null)
        for (final p in ai!.highlightedPhrases)
          if (!offline.matchedPhrases.contains(p) && rawMessage.contains(p))
            ScenarioFlag(match: p, reason: 'Flagged by AI analysis.'),
    ];

    return PosterCard(
      color: hasWarning ? c.alertBg : c.surfaceAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PosterTag(
                label: isHigh
                    ? 'HIGH WARNING SIGNS'
                    : (hasWarning
                          ? 'CAUTION — VERIFY FIRST'
                          : 'NO OBVIOUS AUTOMATED FLAGS'),
                backgroundColor: hasWarning ? c.alert : c.highlight,
                textColor: hasWarning ? c.onAlert : c.onHighlight,
              ),
              const PosterTag(label: 'LINKS DISABLED'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasWarning
                ? 'Pause before tapping links, paying, or sharing any code.'
                : 'No obvious automated red flags found — still verify independently via official channels.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: hasWarning ? c.alertText : c.ink,
            ),
          ),
          if (statusNote != null) ...[
            const SizedBox(height: 6),
            Text(
              statusNote!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: hasWarning ? c.alertText : c.inkMuted,
              ),
            ),
          ],
          const SizedBox(height: 12),
          PosterCard(
            color: c.surface,
            shadowOffset: MetroTokens.shadowOffsetSm,
            child: ScamMessageText(
              message: rawMessage,
              flags: flags,
              revealHighlights: flags.isNotEmpty,
            ),
          ),
          if (combinedReasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Reasons found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: hasWarning ? c.alertText : c.ink,
              ),
            ),
            const SizedBox(height: 4),
            for (final r in combinedReasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $r',
                  style: TextStyle(color: hasWarning ? c.alertText : c.ink),
                ),
              ),
          ],
          if (isHigh) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => showHelpSheet(context),
              icon: const Icon(Icons.phone_in_talk_outlined),
              label: const Text('Help: 1930 / cybercrime.gov.in'),
            ),
          ],
        ],
      ),
    );
  }
}
