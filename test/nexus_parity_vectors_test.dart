import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_types.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';

void main() {
  final vectors = jsonDecode(
    File('test/fixtures/nexus_parity_vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  NexusPlayer player(String seat) =>
      seat == 'A' ? NexusPlayer.alpha : NexusPlayer.beta;

  HexCoord coord(List<dynamic> value) =>
      HexCoord(value[0] as int, value[1] as int);

  NexusAction action(Map<String, dynamic> value) {
    final target = value['target'] == null
        ? null
        : coord(value['target'] as List<dynamic>);
    final source = value['source'] == null
        ? null
        : coord(value['source'] as List<dynamic>);
    return switch (value['type']) {
      'deploy' => NexusAction.deploy(target!),
      'move' => NexusAction.move(source!, target!),
      'strike' => NexusAction.strike(source!, target!),
      'fortify' => NexusAction.fortify(target!),
      'wait' => NexusAction.wait(),
      _ => throw StateError('Unknown vector action: ${value['type']}'),
    };
  }


  group('Shared Dart/Worker NEXUS ability vectors', () {
    for (final rawScenario in vectors['abilityScenarios'] as List<dynamic>) {
      final scenario = rawScenario as Map<String, dynamic>;
      test('replays ${scenario['id']}', () {
        final forceConfig = scenario['forces'] as Map<String, dynamic>;
        Set<NexusForce> forcesFor(String seat) =>
            (forceConfig[seat] as List<dynamic>).map((name) =>
              NexusForce.values.firstWhere((force) => force.title == name),
            ).toSet();
        var state = NexusEngine.initialState(
          selectedForces: {
            NexusPlayer.alpha: forcesFor('A'),
            NexusPlayer.beta: forcesFor('B'),
          },
        );

        final setup = scenario['setup'] as Map<String, dynamic>;
        final positions = setup['positions'] as List<dynamic>;
        final nodes = Map<HexCoord, NexusNode>.of(state.nodes);
        for (final raw in positions) {
          final item = raw as Map<String, dynamic>;
          final old = nodes.values.firstWhere((node) => node.id == item['id']);
          nodes.remove(old.position);
          final nextPosition = coord(item['position'] as List<dynamic>);
          nodes[nextPosition] = old.copyWith(position: nextPosition);
        }
        NexusDestructionRecord? destruction;
        if (setup['lastDestruction'] != null) {
          final record = setup['lastDestruction'] as Map<String, dynamic>;
          destruction = NexusDestructionRecord(
            owner: player(record['owner'] as String),
            nodeId: record['nodeId'] as String,
            position: coord(record['position'] as List<dynamic>),
            destroyedBy: player(record['destroyedBy'] as String),
            turnNumber: record['turnNumber'] as int,
          );
        }
        NexusMoveRecord? move;
        if (setup['lastMove'] != null) {
          final record = setup['lastMove'] as Map<String, dynamic>;
          move = NexusMoveRecord(
            owner: player(record['owner'] as String),
            nodeId: record['nodeId'] as String,
            from: coord(record['from'] as List<dynamic>),
            to: coord(record['to'] as List<dynamic>),
            turnNumber: record['turnNumber'] as int,
          );
        }
        final protected = <NexusPlayer, Set<HexCoord>>{
          for (final side in NexusPlayer.values)
            side: ((setup['crownProtectedRelays'] as Map<String, dynamic>?)?[side.shortCode]
                    as List<dynamic>? ?? const [])
                .map((position) => coord(position as List<dynamic>))
                .toSet(),
        };
        state = state.copyWith(
          nodes: nodes,
          actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
          turnNumber: setup['turnNumber'] as int? ?? state.turnNumber,
          lastDestruction: destruction,
          lastMove: move,
          crownProtectedRelays: setup['crownProtectedRelays'] == null
              ? state.crownProtectedRelays
              : protected,
        );

        for (final rawAbility in scenario['abilities'] as List<dynamic>) {
          final ability = rawAbility as Map<String, dynamic>;
          expect(state.activePlayer.shortCode, ability['seat']);
          final force = NexusForce.values.firstWhere(
            (item) => item.title == ability['force'],
          );
          state = NexusAbilityEngine.apply(
            state,
            NexusAbilityAction(
              force: force,
              source: ability['source'] == null
                  ? null
                  : coord(ability['source'] as List<dynamic>),
              target: coord(ability['target'] as List<dynamic>),
            ),
          );
        }

        final expected = scenario['expected'] as Map<String, dynamic>;
        for (final seat in ['A', 'B']) {
          final side = player(seat);
          expect(state.energyFor(side),
              (expected['energy'] as Map<String, dynamic>)[seat]);
          expect(state.actionPointsFor(side),
              (expected['ap'] as Map<String, dynamic>)[seat]);
          expect(NexusEngine.connectedNodeIds(state, side).length,
              (expected['connected'] as Map<String, dynamic>)[seat]);
          final expectedUsed =
              (expected['usedForces'] as Map<String, dynamic>)[seat]
                  as List<dynamic>;
          expect(state.usedForces(side).map((force) => force.title).toSet(),
              expectedUsed.toSet());
        }
        final expectedNode = expected['node'] as Map<String, dynamic>;
        final node = state.nodes.values.firstWhere(
          (item) => item.id == expectedNode['id'],
        );
        if (expectedNode['position'] != null) {
          expect(node.position, coord(expectedNode['position'] as List<dynamic>));
        }
        expect(node.shielded, expectedNode['shielded']);
        expect(node.overcharged, expectedNode['overcharged']);
        if (expected['suppressedRelays'] != null) {
          final relays = (expected['suppressedRelays'] as List<dynamic>)
              .map((position) => coord(position as List<dynamic>)).toSet();
          expect(state.suppressedRelays, relays);
        }
        if (expected['crownWardsUsed'] != null) {
          final wards = (expected['crownWardsUsed'] as List<dynamic>)
              .map((position) => coord(position as List<dynamic>)).toSet();
          expect(state.crownWardsUsed, wards);
        }
      });
    }
  });


  group('Shared Dart/Worker NEXUS action vectors', () {
    for (final rawScenario in vectors['actionScenarios'] as List<dynamic>) {
      final scenario = rawScenario as Map<String, dynamic>;
      test('replays ${scenario['id']}', () {
        final setup = scenario['setup'] as Map<String, dynamic>;
        final nodes = Map<HexCoord, NexusNode>.of(
          NexusEngine.initialState().nodes,
        );
        for (final raw in setup['positions'] as List<dynamic>) {
          final item = raw as Map<String, dynamic>;
          final old = nodes.values.firstWhere((node) => node.id == item['id']);
          nodes.remove(old.position);
          final position = coord(item['position'] as List<dynamic>);
          nodes[position] = old.copyWith(position: position);
        }
        for (final raw in setup['nodeFlags'] as List<dynamic>) {
          final item = raw as Map<String, dynamic>;
          final node = nodes.values.firstWhere((value) => value.id == item['id']);
          nodes[node.position] = node.copyWith(
            shielded: item['shielded'] as bool?,
            overcharged: item['overcharged'] as bool?,
          );
        }
        var state = NexusEngine.initialState().copyWith(
          nodes: nodes,
          actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
        );

        for (final raw in scenario['actions'] as List<dynamic>) {
          final command = raw as Map<String, dynamic>;
          expect(state.activePlayer.shortCode, command['seat']);
          state = NexusEngine.apply(state, action(command));
        }

        final expected = scenario['expected'] as Map<String, dynamic>;
        for (final seat in ['A', 'B']) {
          final side = player(seat);
          expect(state.energyFor(side),
              (expected['energy'] as Map<String, dynamic>)[seat]);
          expect(state.actionPointsFor(side),
              (expected['ap'] as Map<String, dynamic>)[seat]);
          expect(NexusEngine.connectedNodeIds(state, side).length,
              (expected['connected'] as Map<String, dynamic>)[seat]);
        }
        if (expected['node'] != null) {
          final item = expected['node'] as Map<String, dynamic>;
          final node = state.nodes.values.firstWhere((value) => value.id == item['id']);
          expect(node.position, coord(item['position'] as List<dynamic>));
          expect(node.shielded, item['shielded']);
          expect(node.overcharged, item['overcharged']);
        }
        if (expected['destroyedNodeId'] != null) {
          expect(state.nodes.values.any((node) =>
              node.id == expected['destroyedNodeId']), isFalse);
        }
        if (expected['lastDestruction'] != null) {
          final record = state.lastDestruction!;
          final item = expected['lastDestruction'] as Map<String, dynamic>;
          expect(record.owner.shortCode, item['owner']);
          expect(record.nodeId, item['nodeId']);
          expect(record.position, coord(item['position'] as List<dynamic>));
          expect(record.destroyedBy.shortCode, item['destroyedBy']);
          expect(record.turnNumber, item['turnNumber']);
        }
      });
    }
  });

  group('Shared Dart/Worker NEXUS rule vectors', () {
    test('shared geometry constants match the GDD fixture', () {
      final geometry = vectors['geometry'] as Map<String, dynamic>;
      expect(NexusBoard.cells, hasLength(geometry['cellCount'] as int));
      expect(NexusBoard.relays, hasLength(geometry['relayCount'] as int));
      for (final seat in ['A', 'B']) {
        final expectedAnchor = coord(
          (geometry['anchors'] as Map<String, dynamic>)[seat]
              as List<dynamic>,
        );
        expect(NexusBoard.anchors[player(seat)], expectedAnchor);
        final expectedNodes =
            ((geometry['startingNodes'] as Map<String, dynamic>)[seat]
                    as List<dynamic>)
                .map((position) => coord(position as List<dynamic>))
                .toSet();
        final actualNodes = NexusBoard.startingNodes[player(seat)]!.toSet();
        expect(actualNodes, expectedNodes, reason: 'starting nodes for $seat');
      }
    });

    for (final rawScenario in vectors['scenarios'] as List<dynamic>) {
      final scenario = rawScenario as Map<String, dynamic>;
      test('replays ${scenario['id']}', () {
        var state = NexusEngine.initialState();
        for (final rawAction in scenario['actions'] as List<dynamic>) {
          final command = rawAction as Map<String, dynamic>;
          expect(state.activePlayer, player(command['seat'] as String));
          state = NexusEngine.apply(state, action(command));
        }

        final expected = scenario['expected'] as Map<String, dynamic>;
        expect(state.nodes.length, expected['nodeCount']);
        expect(state.activePlayer.shortCode, expected['active']);
        expect(state.turnNumber, expected['turnNumber']);
        for (final seat in ['A', 'B']) {
          final side = player(seat);
          expect(state.energyFor(side),
              (expected['energy'] as Map<String, dynamic>)[seat]);
          expect(state.actionPointsFor(side),
              (expected['ap'] as Map<String, dynamic>)[seat]);
          expect(state.completedTurnsFor(side),
              (expected['completedTurns'] as Map<String, dynamic>)[seat]);
          expect(NexusEngine.connectedNodeIds(state, side).length,
              (expected['connected'] as Map<String, dynamic>)[seat]);
        }
      });
    }
  });

  group('Shared Dart/Worker NEXUS formation and reward vectors', () {
    for (final rawScenario in vectors['formationScenarios'] as List<dynamic>) {
      final scenario = rawScenario as Map<String, dynamic>;
      test('matches ${scenario['id']}', () {
        final nodes = <HexCoord, NexusNode>{};
        for (final rawNode in scenario['nodes'] as List<dynamic>) {
          final item = rawNode as Map<String, dynamic>;
          final position = coord(item['position'] as List<dynamic>);
          nodes[position] = NexusNode(
            id: item['id'] as String,
            owner: player(item['owner'] as String),
            position: position,
          );
        }
        final state = NexusEngine.initialState().copyWith(nodes: nodes);
        final expected = scenario['expected'] as Map<String, dynamic>;
        final snapshot = NexusObjectives.formations(state);
        for (final seat in ['A', 'B']) {
          final actual = snapshot.forPlayer(player(seat))
              .map((formation) => formation.name.toUpperCase()).toSet();
          final wanted = ((expected['formations'] as Map<String, dynamic>)[seat]
                  as List<dynamic>)
              .cast<String>().toSet();
          expect(actual, wanted, reason: 'formation geometry for $seat');
        }

        final rewarded = NexusEngine.applyFormationRewards(
          state,
          NexusPlayer.alpha,
          includeOpponent: true,
        );
        for (final seat in ['A', 'B']) {
          final side = player(seat);
          expect(rewarded.energyFor(side),
              (expected['energy'] as Map<String, dynamic>)[seat],
              reason: 'formation Energy reward for $seat');
          expect(rewarded.bridgeMoveDiscountReady.contains(side),
              (expected['bridgeDiscount'] as Map<String, dynamic>)[seat],
              reason: 'BRIDGE discount for $seat');
          final protected = (expected['crownProtectedRelays']
                  as Map<String, dynamic>)[seat] as List<dynamic>;
          expect(
            rewarded.crownProtectedRelays[side]!
                .map((cell) => '${cell.q},${cell.r}').toSet(),
            protected.map((cell) => '${(cell as List<dynamic>)[0]},${cell[1]}').toSet(),
            reason: 'CROWN protection for $seat',
          );
        }
      });
    }
  });

}
