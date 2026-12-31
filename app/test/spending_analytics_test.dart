import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semippu/core/spending/categorizer.dart';
import 'package:semippu/core/spending/csv_parser.dart';
import 'package:semippu/core/spending/spending_analytics.dart';
import 'package:semippu/core/spending/spending_models.dart';
import 'package:semippu/features/budget/budget_controller.dart';
import 'package:semippu/features/spending/spending_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

StatementTransaction _tx({
  required String id,
  required DateTime date,
  required String description,
  required double amount,
  bool isDebit = true,
  String? merchantHint,
}) {
  return StatementTransaction(
    id: id,
    date: date,
    description: description,
    amount: amount,
    isDebit: isDebit,
    rawRowIndex: 1,
    merchantHint: merchantHint,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('categorizer', () {
    test('normalizes UPI/POS narrations and strips UTR & handles', () {
      expect(
        normalizeMerchantKey('UPI/DR/2026101106/SWIGGY/YESB/swiggy@ybl'),
        'SWIGGY',
      );
      expect(
        normalizeMerchantKey('UPI-ZOMATO-zomato@okhdfcbank-9988776655'),
        'ZOMATO',
      );
      expect(
        normalizeMerchantKey('POS 1234XX5678 DMART CHENNAI'),
        'DMART CHENNAI',
      );
    });

    test('maps Indian student categories, RD savings, refunds, self-transfers, and ATM', () {
      final cases = <(String, bool, SpendingCategory, SpendingBucket)>[
        ('UPI/DR/123456/HOSTEL RENT/ICIC/hostel@icici', true, SpendingCategory.hostelRent, SpendingBucket.needs),
        ('UPI/DR/123456/MESS FEES/SBIN/mess@sbi', true, SpendingCategory.messGroceries, SpendingBucket.needs),
        ('UPI/DR/123456/CMRL METRO PASS/HDFC/cmrl@hdfc', true, SpendingCategory.commute, SpendingBucket.needs),
        ('UPI/DR/123456/JIO RECHARGE/ICIC/jio@icici', true, SpendingCategory.utilitiesRecharge, SpendingBucket.needs),
        ('UPI/DR/123456/COLLEGE BOOK STORE/SBIN/books@sbi', true, SpendingCategory.education, SpendingBucket.needs),
        ('UPI/DR/123456/PHARMACY MEDPLUS/HDFC/medplus@hdfc', true, SpendingCategory.healthPharmacy, SpendingBucket.needs),
        ('UPI/DR/123456/SWIGGY/YESB/swiggy@ybl', true, SpendingCategory.foodCafes, SpendingBucket.wants),
        ('UPI/DR/123456/AMAZON INDIA/ICIC/amazon@icici', true, SpendingCategory.shopping, SpendingBucket.wants),
        ('UPI/DR/123456/SPOTIFY INDIA/AXIS/spotify@axl', true, SpendingCategory.entertainmentSubs, SpendingBucket.wants),
        ('UPI/DR/123456/SELF TRANSFER RD/SBIN/self@sbi', true, SpendingCategory.savingsTransfer, SpendingBucket.savings),
        ('UPI/DR/123456/SELF TRANSFER/SBIN/self@sbi', true, SpendingCategory.selfTransfer, SpendingBucket.transfer),
        ('ATM WDL 1234XX5678 CHENNAI', true, SpendingCategory.cashAtm, SpendingBucket.needs),
        ('UPI/CR/123456/AMAZON REFUND/ICIC/amazon@icici', false, SpendingCategory.refund, SpendingBucket.income),
        ('NEFT/ALLOWANCE/FAMILY TRANSFER', false, SpendingCategory.incomeAllowance, SpendingBucket.income),
        ('UPI/DR/123456/RANDOM PERSON/YESB/person@ybl', true, SpendingCategory.other, SpendingBucket.wants),
      ];

      for (var i = 0; i < cases.length; i++) {
        final (desc, isDebit, expectedCat, expectedBucket) = cases[i];
        final cat = categorizeTransaction(
          _tx(id: 'c$i', date: DateTime(2026, 11, 1), description: desc, amount: 100, isDebit: isDebit),
        );
        expect(cat.category, expectedCat, reason: 'desc=$desc');
        expect(cat.bucket, expectedBucket, reason: 'desc=$desc');
      }
    });

    test('ATM withdrawal counts as spending while refund and self-transfer do not', () {
      final items = categorizeAll([
        _tx(id: '1', date: DateTime(2026, 11, 1), description: 'ATM WDL 1234', amount: 1000),
        _tx(id: '2', date: DateTime(2026, 11, 2), description: 'SELF TRANSFER OWN ACCOUNT', amount: 2500),
        _tx(id: '3', date: DateTime(2026, 11, 3), description: 'AMAZON REFUND', amount: 500, isDebit: false),
        _tx(id: '4', date: DateTime(2026, 11, 4), description: 'STIPEND CREDIT', amount: 10000, isDebit: false),
      ]);

      final analytics = computeSpendingAnalytics(items);
      expect(analytics.totalDebits, 3500);
      expect(analytics.totalSpending, 1000);
      expect(analytics.excludedSelfTransferTotal, 2500);
      expect(analytics.excludedRefundTotal, 500);
      expect(analytics.totalCredits, 10500);
    });

    test('supports per-transaction override and merchant rule precedence', () {
      final t1 = _tx(id: 't1', date: DateTime(2026, 11, 1), description: 'UPI/DR/111111/RANDOM CAFE/YESB/cafe@ybl', amount: 120);
      final t2 = _tx(id: 't2', date: DateTime(2026, 11, 2), description: 'UPI/DR/222222/RANDOM CAFE/YESB/cafe@ybl', amount: 150);

      final result = categorizeAll(
        [t1, t2],
        merchantRules: {'RANDOM CAFE': SpendingCategory.foodCafes},
        txOverrides: {'t1': SpendingCategory.education},
      );

      expect(result[0].category, SpendingCategory.education);
      expect(result[0].isUserOverride, isTrue);
      expect(result[1].category, SpendingCategory.foodCafes);
      expect(result[1].isMerchantRule, isTrue);
    });
  });

  group('spending analytics edge cases', () {
    test('handles 0 credits, debits > credits, 0 savings, and partial month without NaN/Infinity', () {
      final items = categorizeAll([
        _tx(id: '1', date: DateTime(2026, 12, 1), description: 'HOSTEL RENT', amount: 4000),
        _tx(id: '2', date: DateTime(2026, 12, 2), description: 'SWIGGY', amount: 500),
      ]);

      final noBudget = computeSpendingAnalytics(items);
      expect(noBudget.planComparison.denominatorSource, PlanDenominatorSource.totalSpending);
      expect(noBudget.planComparison.isPartialMonth, isTrue);
      expect(noBudget.planComparison.savings.actualAmount, 0);
      expect(noBudget.planComparison.needs.actualPct.isNaN, isFalse);
      expect(noBudget.planComparison.needs.actualPct.isInfinite, isFalse);

      // With active budget income when credits are 0
      final budget = BudgetState.initial(now: DateTime(2026, 12, 1));
      final withBudget = computeSpendingAnalytics(items, budgetState: budget);
      expect(withBudget.planComparison.denominatorSource, PlanDenominatorSource.budgetIncome);
      expect(withBudget.planComparison.denominator, budget.income.toDouble());

      // Deficit case: credits > 0 but spending > credits
      final deficit = computeSpendingAnalytics(
        categorizeAll([
          _tx(id: 'a', date: DateTime(2026, 12, 1), description: 'ALLOWANCE', amount: 2000, isDebit: false),
          _tx(id: 'b', date: DateTime(2026, 12, 2), description: 'HOSTEL RENT', amount: 5000),
        ]),
      );
      expect(deficit.planComparison.isDeficit, isTrue);
      expect(deficit.netCashflow, -3000);
    });

    test('anomaly detection skips categories with < 3 debits and handles zero variance / single row', () {
      // Single row CSV
      final single = computeSpendingAnalytics(
        categorizeAll([
          _tx(id: 's1', date: DateTime(2026, 12, 1), description: 'SWIGGY', amount: 300),
        ]),
      );
      expect(single.unusualPayments, isEmpty);
      expect(single.top5Debits.length, 1);

      // Identical amounts (zero variance)
      final flat = computeSpendingAnalytics(
        categorizeAll([
          _tx(id: 'f1', date: DateTime(2026, 12, 1), description: 'TEA KADAI', amount: 100),
          _tx(id: 'f2', date: DateTime(2026, 12, 2), description: 'TEA KADAI', amount: 100),
          _tx(id: 'f3', date: DateTime(2026, 12, 3), description: 'TEA KADAI', amount: 100),
        ]),
      );
      expect(flat.unusualPayments, isEmpty);

      // Category with only 2 debits does not trigger category-median flag
      final twoInCat = computeSpendingAnalytics(
        categorizeAll([
          _tx(id: 't1', date: DateTime(2026, 12, 1), description: 'AMAZON', amount: 200),
          _tx(id: 't2', date: DateTime(2026, 12, 2), description: 'AMAZON', amount: 520), // 2.6x but only 2 items
        ]),
      );
      expect(twoInCat.unusualPayments, isEmpty);

      // Category with >= 3 debits triggers >= 2.5x category median
      final spiked = computeSpendingAnalytics(
        categorizeAll([
          _tx(id: 'p1', date: DateTime(2026, 12, 1), description: 'SWIGGY', amount: 200),
          _tx(id: 'p2', date: DateTime(2026, 12, 2), description: 'ZOMATO', amount: 200),
          _tx(id: 'p3', date: DateTime(2026, 12, 3), description: 'TEA KADAI', amount: 200),
          _tx(id: 'p4', date: DateTime(2026, 12, 4), description: 'SWIGGY', amount: 600), // 3.0x category & overall
        ]),
      );
      expect(spiked.unusualPayments.length, 1);
      expect(
        spiked.unusualPayments.first.reasons,
        containsAll([
          AnomalyReason.aboveCategoryMedian,
          AnomalyReason.aboveOverallMedian,
        ]),
      );
    });
  });

  group('SpendingNotifier Option 1 persistence', () {
    test('stays strictly in-memory by default (zero SharedPreferences writes)', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(spendingProvider.notifier);
      final ok = await notifier.importCsvText(
        'Date,Description,Amount\n01/12/2026,UPI/DR/123456/SWIGGY/YESB/swiggy@ybl,350',
      );
      expect(ok, isTrue);

      final prefs = await SharedPreferences.getInstance();
      for (final key in allSpendingStorageKeys) {
        expect(prefs.containsKey(key), isFalse, reason: 'key=$key should not be written');
      }
    });

    test('saves on opt-in, restores in new container, wipes on toggle-off & deleteAllData', () async {
      final c1 = ProviderContainer();
      final n1 = c1.read(spendingProvider.notifier);

      await n1.importCsvText(
        'Date,Description,Amount\n01/12/2026,UPI/DR/123456/CUSTOM SHOP/YESB/shop@ybl,500',
        sourceName: 'demo.csv',
      );
      final txId = c1.read(spendingProvider).transactions.first.id;
      await n1.setTransactionCategory(
        txId,
        SpendingCategory.education,
        applyToMerchant: true,
      );
      await n1.setRememberOnDevice(true);
      c1.dispose();

      // New container restores from local storage
      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      c2.read(spendingProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final restored = c2.read(spendingProvider);
      expect(restored.rememberOnDevice, isTrue);
      expect(restored.transactions.length, 1);
      expect(restored.categorized.first.category, SpendingCategory.education);
      expect(restored.categorized.first.isMerchantRule, isTrue);

      // Re-importing replaces dataset (no double-counting) while preserving merchant rule
      final okReimport = await c2.read(spendingProvider.notifier).importCsvText(
        'Date,Description,Amount\n05/12/2026,UPI/DR/999999/CUSTOM SHOP/YESB/shop@ybl,250',
      );
      expect(okReimport, isTrue);
      expect(c2.read(spendingProvider).transactions.length, 1);
      expect(c2.read(spendingProvider).categorized.first.category, SpendingCategory.education);

      // Toggle OFF wipes all stored keys immediately
      await c2.read(spendingProvider.notifier).setRememberOnDevice(false);
      final prefs = await SharedPreferences.getInstance();
      for (final key in allSpendingStorageKeys) {
        expect(prefs.containsKey(key), isFalse, reason: 'key=$key should be wiped on toggle off');
      }

      // Re-enable then deleteAllData wipes memory AND storage
      await c2.read(spendingProvider.notifier).setRememberOnDevice(true);
      await c2.read(spendingProvider.notifier).deleteAllData();
      expect(c2.read(spendingProvider).hasData, isFalse);
      expect(c2.read(spendingProvider).merchantRules, isEmpty);
      expect(c2.read(spendingProvider).rememberOnDevice, isFalse);
      for (final key in allSpendingStorageKeys) {
        expect(prefs.containsKey(key), isFalse, reason: 'key=$key should be wiped on deleteAllData');
      }
    });
  });

  group('end-to-end sample_statement.csv', () {
    test('produces exact totals, 3 monthly buckets, and flags laptop repair anomaly', () {
      final file = File('assets/sample_data/sample_statement.csv');
      final text = decodeStatementBytes(file.readAsBytesSync(), fileName: 'sample_statement.csv');
      final table = parseCsvStatement(text, sourceName: 'sample_statement.csv');
      final result = extractTransactions(table, suggestColumnMapping(table)!);
      final categorized = categorizeAll(result.transactions);
      final analytics = computeSpendingAnalytics(categorized);

      expect(analytics.totalDebits, closeTo(35931.0, 0.01));
      expect(analytics.totalCredits, closeTo(36299.0, 0.01));
      expect(analytics.totalSpending, closeTo(35931.0, 0.01));
      expect(analytics.excludedRefundTotal, closeTo(299.0, 0.01));
      expect(analytics.excludedSelfTransferTotal, closeTo(0.0, 0.01));
      expect(analytics.totalSavingsOutflow, closeTo(5900.0, 0.01)); // 2000 + 1500 + 2400 RD
      expect(analytics.monthlyTrend.map((m) => m.monthKey).toList(), [
        '2026-10',
        '2026-11',
        '2026-12',
      ]);
      expect(analytics.top5Debits.first.transaction.amount, 4200.0);
      expect(
        analytics.unusualPayments.any(
          (f) => f.item.transaction.description.contains('LAPTOP REPAIR'),
        ),
        isTrue,
      );

      final shareSum = analytics.categoryBreakdown.fold<double>(0, (s, c) => s + c.sharePct);
      expect(shareSum, closeTo(100.0, 0.01));
    });
  });
}
