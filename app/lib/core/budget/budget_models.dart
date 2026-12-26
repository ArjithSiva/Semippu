import 'package:flutter/foundation.dart';

enum BudgetPreset {
  standard(
    label: '50 / 30 / 20',
    subtitle: 'Balanced default',
    needsPct: 50,
    wantsPct: 30,
    savingsPct: 20,
  ),
  hostelPg(
    label: 'Hostel / PG',
    subtitle: '60 / 25 / 15',
    needsPct: 60,
    wantsPct: 25,
    savingsPct: 15,
  ),
  atHome(
    label: 'At Home / 1st Job',
    subtitle: '30 / 30 / 40',
    needsPct: 30,
    wantsPct: 30,
    savingsPct: 40,
  ),
  custom(
    label: 'Custom',
    subtitle: 'Must total 100%',
    needsPct: 50,
    wantsPct: 30,
    savingsPct: 20,
  );

  const BudgetPreset({
    required this.label,
    required this.subtitle,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
  });

  final String label;
  final String subtitle;
  final int needsPct;
  final int wantsPct;
  final int savingsPct;
}

enum BudgetBucket { needs, wants, savings }

@immutable
class BudgetLineItem {
  const BudgetLineItem({
    required this.id,
    required this.label,
    required this.bucket,
    required this.amount,
  });

  final String id;
  final String label;
  final BudgetBucket bucket;
  final int amount;

  BudgetLineItem copyWith({String? label, int? amount}) {
    return BudgetLineItem(
      id: id,
      label: label ?? this.label,
      bucket: bucket,
      amount: amount ?? this.amount,
    );
  }
}

@immutable
class BudgetAllocationResult {
  const BudgetAllocationResult({
    required this.income,
    required this.fixedBills,
    required this.remainingAfterBills,
    required this.shortfall,
    required this.daysLeftInMonth,
    required this.safeToSpendPerDay,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
    required this.needsAmount,
    required this.wantsAmount,
    required this.savingsAmount,
    required this.percentageSum,
    required this.isPercentageValid,
  });

  final int income;
  final int fixedBills;
  final int remainingAfterBills;
  final int shortfall;
  final int daysLeftInMonth;
  final int safeToSpendPerDay;
  final int needsPct;
  final int wantsPct;
  final int savingsPct;
  final int needsAmount;
  final int wantsAmount;
  final int savingsAmount;
  final int percentageSum;
  final bool isPercentageValid;
}

@immutable
class ImpulseCheckResult {
  const ImpulseCheckResult({
    required this.price,
    required this.hoursOfWork,
    required this.percentOfWants,
  });

  final int price;
  final double? hoursOfWork;
  final double? percentOfWants;
}

@immutable
class EmiTrueCostResult {
  const EmiTrueCostResult({
    required this.stickerPrice,
    required this.monthlyEmi,
    required this.months,
    required this.processingFee,
    required this.totalPaid,
    required this.extraCost,
    required this.percentOfIncomeLocked,
    required this.isValid,
  });

  final int stickerPrice;
  final int monthlyEmi;
  final int months;
  final int processingFee;
  final int totalPaid;
  final int extraCost;
  final double? percentOfIncomeLocked;
  final bool isValid;
}

@immutable
class SinkingFundResult {
  const SinkingFundResult({
    required this.targetAmount,
    required this.monthsAway,
    required this.monthlySetAside,
    required this.isValid,
  });

  final int targetAmount;
  final int monthsAway;
  final int? monthlySetAside;
  final bool isValid;
}

@immutable
class EmergencyBufferResult {
  const EmergencyBufferResult({
    required this.monthlyNeeds,
    required this.targetMonths,
    required this.targetAmount,
    required this.monthlySavings,
    required this.monthsToReach,
  });

  final int monthlyNeeds;
  final int targetMonths;
  final int targetAmount;
  final int monthlySavings;
  final int? monthsToReach;
}
