import 'package:material_ui/material_ui.dart';

import '../../app/theme/metro_tokens.dart';
import '../../core/content/content_models.dart';

/// Renders a fake practice chat message with ZERO clickable/live links.
/// When [revealHighlights] is false, all text renders normally with no marks.
/// When [revealHighlights] is true, exact flagged spans are highlighted in
/// high-contrast Metro Poster colours with numbered markers.
class ScamMessageText extends StatelessWidget {
  const ScamMessageText({
    super.key,
    required this.message,
    required this.flags,
    required this.revealHighlights,
  });

  final String message;
  final List<ScenarioFlag> flags;
  final bool revealHighlights;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final baseStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
      color: c.ink,
      height: 1.65,
    );

    if (!revealHighlights || flags.isEmpty) {
      // Strictly non-interactive plain text: zero TapGestureRecognizer, zero launchUrl.
      return SelectableText(message, style: baseStyle);
    }

    final resolved = <({int start, int end, int num})>[];
    for (var i = 0; i < flags.length; i++) {
      final span = flags[i].resolveIn(message);
      if (span != null) {
        resolved.add((start: span.start, end: span.end, num: i + 1));
      }
    }
    resolved.sort((a, b) => a.start.compareTo(b.start));

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final r in resolved) {
      if (r.start < cursor) continue;
      if (r.start > cursor) {
        spans.add(
          TextSpan(
            text: message.substring(cursor, r.start),
            style: baseStyle,
          ),
        );
      }

      spans.add(
        TextSpan(
          text: message.substring(r.start, r.end),
          style: baseStyle.copyWith(
            backgroundColor: c.alertBg,
            color: c.alertText,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            decorationColor: c.alertText,
            decorationThickness: 2.0,
          ),
        ),
      );
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            key: ValueKey('flag-badge-${r.num}'),
            margin: const EdgeInsets.only(left: 4, right: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: c.alert,
              borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
              border: Border.all(color: c.border, width: 1.5),
            ),
            child: Text(
              '${r.num}',
              style: TextStyle(
                fontFamily: MetroTokens.bodyFont,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: c.onAlert,
              ),
            ),
          ),
        ),
      );
      cursor = r.end;
    }

    if (cursor < message.length) {
      spans.add(TextSpan(text: message.substring(cursor), style: baseStyle));
    }

    return SelectableText.rich(TextSpan(children: spans));
  }
}
