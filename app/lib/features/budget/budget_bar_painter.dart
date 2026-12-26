import 'package:material_ui/material_ui.dart';

import '../../app/theme/metro_tokens.dart';

/// Animated Metro Poster stacked neo-brutalist budget bar rendered via [CustomPainter].
class MetroBudgetBar extends StatelessWidget {
  const MetroBudgetBar({
    super.key,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
    required this.isValid,
  });

  final int needsPct;
  final int wantsPct;
  final int savingsPct;
  final bool isValid;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion ? Duration.zero : MetroTokens.fastMotion;

    final semanticLabel = isValid
        ? 'Budget split: Needs $needsPct percent, Wants $wantsPct percent, Savings $savingsPct percent'
        : 'Custom budget percentages total ${needsPct + wantsPct + savingsPct} percent, must equal 100 percent';

    return Semantics(
      label: semanticLabel,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: isValid ? needsPct.toDouble() : 0),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, animNeeds, _) {
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: isValid ? wantsPct.toDouble() : 0),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, animWants, _) {
              return SizedBox(
                height: 36,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BudgetBarPainter(
                    needsFraction: (animNeeds / 100.0).clamp(0.0, 1.0),
                    wantsFraction: (animWants / 100.0).clamp(0.0, 1.0),
                    isValid: isValid,
                    colors: c,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _BudgetBarPainter extends CustomPainter {
  const _BudgetBarPainter({
    required this.needsFraction,
    required this.wantsFraction,
    required this.isValid,
    required this.colors,
  });

  final double needsFraction;
  final double wantsFraction;
  final bool isValid;
  final MetroColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & Size(size.width - 3, size.height - 3);
    final rrect = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(MetroTokens.radiusSm),
    );

    // Flat offset neo-brutalist shadow
    final shadowPaint = Paint()..color = colors.shadow;
    canvas.drawRRect(
      rrect.shift(const Offset(3, 3)),
      shadowPaint,
    );

    canvas.save();
    canvas.clipRRect(rrect);

    if (!isValid) {
      canvas.drawRect(rect, Paint()..color = colors.alertBg);
    } else {
      final needsW = rect.width * needsFraction;
      final wantsW = rect.width * wantsFraction;
      final savingsW = (rect.width - needsW - wantsW).clamp(0.0, rect.width);

      // Needs segment (Cobalt Signal)
      if (needsW > 0) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, needsW, rect.height),
          Paint()..color = colors.primary,
        );
      }

      // Wants segment (Marigold)
      if (wantsW > 0) {
        canvas.drawRect(
          Rect.fromLTWH(needsW, 0, wantsW, rect.height),
          Paint()..color = colors.highlight,
        );
      }

      // Savings segment (Mint Receipt)
      if (savingsW > 0) {
        canvas.drawRect(
          Rect.fromLTWH(needsW + wantsW, 0, savingsW, rect.height),
          Paint()..color = colors.savings,
        );
      }

      // Crisp divider strokes between segments
      final dividerPaint = Paint()
        ..color = colors.border
        ..strokeWidth = 2.0;
      if (needsW > 0 && needsW < rect.width) {
        canvas.drawLine(
          Offset(needsW, 0),
          Offset(needsW, rect.height),
          dividerPaint,
        );
      }
      if (wantsW > 0 && (needsW + wantsW) < rect.width) {
        canvas.drawLine(
          Offset(needsW + wantsW, 0),
          Offset(needsW + wantsW, rect.height),
          dividerPaint,
        );
      }
    }

    canvas.restore();

    // Outer crisp ink border
    final borderPaint = Paint()
      ..color = colors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = MetroTokens.borderWidth;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _BudgetBarPainter oldDelegate) {
    return oldDelegate.needsFraction != needsFraction ||
        oldDelegate.wantsFraction != wantsFraction ||
        oldDelegate.isValid != isValid ||
        oldDelegate.colors != colors;
  }
}
