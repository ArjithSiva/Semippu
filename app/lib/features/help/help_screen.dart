import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../shared/widgets/poster_card.dart';

class _ChecklistStep {
  const _ChecklistStep({required this.title, required this.detail});
  final String title;
  final String detail;
}

const _first60MinutesSteps = [
  _ChecklistStep(
    title: 'Pause and stop replying',
    detail:
        'Do not send another rupee, OTP, PIN, or screenshot—even if pressured.',
  ),
  _ChecklistStep(
    title: 'Call your bank helpline or freeze card/UPI',
    detail:
        'Ask to temporarily block the affected card, net banking, or UPI handle.',
  ),
  _ChecklistStep(
    title: 'Call 1930 (National Cyber Crime Helpline)',
    detail: 'Report quickly so authorities can try to hold the transaction.',
  ),
  _ChecklistStep(
    title: 'File details on cybercrime.gov.in',
    detail: 'Keep the complaint reference number for follow-up.',
  ),
  _ChecklistStep(
    title: 'Save calm evidence',
    detail:
        'Keep transaction ID (UTR), sender number/handle, timestamp, and screenshots.',
  ),
  _ChecklistStep(
    title: 'Change reused passwords',
    detail: 'If you clicked a link or entered credentials, update them safely.',
  ),
];

/// Full Help screen with 1930, cybercrime.gov.in, and a calm ephemeral checklist.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final Set<int> _checked = {};

  void _toggle(int index) {
    setState(() {
      if (_checked.contains(index)) {
        _checked.remove(index);
      } else {
        _checked.add(index);
      }
    });
  }

  void _resetChecklist() => setState(_checked.clear);

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.helpTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PosterCard(
                  color: c.alertBg,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PosterTag(
                        label: 'IMMEDIATE OFFICIAL HELP',
                        backgroundColor: c.alert,
                        textColor: c.onAlert,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Call 1930 · cybercrime.gov.in',
                        style: Theme.of(context)
                            .textTheme
                            .displaySmall
                            ?.copyWith(color: c.alertText),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Take a slow breath. Acting calmly in the first 60 minutes helps most.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: c.alertText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PosterCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.helpHeading,
                              style:
                                  Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: _resetChecklist,
                            child: Text(s.resetLabel),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ephemeral checklist — resets when you leave, never logs or stores data. '
                        '(${_checked.length}/${_first60MinutesSteps.length} done)',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: c.inkMuted),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < _first60MinutesSteps.length; i++)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _checked.contains(i),
                          onChanged: (_) => _toggle(i),
                          activeColor: c.savings,
                          title: Text(
                            _first60MinutesSteps[i].title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  decoration: _checked.contains(i)
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                          ),
                          subtitle: Text(
                            _first60MinutesSteps[i].detail,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: c.inkMuted),
                          ),
                        ),
                    ],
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
