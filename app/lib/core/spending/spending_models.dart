import 'package:flutter/foundation.dart';

/// Budget bucket mapping used for comparing actual spending against the
/// 50 / 30 / 20 plan (or user's active preset).
enum SpendingBucket {
  needs,
  wants,
  savings,
  income,
  transfer,
}

/// Reason a file could not be parsed as a bank statement CSV.
enum StatementParseErrorCode {
  emptyFile,
  binaryOrPdf,
  tooLarge,
  malformedCsv,
  noHeaderFound,
  missingColumns,
  noValidRows,
}

@immutable
class StatementParseException implements Exception {
  const StatementParseException({
    required this.code,
    required this.message,
  });

  final StatementParseErrorCode code;
  final String message;

  @override
  String toString() => 'StatementParseException(${code.name}): $message';
}

/// Parsed tabular preview produced before final column mapping & import.
@immutable
class RawStatementTable {
  const RawStatementTable({
    required this.sourceName,
    required this.headers,
    required this.rows,
    required this.detectedDelimiter,
    required this.headerRowIndex,
    required this.skippedPreambleRows,
    required this.skippedTrailingRows,
    required this.detectedBankHint,
    this.warnings = const [],
  });

  final String sourceName;
  final List<String> headers;
  final List<List<String>> rows;
  final String detectedDelimiter;
  final int headerRowIndex;
  final int skippedPreambleRows;
  final int skippedTrailingRows;
  final String detectedBankHint;
  final List<String> warnings;

  int get columnCount => headers.length;
  bool get isEmpty => rows.isEmpty;
}

/// Column index mapping between a [RawStatementTable] and transactions.
///
/// Supports either:
/// - Separate [debitCol] and/or [creditCol] columns (common in SBI/HDFC/ICICI/Axis/Canara), or
/// - A single [amountCol] (signed, Dr/Cr suffix, parentheses, or paired with [typeCol]).
@immutable
class ColumnMapping {
  const ColumnMapping({
    required this.dateCol,
    required this.descriptionCol,
    this.amountCol,
    this.debitCol,
    this.creditCol,
    this.typeCol,
    this.balanceCol,
  });

  final int dateCol;
  final int descriptionCol;
  final int? amountCol;
  final int? debitCol;
  final int? creditCol;
  final int? typeCol;
  final int? balanceCol;

  bool get hasAmountSource =>
      amountCol != null || debitCol != null || creditCol != null;

  ColumnMapping copyWith({
    int? dateCol,
    int? descriptionCol,
    int? amountCol,
    bool clearAmountCol = false,
    int? debitCol,
    bool clearDebitCol = false,
    int? creditCol,
    bool clearCreditCol = false,
    int? typeCol,
    bool clearTypeCol = false,
    int? balanceCol,
    bool clearBalanceCol = false,
  }) {
    return ColumnMapping(
      dateCol: dateCol ?? this.dateCol,
      descriptionCol: descriptionCol ?? this.descriptionCol,
      amountCol: clearAmountCol ? null : (amountCol ?? this.amountCol),
      debitCol: clearDebitCol ? null : (debitCol ?? this.debitCol),
      creditCol: clearCreditCol ? null : (creditCol ?? this.creditCol),
      typeCol: clearTypeCol ? null : (typeCol ?? this.typeCol),
      balanceCol: clearBalanceCol ? null : (balanceCol ?? this.balanceCol),
    );
  }
}

/// Single parsed bank transaction. Kept strictly on-device.
@immutable
class StatementTransaction {
  const StatementTransaction({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.isDebit,
    required this.rawRowIndex,
    this.balance,
    this.merchantHint,
  });

  /// Deterministic local ID derived from row index, date, and amount (not PII).
  final String id;
  final DateTime date;
  final String description;

  /// Always positive amount in rupees (use [isDebit] to distinguish outflow vs inflow).
  final double amount;
  final bool isDebit;
  final int rawRowIndex;
  final double? balance;

  /// Optional cleaned merchant / payee token extracted from UPI or card narrations.
  final String? merchantHint;

  double get signedAmount => isDebit ? -amount : amount;
}

/// Final extraction result after applying [ColumnMapping] to a [RawStatementTable].
@immutable
class StatementParseResult {
  const StatementParseResult({
    required this.sourceName,
    required this.detectedBankHint,
    required this.transactions,
    required this.skippedRows,
    required this.warnings,
  });

  final String sourceName;
  final String detectedBankHint;
  final List<StatementTransaction> transactions;
  final int skippedRows;
  final List<String> warnings;

  double get totalDebits => transactions
      .where((t) => t.isDebit)
      .fold<double>(0, (sum, t) => sum + t.amount);

  double get totalCredits => transactions
      .where((t) => !t.isDebit)
      .fold<double>(0, (sum, t) => sum + t.amount);
}
