import 'package:material_ui/material_ui.dart';

import '../../app/theme/metro_tokens.dart';

/// Bold civic-transit neo-brutalist card with crisp ink border & flat offset shadow.
class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.shadowOffset = MetroTokens.shadowOffset,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final radius = BorderRadius.circular(MetroTokens.radiusMd);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: c.shadow,
            offset: shadowOffset,
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: color ?? c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.border, width: MetroTokens.borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// High-contrast Metro Poster tag/badge (e.g. practice labels, warnings).
class PosterTag extends StatelessWidget {
  const PosterTag({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
  });

  final String label;
  final Color? backgroundColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? c.highlight,
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        border: Border.all(color: c.border, width: MetroTokens.borderWidthThin),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: MetroTokens.bodyFont,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textColor ?? c.onHighlight,
        ),
      ),
    );
  }
}
