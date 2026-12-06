import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

NexusState fixture({
  required List<NexusNode> nodes,
  required NexusPlayer active,
  required Set<NexusForce> forces,
  int turn = 3,
  int alphaEnergy = 6,
  int betaEnergy = 6,
  NexusMoveRecord? lastMove,
  NexusDestructionRecord? lastDestruction,
}) => NexusState(
  nodes: {for (final node in nodes) node.position: node},
  energy: {NexusPlayer.alpha: alphaEnergy, NexusPlayer.beta: betaEnergy},
  actionPoints: {NexusPlayer.alpha: active == NexusPlayer.alpha ? 2 : 0,
    NexusPlayer.beta: active == NexusPlayer.beta ? 2 : 0},
  completedTurns: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 2},
  activePlayer: active,
  turnNumber: turn,
  selectedForces: {active: forces},
  lastMove: lastMove,
  lastDestruction: lastDestruction,
);

NexusNode n(String id, NexusPlayer owner, int q, int r, {bool shield = false}) =>
  NexusNode(id: id, owner: owner, position: HexCoord(q,r), shielded: shield);

void main() {
  test('timed round reset preserves the preceding-turn LIFE and CHRONOS windows', () {
    final state = fixture(
      active: NexusPlayer.alpha,
      forces: {NexusForce.life, NexusForce.chronos},
      turn: 10,
      nodes: [
        n('a-1', NexusPlayer.alpha, 3, -1),
        n('a-2', NexusPlayer.alpha, 2, -1),
        n('b-1', NexusPlayer.beta, -3, 1),
        n('b-2', NexusPlayer.beta, -2, 1),
      ],
      lastMove: NexusMoveRecord(
        owner: NexusPlayer.alpha,
        nodeId: 'a-1',
        from: const HexCoord(3, -2),
        to: const HexCoord(3, -1),
        turnNumber: 8,
      ),
      lastDestruction: NexusDestructionRecord(
        owner: NexusPlayer.alpha,
        nodeId: 'a-restored',
        position: const HexCoord(2, -1),
        destroyedBy: NexusPlayer.beta,
        turnNumber: 9,
      ),
    );
    final next = NexusAbilityEngine.beginNextRound(state);
    final available = NexusAbilityEngine.legalActions(next)
        .map((action) => action.force)
        .toSet();

    expect(next.turnNumber, 10);
    expect(next.roundNumber, 2);
    expect(available, containsAll({NexusForce.life, NexusForce.chronos}));
  });

  test('VOID displaces an adjacent enemy node into an empty neighbor', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.voidForce},
      nodes: [n('a1', NexusPlayer.alpha, 3,-1), n('b1', NexusPlayer.beta, 2,-1)],
    );
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (a) => a.force == NexusForce.voidForce);
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.nodes[action.target]?.id, 'b1');
    expect(next.energyFor(NexusPlayer.alpha), 3);
  });

  test('VOID consumes a Shield instead of displacing the target', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.voidForce},
      nodes: [n('a1', NexusPlayer.alpha, 3,-1),
        n('b1', NexusPlayer.beta, 2,-1, shield: true)],
    );
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (a) => a.force == NexusForce.voidForce);
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.nodes[action.source]?.shielded, isFalse);
    expect(next.nodes[action.source]?.position, action.source);
  });

  test('TIDE temporarily reconnects a disconnected friendly node', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.tide},
      nodes: [n('a-root', NexusPlayer.alpha, 3,-1),
        n('a-lost', NexusPlayer.alpha, 0,0)],
    );
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (a) => a.force == NexusForce.tide && a.target == NexusBoard.anchors[NexusPlayer.alpha]);
    final next = NexusAbilityEngine.apply(state, action);
    expect(NexusEngine.connectedNodeIds(next, NexusPlayer.alpha), contains('a-lost'));
    final opponentTurn = NexusEngine.endTurn(next);
    final ownersNextTurn = NexusEngine.endTurn(opponentTurn);
    expect(NexusEngine.connectedNodeIds(ownersNextTurn, NexusPlayer.alpha), isNot(contains('a-lost')));
  });

  test('TIDE reconnects a disconnected node to an existing connected node', () {
    final state = fixture(
      active: NexusPlayer.alpha,
      forces: {NexusForce.tide},
      nodes: [
        n('a-root', NexusPlayer.alpha, 3, -1),
        n('a-link', NexusPlayer.alpha, 2, -1),
        n('a-lost', NexusPlayer.alpha, 0, 0),
      ],
    );
    expect(NexusEngine.connectedNodeIds(state, NexusPlayer.alpha), isNot(contains('a-lost')));
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (candidate) => candidate.force == NexusForce.tide &&
          candidate.source == const HexCoord(0, 0) &&
          candidate.target == const HexCoord(2, -1),
    );
    final next = NexusAbilityEngine.apply(state, action);
    expect(NexusEngine.connectedNodeIds(next, NexusPlayer.alpha), contains('a-lost'));
    expect(next.nodes.values, hasLength(3));
  });

  test('NOVA grants an overcharge shield', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.nova},
      nodes: [n('a1', NexusPlayer.alpha, 3,-1)],
    );
    final next = NexusAbilityEngine.apply(state,
      NexusAbilityEngine.legalActions(state).single);
    expect(next.nodes.values.single.shielded, isTrue);
    expect(next.nodes.values.single.overcharged, isTrue);
  });

  test('using an ability as the final AP safely advances to the opponent', () {
    final state = fixture(
      active: NexusPlayer.alpha,
      forces: {NexusForce.nova},
      nodes: [n('a1', NexusPlayer.alpha, 3, -1)],
    ).copyWith(
      actionPoints: const {
        NexusPlayer.alpha: 1,
        NexusPlayer.beta: 0,
      },
    );
    final action = NexusAbilityEngine.legalActions(state).single;
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.activePlayer, NexusPlayer.beta);
    expect(next.actionPointsFor(NexusPlayer.alpha), 0);
    expect(next.actionPointsFor(NexusPlayer.beta), NexusEngine.actionsPerTurn);
    expect(next.nodes.values.single.overcharged, isTrue);
  });

  test('LIFE restores a node destroyed during the immediately previous turn', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.life}, turn: 5,
      nodes: [n('a-root', NexusPlayer.alpha, 3,-1)],
      lastDestruction: const NexusDestructionRecord(
        owner: NexusPlayer.alpha, nodeId: 'a-lost',
        position: HexCoord(2,-1), destroyedBy: NexusPlayer.beta, turnNumber: 4),
    );
    final action = NexusAbilityEngine.legalActions(state).single;
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.nodes[action.target]?.id, 'a-lost');
  });

  test('CHAOS suppresses an enemy controlled Relay', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.chaos},
      nodes: [n('a-root', NexusPlayer.alpha, 3,-1),
        n('b-root', NexusPlayer.beta, -3,1),
        n('b2', NexusPlayer.beta, -2,1),
        n('b3', NexusPlayer.beta, -1,1),
        n('b4', NexusPlayer.beta, 0,1),
        n('b5', NexusPlayer.beta, 1,0),
        n('b-relay', NexusPlayer.beta, 2,0)],
    );
    final next = NexusAbilityEngine.apply(state,
      NexusAbilityEngine.legalActions(state).single);
    expect(next.suppressedRelays, contains(const HexCoord(2,0)));
  });

  test('CHRONOS retains the previous own move after the opponent moves', () {
    var state = NexusEngine.initialState(
      selectedForces: const {
        NexusPlayer.alpha: {NexusForce.chronos, NexusForce.tide},
        NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
      },
    ).copyWith(
      actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
    );
    state = NexusEngine.apply(
      state,
      NexusAction.move(const HexCoord(3, -1), const HexCoord(3, -2)),
    );
    state = NexusEngine.apply(state, NexusAction.wait());
    // Simulate a legacy snapshot that stored only the global lastMove.
    state = state.copyWith(lastMovesByPlayer: const {});
    state = NexusEngine.apply(
      state,
      NexusAction.move(const HexCoord(-2, 1), const HexCoord(-3, 2)),
    );
    state = NexusEngine.apply(state, NexusAction.wait());

    expect(state.activePlayer, NexusPlayer.alpha);
    expect(state.lastMove?.owner, NexusPlayer.beta);
    expect(state.lastMoveFor(NexusPlayer.alpha)?.nodeId, 'a-1');
    final action = NexusAbilityEngine.legalActions(state).singleWhere(
      (candidate) => candidate.force == NexusForce.chronos,
    );
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.nodes[const HexCoord(3, -1)]?.id, 'a-1');
    expect(next.nodes.containsKey(const HexCoord(3, -2)), isFalse);
    expect(next.lastMove?.owner, NexusPlayer.beta);
    expect(next.lastMoveFor(NexusPlayer.alpha), isNull);
  });

  test('VOID displacement can complete the opponent TRIAD and award its Energy', () {
    final state = fixture(
      active: NexusPlayer.alpha,
      forces: {NexusForce.voidForce},
      alphaEnergy: 6,
      betaEnergy: 2,
      nodes: [
        n('a-root', NexusPlayer.alpha, 3, -1),
        n('b-root', NexusPlayer.beta, -3, 1),
        n('b-chain', NexusPlayer.beta, -2, 1),
        n('b-link', NexusPlayer.beta, -1, 1),
        n('b-center', NexusPlayer.beta, 0, 0),
        n('b-other', NexusPlayer.beta, 1, -1),
        n('b-victim', NexusPlayer.beta, 2, 0),
      ],
    );
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (candidate) => candidate.force == NexusForce.voidForce &&
          candidate.source == const HexCoord(2, 0) &&
          candidate.target == const HexCoord(1, 0),
    );
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.triadRewarded, contains(NexusPlayer.beta));
    expect(next.energyFor(NexusPlayer.beta), 3);
  });

  test('VOID displacement can complete the opponent BRIDGE and grant its move', () {
    final state = fixture(
      active: NexusPlayer.alpha,
      forces: {NexusForce.voidForce},
      alphaEnergy: 6,
      betaEnergy: 2,
      nodes: [
        n('a-root', NexusPlayer.alpha, 3, -1),
        n('a-chain', NexusPlayer.alpha, 2, -1),
        n('b-root', NexusPlayer.beta, -3, 1),
        n('b-chain', NexusPlayer.beta, -2, 1),
        n('b-link', NexusPlayer.beta, -1, 1),
        n('b-center', NexusPlayer.beta, 0, 0),
        n('b-chain-2', NexusPlayer.beta, 0, 1),
        n('b-chain-3', NexusPlayer.beta, 1, 1),
        n('b-victim', NexusPlayer.beta, 1, 0),
      ],
    );
    final action = NexusAbilityEngine.legalActions(state).firstWhere(
      (candidate) => candidate.force == NexusForce.voidForce &&
          candidate.source == const HexCoord(1, 0) &&
          candidate.target == const HexCoord(2, 0),
    );
    final next = NexusAbilityEngine.apply(state, action);
    expect(next.bridgeRewarded, contains(NexusPlayer.beta));
    expect(next.bridgeMoveDiscountReady, contains(NexusPlayer.beta));
  });

  test('CROWN protection survives formation break until CHAOS consumes it', () {
    var state = fixture(
      active: NexusPlayer.beta,
      forces: {NexusForce.tide},
      nodes: [
        n('a-root', NexusPlayer.alpha, 3, -1),
        n('b-root', NexusPlayer.beta, -3, 1),
        n('b-chain', NexusPlayer.beta, -2, 1),
        n('b-link', NexusPlayer.beta, -1, 1),
        n('b-center', NexusPlayer.beta, 0, 0),
        n('b-left', NexusPlayer.beta, 0, -1),
      ],
    ).copyWith(
      selectedForces: const {
        NexusPlayer.alpha: {NexusForce.chaos},
        NexusPlayer.beta: {NexusForce.tide},
      },
    );
    state = NexusEngine.apply(state, NexusAction.deploy(const HexCoord(1, 0)));
    expect(state.crownProtectedRelays[NexusPlayer.beta],
        contains(const HexCoord(0, 0)));
    state = NexusEngine.endTurn(state);
    state = NexusEngine.endTurn(state);
    state = NexusEngine.apply(
      state,
      NexusAction.move(const HexCoord(0, -1), const HexCoord(1, -1)),
    );
    state = NexusEngine.endTurn(state);
    expect(NexusEngine.crownRelays(state, NexusPlayer.beta), isEmpty);
    final chaos = NexusAbilityAction(
      force: NexusForce.chaos,
      target: const HexCoord(0, 0),
    );
    state = NexusAbilityEngine.apply(state, chaos);
    expect(state.crownWardsUsed, contains(const HexCoord(0, 0)));
    expect(state.suppressedRelays, isNot(contains(const HexCoord(0, 0))));
    state = state.copyWith(
      usedAbilities: const {
        NexusPlayer.alpha: <NexusForce>{},
        NexusPlayer.beta: <NexusForce>{},
      },
      energy: const {NexusPlayer.alpha: 6, NexusPlayer.beta: 6},
    );
    state = NexusAbilityEngine.apply(state, chaos);
    expect(state.suppressedRelays, contains(const HexCoord(0, 0)));
  });

  test('Endless force cooldown becomes ready after ten completed owner turns', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.nova},
      nodes: [n('a1', NexusPlayer.alpha, 3,-1),
        n('a2', NexusPlayer.alpha, 2,-1)],
    ).copyWith(endlessMode: true);
    final firstAction = NexusAbilityEngine.legalActions(state).firstWhere(
      (action) => action.target == const HexCoord(3,-1));
    final first = NexusAbilityEngine.apply(state, firstAction);
    expect(NexusAbilityEngine.legalActions(first), isEmpty);
    final ready = first.copyWith(
      completedTurns: const {NexusPlayer.alpha: 12, NexusPlayer.beta: 2},
    );
    expect(NexusAbilityEngine.legalActions(ready), isNotEmpty);
  });

  test('an ability cannot be used twice before the next round', () {
    final state = fixture(
      active: NexusPlayer.alpha, forces: {NexusForce.nova},
      nodes: [n('a1', NexusPlayer.alpha, 3,-1),
        n('a2', NexusPlayer.alpha, 2,-1)],
    );
    final firstTarget = NexusAbilityEngine.legalActions(state).firstWhere(
      (action) => action.target == const HexCoord(3,-1));
    final once = NexusAbilityEngine.apply(state, firstTarget);
    expect(NexusAbilityEngine.legalActions(once), isEmpty);
    final reset = NexusAbilityEngine.beginNextRound(once);
    expect(NexusAbilityEngine.legalActions(reset), isNotEmpty);
    expect(reset.roundNumber, 2);
  });
}
