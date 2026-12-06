import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

HexCoord _rotate(HexCoord cell) => HexCoord(-cell.q, -cell.r);

String _pairName(Set<NexusForce> pair) =>
    (pair.map((force) => force.name).toList()..sort()).join('+');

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
      nodeId: mirroredIds[link.nodeId] ?? link.nodeId,
      connectedNodeId: link.connectedNodeId == null
          ? null
          : mirroredIds[link.connectedNodeId] ?? link.connectedNodeId,
      connectsToAnchor: link.connectsToAnchor,
    )).toList(),
    suppressedRelays: state.suppressedRelays.map(_rotate).toSet(),
    crownWardsUsed: state.crownWardsUsed.map(_rotate).toSet(),
    crownProtectedRelays: {
      for (final player in NexusPlayer.values)
        _swap(player):
            state.crownProtectedRelays[player]!.map(_rotate).toSet(),
    },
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
      nodeId: mirroredIds[state.lastDestruction!.nodeId] ??
          state.lastDestruction!.nodeId,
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

  test('mirror helper preserves temporary wards, TIDE links, and restoration records', () {
    const pair = {NexusForce.tide, NexusForce.life};
    final initial = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: pair,
        NexusPlayer.beta: pair,
      },
    );
    final alphaNode = initial.nodes[const HexCoord(3, -1)]!;
    final alphaNeighbor = initial.nodes[const HexCoord(2, -1)]!;
    final state = initial.copyWith(
      crownProtectedRelays: {
        NexusPlayer.alpha: {const HexCoord(0, 0)},
        NexusPlayer.beta: {const HexCoord(2, 0)},
      },
      tideLinks: [
        NexusTideLink(
          owner: NexusPlayer.alpha,
          nodeId: alphaNode.id,
          connectedNodeId: alphaNeighbor.id,
        ),
      ],
      lastDestruction: NexusDestructionRecord(
        owner: NexusPlayer.alpha,
        nodeId: alphaNode.id,
        position: alphaNode.position,
        destroyedBy: NexusPlayer.beta,
        turnNumber: 1,
      ),
    );
    final mirrored = _mirrorAndSwap(state);
    expect(mirrored.crownProtectedRelays[NexusPlayer.alpha],
        {const HexCoord(-2, 0)});
    expect(mirrored.crownProtectedRelays[NexusPlayer.beta],
        {const HexCoord(0, 0)});
    expect(mirrored.tideLinks.single.owner, NexusPlayer.beta);
    expect(mirrored.tideLinks.single.nodeId,
        mirrored.nodes[_rotate(alphaNode.position)]!.id);
    expect(mirrored.tideLinks.single.connectedNodeId,
        mirrored.nodes[_rotate(alphaNeighbor.position)]!.id);
    expect(mirrored.lastDestruction!.owner, NexusPlayer.beta);
    expect(mirrored.lastDestruction!.destroyedBy, NexusPlayer.alpha);
    expect(mirrored.lastDestruction!.nodeId,
        mirrored.nodes[_rotate(alphaNode.position)]!.id);
  });

  test('all force-pair matchups preserve mirror-symmetric AI decisions', () {
    const forces = NexusForce.values;
    final pairs = [
      for (var i = 0; i < forces.length; i++)
        for (var j = i + 1; j < forces.length; j++)
          {forces[i], forces[j]},
    ];

    for (final alphaPair in pairs) {
      for (final betaPair in pairs) {
        var state = NexusEngine.initialState(
          selectedForces: {
            NexusPlayer.alpha: alphaPair,
            NexusPlayer.beta: betaPair,
          },
        );
        var mirrored = _mirrorAndSwap(state);
        for (var decision = 0; decision < 32; decision++) {
          final ability = NexusAi.chooseAbilityAction(
            state,
            difficulty: NexusAiDifficulty.strategist,
            persona: NexusAiPersona.balanced,
          );
          final mirroredAbility = NexusAi.chooseAbilityAction(
            mirrored,
            difficulty: NexusAiDifficulty.strategist,
            persona: NexusAiPersona.balanced,
          );
          expect(mirroredAbility == null, ability == null,
              reason: '${_pairName(alphaPair)} vs ${_pairName(betaPair)} at $decision');
          if (ability != null) {
            final counterpart = mirroredAbility!;
            final expected = _mirrorAbility(ability);
            expect(counterpart.force, expected.force);
            expect(counterpart.source, expected.source);
            expect(counterpart.target, expected.target);
            state = NexusAbilityEngine.apply(state, ability);
            mirrored = NexusAbilityEngine.apply(mirrored, counterpart);
          } else {
            final action = NexusAi.chooseAction(
              state,
              difficulty: NexusAiDifficulty.strategist,
              persona: NexusAiPersona.balanced,
            );
            final mirroredAction = NexusAi.chooseAction(
              mirrored,
              difficulty: NexusAiDifficulty.strategist,
              persona: NexusAiPersona.balanced,
            );
            final expected = _mirrorAction(action);
            expect(mirroredAction.kind, expected.kind,
                reason: '${_pairName(alphaPair)} vs ${_pairName(betaPair)} at $decision');
            expect(mirroredAction.source, expected.source);
            expect(
              mirroredAction.target,
              expected.target,
              reason: '${_pairName(alphaPair)} vs ${_pairName(betaPair)} at $decision',
            );
            state = NexusEngine.apply(state, action);
            mirrored = NexusEngine.apply(mirrored, mirroredAction);
          }
        }
      }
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
  test('mirrored first-seat reversal preserves every judge category', () {
    const pair = {NexusForce.voidForce, NexusForce.tide};
    var first = NexusEngine.initialState(selectedForces: const {
      NexusPlayer.alpha: pair,
      NexusPlayer.beta: pair,
    });
    var second = _mirrorAndSwap(first);
    final firstRound = NexusRoundAccumulator();
    final secondRound = NexusRoundAccumulator();

    void recordImpact(
      NexusRoundAccumulator round,
      NexusState before,
      NexusState after,
      NexusPlayer actor, {
      NexusAction? action,
      NexusAbilityAction? ability,
    }) {
      if (action?.kind == NexusActionKind.strike && action?.target != null) {
        final victim = before.nodes[action!.target];
        round.recordTacticalImpact(actor, victim?.shielded == true ? .5 : 2);
      }
      final enemyBefore = NexusEngine.connectedNodeIds(before, actor.opponent);
      final enemyAfter = NexusEngine.connectedNodeIds(after, actor.opponent);
      final stillPresent = after.nodes.values.map((node) => node.id).toSet();
      round.recordTacticalImpact(
        actor,
        enemyBefore.difference(enemyAfter).where(stillPresent.contains).length.toDouble(),
      );
      if (ability?.force == NexusForce.voidForce &&
          before.nodes[ability?.source]?.shielded == true) {
        round.recordTacticalImpact(actor, .5);
      }
    }

    for (var decision = 0; decision < 32; decision++) {
      for (final simulation in [
        (first, firstRound, true),
        (second, secondRound, false),
      ]) {
        final state = simulation.$1;
        final round = simulation.$2;
        final before = state;
        final actor = state.activePlayer;
        final ability = NexusAi.chooseAbilityAction(
          state,
          difficulty: NexusAiDifficulty.strategist,
          persona: NexusAiPersona.balanced,
        );
        if (ability != null) {
          final next = NexusAbilityEngine.apply(state, ability);
          recordImpact(round, before, next, actor, ability: ability);
          if (simulation.$3) {
            first = next;
          } else {
            second = next;
          }
        } else {
          final action = NexusAi.chooseAction(
            state,
            difficulty: NexusAiDifficulty.strategist,
            persona: NexusAiPersona.balanced,
          );
          final next = NexusEngine.apply(state, action);
          recordImpact(round, before, next, actor, action: action);
          if (simulation.$3) {
            first = next;
          } else {
            second = next;
          }
        }
        round.sample(simulation.$3 ? first : second, seconds: 1);
      }
    }

    for (final player in NexusPlayer.values) {
      for (final formation in NexusObjectives.formations(first).forPlayer(player)) {
        firstRound.recordFormation(player, formation);
      }
      for (final formation in NexusObjectives.formations(second).forPlayer(player)) {
        secondRound.recordFormation(player, formation);
      }
    }

    final firstScore = NexusJudgeScorecard.score(
      alpha: firstRound.performanceFor(NexusPlayer.alpha),
      beta: firstRound.performanceFor(NexusPlayer.beta),
    );
    final secondScore = NexusJudgeScorecard.score(
      alpha: secondRound.performanceFor(NexusPlayer.alpha),
      beta: secondRound.performanceFor(NexusPlayer.beta),
    );

    for (final category in NexusJudgeCategory.values) {
      expect(
        firstScore.alphaByCategory[category],
        closeTo(secondScore.betaByCategory[category]!, 0.000001),
        reason: 'Alpha first-seat vs mirrored Beta second-seat: $category',
      );
      expect(
        firstScore.betaByCategory[category],
        closeTo(secondScore.alphaByCategory[category]!, 0.000001),
        reason: 'Beta second-seat vs mirrored Alpha first-seat: $category',
      );
    }
    expect(firstScore.alphaTotal, closeTo(secondScore.betaTotal, 0.000001));
    expect(firstScore.betaTotal, closeTo(secondScore.alphaTotal, 0.000001));
  });


}
