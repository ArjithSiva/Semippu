import 'dart:convert';
import 'dart:typed_data';

import 'spending_models.dart';

/// Maximum statement file size accepted on-device (5 MB) to keep web/mobile snappy.
const int maxStatementFileBytes = 5 * 1024 * 1024;

/// Decodes raw bytes picked from disk/browser into text while rejecting
/// PDF, Excel, archive, image, and binary files with clear messages.
///
/// Pure Dart, zero network, zero logging of file content.
String decodeStatementBytes(
  Uint8List bytes, {
  String fileName = 'statement.csv',
}) {
  if (bytes.isEmpty) {
    throw const StatementParseException(
      code: StatementParseErrorCode.emptyFile,
      message: 'This file is empty. Please choose a CSV bank statement.',
    );
  }
  if (bytes.length > maxStatementFileBytes) {
    throw const StatementParseException(
      code: StatementParseErrorCode.tooLarge,
      message: 'File is larger than 5 MB. Export a shorter date range as CSV.',
    );
  }

  final lowerName = fileName.toLowerCase();
  if (lowerName.endsWith('.pdf') || _startsWith(bytes, const [0x25, 0x50, 0x44, 0x46])) {
    throw const StatementParseException(
      code: StatementParseErrorCode.binaryOrPdf,
      message:
          'PDF statements are not supported yet. Please export your statement as CSV from net banking or your bank app.',
    );
  }
  if (lowerName.endsWith('.xlsx') ||
      lowerName.endsWith('.xlsm') ||
      _startsWith(bytes, const [0x50, 0x4B, 0x03, 0x04])) {
    throw const StatementParseException(
      code: StatementParseErrorCode.binaryOrPdf,
      message:
          'Excel/ZIP files (.xlsx) cannot be read directly. Save or export the sheet as CSV (.csv) and try again.',
    );
  }
  if (lowerName.endsWith('.xls') ||
      _startsWith(bytes, const [0xD0, 0xCF, 0x11, 0xE0])) {
    throw const StatementParseException(
      code: StatementParseErrorCode.binaryOrPdf,
      message:
          'Legacy Excel files (.xls) cannot be read directly. Save or export it as CSV (.csv) and try again.',
    );
  }
  if (_startsWith(bytes, const [0x89, 0x50, 0x4E, 0x47]) || // PNG
      _startsWith(bytes, const [0xFF, 0xD8, 0xFF]) || // JPEG
      _startsWith(bytes, const [0x47, 0x49, 0x46, 0x38])) {
    // GIF
    throw const StatementParseException(
      code: StatementParseErrorCode.binaryOrPdf,
      message:
          'Image files cannot be parsed. Please export a text CSV statement.',
    );
  }

  // Detect UTF-16 BOM or arbitrary binary null bytes.
  if (_startsWith(bytes, const [0xFF, 0xFE]) ||
      _startsWith(bytes, const [0xFE, 0xFF])) {
    return _decodeUtf16(bytes);
  }

  final sampleLen = bytes.length < 4096 ? bytes.length : 4096;
  var nullCount = 0;
  for (var i = 0; i < sampleLen; i++) {
    if (bytes[i] == 0) nullCount++;
  }
  if (nullCount > 0) {
    throw const StatementParseException(
      code: StatementParseErrorCode.binaryOrPdf,
      message:
          'This file appears to be binary or unsupported. Please upload a plain-text CSV file.',
    );
  }

  String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    // Many Indian bank CSV exports use Windows-1252 / Latin-1 encoding.
    text = latin1.decode(bytes);
  }

  // Strip UTF-8 BOM if present.
  if (text.startsWith('\uFEFF')) {
    text = text.substring(1);
  }

  if (text.trim().isEmpty) {
    throw const StatementParseException(
      code: StatementParseErrorCode.emptyFile,
      message: 'This file has no readable text rows.',
    );
  }
  return text;
}

/// Parses CSV text into a [RawStatementTable] with automatic delimiter sniffing,
/// preamble metadata skipping, header detection, and trailing summary skipping.
RawStatementTable parseCsvStatement(
  String rawText, {
  String sourceName = 'statement.csv',
}) {
  final normalized = rawText.replaceFirst(RegExp(r'^\uFEFF'), '');
  if (normalized.trim().isEmpty) {
    throw const StatementParseException(
      code: StatementParseErrorCode.emptyFile,
      message: 'This CSV file is empty.',
    );
  }

  final delimiter = detectDelimiter(normalized);
  final allRows = _parseRfc4180Rows(normalized, delimiter);
  if (allRows.isEmpty) {
    throw const StatementParseException(
      code: StatementParseErrorCode.noValidRows,
      message: 'No rows were found in this file.',
    );
  }

  // Scan top 40 non-empty rows to locate the statement header row.
  final headerIndex = _findHeaderRowIndex(allRows);
  if (headerIndex < 0) {
    throw const StatementParseException(
      code: StatementParseErrorCode.noHeaderFound,
      message:
          'Could not find statement column headers (like Date, Description/Narration, Debit/Credit or Amount). Make sure you exported a bank statement CSV.',
    );
  }

  final preambleRows = allRows.sublist(0, headerIndex);
  final bankHint = _detectBankHint(preambleRows, allRows[headerIndex]);

  final rawHeaders = allRows[headerIndex]
      .map((cell) => _cleanHeader(cell))
      .toList();
  // Trim trailing completely empty header columns.
  while (rawHeaders.isNotEmpty && rawHeaders.last.isEmpty) {
    rawHeaders.removeLast();
  }
  if (rawHeaders.length < 2) {
    throw const StatementParseException(
      code: StatementParseErrorCode.noHeaderFound,
      message: 'Found fewer than 2 columns in the header row.',
    );
  }

  // Make duplicate or blank headers uniquely labelled for preview clarity.
  final headers = _deduplicateHeaders(rawHeaders);

  final bodyCandidates = allRows.sublist(headerIndex + 1);
  final dataRows = <List<String>>[];
  var skippedTrailing = 0;

  for (final row in bodyCandidates) {
    final trimmed = row.map((c) => c.trim()).toList();
    if (_isBlankOrSeparatorRow(trimmed)) {
      skippedTrailing++;
      continue;
    }
    if (_isSummaryRow(trimmed)) {
      skippedTrailing++;
      continue;
    }
    // Pad or trim row to match header column count.
    final normalizedRow = List<String>.generate(
      headers.length,
      (i) => i < trimmed.length ? trimmed[i] : '',
    );
    dataRows.add(normalizedRow);
  }

  final warnings = <String>[];
  if (delimiter != ',') {
    warnings.add('Detected "$delimiter" as column separator.');
  }
  if (headerIndex > 0) {
    warnings.add('Skipped $headerIndex preamble metadata row(s) above header.');
  }

  return RawStatementTable(
    sourceName: sourceName,
    headers: headers,
    rows: dataRows,
    detectedDelimiter: delimiter,
    headerRowIndex: headerIndex,
    skippedPreambleRows: headerIndex,
    skippedTrailingRows: skippedTrailing,
    detectedBankHint: bankHint,
    warnings: warnings,
  );
}

/// Detects the most likely CSV delimiter (`,`, `;`, `\t`, or `|`).
String detectDelimiter(String text) {
  const candidates = [',', '\t', ';', '|'];
  final lines = text
      .split(RegExp(r'\r\n|\n|\r'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .take(25)
      .toList();

  if (lines.isEmpty) return ',';

  String bestDelim = ',';
  var bestScore = -1;

  for (final delim in candidates) {
    var totalCount = 0;
    var linesWithDelim = 0;
    for (final line in lines) {
      final count = _countOutsideQuotes(line, delim);
      if (count > 0) {
        totalCount += count;
        linesWithDelim++;
      }
    }
    // Favor delimiters that appear consistently across multiple lines.
    final score = totalCount * 2 + linesWithDelim;
    if (score > bestScore && totalCount > 0) {
      bestScore = score;
      bestDelim = delim;
    }
  }
  return bestDelim;
}

/// Suggests an initial [ColumnMapping] based on common Indian bank CSV headers
/// (SBI, HDFC, ICICI, Axis, Indian Bank, Canara Bank, and generic formats).
ColumnMapping? suggestColumnMapping(RawStatementTable table) {
  int? dateCol;
  int? valueDateCol;
  int? descCol;
  int? debitCol;
  int? creditCol;
  int? amountCol;
  int? typeCol;
  int? balanceCol;

  for (var i = 0; i < table.headers.length; i++) {
    final h = table.headers[i].toLowerCase().trim();

    if (dateCol == null &&
        _matchesAny(h, const ['txn date', 'transaction date', 'tran date', 'date', 'posting date'])) {
      if (h.contains('value')) {
        valueDateCol ??= i;
      } else {
        dateCol = i;
      }
    } else if (valueDateCol == null && h.contains('value date')) {
      valueDateCol = i;
    }

    if (descCol == null &&
        _matchesAny(h, const [
          'narration',
          'description',
          'particulars',
          'transaction remarks',
          'remarks',
          'details',
          'memo',
          'merchant',
        ])) {
      descCol = i;
    }

    if (debitCol == null &&
        _matchesAny(h, const ['debit', 'withdrawal', 'dr amount', 'paid out', 'outflow'])) {
      debitCol = i;
    }

    if (creditCol == null &&
        _matchesAny(h, const ['credit', 'deposit', 'cr amount', 'paid in', 'inflow'])) {
      creditCol = i;
    }

    if (typeCol == null &&
        _matchesAny(h, const ['dr/cr', 'cr/dr', 'type', 'txn type', 'transaction type', 'd/c'])) {
      // Avoid matching "Transaction Date" etc.
      if (!h.contains('date') && !h.contains('amount') && !h.contains('ref')) {
        typeCol = i;
      }
    }

    if (balanceCol == null &&
        _matchesAny(h, const ['closing balance', 'running balance', 'balance', 'bal'])) {
      balanceCol = i;
    }

    if (amountCol == null &&
        _matchesAny(h, const ['transaction amount', 'amount', 'txn amt', 'amt', 'value'])) {
      if (!h.contains('value date') &&
          !h.contains('balance') &&
          !h.contains('debit') &&
          !h.contains('credit') &&
          !h.contains('withdrawal') &&
          !h.contains('deposit')) {
        amountCol = i;
      }
    }
  }

  final resolvedDate = dateCol ?? valueDateCol;
  if (resolvedDate == null || descCol == null) return null;
  if (debitCol == null && creditCol == null && amountCol == null) return null;

  return ColumnMapping(
    dateCol: resolvedDate,
    descriptionCol: descCol,
    amountCol: (debitCol != null || creditCol != null) ? null : amountCol,
    debitCol: debitCol,
    creditCol: creditCol,
    typeCol: typeCol,
    balanceCol: balanceCol,
  );
}

/// Converts a [RawStatementTable] into typed [StatementTransaction] records using [mapping].
StatementParseResult extractTransactions(
  RawStatementTable table,
  ColumnMapping mapping,
) {
  if (!mapping.hasAmountSource) {
    throw const StatementParseException(
      code: StatementParseErrorCode.missingColumns,
      message: 'Map either Debit/Credit columns or an Amount column before importing.',
    );
  }

  final transactions = <StatementTransaction>[];
  final warnings = <String>[...table.warnings];
  var skippedRows = 0;

  for (var i = 0; i < table.rows.length; i++) {
    final row = table.rows[i];
    if (mapping.dateCol >= row.length || mapping.descriptionCol >= row.length) {
      skippedRows++;
      continue;
    }

    final rawDate = row[mapping.dateCol].trim();
    final date = parseStatementDate(rawDate);
    if (date == null) {
      skippedRows++;
      continue;
    }

    final rawDesc = row[mapping.descriptionCol].trim();
    final description = rawDesc.isEmpty ? 'Unspecified transaction' : rawDesc;

    final parsedAmt = _extractAmountAndSide(row, mapping);
    if (parsedAmt == null || parsedAmt.amount <= 0) {
      skippedRows++;
      continue;
    }

    double? balance;
    if (mapping.balanceCol != null && mapping.balanceCol! < row.length) {
      balance = parseIndianAmount(row[mapping.balanceCol!])?.amount;
    }

    final rowNum = table.headerRowIndex + 1 + i;
    transactions.add(
      StatementTransaction(
        id: 'tx_${rowNum}_${date.millisecondsSinceEpoch}_${parsedAmt.amount.round()}',
        date: date,
        description: description,
        amount: parsedAmt.amount,
        isDebit: parsedAmt.isDebit,
        rawRowIndex: rowNum,
        balance: balance,
        merchantHint: extractMerchantHint(description),
      ),
    );
  }

  if (transactions.isEmpty) {
    throw const StatementParseException(
      code: StatementParseErrorCode.noValidRows,
      message:
          'No valid transactions could be read with the selected columns. Double-check the Date and Amount/Debit/Credit mapping.',
    );
  }

  if (skippedRows > 0) {
    warnings.add('Skipped $skippedRows non-transaction or incomplete row(s).');
  }

  // Sort oldest -> newest so trends read cleanly left-to-right.
  transactions.sort((a, b) {
    final cmp = a.date.compareTo(b.date);
    return cmp != 0 ? cmp : a.rawRowIndex.compareTo(b.rawRowIndex);
  });

  return StatementParseResult(
    sourceName: table.sourceName,
    detectedBankHint: table.detectedBankHint,
    transactions: transactions,
    skippedRows: skippedRows,
    warnings: warnings,
  );
}

/// Parses common Indian and ISO bank statement date strings into a local [DateTime].
DateTime? parseStatementDate(String input) {
  final cleaned = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return null;

  // Strip trailing time component if present (e.g. "14/11/2026 10:32:15").
  final datePart = cleaned.split(RegExp(r'\s+\d{1,2}:\d{2}')).first.trim();

  // YYYY-MM-DD or YYYY/MM/DD
  final isoMatch = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(datePart);
  if (isoMatch != null) {
    final y = int.parse(isoMatch.group(1)!);
    final m = int.parse(isoMatch.group(2)!);
    final d = int.parse(isoMatch.group(3)!);
    return _validDate(y, m, d);
  }

  // DD/MM/YYYY, DD-MM-YYYY, DD/MM/YY, DD.MM.YYYY
  final dmyMatch = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{2,4})$').firstMatch(datePart);
  if (dmyMatch != null) {
    final d = int.parse(dmyMatch.group(1)!);
    final m = int.parse(dmyMatch.group(2)!);
    final y = _expandYear(int.parse(dmyMatch.group(3)!));
    return _validDate(y, m, d);
  }

  // DD MMM YYYY / DD-MMM-YY / DD MMM, YYYY (e.g. "05 Nov 2026", "5-Nov-26")
  final alphaMatch = RegExp(r'^(\d{1,2})[\s\-/]+([A-Za-z]{3,9})[\s\-/,]+(\d{2,4})$')
      .firstMatch(datePart);
  if (alphaMatch != null) {
    final d = int.parse(alphaMatch.group(1)!);
    final m = _parseMonthName(alphaMatch.group(2)!);
    final y = _expandYear(int.parse(alphaMatch.group(3)!));
    if (m != null) return _validDate(y, m, d);
  }

  return null;
}

/// Parses Indian currency strings (e.g. `1,25,000.50`, `₹450`, `Rs. 120.00`,
/// `(350.00)`, `-350.00`, `350.00 Dr`, `350.00 Cr`).
({double amount, bool? isDebitHint})? parseIndianAmount(String raw) {
  var s = raw.trim();
  if (s.isEmpty || s == '-' || s == '--' || s.toLowerCase() == 'na' || s.toLowerCase() == 'n/a') {
    return null;
  }

  bool? isDebitHint;
  final upper = s.toUpperCase();
  if (RegExp(r'\b(DR|DEBIT)\b').hasMatch(upper) || upper.endsWith('DR')) {
    isDebitHint = true;
  } else if (RegExp(r'\b(CR|CREDIT)\b').hasMatch(upper) || upper.endsWith('CR')) {
    isDebitHint = false;
  }

  var negative = false;
  if (s.startsWith('(') && s.endsWith(')')) {
    negative = true;
    s = s.substring(1, s.length - 1);
  }
  if (s.contains('-')) {
    negative = true;
  }

  // Strip currency symbols, letters, commas, whitespace, and trailing signs.
  final cleaned = s
      .replaceAll(
        RegExp(r'(rs\.?|inr|dr|cr|debit|credit)', caseSensitive: false),
        '',
      )
      .replaceAll('₹', '')
      .replaceAll(',', '')
      .replaceAll(RegExp(r'[^0-9.]'), '')
      .trim();

  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value.isNaN || value.isInfinite) return null;

  if (negative && isDebitHint == null) {
    isDebitHint = true;
  }
  return (amount: value.abs(), isDebitHint: isDebitHint);
}

/// Extracts a clean merchant/payee hint from common Indian UPI, IMPS, and POS
/// narrations (ready for rule-based categorization in Phase 2).
String? extractMerchantHint(String description) {
  final cleaned = description.trim();
  if (cleaned.isEmpty) return null;

  final upper = cleaned.toUpperCase();

  // Common UPI format: UPI/DR/123456/SWIGGY/YESB/... or UPI/P2M/12345/ZOMATO/...
  // or UPI-ZOMATO-zomato@ybl-12345
  if (upper.startsWith('UPI/') || upper.startsWith('UPI-')) {
    final sep = upper.startsWith('UPI/') ? '/' : '-';
    final parts = cleaned.split(sep).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    for (final part in parts.skip(1)) {
      final pUp = part.toUpperCase();
      if (const {'DR', 'CR', 'P2M', 'P2P', 'UPI', 'PAY', 'REV', 'REFUND'}.contains(pUp)) {
        continue;
      }
      // Skip long pure numeric UTRs / reference numbers.
      if (RegExp(r'^\d{6,}$').hasMatch(part)) continue;
      // Skip bare VPA bank handles after @ if name already exists.
      if (part.contains('@')) {
        final beforeAt = part.split('@').first.trim();
        if (beforeAt.length >= 2 && !RegExp(r'^\d+$').hasMatch(beforeAt)) {
          return beforeAt;
        }
        continue;
      }
      if (part.length >= 2 && !RegExp(r'^[A-Z]{4}$').hasMatch(pUp)) {
        return part;
      }
    }
  }

  // POS / card purchase: POS 1234XX5678 DMART CHENNAI
  final posMatch = RegExp(
    r'\b(?:POS|ECOM|ATM WDL)\s+(?:[\dX*]+\s+)?(.+)$',
    caseSensitive: false,
  ).firstMatch(cleaned);
  if (posMatch != null) {
    final merchant = posMatch.group(1)?.trim();
    if (merchant != null && merchant.isNotEmpty) return merchant;
  }

  return null;
}

// ---------------------------------------------------------------------------
// Internal helpers
// ---------------------------------------------------------------------------

({double amount, bool isDebit})? _extractAmountAndSide(
  List<String> row,
  ColumnMapping mapping,
) {
  if (mapping.debitCol != null || mapping.creditCol != null) {
    final debitStr = (mapping.debitCol != null && mapping.debitCol! < row.length)
        ? row[mapping.debitCol!]
        : '';
    final creditStr = (mapping.creditCol != null && mapping.creditCol! < row.length)
        ? row[mapping.creditCol!]
        : '';

    final debitParsed = parseIndianAmount(debitStr);
    final creditParsed = parseIndianAmount(creditStr);

    final debitVal = debitParsed?.amount ?? 0;
    final creditVal = creditParsed?.amount ?? 0;

    if (debitVal > 0 && creditVal == 0) {
      return (amount: debitVal, isDebit: true);
    }
    if (creditVal > 0 && debitVal == 0) {
      return (amount: creditVal, isDebit: false);
    }
    if (debitVal > 0 && creditVal > 0) {
      return debitVal >= creditVal
          ? (amount: debitVal, isDebit: true)
          : (amount: creditVal, isDebit: false);
    }
    return null;
  }

  if (mapping.amountCol != null && mapping.amountCol! < row.length) {
    final amtParsed = parseIndianAmount(row[mapping.amountCol!]);
    if (amtParsed == null || amtParsed.amount <= 0) return null;

    var isDebit = amtParsed.isDebitHint ?? true;
    if (mapping.typeCol != null && mapping.typeCol! < row.length) {
      final t = row[mapping.typeCol!].trim().toUpperCase();
      if (t == 'CR' || t == 'CREDIT' || t == 'C' || t == 'DEPOSIT') {
        isDebit = false;
      } else if (t == 'DR' || t == 'DEBIT' || t == 'D' || t == 'WITHDRAWAL') {
        isDebit = true;
      }
    }
    return (amount: amtParsed.amount, isDebit: isDebit);
  }

  return null;
}

List<List<String>> _parseRfc4180Rows(String text, String delimiter) {
  final rows = <List<String>>[];
  final currentRow = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];

    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(ch);
      }
      continue;
    }

    if (ch == '"') {
      if (field.isEmpty) {
        inQuotes = true;
      } else {
        field.write(ch);
      }
    } else if (ch == delimiter) {
      currentRow.add(field.toString());
      field.clear();
    } else if (ch == '\r') {
      if (i + 1 < text.length && text[i + 1] == '\n') {
        i++;
      }
      currentRow.add(field.toString());
      field.clear();
      rows.add(List<String>.from(currentRow));
      currentRow.clear();
    } else if (ch == '\n') {
      currentRow.add(field.toString());
      field.clear();
      rows.add(List<String>.from(currentRow));
      currentRow.clear();
    } else {
      field.write(ch);
    }
  }

  if (inQuotes) {
    throw const StatementParseException(
      code: StatementParseErrorCode.malformedCsv,
      message:
          'This CSV has an unclosed quote character ("). Try re-exporting it from your bank.',
    );
  }

  if (field.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(field.toString());
    rows.add(currentRow);
  }

  return rows;
}

int _findHeaderRowIndex(List<List<String>> rows) {
  const keywords = [
    'date',
    'narration',
    'description',
    'particulars',
    'remarks',
    'details',
    'debit',
    'credit',
    'withdrawal',
    'deposit',
    'amount',
    'balance',
    'chq',
    'ref',
    'dr/cr',
    'cr/dr',
    'txn',
  ];

  final limit = rows.length < 40 ? rows.length : 40;
  var bestIndex = -1;
  var bestScore = 0;

  for (var i = 0; i < limit; i++) {
    final row = rows[i].map((c) => c.trim().toLowerCase()).where((c) => c.isNotEmpty).toList();
    if (row.length < 2) continue;

    var score = 0;
    var hasDate = false;
    var hasAmt = false;
    for (final cell in row) {
      for (final kw in keywords) {
        if (cell.contains(kw)) {
          score += 2;
          if (kw == 'date') hasDate = true;
          if (kw == 'debit' ||
              kw == 'credit' ||
              kw == 'withdrawal' ||
              kw == 'deposit' ||
              kw == 'amount') {
            hasAmt = true;
          }
          break;
        }
      }
    }
    if (hasDate && hasAmt) score += 4;
    if (score > bestScore && score >= 4) {
      bestScore = score;
      bestIndex = i;
    }
  }
  return bestIndex;
}

String _detectBankHint(List<List<String>> preamble, List<String> headerRow) {
  final combined = [
    for (final row in preamble) row.join(' '),
    headerRow.join(' '),
  ].join(' ').toLowerCase();

  if (combined.contains('state bank') || combined.contains('sbi')) return 'SBI';
  if (combined.contains('hdfc')) return 'HDFC Bank';
  if (combined.contains('icici')) return 'ICICI Bank';
  if (combined.contains('axis')) return 'Axis Bank';
  if (combined.contains('indian bank')) return 'Indian Bank';
  if (combined.contains('canara')) return 'Canara Bank';

  final hdr = headerRow.map((h) => h.trim().toLowerCase()).join('|');
  if (hdr.contains('narration') && hdr.contains('withdrawal amt')) return 'HDFC Bank';
  if (hdr.contains('transaction remarks') && hdr.contains('withdrawal amount')) return 'ICICI Bank';
  if (hdr.contains('particulars') && hdr.contains('chq no')) return 'Axis Bank';
  if (hdr.contains('txn date') && hdr.contains('debit') && hdr.contains('credit')) return 'SBI';

  return 'Generic CSV';
}

bool _isBlankOrSeparatorRow(List<String> row) {
  final nonEmpty = row.where((c) => c.isNotEmpty).toList();
  if (nonEmpty.isEmpty) return true;
  if (nonEmpty.every((c) => RegExp(r'^[-*=_\s]+$').hasMatch(c))) return true;
  return false;
}

bool _isSummaryRow(List<String> row) {
  final joined = row.where((c) => c.isNotEmpty).take(3).join(' ').toLowerCase();
  if (joined.isEmpty) return false;
  return RegExp(
    r'^(total|grand total|statement summary|opening balance|closing balance|end of statement|generated on|note:|disclaimer:|\*\*|this is a computer)',
  ).hasMatch(joined);
}

String _cleanHeader(String h) => h.replaceAll(RegExp(r'\s+'), ' ').trim();

List<String> _deduplicateHeaders(List<String> raw) {
  final counts = <String, int>{};
  final result = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final base = raw[i].isEmpty ? 'Column ${i + 1}' : raw[i];
    final seen = counts[base] ?? 0;
    counts[base] = seen + 1;
    result.add(seen == 0 ? base : '$base (${seen + 1})');
  }
  return result;
}

int _countOutsideQuotes(String line, String delimiter) {
  var inQuotes = false;
  var count = 0;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      inQuotes = !inQuotes;
    } else if (!inQuotes && ch == delimiter) {
      count++;
    }
  }
  return count;
}

bool _matchesAny(String value, List<String> needles) {
  for (final n in needles) {
    if (value.contains(n)) return true;
  }
  return false;
}

bool _startsWith(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

String _decodeUtf16(Uint8List bytes) {
  final isLittleEndian = bytes[0] == 0xFF && bytes[1] == 0xFE;
  final codes = <int>[];
  for (var i = 2; i + 1 < bytes.length; i += 2) {
    final unit = isLittleEndian
        ? (bytes[i] | (bytes[i + 1] << 8))
        : ((bytes[i] << 8) | bytes[i + 1]);
    codes.add(unit);
  }
  return String.fromCharCodes(codes);
}

int _expandYear(int year) {
  if (year >= 100) return year;
  return year >= 70 ? 1900 + year : 2000 + year;
}

DateTime? _validDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  if (year < 1990 || year > 2100) return null;
  final dt = DateTime(year, month, day);
  if (dt.year != year || dt.month != month || dt.day != day) return null;
  return dt;
}

int? _parseMonthName(String name) {
  switch (name.toLowerCase().substring(0, 3)) {
    case 'jan':
      return 1;
    case 'feb':
      return 2;
    case 'mar':
      return 3;
    case 'apr':
      return 4;
    case 'may':
      return 5;
    case 'jun':
      return 6;
    case 'jul':
      return 7;
    case 'aug':
      return 8;
    case 'sep':
      return 9;
    case 'oct':
      return 10;
    case 'nov':
      return 11;
    case 'dec':
      return 12;
    default:
      return null;
  }
}
