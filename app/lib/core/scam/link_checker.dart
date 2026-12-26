import 'package:flutter/foundation.dart';

enum LinkRiskKind {
  shortener('URL shortener'),
  punycode('Punycode / encoded domain'),
  mixedScript('Mixed-script look-alike'),
  ipAddress('Direct IP address link'),
  credentialTrick('Embedded @ redirect trick'),
  suspiciousTld('Uncommon / risky domain ending'),
  impersonation('Look-alike impersonation domain'),
  insecureHttp('Unencrypted http:// link'),
  obfuscated('Obfuscated link');

  const LinkRiskKind(this.label);
  final String label;
}

@immutable
class LinkFinding {
  const LinkFinding({
    required this.matchedText,
    required this.start,
    required this.end,
    required this.kind,
    required this.reason,
  });

  final String matchedText;
  final int start;
  final int end;
  final LinkRiskKind kind;
  final String reason;
}

const _shorteners = {
  'bit.ly',
  'tinyurl.com',
  't.co',
  'rb.gy',
  'is.gd',
  'cutt.ly',
  'shorturl.at',
  'goo.gl',
  'ow.ly',
  'buff.ly',
  'tiny.cc',
  'rebrand.ly',
  's.id',
  'lnkd.in',
};

const _suspiciousTlds = {
  'xyz',
  'top',
  'click',
  'info',
  'vip',
  'buzz',
  'loan',
  'work',
  'zip',
  'tk',
  'ml',
  'ga',
  'cf',
  'gq',
  'shop',
  'icu',
};

const _brandKeywords = [
  'sbi',
  'hdfc',
  'icici',
  'axis',
  'kotak',
  'pnb',
  'canara',
  'paytm',
  'phonepe',
  'gpay',
  'upi',
  'kyc',
  'epfo',
  'uidai',
  'aadhaar',
  'customs',
  'indiapost',
  'parcel',
  'gov-in',
  'mybank',
];

const _officialSafeSuffixes = [
  '.gov.in',
  '.nic.in',
  '.ac.in',
  '.edu.in',
];

final _urlRegex = RegExp(
  r'(?:https?:\/\/[^\s<>"\x27]+)|'
  r'(?:www\.[^\s<>"\x27]+)|'
  r'(?:\b[a-zA-Z0-9\u0080-\uFFFF-]+(?:\[\.\]|\.)[a-zA-Z0-9\u0080-\uFFFF-]+(?:(?:\[\.\]|\.)[a-zA-Z0-9\u0080-\uFFFF-]+)*(?:\/[^\s<>"\x27]*)?)',
  caseSensitive: false,
);

/// Extracts URLs and domain-like strings deterministically in Dart and returns
/// flagged character spans + plain-language reasons. Never labels anything "safe".
List<LinkFinding> inspectLinks(String message) {
  final findings = <LinkFinding>[];
  for (final match in _urlRegex.allMatches(message)) {
    var raw = match.group(0)!;
    // Trim trailing punctuation commonly attached in sentences
    while (raw.isNotEmpty && '.,;:)!?'.contains(raw[raw.length - 1])) {
      raw = raw.substring(0, raw.length - 1);
    }
    if (raw.length < 4) continue;

    // Ignore obvious UPI handles like name@okaxis
    final start = match.start;
    if (start > 0 && message[start - 1] == '@') continue;
    // Ignore obvious decimal amounts like 10.50 or Rs.500
    if (RegExp(r'^\d+\.\d+$').hasMatch(raw)) continue;
    if (RegExp(r'^rs\.\d+$', caseSensitive: false).hasMatch(raw)) continue;
    // Ignore exact common abbreviations
    if (RegExp(r'^(e\.g|i\.e|mr|mrs|dr|st)\.', caseSensitive: false).hasMatch(raw)) {
      continue;
    }

    final end = start + raw.length;
    final normalized = raw.replaceAll('[.]', '.');
    final isObfuscated = raw.contains('[.]');

    // Ignore non-domain dotted words unless they look like a real URL/domain
    final lowerNorm = normalized.toLowerCase();
    final hasScheme = lowerNorm.startsWith('http://') || lowerNorm.startsWith('https://');
    final hasPath = lowerNorm.contains('/');
    final hostPart = _extractHost(lowerNorm);
    if (hostPart == null || !hostPart.contains('.')) continue;

    final tld = hostPart.split('.').last;
    if (!hasScheme && !hasPath && !isObfuscated) {
      final isKnownShort = _shorteners.contains(hostPart);
      final looksLikeDomain = RegExp(r'^[a-z]{2,10}$').hasMatch(tld) &&
          (isKnownShort ||
              _suspiciousTlds.contains(tld) ||
              _brandKeywords.any(hostPart.contains) ||
              const {'com', 'in', 'org', 'net', 'co', 'io'}.contains(tld));
      if (!looksLikeDomain) continue;
    }

    void add(LinkRiskKind kind, String reason) {
      findings.add(
        LinkFinding(
          matchedText: raw,
          start: start,
          end: end,
          kind: kind,
          reason: reason,
        ),
      );
    }

    if (isObfuscated) {
      add(
        LinkRiskKind.obfuscated,
        'Uses obfuscated brackets ([.]) to disguise a web link.',
      );
    }

    if (lowerNorm.startsWith('http://')) {
      add(
        LinkRiskKind.insecureHttp,
        'Uses unencrypted http:// rather than https:// — avoid entering details.',
      );
    }

    if (raw.contains('@') && hasScheme) {
      add(
        LinkRiskKind.credentialTrick,
        'Contains an @ symbol inside a link, which can hide the real destination host.',
      );
    }

    if (hostPart.contains('xn--')) {
      add(
        LinkRiskKind.punycode,
        'Contains encoded Punycode (xn--), often used to mimic trusted domains.',
      );
    }

    if (_isMixedScript(hostPart)) {
      add(
        LinkRiskKind.mixedScript,
        'Mixes non-English look-alike characters inside a web address.',
      );
    }

    if (RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$').hasMatch(hostPart)) {
      add(
        LinkRiskKind.ipAddress,
        'Links directly to a raw IP address instead of a recognizable domain.',
      );
    }

    if (_shorteners.contains(hostPart) ||
        _shorteners.any((s) => hostPart.endsWith('.$s'))) {
      add(
        LinkRiskKind.shortener,
        'Shortened link hides the real destination website before you open it.',
      );
    }

    if (_suspiciousTlds.contains(tld)) {
      add(
        LinkRiskKind.suspiciousTld,
        'Uses an uncommon domain ending (.$tld) frequently seen in scam links.',
      );
    }

    final isOfficialGovEdu =
        _officialSafeSuffixes.any((suffix) => hostPart.endsWith(suffix));
    final hasBrandCue = _brandKeywords.any(hostPart.contains);
    final labelCount = hostPart.split('.').length;
    if (!isOfficialGovEdu &&
        (hasBrandCue &&
            (hostPart.contains('-') || labelCount >= 4 || _suspiciousTlds.contains(tld)))) {
      add(
        LinkRiskKind.impersonation,
        'Domain mimics a bank, UPI, courier, or government name without an official domain.',
      );
    } else if (!isOfficialGovEdu && hostPart.contains('.gov.') && !hostPart.endsWith('.gov.in')) {
      add(
        LinkRiskKind.impersonation,
        'Mimics a government portal domain — verify directly on the official .gov.in site.',
      );
    }
  }

  return findings;
}

String? _extractHost(String lowerUrl) {
  var s = lowerUrl;
  if (s.startsWith('http://')) {
    s = s.substring(7);
  } else if (s.startsWith('https://')) {
    s = s.substring(8);
  }
  final slashIdx = s.indexOf('/');
  if (slashIdx >= 0) s = s.substring(0, slashIdx);
  final queryIdx = s.indexOf('?');
  if (queryIdx >= 0) s = s.substring(0, queryIdx);
  final atIdx = s.lastIndexOf('@');
  if (atIdx >= 0) s = s.substring(atIdx + 1);
  final portIdx = s.indexOf(':');
  if (portIdx >= 0) s = s.substring(0, portIdx);
  if (s.startsWith('www.')) s = s.substring(4);
  return s.isEmpty ? null : s;
}

bool _isMixedScript(String host) {
  final hasAsciiLetter = RegExp(r'[a-zA-Z]').hasMatch(host);
  final hasNonAsciiLetter = RegExp(r'[^\x00-\x7F]').hasMatch(host);
  return hasAsciiLetter && hasNonAsciiLetter;
}
