import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import 'poster_card.dart';

/// Quick-access emergency help sheet surfacing 1930 and cybercrime.gov.in.
Future<void> showHelpSheet(BuildContext context) {
  final c = context.metro;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(MetroTokens.radiusMd),
      ),
      side: BorderSide(color: c.border, width: MetroTokens.borderWidth),
    ),
    builder: (sheetContext) => const _HelpSheetBody(),
  );
}

class _HelpSheetBody extends StatelessWidget {
  const _HelpSheetBody();

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PosterTag(label: s.helpUrgentBadge),
                const Spacer(),
                IconButton(
                  tooltip: 'Close help sheet',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: c.ink),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              s.helpLostMoney,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              s.helpReportLead,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: c.inkMuted),
            ),
            const SizedBox(height: 14),
            PosterCard(
              color: c.alertBg,
              shadowOffset: MetroTokens.shadowOffsetSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.helpHelplineLabel,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: c.alertText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '1930',
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(color: c.alertText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PosterCard(
              color: c.surfaceAlt,
              shadowOffset: MetroTokens.shadowOffsetSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.helpPortalLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'cybercrime.gov.in',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
