import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:semippu/core/scam/checker_api_client.dart';
import 'package:semippu/core/scam/link_checker.dart';
import 'package:semippu/core/scam/message_masker.dart';
import 'package:semippu/core/scam/scam_eval_engine.dart';

void main() {
  group('message_masker', () {
    test('masks phone, OTP, UPI ID, long number, and currency amounts', () {
      const sample =
          'Call +91 98765 43210, pay ₹1,500 to demo.user@okaxis, '
          'card 4111 2222 3333 4444, OTP 839201.';
      final res = maskSensitiveData(sample);
      expect(res.maskedText, isNot(contains('98765')));
      expect(res.maskedText, isNot(contains('43210')));
      expect(res.maskedText, isNot(contains('demo.user@okaxis')));
      expect(res.maskedText, isNot(contains('4111')));
      expect(res.maskedText, isNot(contains('839201')));
      expect(res.maskedText, isNot(contains('1,500')));
      expect(res.maskedText, contains('[PHONE]'));
      expect(res.maskedText, contains('[UPI_ID]'));
      expect(res.maskedText, contains('[NUMBER]'));
      expect(res.maskedText, contains('[OTP]'));
      expect(res.maskedText, contains('[AMOUNT]'));
    });

    test('keeps regular email addresses intact', () {
      final res = maskSensitiveData('Write to office@college.edu.in for help.');
      expect(res.maskedText, contains('office@college.edu.in'));
    });
  });

  group('link_checker', () {
    test('flags shorteners, Punycode, IP URLs, obfuscated, and look-alikes', () {
      final shortener = inspectLinks('Verify at bit.ly/kyc-demo');
      expect(shortener.any((f) => f.kind == LinkRiskKind.shortener), isTrue);

      final puny = inspectLinks('Open https://xn--sbi-demo-test.com/login');
      expect(puny.any((f) => f.kind == LinkRiskKind.punycode), isTrue);

      final ip = inspectLinks('Pay at http://192.168.10.25/bill');
      expect(ip.any((f) => f.kind == LinkRiskKind.ipAddress), isTrue);
      expect(ip.any((f) => f.kind == LinkRiskKind.insecureHttp), isTrue);

      final obf = inspectLinks('Visit hdfc-kyc-demo[.]click now');
      expect(obf.any((f) => f.kind == LinkRiskKind.obfuscated), isTrue);
      expect(obf.any((f) => f.kind == LinkRiskKind.suspiciousTld), isTrue);

      final cred = inspectLinks('https://sbi.co.in@evil-demo.top/auth');
      expect(cred.any((f) => f.kind == LinkRiskKind.credentialTrick), isTrue);
    });

    test('AiCheckResult sanitizes accidental safe verdict', () {
      final res = AiCheckResult.fromJson({
        'riskLevel': 'safe',
        'reasons': ['This looks completely safe.'],
        'highlightedPhrases': [],
        'nextSteps': [],
      });
      expect(res.riskLevel, 'no_obvious_flags');
      expect(res.reasons.first.toLowerCase(), isNot(contains('safe')));
    });
  });

  group('Offline accuracy evaluation (test_data/scam_checker_eval.v1.json)', () {
    test('achieves high precision/recall and never returns safe', () {
      final raw =
          File('../test_data/scam_checker_eval.v1.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final items = (decoded['items'] as List).cast<Map<String, dynamic>>();
      expect(items.length, inInclusiveRange(25, 30));

      var tp = 0;
      var fp = 0;
      var tn = 0;
      var fn = 0;
      final falsePositives = <String>[];
      final falseNegatives = <String>[];

      for (final item in items) {
        final expectedScam = item['label'] == 'scam';
        final text = item['text'] as String;
        final eval = evaluateMessageOffline(text);
        expect(eval.riskLevel, isNot('safe'));

        if (expectedScam && eval.flagged) {
          tp++;
        } else if (expectedScam && !eval.flagged) {
          fn++;
          falseNegatives.add(item['id'] as String);
        } else if (!expectedScam && eval.flagged) {
          fp++;
          falsePositives.add(item['id'] as String);
        } else {
          tn++;
        }
      }

      final precision = (tp + fp) == 0 ? 0.0 : tp / (tp + fp);
      final recall = (tp + fn) == 0 ? 0.0 : tp / (tp + fn);
      final f1 = (precision + recall) == 0
          ? 0.0
          : 2 * precision * recall / (precision + recall);

      // Emit exact offline accuracy report to test output
      // ignore: avoid_print
      print(
        '\n=== OFFLINE ACCURACY REPORT (${items.length} messages) ===\n'
        'TP=$tp FP=$fp TN=$tn FN=$fn\n'
        'Precision: ${(precision * 100).toStringAsFixed(1)}%\n'
        'Recall:    ${(recall * 100).toStringAsFixed(1)}%\n'
        'F1:        ${(f1 * 100).toStringAsFixed(1)}%\n'
        'False Positives: $falsePositives\n'
        'False Negatives: $falseNegatives\n'
        '============================================',
      );

      expect(precision, greaterThanOrEqualTo(0.85));
      expect(recall, greaterThanOrEqualTo(0.90));
    });
  });
}
