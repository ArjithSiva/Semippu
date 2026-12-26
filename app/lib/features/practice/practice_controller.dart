import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/content/content_models.dart';

class PracticeSessionState {
  const PracticeSessionState({
    this.currentIndex = 0,
    this.selectedChoices = const {},
  });

  final int currentIndex;
  final Map<String, String> selectedChoices;

  PracticeSessionState copyWith({
    int? currentIndex,
    Map<String, String>? selectedChoices,
  }) {
    return PracticeSessionState(
      currentIndex: currentIndex ?? this.currentIndex,
      selectedChoices: selectedChoices ?? this.selectedChoices,
    );
  }
}

@immutable
class PracticeScoreSummary {
  const PracticeScoreSummary({
    required this.answeredCount,
    required this.totalScenarios,
    required this.matchedExpectedCount,
    required this.warningSignsSpotted,
    required this.warningSignsMissed,
  });

  final int answeredCount;
  final int totalScenarios;
  final int matchedExpectedCount;
  final int warningSignsSpotted;
  final int warningSignsMissed;
}

/// Computes session summary purely in Dart. Never labels any scenario "safe".
PracticeScoreSummary computePracticeScore({
  required List<PracticeScenario> scenarios,
  required Map<String, String> selectedChoices,
}) {
  var answered = 0;
  var matched = 0;
  var spotted = 0;
  var missed = 0;

  for (final s in scenarios) {
    final choice = selectedChoices[s.id];
    if (choice == null) continue;
    answered++;
    if (choice == s.expectedChoice) {
      matched++;
      spotted += s.flags.length;
    } else {
      missed += s.flags.length;
    }
  }

  return PracticeScoreSummary(
    answeredCount: answered,
    totalScenarios: scenarios.length,
    matchedExpectedCount: matched,
    warningSignsSpotted: spotted,
    warningSignsMissed: missed,
  );
}

class PracticeNotifier extends Notifier<PracticeSessionState> {
  @override
  PracticeSessionState build() => const PracticeSessionState();

  void selectChoice(String scenarioId, String choiceId) {
    final updated = Map<String, String>.from(state.selectedChoices)
      ..[scenarioId] = choiceId;
    state = state.copyWith(selectedChoices: updated);
  }

  void goToIndex(int index) {
    state = state.copyWith(currentIndex: index < 0 ? 0 : index);
  }

  void resetSession() => state = const PracticeSessionState();
}

final practiceProvider =
    NotifierProvider<PracticeNotifier, PracticeSessionState>(
      PracticeNotifier.new,
    );
