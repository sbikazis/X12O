import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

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
}
