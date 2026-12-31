import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:semippu/core/spending/csv_parser.dart';
import 'package:semippu/core/spending/spending_models.dart';

void main() {
  group('decodeStatementBytes', () {
    test('rejects empty files with clear message', () {
      expect(
        () => decodeStatementBytes(Uint8List(0), fileName: 'empty.csv'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.emptyFile,
          ),
        ),
      );
    });

    test('rejects PDF files by extension or magic header', () {
      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 fake content'));
      expect(
        () => decodeStatementBytes(pdfBytes, fileName: 'renamed.csv'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.binaryOrPdf,
          ),
        ),
      );
    });

    test('rejects XLSX/ZIP files by magic header', () {
      final zipBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00]);
      expect(
        () => decodeStatementBytes(zipBytes, fileName: 'statement.xlsx'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.binaryOrPdf,
          ),
        ),
      );
    });

    test('rejects binary files containing null bytes', () {
      final bin = Uint8List.fromList([0x41, 0x42, 0x00, 0x43]);
      expect(
        () => decodeStatementBytes(bin, fileName: 'weird.csv'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.binaryOrPdf,
          ),
        ),
      );
    });

    test('strips UTF-8 BOM and falls back to Latin-1 for legacy encodings', () {
      final bomText = utf8.encode('\uFEFFDate,Description,Amount\n01/11/2026,Tea,20');
      expect(decodeStatementBytes(Uint8List.fromList(bomText)), startsWith('Date,'));

      // 0xA3 is valid Latin-1 (£) but invalid standalone UTF-8 byte.
      final latinBytes = Uint8List.fromList([0x44, 0x61, 0x74, 0x65, 0x2C, 0xA3]);
      expect(decodeStatementBytes(latinBytes), 'Date,£');
    });
  });

  group('parseCsvStatement & suggestColumnMapping', () {
    test('parses SBI-style CSV with preamble metadata and summary row', () {
      const sbiCsv = '''
State Bank of India
Account Name: Demo Student
Statement From: 01/10/2026 to 31/10/2026

Txn Date,Value Date,Description,Ref No./Cheque No.,Debit,Credit,Balance
01 Oct 2026,01 Oct 2026,UPI/DR/123456789/HOSTEL RENT/SBIN/hostel@sbi,REF001,"3,500.00",,"12,000.00"
05 Oct 2026,05 Oct 2026,"NEFT, ALLOWANCE TRANSFER",REF002,,"10,000.00","22,000.00"
Total,,,,3500.00,10000.00,22000.00
''';
      final table = parseCsvStatement(sbiCsv, sourceName: 'sbi.csv');
      expect(table.detectedBankHint, 'SBI');
      expect(table.skippedPreambleRows, greaterThan(0));
      expect(table.skippedTrailingRows, greaterThanOrEqualTo(1));
      expect(table.rows.length, 2);

      final mapping = suggestColumnMapping(table);
      expect(mapping, isNotNull);
      final result = extractTransactions(table, mapping!);
      expect(result.transactions.length, 2);
      expect(result.transactions[0].isDebit, isTrue);
      expect(result.transactions[0].amount, 3500.0);
      expect(result.transactions[0].merchantHint, 'HOSTEL RENT');
      expect(result.transactions[1].isDebit, isFalse);
      expect(result.transactions[1].description, 'NEFT, ALLOWANCE TRANSFER');
      expect(result.transactions[1].amount, 10000.0);
    });

    test('parses HDFC-style CSV', () {
      const hdfcCsv = '''
HDFC Bank Statement
Date,Narration,Chq./Ref.No.,Value Dt,Withdrawal Amt.,Deposit Amt.,Closing Balance
02/11/26,UPI-SWIGGY-swiggy@ybl-9988776655,000123,02/11/26,340.00,,8500.50
03/11/26,UPI-ALLOWANCE-family@okhdfcbank-11223344,000124,03/11/26,,5000.00,13500.50
''';
      final table = parseCsvStatement(hdfcCsv);
      expect(table.detectedBankHint, 'HDFC Bank');
      final mapping = suggestColumnMapping(table)!;
      final result = extractTransactions(table, mapping);
      expect(result.transactions.length, 2);
      expect(result.totalDebits, 340.0);
      expect(result.totalCredits, 5000.0);
      expect(result.transactions[0].merchantHint, 'SWIGGY');
    });

    test('parses ICICI-style CSV with semicolon delimiter', () {
      const iciciCsv = '''
Transaction Date;Transaction Remarks;Withdrawal Amount (INR);Deposit Amount (INR);Balance (INR)
14-11-2026;UPI/DR/20261114/CMRL METRO/ICIC/cmrl@icici;500.00;;4500.00
15-11-2026;UPI/CR/20261115/REFUND/ICIC/amazon@icici;;299.00;4799.00
''';
      final table = parseCsvStatement(iciciCsv);
      expect(table.detectedDelimiter, ';');
      expect(table.detectedBankHint, 'ICICI Bank');
      final result = extractTransactions(table, suggestColumnMapping(table)!);
      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 500.0);
      expect(result.transactions[1].isDebit, isFalse);
    });

    test('parses Axis / Canara single Amount + Dr/Cr column format', () {
      const genericCsv = '''
Tran Date,Particulars,Chq No,Amount,DR/CR,Balance
2026-12-01,UPI/DR/554433/ZOMATO/AXIS/zomato@axl,,420.50,DR,"1,25,000.50"
2026-12-02,SALARY CREDIT,,15000.00,CR,"1,40,000.50"
''';
      final table = parseCsvStatement(genericCsv);
      final mapping = suggestColumnMapping(table)!;
      expect(mapping.amountCol, isNotNull);
      expect(mapping.typeCol, isNotNull);
      final result = extractTransactions(table, mapping);
      expect(result.transactions[0].isDebit, isTrue);
      expect(result.transactions[0].amount, 420.50);
      expect(result.transactions[0].balance, 125000.50);
      expect(result.transactions[1].isDebit, isFalse);
      expect(result.transactions[1].amount, 15000.0);
    });

    test('throws malformedCsv on unclosed quote', () {
      expect(
        () => parseCsvStatement('Date,Description,Amount\n01/11/2026,"Unclosed,500'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.malformedCsv,
          ),
        ),
      );
    });

    test('throws noHeaderFound for arbitrary text file', () {
      expect(
        () => parseCsvStatement('hello world\nthis is not a bank statement'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.code,
            'code',
            StatementParseErrorCode.noHeaderFound,
          ),
        ),
      );
    });
  });

  group('date, amount & merchant helpers', () {
    test('parses common Indian date formats', () {
      expect(parseStatementDate('05/11/2026'), DateTime(2026, 11, 5));
      expect(parseStatementDate('5-11-26'), DateTime(2026, 11, 5));
      expect(parseStatementDate('2026-11-05'), DateTime(2026, 11, 5));
      expect(parseStatementDate('05 Nov 2026'), DateTime(2026, 11, 5));
      expect(parseStatementDate('05-Nov-26 14:22:01'), DateTime(2026, 11, 5));
      expect(parseStatementDate('31/02/2026'), isNull);
    });

    test('parses Indian currency formats and Dr/Cr hints', () {
      expect(parseIndianAmount('1,25,000.50')?.amount, 125000.50);
      expect(parseIndianAmount('₹ 450.00')?.amount, 450.0);
      expect(parseIndianAmount('Rs. 1,200')?.amount, 1200.0);
      expect(parseIndianAmount('(350.00)')?.isDebitHint, isTrue);
      expect(parseIndianAmount('350.00 Cr')?.isDebitHint, isFalse);
      expect(parseIndianAmount('350.00 Dr')?.isDebitHint, isTrue);
      expect(parseIndianAmount('-99.50')?.isDebitHint, isTrue);
      expect(parseIndianAmount('-'), isNull);
    });
  });

  group('bundled sample_statement.csv', () {
    test('loads and parses cleanly with expected totals', () {
      final file = File('assets/sample_data/sample_statement.csv');
      expect(file.existsSync(), isTrue);
      final text = decodeStatementBytes(
        file.readAsBytesSync(),
        fileName: 'sample_statement.csv',
      );
      final table = parseCsvStatement(text, sourceName: 'sample_statement.csv');
      final mapping = suggestColumnMapping(table);
      expect(mapping, isNotNull);
      final result = extractTransactions(table, mapping!);
      expect(result.transactions.length, 36);
      expect(result.totalDebits, closeTo(35931.0, 0.01));
      expect(result.totalCredits, closeTo(36299.0, 0.01));
      expect(result.transactions.first.date, DateTime(2026, 10, 1));
      expect(result.transactions.last.date, DateTime(2026, 12, 27));
    });
  });
}
