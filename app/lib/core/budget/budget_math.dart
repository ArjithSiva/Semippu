import 'package:intl/intl.dart';

import 'budget_models.dart';

final NumberFormat _inrFormatter = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

/// Formats integer rupee amounts using Indian digit grouping (e.g. ₹1,25,000).
String formatInr(int amount) => _inrFormatter.format(amount);

/// Clamps negative inputs cleanly to zero.
int _nonNegative(int value) => value < 0 ? 0 : value;

double _nonNegativeDouble(double value) => value < 0 ? 0 : value;

/// Computes exact integer bucket amounts summing to [income] using
/// largest-remainder rounding when percentages total 100.
/// Also computes remaining balance after fixed bills and "Safe to spend today".
BudgetAllocationResult computeBudgetAllocation({
  required int income,
  required int fixedBills,
  required int daysLeftInMonth,
  required int needsPct,
  required int wantsPct,
  required int savingsPct,
}) {
  final safeIncome = _nonNegative(income);
  final safeBills = _nonNegative(fixedBills);
  final safeDays = daysLeftInMonth <= 0 ? 1 : daysLeftInMonth;

  final safeNeedsPct = _nonNegative(needsPct);
  final safeWantsPct = _nonNegative(wantsPct);
  final safeSavingsPct = _nonNegative(savingsPct);
  final pctSum = safeNeedsPct + safeWantsPct + safeSavingsPct;
  final pctValid = pctSum == 100;

  final rawRemaining = safeIncome - safeBills;
  final remaining = rawRemaining > 0 ? rawRemaining : 0;
  final shortfall = rawRemaining < 0 ? -rawRemaining : 0;
  final perDay = remaining ~/ safeDays;

  if (!pctValid || safeIncome == 0) {
    return BudgetAllocationResult(
      income: safeIncome,
      fixedBills: safeBills,
      remainingAfterBills: remaining,
      shortfall: shortfall,
      daysLeftInMonth: safeDays,
      safeToSpendPerDay: perDay,
      needsPct: safeNeedsPct,
      wantsPct: safeWantsPct,
      savingsPct: safeSavingsPct,
      needsAmount: 0,
      wantsAmount: 0,
      savingsAmount: 0,
      percentageSum: pctSum,
      isPercentageValid: pctValid,
    );
  }

  // Largest-remainder rounding guarantees needs + wants + savings == safeIncome.
  final exact = [
    safeIncome * safeNeedsPct / 100.0,
    safeIncome * safeWantsPct / 100.0,
    safeIncome * safeSavingsPct / 100.0,
  ];
  final floors = [
    exact[0].floor(),
    exact[1].floor(),
    exact[2].floor(),
  ];
  var remainder = safeIncome - (floors[0] + floors[1] + floors[2]);

  final order = [0, 1, 2]..sort(
      (a, b) => (exact[b] - floors[b]).compareTo(exact[a] - floors[a]),
    );

  for (var i = 0; i < remainder; i++) {
    floors[order[i]] += 1;
  }

  return BudgetAllocationResult(
    income: safeIncome,
    fixedBills: safeBills,
    remainingAfterBills: remaining,
    shortfall: shortfall,
    daysLeftInMonth: safeDays,
    safeToSpendPerDay: perDay,
    needsPct: safeNeedsPct,
    wantsPct: safeWantsPct,
    savingsPct: safeSavingsPct,
    needsAmount: floors[0],
    wantsAmount: floors[1],
    savingsAmount: floors[2],
    percentageSum: pctSum,
    isPercentageValid: true,
  );
}

/// Computes remaining calendar days in the month including [date].
int daysLeftInMonthFrom(DateTime date) {
  final lastDay = DateTime(date.year, date.month + 1, 0).day;
  final left = lastDay - date.day + 1;
  return left < 1 ? 1 : left;
}

/// Impulse Check: converts an item price into hours of work and % of Wants.
ImpulseCheckResult computeImpulseCheck({
  required int price,
  required double hourlyRate,
  required int monthlyWantsBudget,
}) {
  final safePrice = _nonNegative(price);
  final safeHourly = _nonNegativeDouble(hourlyRate);
  final safeWants = _nonNegative(monthlyWantsBudget);

  final hours = safeHourly > 0 ? safePrice / safeHourly : null;
  final pctOfWants = safeWants > 0 ? (safePrice / safeWants) * 100.0 : null;

  return ImpulseCheckResult(
    price: safePrice,
    hoursOfWork: hours,
    percentOfWants: pctOfWants,
  );
}

/// EMI / Fee True-Cost Calculator: compares sticker price against total paid
/// including monthly EMIs and upfront processing fee / GST.
EmiTrueCostResult computeEmiTrueCost({
  required int stickerPrice,
  required int monthlyEmi,
  required int months,
  required int processingFee,
  required int monthlyIncome,
}) {
  final safeSticker = _nonNegative(stickerPrice);
  final safeEmi = _nonNegative(monthlyEmi);
  final safeMonths = _nonNegative(months);
  final safeFee = _nonNegative(processingFee);
  final safeIncome = _nonNegative(monthlyIncome);

  if (safeMonths == 0) {
    return EmiTrueCostResult(
      stickerPrice: safeSticker,
      monthlyEmi: safeEmi,
      months: 0,
      processingFee: safeFee,
      totalPaid: safeFee,
      extraCost: safeFee - safeSticker,
      percentOfIncomeLocked: safeIncome > 0
          ? (safeEmi / safeIncome) * 100.0
          : null,
      isValid: false,
    );
  }

  final totalPaid = (safeEmi * safeMonths) + safeFee;
  final extraCost = totalPaid - safeSticker;
  final pctLocked = safeIncome > 0 ? (safeEmi / safeIncome) * 100.0 : null;

  return EmiTrueCostResult(
    stickerPrice: safeSticker,
    monthlyEmi: safeEmi,
    months: safeMonths,
    processingFee: safeFee,
    totalPaid: totalPaid,
    extraCost: extraCost,
    percentOfIncomeLocked: pctLocked,
    isValid: true,
  );
}

/// Mini Sinking Fund: irregular/annual expense ÷ months away (rounded up).
SinkingFundResult computeSinkingFund({
  required int targetAmount,
  required int monthsAway,
}) {
  final safeTarget = _nonNegative(targetAmount);
  final safeMonths = _nonNegative(monthsAway);

  if (safeMonths == 0) {
    return SinkingFundResult(
      targetAmount: safeTarget,
      monthsAway: 0,
      monthlySetAside: null,
      isValid: false,
    );
  }

  final monthly = (safeTarget / safeMonths).ceil();
  return SinkingFundResult(
    targetAmount: safeTarget,
    monthsAway: safeMonths,
    monthlySetAside: monthly,
    isValid: true,
  );
}

/// Emergency Buffer Target: 3- or 6-month target based on NEEDS ONLY.
/// Pure math, zero investment product advice.
EmergencyBufferResult computeEmergencyBuffer({
  required int monthlyNeeds,
  required int targetMonths,
  required int monthlySavings,
}) {
  final safeNeeds = _nonNegative(monthlyNeeds);
  final safeMonths = targetMonths == 6 ? 6 : 3;
  final safeSavings = _nonNegative(monthlySavings);
  final target = safeNeeds * safeMonths;

  final monthsToReach = target == 0
      ? 0
      : (safeSavings > 0 ? (target / safeSavings).ceil() : null);

  return EmergencyBufferResult(
    monthlyNeeds: safeNeeds,
    targetMonths: safeMonths,
    targetAmount: target,
    monthlySavings: safeSavings,
    monthsToReach: monthsToReach,
  );
}
