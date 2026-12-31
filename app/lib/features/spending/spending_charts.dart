import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/budget/budget_math.dart';
import '../../core/spending/categorizer.dart';
import '../../core/spending/spending_analytics.dart';
import '../../core/spending/spending_models.dart';

/// Custom-painted 50 / 30 / 20 Actual vs. Plan horizontal comparison bars.
class PlanComparisonBars extends StatelessWidget {
  const PlanComparisonBars({
    super.key,
    required this.comparison,
  });

  final PlanComparison comparison;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final rows = [
      (data: comparison.needs, color: c.primary),
      (data: comparison.wants, color: c.highlight),
      (data: comparison.savings, color: c.savings),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows) ...[
          _BucketComparisonRow(
            label: s.bucketLabel(row.data.bucket),
            comparison: row.data,
            fillColor: row.color,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _BucketComparisonRow extends StatelessWidget {
  const _BucketComparisonRow({
    required this.label,
    required this.comparison,
    required this.fillColor,
  });

  final String label;
  final BucketComparison comparison;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final maxPct = math.max(
      100.0,
      math.max(comparison.actualPct, comparison.targetPct.toDouble()),
    );
    final actualRatio = (comparison.actualPct / maxPct).clamp(0.0, 1.0);
    final targetRatio = (comparison.targetPct / maxPct).clamp(0.0, 1.0);

    final actualText =
        '${formatInr(comparison.actualAmount.round())} (${comparison.actualPct.toStringAsFixed(0)}%)';
    final targetText =
        '${comparison.targetPct}% · ${formatInr(comparison.targetAmount.round())}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 2,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
            ),
            Text(
              '$actualText  /  $targetText',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w600,
                    color: c.inkMuted,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: actualRatio),
          duration: reducedMotion ? Duration.zero : MetroTokens.normalMotion,
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) {
            return SizedBox(
              height: 22,
              width: double.infinity,
              child: CustomPaint(
                painter: _PlanBarPainter(
                  actualRatio: animatedRatio,
                  targetRatio: targetRatio,
                  fillColor: fillColor,
                  trackColor: c.surfaceAlt,
                  borderColor: c.border,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PlanBarPainter extends CustomPainter {
  const _PlanBarPainter({
    required this.actualRatio,
    required this.targetRatio,
    required this.fillColor,
    required this.trackColor,
    required this.borderColor,
  });

  final double actualRatio;
  final double targetRatio;
  final Color fillColor;
  final Color trackColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(MetroTokens.radiusSm);
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final outerRRect = RRect.fromRectAndRadius(outerRect, radius);

    canvas.drawRRect(outerRRect, Paint()..color = trackColor);

    if (actualRatio > 0) {
      final fillWidth = (size.width * actualRatio).clamp(6.0, size.width);
      canvas.save();
      canvas.clipRRect(outerRRect);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, fillWidth, size.height),
        Paint()..color = fillColor,
      );
      canvas.restore();
    }

    // Crisp target marker tick
    final markerX = (size.width * targetRatio).clamp(2.0, size.width - 2.0);
    canvas.drawLine(
      Offset(markerX, 0),
      Offset(markerX, size.height),
      Paint()
        ..color = borderColor
        ..strokeWidth = 2.5,
    );

    // Uniform Metro Poster ink border
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = MetroTokens.borderWidthThin,
    );
  }

  @override
  bool shouldRepaint(covariant _PlanBarPainter oldDelegate) {
    return oldDelegate.actualRatio != actualRatio ||
        oldDelegate.targetRatio != targetRatio ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.borderColor != borderColor;
  }
}

/// Pure-Dart `CustomPainter` monthly spending vertical bar chart.
/// Handles 1-month and multi-month datasets cleanly in light & AMOLED dark mode.
class MonthlyTrendChart extends StatelessWidget {
  const MonthlyTrendChart({
    super.key,
    required this.months,
  });

  final List<MonthlySpendingSummary> months;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (months.isEmpty) return const SizedBox.shrink();

    final maxVal = months
        .map((m) => math.max(m.totalSpending, m.totalCredits))
        .fold<double>(0, math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: reducedMotion ? Duration.zero : MetroTokens.normalMotion,
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) {
            return SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                painter: _MonthlyTrendPainter(
                  months: months,
                  maxValue: maxVal <= 0 ? 1 : maxVal,
                  progress: progress,
                  spendColor: c.primary,
                  creditColor: c.savings,
                  borderColor: c.border,
                  labelColor: c.ink,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final m in months)
              Text(
                '${_shortMonthLabel(m.monthKey)}: ${formatInr(m.totalSpending.round())}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w700,
                      color: c.inkMuted,
                    ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MonthlyTrendPainter extends CustomPainter {
  const _MonthlyTrendPainter({
    required this.months,
    required this.maxValue,
    required this.progress,
    required this.spendColor,
    required this.creditColor,
    required this.borderColor,
    required this.labelColor,
  });

  final List<MonthlySpendingSummary> months;
  final double maxValue;
  final double progress;
  final Color spendColor;
  final Color creditColor;
  final Color borderColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomAxisHeight = 28.0;
    const topPad = 14.0;
    final chartHeight = math.max(10.0, size.height - bottomAxisHeight - topPad);
    final baselineY = topPad + chartHeight;

    // Baseline
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      Paint()
        ..color = borderColor
        ..strokeWidth = MetroTokens.borderWidthThin,
    );

    final slotWidth = size.width / math.max(1, months.length);
    final maxBarWidth = math.min(54.0, slotWidth * 0.62);
    final barWidth = math.max(14.0, maxBarWidth);

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    for (var i = 0; i < months.length; i++) {
      final m = months[i];
      final centerX = slotWidth * i + slotWidth / 2;
      final ratio = (m.totalSpending / maxValue).clamp(0.0, 1.0) * progress;
      final barH = math.max(ratio > 0 ? 6.0 : 0.0, chartHeight * ratio);

      final rect = Rect.fromLTWH(
        centerX - barWidth / 2,
        baselineY - barH,
        barWidth,
        barH,
      );

      if (barH > 0) {
        final rrect = RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(MetroTokens.radiusSm),
          topRight: const Radius.circular(MetroTokens.radiusSm),
        );
        canvas.drawRRect(rrect, Paint()..color = spendColor);
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = MetroTokens.borderWidthThin,
        );
      }

      // Month label
      textPainter.text = TextSpan(
        text: _shortMonthLabel(m.monthKey),
        style: TextStyle(
          fontFamily: MetroTokens.bodyFont,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: labelColor,
        ),
      );
      textPainter.layout(maxWidth: slotWidth);
      textPainter.paint(
        canvas,
        Offset(centerX - textPainter.width / 2, baselineY + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyTrendPainter oldDelegate) {
    return oldDelegate.months != months ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.progress != progress ||
        oldDelegate.spendColor != spendColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.labelColor != labelColor;
  }
}

/// Interactive Metro Poster category breakdown bars (tap to filter transactions).
class CategoryBreakdownBars extends StatelessWidget {
  const CategoryBreakdownBars({
    super.key,
    required this.items,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  final List<CategoryBreakdownItem> items;
  final SpendingCategory? selectedCategory;
  final ValueChanged<SpendingCategory> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    if (items.isEmpty) return const SizedBox.shrink();

    final maxShare = items.map((e) => e.sharePct).fold<double>(0, math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items) ...[
          _CategoryBarTile(
            label: s.categoryLabel(item.category),
            bucketLabel: s.bucketLabel(item.bucket),
            amountText: formatInr(item.totalAmount.round()),
            shareText: '${item.sharePct.toStringAsFixed(0)}%',
            countText: '${item.count}',
            ratio: maxShare > 0 ? (item.sharePct / maxShare).clamp(0.0, 1.0) : 0,
            barColor: _bucketColor(item.bucket, c),
            selected: selectedCategory == item.category,
            onTap: () => onSelectCategory(item.category),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Color _bucketColor(SpendingBucket bucket, MetroColors c) {
    switch (bucket) {
      case SpendingBucket.needs:
        return c.primary;
      case SpendingBucket.wants:
        return c.highlight;
      case SpendingBucket.savings:
        return c.savings;
      case SpendingBucket.income:
      case SpendingBucket.transfer:
        return c.surfaceAlt;
    }
  }
}

class _CategoryBarTile extends StatelessWidget {
  const _CategoryBarTile({
    required this.label,
    required this.bucketLabel,
    required this.amountText,
    required this.shareText,
    required this.countText,
    required this.ratio,
    required this.barColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String bucketLabel;
  final String amountText;
  final String shareText;
  final String countText;
  final double ratio;
  final Color barColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Material(
      color: selected ? c.surfaceAlt : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        side: BorderSide(
          color: selected ? c.border : c.border.withValues(alpha: 0.25),
          width: selected ? MetroTokens.borderWidthThin : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 2,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                  ),
                  Text(
                    '$amountText · $shareText ($countText)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontWeight: FontWeight.w700,
                          color: c.inkMuted,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: ratio),
                duration:
                    reducedMotion ? Duration.zero : MetroTokens.fastMotion,
                curve: Curves.easeOutCubic,
                builder: (context, animatedRatio, _) {
                  return Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: c.border, width: 1.5),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: animatedRatio <= 0 ? 0 : animatedRatio,
                      child: Container(
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _shortMonthLabel(String yyyyMm) {
  final parts = yyyyMm.split('-');
  if (parts.length != 2) return yyyyMm;
  final m = int.tryParse(parts[1]);
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  if (m == null || m < 1 || m > 12) return yyyyMm;
  final yr = parts[0].length == 4 ? parts[0].substring(2) : parts[0];
  return '${names[m - 1]} $yr';
}
