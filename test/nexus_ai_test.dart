import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  test('CONQUEROR breaks equal evaluations toward an available outer Relay', () {
    var state = NexusEngine.initialState();
    final nodes = Map<HexCoord, NexusNode>.of(state.nodes);
    final secondNode = nodes.remove(const HexCoord(2, -1))!;
    nodes[const HexCoord(3, -2)] =
        secondNode.copyWith(position: const HexCoord(3, -2));
    nodes.remove(const HexCoord(-3, 1));
    state = state.copyWith(
      nodes: nodes,
      suppressedRelays: {const HexCoord(2, 0)},
    );

    final conqueror = NexusAi.chooseAction(
      state,
      persona: NexusAiPersona.conqueror,
    );

    expect(conqueror.kind, NexusActionKind.deploy);
    expect(conqueror.target, isNotNull);
    expect(NexusBoard.relays, contains(conqueror.target));
    expect(conqueror.target, isNot(const HexCoord(0, 0)));
    expect(
      NexusEngine.legalActions(state).any((action) =>
          action.kind == NexusActionKind.deploy &&
          action.target == conqueror.target),
      isTrue,
      reason: 'CONQUEROR must choose a currently legal outer Relay',
    );
  });

  test('AI uses NOVA when a connected enemy node threatens a friendly node', () {
    var state = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: {NexusForce.nova, NexusForce.tide},
        NexusPlayer.beta: {NexusForce.voidForce, NexusForce.life},
      },
    ).copyWith(
      actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
    );
    final nodes = Map<HexCoord, NexusNode>.of(state.nodes);
    const betaChain = [
      (id: 'b-3', cell: HexCoord(-1, 1)),
      (id: 'b-4', cell: HexCoord(0, 1)),
      (id: 'b-5', cell: HexCoord(1, 0)),
      (id: 'b-threat', cell: HexCoord(1, -1)),
    ];
    for (final entry in betaChain) {
      nodes[entry.cell] = NexusNode(
        id: entry.id,
        owner: NexusPlayer.beta,
        position: entry.cell,
      );
    }
    state = state.copyWith(nodes: nodes);

    final ability = NexusAi.chooseAbilityAction(
      state,
      difficulty: NexusAiDifficulty.strategist,
      persona: NexusAiPersona.balanced,
    );
    expect(ability, isNotNull);
    expect(ability!.force, NexusForce.nova);
    expect(ability.target, const HexCoord(2, -1));
    final protected = NexusAbilityEngine.apply(state, ability);
    expect(protected.nodes[const HexCoord(2, -1)]?.overcharged, isTrue);
  });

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

  test('all strategic personas choose legal deterministic actions', () {
    var state = NexusEngine.initialState();
    state = NexusEngine.endTurn(state);
    for (final persona in NexusAiPersona.values) {
      final first = NexusAi.chooseAction(
        state,
        difficulty: NexusAiDifficulty.strategist,
        persona: persona,
      );
      final second = NexusAi.chooseAction(
        state,
        difficulty: NexusAiDifficulty.strategist,
        persona: persona,
      );
      expect(
        NexusEngine.legalActions(state).any((candidate) =>
          candidate.kind == first.kind &&
          candidate.source == first.source &&
          candidate.target == first.target),
        isTrue,
        reason: persona.label,
      );
      expect(first.kind, second.kind, reason: persona.label);
      expect(first.source, second.source, reason: persona.label);
      expect(first.target, second.target, reason: persona.label);
    }
  });

  test('NEXUS persona agents complete a deterministic 40-decision simulation', () {
    var state = NexusEngine.initialState();
    var decisions = 0;
    while (decisions < 40) {
      final player = state.activePlayer;
      final persona = player.index.isEven
          ? NexusAiPersona.architect
          : NexusAiPersona.disruptor;
      final ability = NexusAi.chooseAbilityAction(
        state,
        difficulty: NexusAiDifficulty.strategist,
        persona: persona,
      );
      if (ability != null) {
        state = NexusAbilityEngine.apply(state, ability);
      } else {
        final action = NexusAi.chooseAction(
          state,
          difficulty: NexusAiDifficulty.strategist,
          persona: persona,
        );
        expect(
          NexusEngine.legalActions(state).any((candidate) =>
            candidate.kind == action.kind &&
            candidate.source == action.source &&
            candidate.target == action.target),
          isTrue,
        );
        state = NexusEngine.apply(state, action);
      }
      decisions++;
    }
    expect(decisions, 40);
    expect(state.turnNumber, greaterThan(1));
    expect(state.nodes.length, greaterThanOrEqualTo(4));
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
