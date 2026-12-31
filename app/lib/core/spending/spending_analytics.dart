import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../features/budget/budget_controller.dart';
import 'categorizer.dart';
import 'spending_models.dart';

/// Monthly totals grouped chronologically by `YYYY-MM`.
@immutable
class MonthlySpendingSummary {
  const MonthlySpendingSummary({
    required this.monthKey,
    required this.totalDebits,
    required this.totalCredits,
    required this.totalSpending,
    required this.savingsOutflow,
    required this.needsAmount,
    required this.wantsAmount,
    required this.savingsAmount,
    required this.netCashflow,
    required this.transactionCount,
  });

  final String monthKey;
  final double totalDebits;
  final double totalCredits;

  /// Sum of debits that count as spending (Needs + Wants + Savings).
  /// Excludes self-transfers and refunds.
  final double totalSpending;
  final double savingsOutflow;
  final double needsAmount;
  final double wantsAmount;
  final double savingsAmount;

  /// `totalCredits - totalDebits` (may be negative during deficit months).
  final double netCashflow;
  final int transactionCount;
}

/// Ranked spending total for a single [SpendingCategory].
@immutable
class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.bucket,
    required this.totalAmount,
    required this.count,
    required this.sharePct,
  });

  final SpendingCategory category;
  final SpendingBucket bucket;
  final double totalAmount;
  final int count;

  /// Percentage share of total spending (`0..100`, safe against division by 0).
  final double sharePct;
}

/// Explains which denominator was used for the 50/30/20 comparison.
enum PlanDenominatorSource {
  budgetIncome,
  statementIncome,
  totalSpending,
  none,
}

@immutable
class BucketComparison {
  const BucketComparison({
    required this.bucket,
    required this.targetPct,
    required this.targetAmount,
    required this.actualAmount,
    required this.actualPct,
    required this.deltaAmount,
  });

  final SpendingBucket bucket;
  final int targetPct;
  final double targetAmount;
  final double actualAmount;
  final double actualPct;

  /// `actualAmount - targetAmount` (positive = over target, negative = under target).
  final double deltaAmount;
}

/// Actual Needs / Wants / Savings compared against the user's active budget plan
/// (or default 50 / 30 / 20 when no budget income is set).
@immutable
class PlanComparison {
  const PlanComparison({
    required this.denominator,
    required this.denominatorSource,
    required this.needs,
    required this.wants,
    required this.savings,
    required this.isDeficit,
    required this.hasCredits,
    required this.isPartialMonth,
  });

  final double denominator;
  final PlanDenominatorSource denominatorSource;
  final BucketComparison needs;
  final BucketComparison wants;
  final BucketComparison savings;

  /// True when spending exceeds income/credits (never framed as investment advice).
  final bool isDeficit;
  final bool hasCredits;
  final bool isPartialMonth;
}

/// Locale-neutral anomaly reason code so Phase 3 can localize in EN & TA.
enum AnomalyReason {
  aboveCategoryMedian,
  aboveOverallMedian,
}

/// A flagged unusual debit transaction with structured numeric evidence.
@immutable
class AnomalyFlag {
  const AnomalyFlag({
    required this.item,
    required this.reasons,
    this.categoryMultiplier,
    this.categoryMedian,
    this.overallMultiplier,
    this.overallMedian,
  });

  final CategorizedTransaction item;
  final List<AnomalyReason> reasons;
  final double? categoryMultiplier;
  final double? categoryMedian;
  final double? overallMultiplier;
  final double? overallMedian;
}

/// Complete analytics snapshot computed strictly in pure Dart on-device.
@immutable
class SpendingAnalytics {
  const SpendingAnalytics({
    required this.totalDebits,
    required this.totalCredits,
    required this.totalSpending,
    required this.totalSavingsOutflow,
    required this.netCashflow,
    required this.excludedRefundTotal,
    required this.excludedSelfTransferTotal,
    required this.monthlyTrend,
    required this.categoryBreakdown,
    required this.planComparison,
    required this.top5Debits,
    required this.unusualPayments,
    required this.overallDebitMedian,
    required this.totalTransactions,
  });

  final double totalDebits;
  final double totalCredits;
  final double totalSpending;
  final double totalSavingsOutflow;
  final double netCashflow;
  final double excludedRefundTotal;
  final double excludedSelfTransferTotal;
  final List<MonthlySpendingSummary> monthlyTrend;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final PlanComparison planComparison;
  final List<CategorizedTransaction> top5Debits;
  final List<AnomalyFlag> unusualPayments;
  final double overallDebitMedian;
  final int totalTransactions;

  static const SpendingAnalytics empty = SpendingAnalytics(
    totalDebits: 0,
    totalCredits: 0,
    totalSpending: 0,
    totalSavingsOutflow: 0,
    netCashflow: 0,
    excludedRefundTotal: 0,
    excludedSelfTransferTotal: 0,
    monthlyTrend: [],
    categoryBreakdown: [],
    planComparison: PlanComparison(
      denominator: 0,
      denominatorSource: PlanDenominatorSource.none,
      needs: BucketComparison(
        bucket: SpendingBucket.needs,
        targetPct: 50,
        targetAmount: 0,
        actualAmount: 0,
        actualPct: 0,
        deltaAmount: 0,
      ),
      wants: BucketComparison(
        bucket: SpendingBucket.wants,
        targetPct: 30,
        targetAmount: 0,
        actualAmount: 0,
        actualPct: 0,
        deltaAmount: 0,
      ),
      savings: BucketComparison(
        bucket: SpendingBucket.savings,
        targetPct: 20,
        targetAmount: 0,
        actualAmount: 0,
        actualPct: 0,
        deltaAmount: 0,
      ),
      isDeficit: false,
      hasCredits: false,
      isPartialMonth: false,
    ),
    top5Debits: [],
    unusualPayments: [],
    overallDebitMedian: 0,
    totalTransactions: 0,
  );
}

/// Computes totals, monthly trend, category breakdown, 50/30/20 comparison,
/// top 5 debits, and rule-based unusual payments.
///
/// Anomaly rule (locked):
/// - Flag debits `>= 2.5×` their category median (only when that category has
///   `>= 3` debits so tiny categories do not flag themselves), OR
/// - Flag debits `>= 3.0×` the overall spending debit median.
SpendingAnalytics computeSpendingAnalytics(
  List<CategorizedTransaction> allItems, {
  BudgetState? budgetState,
  SpendingCategory? filterCategory,
  SpendingBucket? filterBucket,
}) {
  if (allItems.isEmpty) return SpendingAnalytics.empty;

  final filtered = allItems.where((item) {
    if (filterCategory != null && item.category != filterCategory) return false;
    if (filterBucket != null && item.bucket != filterBucket) return false;
    return true;
  }).toList();

  if (filtered.isEmpty) return SpendingAnalytics.empty;

  var totalDebits = 0.0;
  var totalCredits = 0.0;
  var totalSpending = 0.0;
  var totalSavingsOutflow = 0.0;
  var excludedRefundTotal = 0.0;
  var excludedSelfTransferTotal = 0.0;

  var needsActual = 0.0;
  var wantsActual = 0.0;
  var savingsActual = 0.0;

  final monthGroups = <String, List<CategorizedTransaction>>{};
  final categoryTotals = <SpendingCategory, ({double total, int count, SpendingBucket bucket})>{};
  final spendingDebits = <CategorizedTransaction>[];
  final categoryDebits = <SpendingCategory, List<double>>{};

  for (final item in filtered) {
    final tx = item.transaction;
    final monthKey = _monthKey(tx.date);
    (monthGroups[monthKey] ??= []).add(item);

    if (tx.isDebit) {
      totalDebits += tx.amount;
    } else {
      totalCredits += tx.amount;
    }

    if (item.isRefund) {
      excludedRefundTotal += tx.amount;
      continue;
    }
    if (item.isSelfTransfer) {
      excludedSelfTransferTotal += tx.amount;
      continue;
    }
    if (!item.countsAsSpending) {
      continue;
    }

    totalSpending += tx.amount;
    spendingDebits.add(item);
    (categoryDebits[item.category] ??= []).add(tx.amount);

    switch (item.bucket) {
      case SpendingBucket.needs:
        needsActual += tx.amount;
      case SpendingBucket.wants:
        wantsActual += tx.amount;
      case SpendingBucket.savings:
        savingsActual += tx.amount;
        totalSavingsOutflow += tx.amount;
      case SpendingBucket.income:
      case SpendingBucket.transfer:
        break;
    }

    final prev = categoryTotals[item.category];
    categoryTotals[item.category] = (
      total: (prev?.total ?? 0) + tx.amount,
      count: (prev?.count ?? 0) + 1,
      bucket: item.bucket,
    );
  }

  // Monthly trend sorted oldest -> newest.
  final sortedMonthKeys = monthGroups.keys.toList()..sort();
  final monthlyTrend = <MonthlySpendingSummary>[];
  for (final key in sortedMonthKeys) {
    final group = monthGroups[key]!;
    var mDebits = 0.0;
    var mCredits = 0.0;
    var mSpending = 0.0;
    var mSavings = 0.0;
    var mNeeds = 0.0;
    var mWants = 0.0;

    for (final item in group) {
      if (item.transaction.isDebit) {
        mDebits += item.transaction.amount;
      } else {
        mCredits += item.transaction.amount;
      }
      if (item.countsAsSpending) {
        mSpending += item.transaction.amount;
        if (item.bucket == SpendingBucket.needs) {
          mNeeds += item.transaction.amount;
        } else if (item.bucket == SpendingBucket.wants) {
          mWants += item.transaction.amount;
        } else if (item.bucket == SpendingBucket.savings) {
          mSavings += item.transaction.amount;
        }
      }
    }

    monthlyTrend.add(
      MonthlySpendingSummary(
        monthKey: key,
        totalDebits: mDebits,
        totalCredits: mCredits,
        totalSpending: mSpending,
        savingsOutflow: mSavings,
        needsAmount: mNeeds,
        wantsAmount: mWants,
        savingsAmount: mSavings,
        netCashflow: mCredits - mDebits,
        transactionCount: group.length,
      ),
    );
  }

  // Ranked category breakdown.
  final categoryBreakdown = [
    for (final entry in categoryTotals.entries)
      CategoryBreakdownItem(
        category: entry.key,
        bucket: entry.value.bucket,
        totalAmount: entry.value.total,
        count: entry.value.count,
        sharePct: _safePct(entry.value.total, totalSpending),
      ),
  ]..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

  // Top 5 spending debits.
  final sortedDebits = List<CategorizedTransaction>.from(spendingDebits)
    ..sort((a, b) => b.transaction.amount.compareTo(a.transaction.amount));
  final top5Debits = sortedDebits.take(5).toList();

  // Unusual payment detection (deterministic medians).
  final overallMedian = _median(
    spendingDebits.map((e) => e.transaction.amount).toList(),
  );
  final categoryMedians = <SpendingCategory, double>{
    for (final entry in categoryDebits.entries)
      if (entry.value.length >= 3) entry.key: _median(entry.value),
  };

  final unusualPayments = <AnomalyFlag>[];
  for (final item in sortedDebits) {
    final amount = item.transaction.amount;
    final reasons = <AnomalyReason>[];
    double? catMult;
    double? catMed;
    double? overMult;
    double? overMed;

    final cMed = categoryMedians[item.category];
    if (cMed != null && cMed > 0 && amount >= cMed * 2.5) {
      reasons.add(AnomalyReason.aboveCategoryMedian);
      catMed = cMed;
      catMult = amount / cMed;
    }

    if (overallMedian > 0 &&
        spendingDebits.length >= 3 &&
        amount >= overallMedian * 3.0) {
      reasons.add(AnomalyReason.aboveOverallMedian);
      overMed = overallMedian;
      overMult = amount / overallMedian;
    }

    if (reasons.isNotEmpty) {
      unusualPayments.add(
        AnomalyFlag(
          item: item,
          reasons: reasons,
          categoryMultiplier: catMult,
          categoryMedian: catMed,
          overallMultiplier: overMult,
          overallMedian: overMed,
        ),
      );
    }
  }

  // 50/30/20 comparison.
  final planComparison = _buildPlanComparison(
    needsActual: needsActual,
    wantsActual: wantsActual,
    savingsActual: savingsActual,
    totalSpending: totalSpending,
    totalCredits: totalCredits,
    monthCount: math.max(1, monthlyTrend.length),
    budgetState: budgetState,
  );

  return SpendingAnalytics(
    totalDebits: totalDebits,
    totalCredits: totalCredits,
    totalSpending: totalSpending,
    totalSavingsOutflow: totalSavingsOutflow,
    netCashflow: totalCredits - totalDebits,
    excludedRefundTotal: excludedRefundTotal,
    excludedSelfTransferTotal: excludedSelfTransferTotal,
    monthlyTrend: monthlyTrend,
    categoryBreakdown: categoryBreakdown,
    planComparison: planComparison,
    top5Debits: top5Debits,
    unusualPayments: unusualPayments,
    overallDebitMedian: overallMedian,
    totalTransactions: filtered.length,
  );
}

PlanComparison _buildPlanComparison({
  required double needsActual,
  required double wantsActual,
  required double savingsActual,
  required double totalSpending,
  required double totalCredits,
  required int monthCount,
  BudgetState? budgetState,
}) {
  final needsPctTarget = budgetState?.allocation.isPercentageValid == true
      ? budgetState!.activeNeedsPct
      : 50;
  final wantsPctTarget = budgetState?.allocation.isPercentageValid == true
      ? budgetState!.activeWantsPct
      : 30;
  final savingsPctTarget = budgetState?.allocation.isPercentageValid == true
      ? budgetState!.activeSavingsPct
      : 20;

  double denominator;
  PlanDenominatorSource source;

  // Prefer statement credits when available so multi-month statements scale naturally;
  // fall back to active monthly budget income * monthCount, then totalSpending.
  if (budgetState != null && budgetState.income > 0 && totalCredits <= 0) {
    denominator = budgetState.income.toDouble() * monthCount;
    source = PlanDenominatorSource.budgetIncome;
  } else if (totalCredits > 0) {
    denominator = totalCredits;
    source = PlanDenominatorSource.statementIncome;
  } else if (totalSpending > 0) {
    denominator = totalSpending;
    source = PlanDenominatorSource.totalSpending;
  } else {
    denominator = 0;
    source = PlanDenominatorSource.none;
  }

  BucketComparison buildBucket(
    SpendingBucket bucket,
    int targetPct,
    double actual,
  ) {
    final targetAmt = denominator * (targetPct / 100.0);
    return BucketComparison(
      bucket: bucket,
      targetPct: targetPct,
      targetAmount: targetAmt,
      actualAmount: actual,
      actualPct: _safePct(actual, denominator),
      deltaAmount: actual - targetAmt,
    );
  }

  return PlanComparison(
    denominator: denominator,
    denominatorSource: source,
    needs: buildBucket(SpendingBucket.needs, needsPctTarget, needsActual),
    wants: buildBucket(SpendingBucket.wants, wantsPctTarget, wantsActual),
    savings: buildBucket(
      SpendingBucket.savings,
      savingsPctTarget,
      savingsActual,
    ),
    isDeficit: totalCredits > 0 && totalSpending > totalCredits,
    hasCredits: totalCredits > 0,
    isPartialMonth: totalCredits <= 0 && totalSpending > 0,
  );
}

String _monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

double _safePct(double part, double whole) {
  if (whole <= 0 || part <= 0) return 0;
  final pct = (part / whole) * 100.0;
  if (pct.isNaN || pct.isInfinite) return 0;
  return pct;
}

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = List<double>.from(values)..sort();
  final mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2.0;
}
