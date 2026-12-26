import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/scam/red_flag_checklist.dart';
import '../../shared/widgets/poster_card.dart';

/// Reusable 6-tap offline scam red-flag checklist (no AI, no network, no logging).
class RedFlagChecklistCard extends StatefulWidget {
  const RedFlagChecklistCard({super.key});

  @override
  State<RedFlagChecklistCard> createState() => _RedFlagChecklistCardState();
}

class _RedFlagChecklistCardState extends State<RedFlagChecklistCard> {
  final Set<String> _selected = {};

  void _toggle(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final eval = evaluateRedFlagChecklist(_selected);

    return PosterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PosterTag(label: s.sixTapBadge),
              TextButton(
                onPressed: () => setState(_selected.clear),
                child: Text(s.resetLabel),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.sixTapHeading,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            s.sixTapSub,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: 8),
          for (final item in offlineRedFlagItems)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                item.question,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              value: _selected.contains(item.id),
              onChanged: (_) => _toggle(item.id),
            ),
          const SizedBox(height: 10),
          PosterCard(
            color: eval.matchedItems.isEmpty ? c.surfaceAlt : c.alertBg,
            shadowOffset: MetroTokens.shadowOffsetSm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eval.headline,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: eval.matchedItems.isEmpty ? c.ink : c.alertText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  eval.nextStep,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: eval.matchedItems.isEmpty
                        ? c.inkMuted
                        : c.alertText,
                  ),
                ),
                if (eval.matchedItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final m in eval.matchedItems)
                    Text(
                      '• ${m.reason}',
                      style: TextStyle(color: c.alertText),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
