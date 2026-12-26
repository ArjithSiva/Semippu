import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'content_models.dart';

/// Offline-first repository for public versioned JSON content (lessons & scenarios).
///
/// Order of precedence:
/// 1. Loads bundled JSON immediately on first run (100% offline safe).
/// 2. Optionally checks cached JSON in [SharedPreferences] if newer and valid.
/// 3. When [remoteBaseUrl] is provided, checks `manifest.json`, validates downloaded
///    JSON strictly before caching, and falls back cleanly on any failure/malformed payload.
///
/// Never caches or logs personal user input.
class ContentRepository {
  ContentRepository({
    AssetBundle? bundle,
    this.client,
    this.prefs,
    this.remoteBaseUrl,
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final http.Client? client;
  final SharedPreferences? prefs;
  final String? remoteBaseUrl;

  static const _manifestCacheKey = 'content_manifest_v1';
  String _lessonsCacheKey(String locale) => 'content_lessons_${locale}_v1';
  String _scenariosCacheKey(String locale) => 'content_scenarios_${locale}_v1';

  static ContentManifest parseManifest(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Manifest JSON must be an object');
    }
    return ContentManifest.fromJson(decoded);
  }

  static ({int version, List<LessonItem> items}) parseLessons(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Lessons JSON must be an object');
    }
    final version = decoded['version'];
    final list = decoded['lessons'];
    if (version is! int || list is! List || list.isEmpty) {
      throw const FormatException('Invalid lessons payload');
    }
    return (
      version: version,
      items: list
          .map((e) => LessonItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static ({int version, List<PracticeScenario> items}) parseScenarios(
    String raw,
  ) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Scenarios JSON must be an object');
    }
    final version = decoded['version'];
    final list = decoded['scenarios'];
    if (version is! int || list is! List || list.isEmpty) {
      throw const FormatException('Invalid scenarios payload');
    }
    return (
      version: version,
      items: list
          .map((e) => PracticeScenario.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ContentBundle> loadBundledOrCached({String locale = 'en'}) async {
    final manifestRaw = await _bundle.loadString('assets/content/manifest.json');
    final manifest = parseManifest(manifestRaw);
    final entry = manifest.locales[locale] ?? manifest.locales['en']!;

    final bundledLessonsRaw = await _bundle.loadString(
      'assets/content/${entry.lessonsFile}',
    );
    final bundledScenariosRaw = await _bundle.loadString(
      'assets/content/${entry.scenariosFile}',
    );
    final bundledLessons = parseLessons(bundledLessonsRaw);
    final bundledScenarios = parseScenarios(bundledScenariosRaw);

    final resolvedPrefs = prefs ?? await SharedPreferences.getInstance();
    var lessons = bundledLessons.items;
    var lessonsVer = bundledLessons.version;
    var scenarios = bundledScenarios.items;
    var scenariosVer = bundledScenarios.version;
    var usedCache = false;

    try {
      final cachedLessonsRaw = resolvedPrefs.getString(_lessonsCacheKey(locale));
      if (cachedLessonsRaw != null) {
        final cachedLessons = parseLessons(cachedLessonsRaw);
        if (cachedLessons.version >= bundledLessons.version) {
          lessons = cachedLessons.items;
          lessonsVer = cachedLessons.version;
          usedCache = true;
        }
      }
    } catch (_) {
      // Corrupted cached lessons: ignore safely and keep bundled copy.
    }

    try {
      final cachedScenariosRaw =
          resolvedPrefs.getString(_scenariosCacheKey(locale));
      if (cachedScenariosRaw != null) {
        final cachedScenarios = parseScenarios(cachedScenariosRaw);
        if (cachedScenarios.version >= bundledScenarios.version) {
          scenarios = cachedScenarios.items;
          scenariosVer = cachedScenarios.version;
          usedCache = true;
        }
      }
    } catch (_) {
      // Corrupted cached scenarios: ignore safely and keep bundled copy.
    }

    return ContentBundle(
      lessonsVersion: lessonsVer,
      scenariosVersion: scenariosVer,
      lessons: lessons,
      scenarios: scenarios,
      source: usedCache ? ContentSource.cached : ContentSource.bundled,
    );
  }

  /// Checks for a newer manifest remotely when [remoteBaseUrl] is configured.
  /// Validates every downloaded JSON before writing to [SharedPreferences].
  /// Returns `null` if offline, unchanged, unreachable, or malformed.
  Future<ContentBundle?> tryRefreshFromRemote({
    required ContentBundle current,
    String locale = 'en',
  }) async {
    final base = remoteBaseUrl;
    final resolvedClient = client;
    if (base == null || base.isEmpty || resolvedClient == null) return null;

    try {
      final manifestResp = await resolvedClient
          .get(Uri.parse('$base/manifest.json'))
          .timeout(const Duration(seconds: 6));
      if (manifestResp.statusCode != 200) return null;

      final remoteManifest = parseManifest(manifestResp.body);
      final entry =
          remoteManifest.locales[locale] ?? remoteManifest.locales['en'];
      if (entry == null) return null;

      final needsLessons = entry.lessonsVersion > current.lessonsVersion;
      final needsScenarios = entry.scenariosVersion > current.scenariosVersion;
      if (!needsLessons && !needsScenarios) return null;

      String? lessonsRaw;
      String? scenariosRaw;
      var lessons = current.lessons;
      var lessonsVer = current.lessonsVersion;
      var scenarios = current.scenarios;
      var scenariosVer = current.scenariosVersion;

      if (needsLessons) {
        final r = await resolvedClient
            .get(Uri.parse('$base/${entry.lessonsFile}'))
            .timeout(const Duration(seconds: 6));
        if (r.statusCode != 200) return null;
        final parsed = parseLessons(r.body);
        lessonsRaw = r.body;
        lessons = parsed.items;
        lessonsVer = parsed.version;
      }

      if (needsScenarios) {
        final r = await resolvedClient
            .get(Uri.parse('$base/${entry.scenariosFile}'))
            .timeout(const Duration(seconds: 6));
        if (r.statusCode != 200) return null;
        final parsed = parseScenarios(r.body);
        scenariosRaw = r.body;
        scenarios = parsed.items;
        scenariosVer = parsed.version;
      }

      final resolvedPrefs = prefs ?? await SharedPreferences.getInstance();
      await resolvedPrefs.setString(_manifestCacheKey, manifestResp.body);
      if (lessonsRaw != null) {
        await resolvedPrefs.setString(_lessonsCacheKey(locale), lessonsRaw);
      }
      if (scenariosRaw != null) {
        await resolvedPrefs.setString(_scenariosCacheKey(locale), scenariosRaw);
      }

      return ContentBundle(
        lessonsVersion: lessonsVer,
        scenariosVersion: scenariosVer,
        lessons: lessons,
        scenarios: scenarios,
        source: ContentSource.remote,
      );
    } catch (_) {
      return null;
    }
  }
}
