import 'package:flutter/foundation.dart';

@immutable
class RedFlagChecklistItem {
  const RedFlagChecklistItem({
    required this.id,
    required this.question,
    required this.reason,
  });

  final String id;
  final String question;
  final String reason;
}

/// 6-tap offline scam red-flag checklist (no AI, no network, no logging).
const List<RedFlagChecklistItem> offlineRedFlagItems = [
  RedFlagChecklistItem(
    id: 'urgency',
    question: 'Urgency or threat (e.g. blocked in 2 hours / arrest)?',
    reason: 'Panic pushes you to act before verifying independently.',
  ),
  RedFlagChecklistItem(
    id: 'otp_pin_qr',
    question: 'Asked for OTP, UPI PIN, or scanning a QR to receive money?',
    reason: 'Codes and PINs only authorize money leaving your account.',
  ),
  RedFlagChecklistItem(
    id: 'upfront_fee',
    question: 'Upfront fee, deposit, or tax to unlock a job, refund, or prize?',
    reason: 'Genuine employers and refunds do not demand advance deposits.',
  ),
  RedFlagChecklistItem(
    id: 'move_chat',
    question: 'Pushed to move onto WhatsApp or Telegram?',
    reason: 'Moving off official portals hides the sender trail.',
  ),
  RedFlagChecklistItem(
    id: 'guaranteed_returns',
    question: 'Promises guaranteed, doubled, or effortless daily returns?',
    reason: 'Zero-risk guaranteed high returns are a classic scam hook.',
  ),
  RedFlagChecklistItem(
    id: 'odd_link',
    question: 'Contains a shortened, misspelled, or unfamiliar link?',
    reason: 'Shortened or look-alike links hide the true destination site.',
  ),
];

@immutable
class RedFlagEvaluation {
  const RedFlagEvaluation({
    required this.matchedItems,
    required this.headline,
    required this.nextStep,
  });

  final List<RedFlagChecklistItem> matchedItems;
  final String headline;
  final String nextStep;
}

/// Evaluates ticked items without EVER labelling any message "safe".
RedFlagEvaluation evaluateRedFlagChecklist(Set<String> selectedIds) {
  final matched = offlineRedFlagItems
      .where((item) => selectedIds.contains(item.id))
      .toList();

  if (matched.isEmpty) {
    return const RedFlagEvaluation(
      matchedItems: [],
      headline: '0 red flags ticked — still verify independently',
      nextStep:
          'Even with zero ticks, Semippu never labels a message "safe". '
          'Check through the official app, website, or known phone number.',
    );
  }

  return RedFlagEvaluation(
    matchedItems: matched,
    headline: '${matched.length} warning sign${matched.length == 1 ? '' : 's'} matched',
    nextStep:
        'Stop and do not tap links, pay fees, or share OTP/PIN. '
        'If money was already sent, call 1930 or report at cybercrime.gov.in.',
  );
}
