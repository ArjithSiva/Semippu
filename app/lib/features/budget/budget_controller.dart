import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/budget/budget_math.dart';
import '../../core/budget/budget_models.dart';

class BudgetState {
  const BudgetState({
    required this.income,
    required this.fixedBills,
    required this.daysLeftInMonth,
    required this.preset,
    required this.customNeedsPct,
    required this.customWantsPct,
    required this.customSavingsPct,
    required this.lineItems,
    required this.impulsePrice,
    required this.hourlyRate,
    required this.emiStickerPrice,
    required this.emiMonthlyAmount,
    required this.emiMonths,
    required this.emiProcessingFee,
    required this.sinkingTarget,
    required this.sinkingMonths,
    required this.bufferMonths,
  });

  final int income;
  final int fixedBills;
  final int daysLeftInMonth;
  final BudgetPreset preset;
  final int customNeedsPct;
  final int customWantsPct;
  final int customSavingsPct;
  final List<BudgetLineItem> lineItems;

  // Compact tools
  final int impulsePrice;
  final double hourlyRate;
  final int emiStickerPrice;
  final int emiMonthlyAmount;
  final int emiMonths;
  final int emiProcessingFee;
  final int sinkingTarget;
  final int sinkingMonths;
  final int bufferMonths; // 3 or 6

  int get activeNeedsPct =>
      preset == BudgetPreset.custom ? customNeedsPct : preset.needsPct;
  int get activeWantsPct =>
      preset == BudgetPreset.custom ? customWantsPct : preset.wantsPct;
  int get activeSavingsPct =>
      preset == BudgetPreset.custom ? customSavingsPct : preset.savingsPct;

  BudgetAllocationResult get allocation => computeBudgetAllocation(
    income: income,
    fixedBills: fixedBills,
    daysLeftInMonth: daysLeftInMonth,
    needsPct: activeNeedsPct,
    wantsPct: activeWantsPct,
    savingsPct: activeSavingsPct,
  );

  ImpulseCheckResult get impulseResult => computeImpulseCheck(
    price: impulsePrice,
    hourlyRate: hourlyRate,
    monthlyWantsBudget: allocation.wantsAmount,
  );

  EmiTrueCostResult get emiResult => computeEmiTrueCost(
    stickerPrice: emiStickerPrice,
    monthlyEmi: emiMonthlyAmount,
    months: emiMonths,
    processingFee: emiProcessingFee,
    monthlyIncome: income,
  );

  SinkingFundResult get sinkingResult => computeSinkingFund(
    targetAmount: sinkingTarget,
    monthsAway: sinkingMonths,
  );

  EmergencyBufferResult get bufferResult => computeEmergencyBuffer(
    monthlyNeeds: allocation.needsAmount,
    targetMonths: bufferMonths,
    monthlySavings: allocation.savingsAmount,
  );

  factory BudgetState.initial({DateTime? now}) {
    final days = daysLeftInMonthFrom(now ?? DateTime.now());
    return BudgetState(
      income: 12000,
      fixedBills: 4500,
      daysLeftInMonth: days,
      preset: BudgetPreset.standard,
      customNeedsPct: 50,
      customWantsPct: 30,
      customSavingsPct: 20,
      lineItems: const [
        BudgetLineItem(
          id: 'rent',
          label: 'Hostel / Room / Rent',
          bucket: BudgetBucket.needs,
          amount: 3500,
        ),
        BudgetLineItem(
          id: 'food',
          label: 'Mess / Groceries',
          bucket: BudgetBucket.needs,
          amount: 2000,
        ),
        BudgetLineItem(
          id: 'commute',
          label: 'Bus / Metro Pass',
          bucket: BudgetBucket.needs,
          amount: 500,
        ),
        BudgetLineItem(
          id: 'eatout',
          label: 'Tea / Eating Out',
          bucket: BudgetBucket.wants,
          amount: 1500,
        ),
        BudgetLineItem(
          id: 'recharge',
          label: 'Phone / Data / Subs',
          bucket: BudgetBucket.wants,
          amount: 600,
        ),
        BudgetLineItem(
          id: 'buffer',
          label: 'Emergency Buffer',
          bucket: BudgetBucket.savings,
          amount: 2400,
        ),
      ],
      impulsePrice: 1200,
      hourlyRate: 150,
      emiStickerPrice: 18000,
      emiMonthlyAmount: 1800,
      emiMonths: 12,
      emiProcessingFee: 499,
      sinkingTarget: 6000,
      sinkingMonths: 6,
      bufferMonths: 3,
    );
  }

  BudgetState copyWith({
    int? income,
    int? fixedBills,
    int? daysLeftInMonth,
    BudgetPreset? preset,
    int? customNeedsPct,
    int? customWantsPct,
    int? customSavingsPct,
    List<BudgetLineItem>? lineItems,
    int? impulsePrice,
    double? hourlyRate,
    int? emiStickerPrice,
    int? emiMonthlyAmount,
    int? emiMonths,
    int? emiProcessingFee,
    int? sinkingTarget,
    int? sinkingMonths,
    int? bufferMonths,
  }) {
    return BudgetState(
      income: income ?? this.income,
      fixedBills: fixedBills ?? this.fixedBills,
      daysLeftInMonth: daysLeftInMonth ?? this.daysLeftInMonth,
      preset: preset ?? this.preset,
      customNeedsPct: customNeedsPct ?? this.customNeedsPct,
      customWantsPct: customWantsPct ?? this.customWantsPct,
      customSavingsPct: customSavingsPct ?? this.customSavingsPct,
      lineItems: lineItems ?? this.lineItems,
      impulsePrice: impulsePrice ?? this.impulsePrice,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      emiStickerPrice: emiStickerPrice ?? this.emiStickerPrice,
      emiMonthlyAmount: emiMonthlyAmount ?? this.emiMonthlyAmount,
      emiMonths: emiMonths ?? this.emiMonths,
      emiProcessingFee: emiProcessingFee ?? this.emiProcessingFee,
      sinkingTarget: sinkingTarget ?? this.sinkingTarget,
      sinkingMonths: sinkingMonths ?? this.sinkingMonths,
      bufferMonths: bufferMonths ?? this.bufferMonths,
    );
  }
}

/// Stateless in-memory Riverpod 3.x [Notifier] for Phase 1 budget calculations.
class BudgetNotifier extends Notifier<BudgetState> {
  @override
  BudgetState build() => BudgetState.initial();

  void reset() => state = BudgetState.initial();

  void setIncome(int value) => state = state.copyWith(income: value < 0 ? 0 : value);

  void setFixedBills(int value) =>
      state = state.copyWith(fixedBills: value < 0 ? 0 : value);

  void setPreset(BudgetPreset preset) {
    if (preset == BudgetPreset.custom) {
      state = state.copyWith(
        preset: preset,
        customNeedsPct: state.activeNeedsPct,
        customWantsPct: state.activeWantsPct,
        customSavingsPct: state.activeSavingsPct,
      );
      return;
    }
    state = state.copyWith(
      preset: preset,
      customNeedsPct: preset.needsPct,
      customWantsPct: preset.wantsPct,
      customSavingsPct: preset.savingsPct,
    );
  }

  void setCustomPercentages({int? needs, int? wants, int? savings}) {
    state = state.copyWith(
      preset: BudgetPreset.custom,
      customNeedsPct: needs ?? state.customNeedsPct,
      customWantsPct: wants ?? state.customWantsPct,
      customSavingsPct: savings ?? state.customSavingsPct,
    );
  }

  void updateLineItem(String id, int amount) {
    final safe = amount < 0 ? 0 : amount;
    final updated = [
      for (final item in state.lineItems)
        if (item.id == id) item.copyWith(amount: safe) else item,
    ];
    state = state.copyWith(lineItems: updated);
  }

  void setImpulse({int? price, double? hourlyRate}) {
    state = state.copyWith(
      impulsePrice: price ?? state.impulsePrice,
      hourlyRate: hourlyRate ?? state.hourlyRate,
    );
  }

  void setEmi({int? sticker, int? emi, int? months, int? fee}) {
    state = state.copyWith(
      emiStickerPrice: sticker ?? state.emiStickerPrice,
      emiMonthlyAmount: emi ?? state.emiMonthlyAmount,
      emiMonths: months ?? state.emiMonths,
      emiProcessingFee: fee ?? state.emiProcessingFee,
    );
  }

  void setSinkingFund({int? target, int? months}) {
    state = state.copyWith(
      sinkingTarget: target ?? state.sinkingTarget,
      sinkingMonths: months ?? state.sinkingMonths,
    );
  }

  void setBufferMonths(int months) =>
      state = state.copyWith(bufferMonths: months == 6 ? 6 : 3);
}

final budgetProvider = NotifierProvider<BudgetNotifier, BudgetState>(
  BudgetNotifier.new,
);
