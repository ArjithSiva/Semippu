import 'package:flutter/foundation.dart';

@immutable
class MaskedMessageResult {
  const MaskedMessageResult({
    required this.maskedText,
    required this.counts,
  });

  final String maskedText;
  final Map<String, int> counts;

  int get totalMasked => counts.values.fold(0, (a, b) => a + b);

  bool get hasReplacements => totalMasked > 0;
}

/// Client-side privacy masker run strictly in Dart BEFORE any network call.
/// Never logs or stores raw message text.
MaskedMessageResult maskSensitiveData(String raw) {
  var text = raw;
  final counts = <String, int>{};

  void bump(String key) => counts[key] = (counts[key] ?? 0) + 1;

  // 1. UPI handles (e.g. name@okaxis, user.1@ybl) — skip email addresses with a dot TLD after @domain
  final upiRegex = RegExp(
    r'\b[a-zA-Z0-9._-]{2,}@[a-zA-Z]{2,}(?![.\w-])',
    caseSensitive: false,
  );
  text = text.replaceAllMapped(upiRegex, (m) {
    bump('UPI_ID');
    return '[UPI_ID]';
  });

  // 2. Currency amounts (₹1,500 / Rs. 2000 / INR 500)
  final amountRegex = RegExp(
    r'(?:₹|rs\.?|inr)\s?\d[\d,]*(?:\.\d{1,2})?',
    caseSensitive: false,
  );
  text = text.replaceAllMapped(amountRegex, (_) {
    bump('AMOUNT');
    return '[AMOUNT]';
  });

  // 3. Phone numbers (+91 / 0 prefix / 10-digit Indian mobile with optional spaces/hyphens)
  final phoneRegex = RegExp(
    r'(?:\+91[\s-]?|(?<!\d)0)?[6-9]\d{4}[\s-]?\d{5}\b',
  );
  text = text.replaceAllMapped(phoneRegex, (_) {
    bump('PHONE');
    return '[PHONE]';
  });

  // 4. Long card / bank account / Aadhaar-like numeric sequences (12-16+ digits with optional spaces/hyphens)
  final longNumberRegex = RegExp(r'\b(?:\d[\s-]?){11,18}\d\b');
  text = text.replaceAllMapped(longNumberRegex, (m) {
    final digitsOnly = m.group(0)!.replaceAll(RegExp(r'[\s-]'), '');
    if (digitsOnly.length >= 12) {
      bump('NUMBER');
      return '[NUMBER]';
    }
    return m.group(0)!;
  });

  // 5. Remaining 10-digit sequences (account / phone numbers)
  final tenDigitRegex = RegExp(r'\b\d{10}\b');
  text = text.replaceAllMapped(tenDigitRegex, (_) {
    bump('NUMBER');
    return '[NUMBER]';
  });

  // 6. OTP / PIN / verification codes (4-8 digits near code keywords)
  final otpContextRegex = RegExp(
    r'\b(otp|code|pin|passcode|cvv|mpin)\b([^\d]{0,18})(\d{4,8})\b',
    caseSensitive: false,
  );
  text = text.replaceAllMapped(otpContextRegex, (m) {
    bump('OTP');
    return '${m.group(1)}${m.group(2)}[OTP]';
  });

  return MaskedMessageResult(maskedText: text, counts: counts);
}
