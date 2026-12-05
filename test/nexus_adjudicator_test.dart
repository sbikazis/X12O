import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_adjudicator.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

NexusState boardState({
  required List<NexusNode> nodes,
  required NexusPlayer active,
  int turn = 1,
  Set<NexusForce> alphaForces = const {},
}) => NexusState(
  nodes: {for (final node in nodes) node.position: node},
  energy: const {NexusPlayer.alpha: 6, NexusPlayer.beta: 6},
  actionPoints: {
    NexusPlayer.alpha: active == NexusPlayer.alpha ? 2 : 0,
    NexusPlayer.beta: active == NexusPlayer.beta ? 2 : 0,
  },
  completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
  activePlayer: active,
  turnNumber: turn,
  selectedForces: {NexusPlayer.alpha: alphaForces},
);

NexusNode node(String id, NexusPlayer owner, HexCoord position) =>
    NexusNode(id: id, owner: owner, position: position);

void main() {
  test('Core Collapse wins only when no connected node and no recovery exists', () {
    final blocked = <NexusNode>[
      node('a-lost', NexusPlayer.alpha, const HexCoord(0,0)),
      node('b1', NexusPlayer.beta, const HexCoord(3,-1)),
      node('b2', NexusPlayer.beta, const HexCoord(2,0)),
      node('b3', NexusPlayer.beta, const HexCoord(2,1)),
      node('b4', NexusPlayer.beta, const HexCoord(3,1)),
    ];
    final state = boardState(nodes: blocked, active: NexusPlayer.alpha);
    final result = NexusMatchAdjudicator().checkTurnStart(state);
    expect(result?.winner, NexusPlayer.beta);
    expect(result?.reason, NexusVictoryReason.coreCollapse);
  });

  test('TIDE prevents Core Collapse when it can reconnect a lost node', () {
    final state = boardState(
      nodes: [
        node('a-root-lost', NexusPlayer.alpha, const HexCoord(0,0)),
        node('b1', NexusPlayer.beta, const HexCoord(3,-1)),
        node('b2', NexusPlayer.beta, const HexCoord(2,0)),
        node('b3', NexusPlayer.beta, const HexCoord(2,1)),
        node('b4', NexusPlayer.beta, const HexCoord(3,1)),
      ],
      active: NexusPlayer.alpha,
      alphaForces: {NexusForce.tide},
    );
    expect(NexusMatchAdjudicator().checkTurnStart(state), isNull);
  });

  test('Nexus Dominance requires surviving the complete response turn', () {
    final nodes = [
      for (final cell in NexusBoard.cells)
        node('a-${cell.q}-${cell.r}', NexusPlayer.alpha, cell),
    ];
    final adjudicator = NexusMatchAdjudicator();
    final claim = boardState(nodes: nodes, active: NexusPlayer.alpha, turn: 5);
    expect(adjudicator.observeAfterAction(claim), isNull);
    expect(adjudicator.dominanceClaimant, NexusPlayer.alpha);

    final opponentResponse = claim.copyWith(
      activePlayer: NexusPlayer.beta,
      turnNumber: 6,
      completedTurns: const {
        NexusPlayer.alpha: 2,
        NexusPlayer.beta: 1,
      },
    );
    expect(adjudicator.observeAfterAction(opponentResponse), isNull);

    final afterResponse = opponentResponse.copyWith(
      activePlayer: NexusPlayer.alpha,
      turnNumber: 7,
      completedTurns: const {
        NexusPlayer.alpha: 2,
        NexusPlayer.beta: 2,
      },
    );
    expect(adjudicator.observeAfterAction(afterResponse)?.winner, NexusPlayer.alpha);
  });


  test('Dominance created on the final action waits exactly one opponent turn', () {
    final nodes = [
      for (final cell in NexusBoard.cells)
        node('a-${cell.q}-${cell.r}', NexusPlayer.alpha, cell),
    ];
    final claim = boardState(
      nodes: nodes,
      active: NexusPlayer.beta,
      turn: 6,
    ).copyWith(
      completedTurns: const {
        NexusPlayer.alpha: 2,
        NexusPlayer.beta: 1,
      },
    );
    final adjudicator = NexusMatchAdjudicator();
    expect(adjudicator.observeAfterAction(claim), isNull);
    final afterOneOpponentTurn = claim.copyWith(
      activePlayer: NexusPlayer.alpha,
      turnNumber: 7,
      completedTurns: const {
        NexusPlayer.alpha: 2,
        NexusPlayer.beta: 2,
      },
    );
    expect(
      adjudicator.observeAfterAction(afterOneOpponentTurn)?.winner,
      NexusPlayer.alpha,
    );
  });

  test('claims dominance created for the non-active player by the last action', () {
    final nodes = [
      for (final cell in NexusBoard.cells)
        if (!NexusBoard.isAnchor(cell))
          node('b-${cell.q}-${cell.r}', NexusPlayer.beta, cell),
    ];
    final state = boardState(nodes: nodes, active: NexusPlayer.alpha, turn: 8);
    final adjudicator = NexusMatchAdjudicator();

    expect(adjudicator.observeAfterAction(state), isNull);
    expect(adjudicator.dominanceClaimant, NexusPlayer.beta);
  });

  test('losing a Relay during the response window cancels Dominance', () {
    final nodes = [
      for (final cell in NexusBoard.cells)
        node('a-${cell.q}-${cell.r}', NexusPlayer.alpha, cell),
    ];
    final adjudicator = NexusMatchAdjudicator();
    final claim = boardState(nodes: nodes, active: NexusPlayer.alpha, turn: 5);
    adjudicator.observeAfterAction(claim);
    final lostControl = claim.copyWith(
      nodes: {
        for (final entry in claim.nodes.entries)
          if (entry.key != const HexCoord(0,0)) entry.key: entry.value,
      },
      activePlayer: NexusPlayer.beta,
      turnNumber: 6,
    );
    expect(adjudicator.observeAfterAction(lostControl), isNull);
    expect(adjudicator.dominanceClaimant, isNull);
  });

  test('surrender and time forfeits resolve to the opponent', () {
    final adjudicator = NexusMatchAdjudicator();
    expect(adjudicator.declareSurrender(NexusPlayer.alpha).winner, NexusPlayer.beta);
    final second = NexusMatchAdjudicator();
    expect(second.declareTimeForfeit(NexusPlayer.beta).winner, NexusPlayer.alpha);
  });
}
