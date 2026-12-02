import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';

void main() {
  test('Nexus AI always selects a legal action', () {
    var state = NexusEngine.initialState();
    state = NexusEngine.endTurn(state);
    final action = NexusAi.chooseAction(state);
    expect(NexusEngine.legalActions(state).any((candidate) =>
        candidate.kind == action.kind &&
        candidate.source == action.source &&
        candidate.target == action.target), isTrue);
  });

  test('all four NEXUS AI levels choose a legal action', () {
    var state = NexusEngine.initialState();
    state = NexusEngine.endTurn(state);
    for (final difficulty in NexusAiDifficulty.values) {
      final action = NexusAi.chooseAction(state, difficulty: difficulty);
      expect(
        NexusEngine.legalActions(state).any((candidate) =>
          candidate.kind == action.kind &&
          candidate.source == action.source &&
          candidate.target == action.target),
        isTrue,
        reason: difficulty.label,
      );
    }
  });

  test('NEXUS expert lookahead remains deterministic', () {
    var state = NexusEngine.initialState();
    state = NexusEngine.endTurn(state);
    final first = NexusAi.chooseAction(
      state,
      difficulty: NexusAiDifficulty.nexus,
    );
    final second = NexusAi.chooseAction(
      state,
      difficulty: NexusAiDifficulty.nexus,
    );
    expect(first.kind, second.kind);
    expect(first.source, second.source);
    expect(first.target, second.target);
  });

  test('Nexus AI selection is deterministic for the same state', () {
    var state = NexusEngine.initialState();
    state = NexusEngine.endTurn(state);
    final first = NexusAi.chooseAction(state);
    final second = NexusAi.chooseAction(state);
    expect(first.kind, second.kind);
    expect(first.source, second.source);
    expect(first.target, second.target);
  });
}
