import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:semippu/core/content/content_models.dart';
import 'package:semippu/core/content/content_repository.dart';
import 'package:semippu/core/scam/red_flag_checklist.dart';
import 'package:semippu/features/practice/practice_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Versioned JSON content validation', () {
    test('manifest, 10 lessons, and scenarios parse cleanly with valid spans', () {
      final manifestRaw = File('assets/content/manifest.json').readAsStringSync();
      final manifest = ContentRepository.parseManifest(manifestRaw);
      final en = manifest.locales['en'];
      expect(en, isNotNull);

      final lessonsRaw =
          File('assets/content/${en!.lessonsFile}').readAsStringSync();
      final lessons = ContentRepository.parseLessons(lessonsRaw);
      expect(lessons.items.length, 10);

      final scenariosRaw =
          File('assets/content/${en.scenariosFile}').readAsStringSync();
      final scenarios = ContentRepository.parseScenarios(scenariosRaw);
      expect(scenarios.items.length, inInclusiveRange(6, 8));

      final lessonIds = lessons.items.map((l) => l.id).toSet();
      for (final s in scenarios.items) {
        for (final id in s.relatedLessonIds) {
          expect(lessonIds.contains(id), isTrue);
        }
        for (final f in s.flags) {
          final span = f.resolveIn(s.message);
          expect(span, isNotNull);
          expect(span!.start, greaterThanOrEqualTo(0));
          expect(span.end, lessThanOrEqualTo(s.message.length));
        }
      }
    });

    test('bundled fallback works offline and ignores corrupted cache', () async {
      SharedPreferences.setMockInitialValues({
        'content_lessons_en_v1': '{not valid json',
        'content_scenarios_en_v1': '{broken',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = ContentRepository(prefs: prefs);
      final bundle = await repo.loadBundledOrCached();
      expect(bundle.source, ContentSource.bundled);
      expect(bundle.lessons.length, 10);
      expect(bundle.scenarios.length, 7);
    });

    test('remote update validates JSON before caching and rejects malformed data', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final baseLessons = jsonDecode(
        File('assets/content/lessons/en/lessons.v1.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      baseLessons['version'] = 2;

      final okClient = MockClient((req) async {
        const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
        if (req.url.path.endsWith('manifest.json')) {
          return http.Response(
            jsonEncode({
              'schemaVersion': 1,
              'updatedAt': '2026-12-27',
              'locales': {
                'en': {
                  'lessonsVersion': 2,
                  'lessonsFile': 'lessons/en/lessons.v2.json',
                  'scenariosVersion': 1,
                  'scenariosFile': 'scenarios/en/scenarios.v1.json',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }
        if (req.url.path.endsWith('lessons.v2.json')) {
          return http.Response(
            jsonEncode(baseLessons),
            200,
            headers: jsonHeaders,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ContentRepository(
        prefs: prefs,
        client: okClient,
        remoteBaseUrl: 'https://example.test/content',
      );
      final current = await repo.loadBundledOrCached();
      final updated = await repo.tryRefreshFromRemote(current: current);
      expect(updated, isNotNull);
      expect(updated!.source, ContentSource.remote);
      expect(updated.lessonsVersion, 2);

      // Verify cached load now picks up v2
      final cached = await repo.loadBundledOrCached();
      expect(cached.source, ContentSource.cached);
      expect(cached.lessonsVersion, 2);

      // Malformed remote payload returns null
      final badClient = MockClient((_) async => http.Response('bad{', 200));
      final badRepo = ContentRepository(
        prefs: prefs,
        client: badClient,
        remoteBaseUrl: 'https://example.test/content',
      );
      final badUpdate = await badRepo.tryRefreshFromRemote(current: updated);
      expect(badUpdate, isNull);
    });
  });

  group('Score & 6-tap checklist logic', () {
    test('computePracticeScore counts spotted and missed warning signs', () {
      final scenariosRaw = File(
        'assets/content/scenarios/en/scenarios.v1.json',
      ).readAsStringSync();
      final scenarios = ContentRepository.parseScenarios(scenariosRaw).items;
      final first = scenarios[0];
      final second = scenarios[1];

      final summary = computePracticeScore(
        scenarios: [first, second],
        selectedChoices: {
          first.id: first.expectedChoice,
          second.id: 'unsure',
        },
      );
      expect(summary.answeredCount, 2);
      expect(summary.matchedExpectedCount, 1);
      expect(summary.warningSignsSpotted, first.flags.length);
      expect(summary.warningSignsMissed, second.flags.length);
    });

    test('6-tap checklist never labels 0 ticks as safe', () {
      final zero = evaluateRedFlagChecklist({});
      expect(zero.matchedItems, isEmpty);
      expect(zero.headline.toLowerCase(), isNot(contains('safe')));

      final two = evaluateRedFlagChecklist({'urgency', 'otp_pin_qr'});
      expect(two.matchedItems.length, 2);
      expect(two.headline, contains('2 warning signs'));
    });
  });
}
