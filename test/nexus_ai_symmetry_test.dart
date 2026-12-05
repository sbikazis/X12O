import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

HexCoord _rotate(HexCoord cell) => HexCoord(-cell.q, -cell.r);

NexusPlayer _swap(NexusPlayer player) => player.opponent;

NexusState _mirrorAndSwap(NexusState state) {
  final nodes = <HexCoord, NexusNode>{};
  var alphaSequence = 1;
  var betaSequence = 1;
  final mirroredIds = <String, String>{};
  for (final node in state.nodes.values) {
    final owner = _swap(node.owner);
    final id = owner == NexusPlayer.alpha
        ? 'a-${alphaSequence++}'
        : 'b-${betaSequence++}';
    final position = _rotate(node.position);
    mirroredIds[node.id] = id;
    nodes[position] = NexusNode(
      id: id,
      owner: owner,
      position: position,
      shielded: node.shielded,
      overcharged: node.overcharged,
    );
  }
  return NexusState(
    nodes: nodes,
    energy: {
      for (final player in NexusPlayer.values)
        _swap(player): state.energyFor(player),
    },
    actionPoints: {
      for (final player in NexusPlayer.values)
        _swap(player): state.actionPointsFor(player),
    },
    completedTurns: {
      for (final player in NexusPlayer.values)
        _swap(player): state.completedTurnsFor(player),
    },
    activePlayer: _swap(state.activePlayer),
    turnNumber: state.turnNumber,
    nextNodeSequence: state.nextNodeSequence,
    finished: state.finished,
    winner: state.winner == null ? null : _swap(state.winner!),
    roundNumber: state.roundNumber,
    endlessMode: state.endlessMode,
    selectedForces: {
      for (final player in NexusPlayer.values)
        _swap(player): state.forcesFor(player),
    },
    usedAbilities: {
      for (final player in NexusPlayer.values)
        _swap(player): state.usedForces(player),
    },
    abilityLastUsedTurn: {
      for (final player in NexusPlayer.values)
        _swap(player): state.abilityLastUsedTurn[player] ?? const {},
    },
    tideLinks: state.tideLinks.map((link) => NexusTideLink(
      owner: _swap(link.owner),
      nodeId: link.nodeId,
      connectedNodeId: link.connectedNodeId,
      connectsToAnchor: link.connectsToAnchor,
    )).toList(),
    suppressedRelays: state.suppressedRelays.map(_rotate).toSet(),
    crownWardsUsed: state.crownWardsUsed.map(_rotate).toSet(),
    triadRewarded: state.triadRewarded.map(_swap).toSet(),
    bridgeRewarded: state.bridgeRewarded.map(_swap).toSet(),
    bridgeMoveDiscountReady: state.bridgeMoveDiscountReady.map(_swap).toSet(),
    lastMove: state.lastMove == null ? null : NexusMoveRecord(
      owner: _swap(state.lastMove!.owner),
      nodeId: mirroredIds[state.lastMove!.nodeId] ?? state.lastMove!.nodeId,
      from: _rotate(state.lastMove!.from),
      to: _rotate(state.lastMove!.to),
      turnNumber: state.lastMove!.turnNumber,
    ),
    lastMovesByPlayer: {
      for (final entry in state.lastMovesByPlayer.entries)
        _swap(entry.key): NexusMoveRecord(
          owner: _swap(entry.value.owner),
          nodeId: mirroredIds[entry.value.nodeId] ?? entry.value.nodeId,
          from: _rotate(entry.value.from),
          to: _rotate(entry.value.to),
          turnNumber: entry.value.turnNumber,
        ),
    },
    lastDestruction: state.lastDestruction == null ? null : NexusDestructionRecord(
      owner: _swap(state.lastDestruction!.owner),
      nodeId: state.lastDestruction!.nodeId,
      position: _rotate(state.lastDestruction!.position),
      destroyedBy: _swap(state.lastDestruction!.destroyedBy),
      turnNumber: state.lastDestruction!.turnNumber,
    ),
  );
}

NexusAction _mirrorAction(NexusAction action) => switch (action.kind) {
  NexusActionKind.deploy => NexusAction.deploy(_rotate(action.target!)),
  NexusActionKind.move => NexusAction.move(
      _rotate(action.source!), _rotate(action.target!)),
  NexusActionKind.strike => NexusAction.strike(
      _rotate(action.source!), _rotate(action.target!)),
  NexusActionKind.fortify => NexusAction.fortify(_rotate(action.target!)),
  NexusActionKind.wait => NexusAction.wait(),
};

NexusAbilityAction _mirrorAbility(NexusAbilityAction action) =>
    NexusAbilityAction(
      force: action.force,
      source: action.source == null ? null : _rotate(action.source!),
      target: _rotate(action.target),
    );

void main() {
  test('symmetric opening positions produce mirrored strategist decisions', () {
    const pair = {NexusForce.voidForce, NexusForce.tide};
    final state = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: pair,
        NexusPlayer.beta: pair,
      },
    );
    final mirrored = _mirrorAndSwap(state);

    final originalAction = NexusAi.chooseAction(
      state,
      difficulty: NexusAiDifficulty.strategist,
      persona: NexusAiPersona.balanced,
    );
    final mirroredAction = NexusAi.chooseAction(
      mirrored,
      difficulty: NexusAiDifficulty.strategist,
      persona: NexusAiPersona.balanced,
    );

    final expected = _mirrorAction(originalAction);
    expect(mirroredAction.kind, expected.kind);
    expect(mirroredAction.source, expected.source);
    expect(mirroredAction.target, expected.target);
  });

  test('all AI difficulty levels preserve opening mirror symmetry', () {
    const pair = {NexusForce.voidForce, NexusForce.tide};
    final state = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: pair,
        NexusPlayer.beta: pair,
      },
    );
    final mirrored = _mirrorAndSwap(state);

    for (final difficulty in NexusAiDifficulty.values) {
      for (final persona in NexusAiPersona.values) {
        final action = NexusAi.chooseAction(
          state,
          difficulty: difficulty,
          persona: persona,
        );
        final mirroredAction = NexusAi.chooseAction(
          mirrored,
          difficulty: difficulty,
          persona: persona,
        );
        final expected = _mirrorAction(action);
        expect(mirroredAction.kind, expected.kind,
            reason: '${difficulty.label}/${persona.label}');
        expect(mirroredAction.source, expected.source,
            reason: '${difficulty.label}/${persona.label}');
        expect(mirroredAction.target, expected.target,
            reason: '${difficulty.label}/${persona.label}');
      }
    }
  });

  test('mirror-and-swap preserves legal action counts and initial resources', () {
    const pair = {NexusForce.nova, NexusForce.chronos};
    final state = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: pair,
        NexusPlayer.beta: pair,
      },
    );
    final mirrored = _mirrorAndSwap(state);

    expect(NexusEngine.legalActions(mirrored), hasLength(
      NexusEngine.legalActions(state).length,
    ));
    for (final player in NexusPlayer.values) {
      expect(mirrored.energyFor(player), state.energyFor(player.opponent));
      expect(mirrored.actionPointsFor(player),
          state.actionPointsFor(player.opponent));
    }
  });

  test('full AI matches preserve mirror symmetry across 24 decisions for every persona', () {
    const pair = {NexusForce.voidForce, NexusForce.tide};
    for (final persona in NexusAiPersona.values) {
      var state = NexusEngine.initialState(
        selectedForces: const {
          NexusPlayer.alpha: pair,
          NexusPlayer.beta: pair,
        },
      );
      var mirrored = _mirrorAndSwap(state);

      for (var decision = 0; decision < 24; decision++) {
        final ability = NexusAi.chooseAbilityAction(
          state,
          difficulty: NexusAiDifficulty.strategist,
          persona: persona,
        );
        final mirroredAbility = NexusAi.chooseAbilityAction(
          mirrored,
          difficulty: NexusAiDifficulty.strategist,
          persona: persona,
        );

        expect(mirroredAbility == null, ability == null,
            reason: '${persona.label}, decision $decision');
        if (ability != null) {
          final counterpart = mirroredAbility!;
          final expected = _mirrorAbility(ability);
          expect(counterpart.force, expected.force,
              reason: '${persona.label}, decision $decision');
          expect(counterpart.source, expected.source,
              reason: '${persona.label}, decision $decision');
          expect(counterpart.target, expected.target,
              reason: '${persona.label}, decision $decision');
          state = NexusAbilityEngine.apply(state, ability);
          mirrored = NexusAbilityEngine.apply(mirrored, counterpart);
        } else {
          final action = NexusAi.chooseAction(
            state,
            difficulty: NexusAiDifficulty.strategist,
            persona: persona,
          );
          final mirroredAction = NexusAi.chooseAction(
            mirrored,
            difficulty: NexusAiDifficulty.strategist,
            persona: persona,
          );
          final expected = _mirrorAction(action);
          expect(mirroredAction.kind, expected.kind,
              reason: '${persona.label}, decision $decision');
          expect(mirroredAction.source, expected.source,
              reason: '${persona.label}, decision $decision');
          expect(mirroredAction.target, expected.target,
              reason: '${persona.label}, decision $decision');
          state = NexusEngine.apply(state, action);
          mirrored = NexusEngine.apply(mirrored, mirroredAction);
        }
      }
    }
  });
}
