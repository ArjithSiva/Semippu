import 'package:flutter_test/flutter_test.dart';
import 'package:semippu/core/budget/budget_math.dart';

void main() {
  group('computeBudgetAllocation', () {
    test('50/30/20 sums exactly to income with even numbers', () {
      final r = computeBudgetAllocation(
        income: 10000,
        fixedBills: 4000,
        daysLeftInMonth: 15,
        needsPct: 50,
        wantsPct: 30,
        savingsPct: 20,
      );
      expect(r.isPercentageValid, isTrue);
      expect(r.needsAmount, 5000);
      expect(r.wantsAmount, 3000);
      expect(r.savingsAmount, 2000);
      expect(r.needsAmount + r.wantsAmount + r.savingsAmount, 10000);
      expect(r.remainingAfterBills, 6000);
      expect(r.shortfall, 0);
      expect(r.safeToSpendPerDay, 400);
    });

    test('largest-remainder rounding sums exactly on odd rupee income', () {
      final r = computeBudgetAllocation(
        income: 9999,
        fixedBills: 0,
        daysLeftInMonth: 10,
        needsPct: 33,
        wantsPct: 33,
        savingsPct: 34,
      );
      expect(r.isPercentageValid, isTrue);
      expect(r.needsAmount + r.wantsAmount + r.savingsAmount, 9999);
    });

    test('handles zero income cleanly', () {
      final r = computeBudgetAllocation(
        income: 0,
        fixedBills: 500,
        daysLeftInMonth: 10,
        needsPct: 50,
        wantsPct: 30,
        savingsPct: 20,
      );
      expect(r.needsAmount, 0);
      expect(r.wantsAmount, 0);
      expect(r.savingsAmount, 0);
      expect(r.safeToSpendPerDay, 0);
      expect(r.shortfall, 500);
    });

    test('guards negative inputs and zero days left', () {
      final r = computeBudgetAllocation(
        income: -100,
        fixedBills: -50,
        daysLeftInMonth: 0,
        needsPct: 50,
        wantsPct: 30,
        savingsPct: 20,
      );
      expect(r.income, 0);
      expect(r.fixedBills, 0);
      expect(r.daysLeftInMonth, 1);
      expect(r.safeToSpendPerDay, 0);
    });

    test('flags custom percentages that do not sum to 100', () {
      final r = computeBudgetAllocation(
        income: 10000,
        fixedBills: 0,
        daysLeftInMonth: 10,
        needsPct: 50,
        wantsPct: 30,
        savingsPct: 10,
      );
      expect(r.isPercentageValid, isFalse);
      expect(r.percentageSum, 90);
      expect(r.needsAmount, 0);
    });
  });

  group('daysLeftInMonthFrom', () {
    test('last day of month returns 1 day left', () {
      expect(daysLeftInMonthFrom(DateTime(2026, 12, 31)), 1);
    });

    test('first day of February 2026 returns 28', () {
      expect(daysLeftInMonthFrom(DateTime(2026, 2, 1)), 28);
    });
  });

  group('computeImpulseCheck', () {
    test('calculates hours of work and % of wants', () {
      final r = computeImpulseCheck(
        price: 1200,
        hourlyRate: 150,
        monthlyWantsBudget: 2400,
      );
      expect(r.hoursOfWork, 8.0);
      expect(r.percentOfWants, 50.0);
    });

    test('guards zero hourly rate and zero wants budget', () {
      final r = computeImpulseCheck(
        price: 500,
        hourlyRate: 0,
        monthlyWantsBudget: 0,
      );
      expect(r.hoursOfWork, isNull);
      expect(r.percentOfWants, isNull);
    });
  });

  group('computeEmiTrueCost', () {
    test('calculates total paid, extra cost, and % income locked', () {
      final r = computeEmiTrueCost(
        stickerPrice: 20000,
        monthlyEmi: 2000,
        months: 12,
        processingFee: 600,
        monthlyIncome: 20000,
      );
      expect(r.isValid, isTrue);
      expect(r.totalPaid, 24600);
      expect(r.extraCost, 4600);
      expect(r.percentOfIncomeLocked, 10.0);
    });

    test('guards 0 months against invalid tenure', () {
      final r = computeEmiTrueCost(
        stickerPrice: 10000,
        monthlyEmi: 1000,
        months: 0,
        processingFee: 199,
        monthlyIncome: 15000,
      );
      expect(r.isValid, isFalse);
    });
  });

  group('computeSinkingFund', () {
    test('rounds monthly set-aside up cleanly', () {
      final r = computeSinkingFund(targetAmount: 10000, monthsAway: 3);
      expect(r.isValid, isTrue);
      expect(r.monthlySetAside, 3334);
    });

    test('guards 0 months away', () {
      final r = computeSinkingFund(targetAmount: 5000, monthsAway: 0);
      expect(r.isValid, isFalse);
      expect(r.monthlySetAside, isNull);
    });
  });

  group('computeEmergencyBuffer', () {
    test('targets Needs only for 3 and 6 months', () {
      final r3 = computeEmergencyBuffer(
        monthlyNeeds: 6000,
        targetMonths: 3,
        monthlySavings: 2000,
      );
      expect(r3.targetAmount, 18000);
      expect(r3.monthsToReach, 9);

      final r6 = computeEmergencyBuffer(
        monthlyNeeds: 6000,
        targetMonths: 6,
        monthlySavings: 2500,
      );
      expect(r6.targetAmount, 36000);
      expect(r6.monthsToReach, 15);
    });

    test('guards 0 monthly savings', () {
      final r = computeEmergencyBuffer(
        monthlyNeeds: 5000,
        targetMonths: 3,
        monthlySavings: 0,
      );
      expect(r.targetAmount, 15000);
      expect(r.monthsToReach, isNull);
    });
  });

  test('formatInr formats Indian grouping', () {
    expect(formatInr(125000), '₹1,25,000');
    expect(formatInr(8000), '₹8,000');
  });
}
