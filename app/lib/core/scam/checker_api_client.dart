import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Validated AI response returned by `/api/check`.
/// Strict guardrail: [riskLevel] is NEVER "safe".
@immutable
class AiCheckResult {
  const AiCheckResult({
    required this.riskLevel,
    required this.reasons,
    required this.highlightedPhrases,
    required this.nextSteps,
  });

  final String riskLevel; // 'high_warning' | 'caution' | 'no_obvious_flags'
  final List<String> reasons;
  final List<String> highlightedPhrases;
  final List<String> nextSteps;

  static String _sanitizeLevel(String? raw) {
    final lower = (raw ?? '').toLowerCase().trim();
    if (lower == 'high_warning' || lower == 'high') return 'high_warning';
    if (lower == 'caution' || lower == 'medium') return 'caution';
    // Never allow "safe" or unknown labels
    return 'no_obvious_flags';
  }

  static String _sanitizeText(String raw) {
    // Strip accidental standalone "safe" assurances from model output
    return raw.replaceAll(
      RegExp(r'\b(completely |100% |totally )?safe\b', caseSensitive: false),
      'unverified',
    );
  }

  factory AiCheckResult.fromJson(Map<String, dynamic> json) {
    final reasonsRaw = json['reasons'];
    final phrasesRaw = json['highlightedPhrases'];
    final stepsRaw = json['nextSteps'];

    return AiCheckResult(
      riskLevel: _sanitizeLevel(json['riskLevel'] as String?),
      reasons: reasonsRaw is List
          ? reasonsRaw.map((e) => _sanitizeText(e.toString())).toList()
          : const [],
      highlightedPhrases: phrasesRaw is List
          ? phrasesRaw.map((e) => e.toString()).toList()
          : const [],
      nextSteps: stepsRaw is List
          ? stepsRaw.map((e) => _sanitizeText(e.toString())).toList()
          : const [],
    );
  }
}

/// Calls the same-origin Cloudflare Worker `/api/check` proxy with **masked** text only.
/// Uses `--dart-define=API_BASE_URL=...` when provided (required for Android APK builds);
/// defaults to relative same-origin URLs on Web.
class CheckerApiClient {
  CheckerApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? const String.fromEnvironment('API_BASE_URL');

  final http.Client _client;
  final String baseUrl;

  Future<AiCheckResult> checkMaskedMessage({
    required String maskedMessage,
    String locale = 'en',
  }) async {
    final normalizedBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalizedBase.isEmpty && !kIsWeb) {
      throw StateError(
        'API_BASE_URL is not configured for this build; falling back to offline checks.',
      );
    }
    final uri = Uri.tryParse('$normalizedBase/api/check');
    if (uri == null || (normalizedBase.isNotEmpty && !uri.hasScheme)) {
      throw StateError(
        'API_BASE_URL is malformed; falling back to offline checks.',
      );
    }
    final resp = await _client
        .post(
          uri,
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({
            'maskedMessage': maskedMessage,
            'locale': locale,
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (resp.statusCode != 200) {
      throw Exception('AI checker unavailable (${resp.statusCode})');
    }

    final decoded = jsonDecode(resp.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid AI checker response');
    }
    return AiCheckResult.fromJson(decoded);
  }
}
