import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/spending/categorizer.dart';
import '../../core/spending/csv_parser.dart';
import '../../core/spending/spending_analytics.dart';
import '../../core/spending/spending_models.dart';
import '../budget/budget_controller.dart';

/// SharedPreferences keys for opt-in Option 1 local-only persistence.
/// Never stores raw CSV bytes, account numbers, or sends anything off-device.
const String _kRememberKey = 'semippu_spending_remember';
const String _kDatasetKey = 'semippu_spending_dataset';
const String _kTxOverridesKey = 'semippu_spending_overrides';
const String _kMerchantRulesKey = 'semippu_spending_merchant_rules';
const String _kBucketOverridesKey = 'semippu_spending_bucket_overrides';

const List<String> allSpendingStorageKeys = [
  _kRememberKey,
  _kDatasetKey,
  _kTxOverridesKey,
  _kMerchantRulesKey,
  _kBucketOverridesKey,
];

@immutable
class SpendingState {
  const SpendingState({
    this.rawTable,
    this.mapping,
    this.transactions = const [],
    this.sourceName,
    this.detectedBankHint,
    this.skippedRows = 0,
    this.warnings = const [],
    this.txOverrides = const {},
    this.merchantRules = const {},
    this.bucketOverrides = const {},
    this.rememberOnDevice = false,
    this.lastError,
  });

  final RawStatementTable? rawTable;
  final ColumnMapping? mapping;
  final List<StatementTransaction> transactions;
  final String? sourceName;
  final String? detectedBankHint;
  final int skippedRows;
  final List<String> warnings;
  final Map<String, SpendingCategory> txOverrides;
  final Map<String, SpendingCategory> merchantRules;
  final Map<String, SpendingBucket> bucketOverrides;
  final bool rememberOnDevice;
  final StatementParseException? lastError;

  bool get hasRawTable => rawTable != null;
  bool get hasData => transactions.isNotEmpty;

  List<CategorizedTransaction> get categorized => categorizeAll(
        transactions,
        txOverrides: txOverrides,
        merchantRules: merchantRules,
        bucketOverrides: bucketOverrides,
      );

  SpendingAnalytics analyticsFor({
    BudgetState? budgetState,
    SpendingCategory? filterCategory,
    SpendingBucket? filterBucket,
  }) {
    return computeSpendingAnalytics(
      categorized,
      budgetState: budgetState,
      filterCategory: filterCategory,
      filterBucket: filterBucket,
    );
  }

  SpendingState copyWith({
    RawStatementTable? rawTable,
    bool clearRawTable = false,
    ColumnMapping? mapping,
    bool clearMapping = false,
    List<StatementTransaction>? transactions,
    String? sourceName,
    bool clearSourceName = false,
    String? detectedBankHint,
    bool clearBankHint = false,
    int? skippedRows,
    List<String>? warnings,
    Map<String, SpendingCategory>? txOverrides,
    Map<String, SpendingCategory>? merchantRules,
    Map<String, SpendingBucket>? bucketOverrides,
    bool? rememberOnDevice,
    StatementParseException? lastError,
    bool clearError = false,
  }) {
    return SpendingState(
      rawTable: clearRawTable ? null : (rawTable ?? this.rawTable),
      mapping: clearMapping ? null : (mapping ?? this.mapping),
      transactions: transactions ?? this.transactions,
      sourceName: clearSourceName ? null : (sourceName ?? this.sourceName),
      detectedBankHint:
          clearBankHint ? null : (detectedBankHint ?? this.detectedBankHint),
      skippedRows: skippedRows ?? this.skippedRows,
      warnings: warnings ?? this.warnings,
      txOverrides: txOverrides ?? this.txOverrides,
      merchantRules: merchantRules ?? this.merchantRules,
      bucketOverrides: bucketOverrides ?? this.bucketOverrides,
      rememberOnDevice: rememberOnDevice ?? this.rememberOnDevice,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Riverpod 3.x [Notifier] for on-device spending analysis.
///
/// Option 1 persistence:
/// - **In-memory by default** (zero writes to `shared_preferences`).
/// - Opt-in local-only **"Remember on this device"** toggle.
/// - Toggling OFF immediately deletes all stored spending keys.
/// - [deleteAllData] wipes both memory and every persisted spending key.
/// - Re-importing a CSV replaces the current dataset by default.
class SpendingNotifier extends Notifier<SpendingState> {
  @override
  SpendingState build() {
    Future.microtask(_loadIfOptedIn);
    return const SpendingState();
  }

  Future<void> _loadIfOptedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool(_kRememberKey) ?? false;
      if (!remember || !ref.mounted) return;

      final txOverrides = _decodeCategoryMap(prefs.getString(_kTxOverridesKey));
      final merchantRules = _decodeCategoryMap(prefs.getString(_kMerchantRulesKey));
      final bucketOverrides = _decodeBucketMap(prefs.getString(_kBucketOverridesKey));
      final datasetRaw = prefs.getString(_kDatasetKey);

      String? sourceName;
      String? bankHint;
      int skippedRows = 0;
      List<String> warnings = const [];
      List<StatementTransaction> transactions = const [];

      if (datasetRaw != null && datasetRaw.isNotEmpty) {
        final decoded = jsonDecode(datasetRaw) as Map<String, dynamic>;
        sourceName = decoded['sourceName'] as String?;
        bankHint = decoded['bankHint'] as String?;
        skippedRows = (decoded['skippedRows'] as num?)?.toInt() ?? 0;
        warnings = (decoded['warnings'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [];
        transactions = _decodeTransactions(decoded['transactions']);
      }

      if (!ref.mounted) return;
      state = state.copyWith(
        rememberOnDevice: true,
        sourceName: sourceName,
        detectedBankHint: bankHint,
        skippedRows: skippedRows,
        warnings: warnings,
        transactions: transactions,
        txOverrides: txOverrides,
        merchantRules: merchantRules,
        bucketOverrides: bucketOverrides,
        clearError: true,
      );
    } catch (_) {
      // Ignore corrupted local cache; never block app startup.
    }
  }

  /// Loads raw picked file bytes (from `file_picker` with `withData: true`).
  /// Replaces the current dataset by default to avoid double-counting.
  Future<bool> importBytes(
    Uint8List bytes, {
    required String fileName,
  }) async {
    try {
      final text = decodeStatementBytes(bytes, fileName: fileName);
      return await importCsvText(text, sourceName: fileName);
    } on StatementParseException catch (e) {
      state = state.copyWith(lastError: e);
      return false;
    } catch (_) {
      state = state.copyWith(
        lastError: const StatementParseException(
          code: StatementParseErrorCode.malformedCsv,
          message: 'Could not read this file. Please choose a valid CSV bank statement.',
        ),
      );
      return false;
    }
  }

  /// Parses CSV text into a preview [RawStatementTable] and extracts transactions
  /// immediately if columns can be auto-mapped. Replaces any previous dataset.
  Future<bool> importCsvText(
    String csvText, {
    String sourceName = 'statement.csv',
  }) async {
    try {
      final table = parseCsvStatement(csvText, sourceName: sourceName);
      final suggested = suggestColumnMapping(table);

      if (suggested == null) {
        state = state.copyWith(
          rawTable: table,
          clearMapping: true,
          transactions: const [],
          sourceName: sourceName,
          detectedBankHint: table.detectedBankHint,
          skippedRows: 0,
          warnings: table.warnings,
          txOverrides: const {},
          bucketOverrides: const {},
          clearError: true,
        );
        return true;
      }

      final result = extractTransactions(table, suggested);
      state = state.copyWith(
        rawTable: table,
        mapping: suggested,
        transactions: result.transactions,
        sourceName: result.sourceName,
        detectedBankHint: result.detectedBankHint,
        skippedRows: result.skippedRows,
        warnings: result.warnings,
        txOverrides: const {},
        bucketOverrides: const {},
        clearError: true,
      );
      await _persistIfEnabled();
      return true;
    } on StatementParseException catch (e) {
      state = state.copyWith(lastError: e);
      return false;
    }
  }

  /// Applies a user-adjusted [ColumnMapping] to the current [RawStatementTable].
  Future<bool> applyMapping(ColumnMapping mapping) async {
    final table = state.rawTable;
    if (table == null) return false;
    try {
      final result = extractTransactions(table, mapping);
      state = state.copyWith(
        mapping: mapping,
        transactions: result.transactions,
        sourceName: result.sourceName,
        detectedBankHint: result.detectedBankHint,
        skippedRows: result.skippedRows,
        warnings: result.warnings,
        txOverrides: const {},
        bucketOverrides: const {},
        clearError: true,
      );
      await _persistIfEnabled();
      return true;
    } on StatementParseException catch (e) {
      state = state.copyWith(lastError: e);
      return false;
    }
  }

  /// Sets a category override for one transaction and optionally saves a
  /// normalized merchant rule (`"apply to all matching"`).
  Future<void> setTransactionCategory(
    String txId,
    SpendingCategory category, {
    bool applyToMerchant = false,
    SpendingBucket? bucketOverride,
  }) async {
    final updatedTx = Map<String, SpendingCategory>.from(state.txOverrides)
      ..[txId] = category;
    final updatedMerchant =
        Map<String, SpendingCategory>.from(state.merchantRules);
    final updatedBuckets =
        Map<String, SpendingBucket>.from(state.bucketOverrides);

    if (bucketOverride != null) {
      updatedBuckets[txId] = bucketOverride;
    } else {
      updatedBuckets.remove(txId);
    }

    if (applyToMerchant) {
      final match = state.transactions.where((t) => t.id == txId);
      if (match.isNotEmpty) {
        final key = normalizeMerchantKey(
          match.first.description,
          merchantHint: match.first.merchantHint,
        );
        if (key != 'UNKNOWN') {
          updatedMerchant[key] = category;
          // Clear redundant single-row override for this row so merchant rule wins cleanly.
          updatedTx.remove(txId);
        }
      }
    }

    state = state.copyWith(
      txOverrides: updatedTx,
      merchantRules: updatedMerchant,
      bucketOverrides: updatedBuckets,
    );
    await _persistIfEnabled();
  }

  Future<void> setMerchantRule(
    String merchantKey,
    SpendingCategory category,
  ) async {
    final key = merchantKey.trim().toUpperCase();
    if (key.isEmpty || key == 'UNKNOWN') return;
    final updated = Map<String, SpendingCategory>.from(state.merchantRules)
      ..[key] = category;
    state = state.copyWith(merchantRules: updated);
    await _persistIfEnabled();
  }

  Future<void> clearMerchantRule(String merchantKey) async {
    final updated = Map<String, SpendingCategory>.from(state.merchantRules)
      ..remove(merchantKey);
    state = state.copyWith(merchantRules: updated);
    await _persistIfEnabled();
  }

  Future<void> clearTransactionOverride(String txId) async {
    final updatedTx = Map<String, SpendingCategory>.from(state.txOverrides)
      ..remove(txId);
    final updatedBuckets =
        Map<String, SpendingBucket>.from(state.bucketOverrides)..remove(txId);
    state = state.copyWith(
      txOverrides: updatedTx,
      bucketOverrides: updatedBuckets,
    );
    await _persistIfEnabled();
  }

  /// Option 1 persistence toggle. Turning ON saves compact structured JSON
  /// locally (never raw CSV bytes). Turning OFF immediately wipes all stored keys.
  Future<void> setRememberOnDevice(bool enabled) async {
    state = state.copyWith(rememberOnDevice: enabled);
    if (!enabled) {
      await _clearStorageKeys();
      return;
    }
    await _persistAll();
  }

  /// Wipes both in-memory state and every persisted spending key (including
  /// overrides, merchant rules, and the remember toggle).
  Future<void> deleteAllData() async {
    state = const SpendingState();
    await _clearStorageKeys();
  }

  void clearError() {
    if (state.lastError != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _persistIfEnabled() async {
    if (!state.rememberOnDevice) return;
    await _persistAll();
  }

  Future<void> _persistAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kRememberKey, true);
      await prefs.setString(
        _kDatasetKey,
        jsonEncode({
          'sourceName': state.sourceName,
          'bankHint': state.detectedBankHint,
          'skippedRows': state.skippedRows,
          'warnings': state.warnings,
          'transactions': [
            for (final tx in state.transactions)
              {
                'id': tx.id,
                'date': tx.date.toIso8601String(),
                'description': tx.description,
                'amount': tx.amount,
                'isDebit': tx.isDebit,
                'rawRowIndex': tx.rawRowIndex,
                'balance': tx.balance,
                'merchantHint': tx.merchantHint,
              },
          ],
        }),
      );
      await prefs.setString(
        _kTxOverridesKey,
        jsonEncode({
          for (final e in state.txOverrides.entries) e.key: e.value.id,
        }),
      );
      await prefs.setString(
        _kMerchantRulesKey,
        jsonEncode({
          for (final e in state.merchantRules.entries) e.key: e.value.id,
        }),
      );
      await prefs.setString(
        _kBucketOverridesKey,
        jsonEncode({
          for (final e in state.bucketOverrides.entries) e.key: e.value.name,
        }),
      );
    } catch (_) {
      // Storage failure must never crash or leave the UI stuck.
    }
  }

  Future<void> _clearStorageKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in allSpendingStorageKeys) {
        await prefs.remove(key);
      }
    } catch (_) {
      // Ignore storage removal errors gracefully.
    }
  }

  static Map<String, SpendingCategory> _decodeCategoryMap(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final e in map.entries)
        e.key: SpendingCategory.fromId(e.value as String?),
    };
  }

  static Map<String, SpendingBucket> _decodeBucketMap(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final result = <String, SpendingBucket>{};
    for (final e in map.entries) {
      final name = e.value as String?;
      for (final b in SpendingBucket.values) {
        if (b.name == name) {
          result[e.key] = b;
          break;
        }
      }
    }
    return result;
  }

  static List<StatementTransaction> _decodeTransactions(dynamic raw) {
    if (raw is! List) return const [];
    final list = <StatementTransaction>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final dateStr = item['date'] as String?;
      final date = dateStr != null ? DateTime.tryParse(dateStr) : null;
      if (date == null) continue;
      list.add(
        StatementTransaction(
          id: item['id'] as String,
          date: date,
          description: item['description'] as String? ?? '',
          amount: (item['amount'] as num).toDouble(),
          isDebit: item['isDebit'] as bool? ?? true,
          rawRowIndex: (item['rawRowIndex'] as num?)?.toInt() ?? 0,
          balance: (item['balance'] as num?)?.toDouble(),
          merchantHint: item['merchantHint'] as String?,
        ),
      );
    }
    return list;
  }
}

final spendingProvider = NotifierProvider<SpendingNotifier, SpendingState>(
  SpendingNotifier.new,
);
