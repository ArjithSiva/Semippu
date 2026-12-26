import 'package:flutter/foundation.dart';

import 'link_checker.dart';

@immutable
class OfflineHeuristicResult {
  const OfflineHeuristicResult({
    required this.flagged,
    required this.riskLevel,
    required this.reasons,
    required this.linkFindings,
    required this.matchedPhrases,
  });

  final bool flagged;
  final String riskLevel; // 'high_warning' | 'caution' | 'no_obvious_flags'
  final List<String> reasons;
  final List<LinkFinding> linkFindings;
  final List<String> matchedPhrases;
}

final _rulePatterns = <({RegExp pattern, String reason, bool high})>[
  (
    pattern: RegExp(
      r'\b(otp|one[- ]time (?:password|code)|6[- ]digit code|upi pin|mpin|cvv)\b',
      caseSensitive: false,
    ),
    reason: 'Mentions an OTP, UPI PIN, CVV, or verification code.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(scan (?:this |the )?qr|enter (?:your )?(?:upi )?pin to receive|approve collect)',
      caseSensitive: false,
    ),
    reason: 'Claims you must scan a QR or enter a PIN to receive money.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(blocked? in \d+|suspended? (?:today|tonight|soon)|final warning|immediately|urgent|within \d+ hours?)',
      caseSensitive: false,
    ),
    reason: 'Uses urgency or suspension threats to rush your decision.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(registration fee|security deposit|refundable (?:fee|deposit)|processing fee|transfer .*(?:deposit|fee)|pay .*to (?:withdraw|unlock|claim))',
      caseSensitive: false,
    ),
    reason: 'Asks for an upfront fee or deposit to unlock money, a job, or a parcel.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(guaranteed (?:daily )?return|double your money|zero risk|vip task group|prepaid task|earn ₹?\d+.*daily)',
      caseSensitive: false,
    ),
    reason: 'Promises guaranteed, risk-free, or task-based rapid payouts.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(customs|parcel seized|arrest warrant|digital arrest|legal action|do not tell anyone|video call interrogation)',
      caseSensitive: false,
    ),
    reason: 'Uses intimidation, secrecy, or fake legal/parcel threats.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(screen[- ]?share|anydesk|teamviewer|quick support|install (?:this )?apk)',
      caseSensitive: false,
    ),
    reason: 'Requests screen sharing or installing an outside app/APK.',
    high: true,
  ),
  (
    pattern: RegExp(
      r'(move to (?:telegram|whatsapp)|message me on (?:telegram|whatsapp)|only \d+ slots? left)',
      caseSensitive: false,
    ),
    reason: 'Pushes you to private chat apps or adds fake scarcity.',
    high: false,
  ),
];

/// Deterministic offline message evaluation (used in offline-only mode and accuracy eval).
/// Strict guardrail: NEVER returns "safe".
OfflineHeuristicResult evaluateMessageOffline(String message) {
  final linkFindings = inspectLinks(message);
  final reasons = <String>[];
  final matchedPhrases = <String>[];
  var hasHigh = linkFindings.isNotEmpty;

  for (final f in linkFindings) {
    if (!reasons.contains(f.reason)) reasons.add(f.reason);
    if (!matchedPhrases.contains(f.matchedText)) {
      matchedPhrases.add(f.matchedText);
    }
  }

  for (final rule in _rulePatterns) {
    final m = rule.pattern.firstMatch(message);
    if (m != null) {
      if (rule.high) hasHigh = true;
      if (!reasons.contains(rule.reason)) reasons.add(rule.reason);
      final phrase = m.group(0)!;
      if (!matchedPhrases.contains(phrase)) matchedPhrases.add(phrase);
    }
  }

  if (reasons.isEmpty) {
    return const OfflineHeuristicResult(
      flagged: false,
      riskLevel: 'no_obvious_flags',
      reasons: [],
      linkFindings: [],
      matchedPhrases: [],
    );
  }

  return OfflineHeuristicResult(
    flagged: true,
    riskLevel: hasHigh ? 'high_warning' : 'caution',
    reasons: reasons,
    linkFindings: linkFindings,
    matchedPhrases: matchedPhrases,
  );
}
