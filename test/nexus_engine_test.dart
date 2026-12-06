import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  group('Nexus board geometry', () {
    test('contains exactly 37 legal cells', () {
      expect(NexusBoard.cells, hasLength(37));
      expect(NexusBoard.cells.toSet(), hasLength(37));
      expect(NexusBoard.cells.every(NexusBoard.contains), isTrue);
    });

    test('defines seven Relays and two immutable Anchors', () {
      expect(NexusBoard.relays, hasLength(7));
      expect(NexusBoard.anchors, hasLength(2));
      expect(NexusBoard.relays.every(NexusBoard.contains), isTrue);
      expect(NexusBoard.anchors.values.every(NexusBoard.contains), isTrue);
    });

    test('every listed neighbour is exactly one hex step away and adjacency is reciprocal', () {
      for (final cell in NexusBoard.cells) {
        for (final neighbor in cell.neighbors) {
          expect(cell.distanceTo(neighbor), 1);
          if (NexusBoard.contains(neighbor)) {
            expect(neighbor.neighbors, contains(cell));
          }
        }
      }
      expect(
        NexusBoard.relays.intersection(NexusBoard.anchors.values.toSet()),
        isEmpty,
      );
    });
  });

  test('initial state rejects a force selection that is not two distinct forces per player', () {
    expect(
      () => NexusEngine.initialState(
        selectedForces: const {
          NexusPlayer.alpha: {NexusForce.voidForce},
          NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
        },
      ),
      throwsA(isA<NexusRuleViolation>()),
    );
    expect(
      () => NexusEngine.initialState(
        selectedForces: const {
          NexusPlayer.alpha: {NexusForce.voidForce, NexusForce.tide},
        },
      ),
      throwsA(isA<NexusRuleViolation>()),
    );
    expect(
      () => NexusEngine.initialState(
        selectedForces: const {
          NexusPlayer.alpha: {
            NexusForce.voidForce,
            NexusForce.tide,
            NexusForce.nova,
          },
          NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
        },
      ),
      throwsA(isA<NexusRuleViolation>()),
    );
  });

  group('Nexus initial state and connectivity', () {
    test('creates two connected starting nodes for each player', () {
      final state = NexusEngine.initialState();

      expect(state.nodes, hasLength(4));
      expect(
        NexusEngine.connectedNodeIds(state, NexusPlayer.alpha),
        {'a-1', 'a-2'},
      );
      expect(
        NexusEngine.connectedNodeIds(state, NexusPlayer.beta),
        {'b-1', 'b-2'},
      );
      expect(state.activePlayer, NexusPlayer.alpha);
      expect(state.energyFor(NexusPlayer.alpha), 3);
      expect(state.energyFor(NexusPlayer.beta), 3);
      expect(state.actionPointsFor(NexusPlayer.alpha), 1);
    });

    test('moving a bridge node immediately disconnects its dependent node', () {
      final state = NexusEngine.initialState();

      final moved = NexusEngine.apply(
        state,
        NexusAction.move(
          const HexCoord(2, -1),
          const HexCoord(2, -2),
        ),
      );

      expect(
        NexusEngine.connectedNodeIds(moved, NexusPlayer.alpha),
        {'a-1'},
      );
      expect(moved.nodes.containsKey(const HexCoord(2, -2)), isTrue);
      expect(moved.nodes.containsKey(const HexCoord(2, -1)), isFalse);
    });
  });

  group('Nexus basic actions', () {
    test('deploys beside the connected network and spends resources', () {
      final state = NexusEngine.initialState();
      final next = NexusEngine.apply(
        state,
        NexusAction.deploy(const HexCoord(1, -1)),
      );

      expect(next.nodes[const HexCoord(1, -1)]?.owner, NexusPlayer.alpha);
      expect(next.energyFor(NexusPlayer.alpha), 2);
      expect(next.actionPointsFor(NexusPlayer.alpha), 0);
      expect(next.activePlayer, NexusPlayer.beta);
      expect(next.actionPointsFor(NexusPlayer.beta), 1);
      expect(
        NexusEngine.connectedNodeIds(next, NexusPlayer.alpha),
        contains('a-3'),
      );
    });

    test('rejects a remote deployment without mutating the original state', () {
      final state = NexusEngine.initialState();

      expect(
        () => NexusEngine.apply(
          state,
          NexusAction.deploy(const HexCoord(0, 0)),
        ),
        throwsA(isA<NexusRuleViolation>()),
      );
      expect(state.nodes, hasLength(4));
      expect(state.energyFor(NexusPlayer.alpha), 3);
      expect(state.actionPointsFor(NexusPlayer.alpha), 1);
    });

    test('Fortify grants one Shield and prevents stacking', () {
      final state = NexusEngine.initialState().copyWith(
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
      );
      final fortified = NexusEngine.apply(
        state,
        NexusAction.fortify(const HexCoord(3, -1)),
      );

      expect(fortified.nodes[const HexCoord(3, -1)]?.shielded, isTrue);
      expect(
        () => NexusEngine.apply(
          fortified,
          NexusAction.fortify(const HexCoord(3, -1)),
        ),
        throwsA(isA<NexusRuleViolation>()),
      );
    });

    test('Strike consumes a Shield before removing the node', () {
      final initial = NexusState(
        nodes: {
          const HexCoord(3, -1): const NexusNode(
            id: 'a-1',
            owner: NexusPlayer.alpha,
            position: HexCoord(3, -1),
          ),
          const HexCoord(2, -1): const NexusNode(
            id: 'b-1',
            owner: NexusPlayer.beta,
            position: HexCoord(2, -1),
            shielded: true,
          ),
          const HexCoord(-2, 1): const NexusNode(
            id: 'b-2',
            owner: NexusPlayer.beta,
            position: HexCoord(-2, 1),
          ),
        },
        energy: const {
          NexusPlayer.alpha: 6,
          NexusPlayer.beta: 3,
        },
        actionPoints: const {
          NexusPlayer.alpha: 2,
          NexusPlayer.beta: 0,
        },
        completedTurns: const {
          NexusPlayer.alpha: 0,
          NexusPlayer.beta: 0,
        },
        activePlayer: NexusPlayer.alpha,
      );

      final firstStrike = NexusEngine.apply(
        initial,
        NexusAction.strike(
          const HexCoord(3, -1),
          const HexCoord(2, -1),
        ),
      );
      expect(firstStrike.nodes[const HexCoord(2, -1)]?.shielded, isFalse);
      expect(firstStrike.nodes, hasLength(3));

      final secondStrike = NexusEngine.apply(
        firstStrike,
        NexusAction.strike(
          const HexCoord(3, -1),
          const HexCoord(2, -1),
        ),
      );
      expect(secondStrike.nodes.containsKey(const HexCoord(2, -1)), isFalse);
      expect(secondStrike.nodes, hasLength(2));
    });

    test('NOVA overcharge consumes its shield and drains one attacker Energy', () {
      final state = NexusState(
        nodes: {
          const HexCoord(3, -1): const NexusNode(
            id: 'a-1', owner: NexusPlayer.alpha,
            position: HexCoord(3, -1),
          ),
          const HexCoord(2, -1): const NexusNode(
            id: 'b-1', owner: NexusPlayer.beta,
            position: HexCoord(2, -1),
            shielded: true,
            overcharged: true,
          ),
        },
        energy: const {NexusPlayer.alpha: 6, NexusPlayer.beta: 3},
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
        completedTurns: const {NexusPlayer.alpha: 0, NexusPlayer.beta: 0},
        activePlayer: NexusPlayer.alpha,
      );
      final next = NexusEngine.apply(
        state,
        NexusAction.strike(
          const HexCoord(3, -1),
          const HexCoord(2, -1),
        ),
      );
      expect(next.energyFor(NexusPlayer.alpha), 3);
      expect(next.nodes[const HexCoord(2, -1)]?.shielded, isFalse);
      expect(next.nodes[const HexCoord(2, -1)]?.overcharged, isFalse);
    });

    test('responder receives a full opening turn to answer first-player initiative', () {
      var state = NexusEngine.initialState();

      expect(state.actionPointsFor(NexusPlayer.alpha), 1);
      state = NexusEngine.apply(state, NexusAction.wait());
      expect(state.activePlayer, NexusPlayer.beta);
      expect(state.actionPointsFor(NexusPlayer.beta), 2);

      state = NexusEngine.apply(state, NexusAction.wait());
      expect(state.activePlayer, NexusPlayer.beta);
      expect(state.actionPointsFor(NexusPlayer.beta), 1);
      state = NexusEngine.apply(state, NexusAction.wait());
      expect(state.activePlayer, NexusPlayer.alpha);
      expect(state.actionPointsFor(NexusPlayer.alpha), 2);
      expect(state.energyFor(NexusPlayer.alpha), 5);

      state = NexusEngine.apply(state, NexusAction.wait());
      expect(state.activePlayer, NexusPlayer.alpha);
      expect(state.actionPointsFor(NexusPlayer.alpha), 1);
      state = NexusEngine.apply(state, NexusAction.wait());
      expect(state.activePlayer, NexusPlayer.beta);
      expect(state.actionPointsFor(NexusPlayer.beta), 2);
      expect(state.energyFor(NexusPlayer.beta), 5);
    });
  });

  group('NEXUS constellation rewards', () {
    test('TRIAD grants exactly one Energy when first completed in a round', () {
      final state = NexusEngine.initialState().copyWith(
        energy: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 3},
      );
      final next = NexusEngine.apply(
        state,
        NexusAction.deploy(const HexCoord(3, -2)),
      );

      expect(next.energyFor(NexusPlayer.alpha), 2);
      expect(next.triadRewarded, contains(NexusPlayer.alpha));
    });

    test('BRIDGE grants one free MOVE and exposes it even at zero Energy', () {
      final initial = NexusEngine.initialState().copyWith(
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
      );
      final nodes = Map<HexCoord, NexusNode>.of(initial.nodes);
      final first = nodes.remove(const HexCoord(3, -1))!;
      final second = nodes.remove(const HexCoord(2, -1))!;
      nodes[const HexCoord(2, 0)] = first.copyWith(position: const HexCoord(2, 0));
      nodes[const HexCoord(1, 0)] = second.copyWith(position: const HexCoord(1, 0));
      nodes[const HexCoord(0, 1)] = const NexusNode(
        id: 'a-3', owner: NexusPlayer.alpha, position: HexCoord(0, 1));
      nodes[const HexCoord(0, 2)] = const NexusNode(
        id: 'a-4', owner: NexusPlayer.alpha, position: HexCoord(0, 2));
      final state = initial.copyWith(
        nodes: nodes,
        energy: const {NexusPlayer.alpha: 0, NexusPlayer.beta: 3},
        suppressedRelays: {const HexCoord(2, 0)},
      );

      final formed = NexusEngine.apply(state, NexusAction.wait());
      expect(formed.bridgeRewarded, contains(NexusPlayer.alpha));
      expect(formed.bridgeMoveDiscountReady, contains(NexusPlayer.alpha));
      final move = NexusEngine.legalActions(formed).firstWhere(
        (action) => action.kind == NexusActionKind.move &&
            action.source == const HexCoord(0, 2) &&
            action.target == const HexCoord(1, 2),
      );
      final moved = NexusEngine.apply(formed, move);
      expect(moved.energyFor(NexusPlayer.alpha), 0);
      expect(moved.bridgeMoveDiscountReady, isNot(contains(NexusPlayer.alpha)));
      expect(moved.nodes[const HexCoord(1, 2)]?.id, 'a-4');
    });
  });

}
