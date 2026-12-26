import 'package:flutter/foundation.dart';

enum LessonTopic {
  budgeting('budgeting', 'Budgeting'),
  scamDefense('scam_defense', 'Scam Defense');

  const LessonTopic(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static LessonTopic fromWire(String value) =>
      value == 'budgeting' ? LessonTopic.budgeting : LessonTopic.scamDefense;
}

@immutable
class ContentLocaleEntry {
  const ContentLocaleEntry({
    required this.lessonsVersion,
    required this.lessonsFile,
    required this.scenariosVersion,
    required this.scenariosFile,
  });

  final int lessonsVersion;
  final String lessonsFile;
  final int scenariosVersion;
  final String scenariosFile;

  factory ContentLocaleEntry.fromJson(Map<String, dynamic> json) {
    final lessonsVersion = json['lessonsVersion'];
    final lessonsFile = json['lessonsFile'];
    final scenariosVersion = json['scenariosVersion'];
    final scenariosFile = json['scenariosFile'];
    if (lessonsVersion is! int ||
        lessonsFile is! String ||
        lessonsFile.isEmpty ||
        scenariosVersion is! int ||
        scenariosFile is! String ||
        scenariosFile.isEmpty) {
      throw const FormatException('Invalid locale entry in manifest.json');
    }
    return ContentLocaleEntry(
      lessonsVersion: lessonsVersion,
      lessonsFile: lessonsFile,
      scenariosVersion: scenariosVersion,
      scenariosFile: scenariosFile,
    );
  }
}

@immutable
class ContentManifest {
  const ContentManifest({
    required this.schemaVersion,
    required this.updatedAt,
    required this.locales,
  });

  final int schemaVersion;
  final String updatedAt;
  final Map<String, ContentLocaleEntry> locales;

  factory ContentManifest.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    final updatedAt = json['updatedAt'];
    final rawLocales = json['locales'];
    if (schemaVersion is! int ||
        updatedAt is! String ||
        rawLocales is! Map<String, dynamic> ||
        rawLocales.isEmpty) {
      throw const FormatException('Invalid manifest.json structure');
    }
    final parsed = <String, ContentLocaleEntry>{};
    for (final entry in rawLocales.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Invalid locale value in manifest.json');
      }
      parsed[entry.key] = ContentLocaleEntry.fromJson(value);
    }
    return ContentManifest(
      schemaVersion: schemaVersion,
      updatedAt: updatedAt,
      locales: parsed,
    );
  }
}

@immutable
class LessonItem {
  const LessonItem({
    required this.id,
    required this.topic,
    required this.title,
    required this.summary,
    required this.readMinutes,
    required this.dos,
    required this.donts,
    required this.takeaway,
  });

  final String id;
  final LessonTopic topic;
  final String title;
  final String summary;
  final int readMinutes;
  final List<String> dos;
  final List<String> donts;
  final String takeaway;

  factory LessonItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final topic = json['topic'];
    final title = json['title'];
    final summary = json['summary'];
    final readMinutes = json['readMinutes'];
    final dos = json['dos'];
    final donts = json['donts'];
    final takeaway = json['takeaway'];

    if (id is! String ||
        id.isEmpty ||
        topic is! String ||
        title is! String ||
        summary is! String ||
        readMinutes is! int ||
        dos is! List ||
        donts is! List ||
        takeaway is! String) {
      throw const FormatException('Invalid lesson item fields');
    }

    return LessonItem(
      id: id,
      topic: LessonTopic.fromWire(topic),
      title: title,
      summary: summary,
      readMinutes: readMinutes,
      dos: dos.cast<String>(),
      donts: donts.cast<String>(),
      takeaway: takeaway,
    );
  }
}

@immutable
class ScenarioChoice {
  const ScenarioChoice({required this.id, required this.label});

  final String id;
  final String label;

  factory ScenarioChoice.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final label = json['label'];
    if (id is! String || id.isEmpty || label is! String || label.isEmpty) {
      throw const FormatException('Invalid scenario choice');
    }
    return ScenarioChoice(id: id, label: label);
  }
}

@immutable
class ScenarioFlag {
  const ScenarioFlag({required this.match, required this.reason});

  final String match;
  final String reason;

  /// Resolves the exact [start, end) character span inside [message].
  ({int start, int end})? resolveIn(String message) {
    if (match.isEmpty) return null;
    final start = message.indexOf(match);
    if (start < 0) return null;
    return (start: start, end: start + match.length);
  }

  factory ScenarioFlag.fromJson(Map<String, dynamic> json) {
    final match = json['match'];
    final reason = json['reason'];
    if (match is! String ||
        match.isEmpty ||
        reason is! String ||
        reason.isEmpty) {
      throw const FormatException('Invalid scenario flag');
    }
    return ScenarioFlag(match: match, reason: reason);
  }
}

@immutable
class PracticeScenario {
  const PracticeScenario({
    required this.id,
    required this.channel,
    required this.senderLabel,
    required this.message,
    required this.expectedChoice,
    required this.relatedLessonIds,
    required this.choices,
    required this.flags,
    required this.takeaway,
  });

  final String id;
  final String channel;
  final String senderLabel;
  final String message;
  final String expectedChoice;
  final List<String> relatedLessonIds;
  final List<ScenarioChoice> choices;
  final List<ScenarioFlag> flags;
  final String takeaway;

  factory PracticeScenario.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final channel = json['channel'];
    final senderLabel = json['senderLabel'];
    final message = json['message'];
    final expectedChoice = json['expectedChoice'];
    final related = json['relatedLessonIds'];
    final choices = json['choices'];
    final flags = json['flags'];
    final takeaway = json['takeaway'];

    if (id is! String ||
        id.isEmpty ||
        channel is! String ||
        senderLabel is! String ||
        message is! String ||
        message.isEmpty ||
        expectedChoice is! String ||
        related is! List ||
        choices is! List ||
        choices.isEmpty ||
        flags is! List ||
        takeaway is! String) {
      throw const FormatException('Invalid practice scenario fields');
    }

    final parsedFlags = flags
        .map((e) => ScenarioFlag.fromJson(e as Map<String, dynamic>))
        .toList();
    for (final f in parsedFlags) {
      if (f.resolveIn(message) == null) {
        throw FormatException(
          'Flag "${f.match}" does not exist in scenario "$id" message',
        );
      }
    }

    return PracticeScenario(
      id: id,
      channel: channel,
      senderLabel: senderLabel,
      message: message,
      expectedChoice: expectedChoice,
      relatedLessonIds: related.cast<String>(),
      choices: choices
          .map((e) => ScenarioChoice.fromJson(e as Map<String, dynamic>))
          .toList(),
      flags: parsedFlags,
      takeaway: takeaway,
    );
  }
}

enum ContentSource { bundled, cached, remote }

@immutable
class ContentBundle {
  const ContentBundle({
    required this.lessonsVersion,
    required this.scenariosVersion,
    required this.lessons,
    required this.scenarios,
    required this.source,
  });

  final int lessonsVersion;
  final int scenariosVersion;
  final List<LessonItem> lessons;
  final List<PracticeScenario> scenarios;
  final ContentSource source;
}
