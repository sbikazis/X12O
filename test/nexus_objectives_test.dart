import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

NexusState stateWithNodes(List<NexusNode> nodes) => NexusState(
      nodes: {for (final node in nodes) node.position: node},
      energy: const {NexusPlayer.alpha: 3, NexusPlayer.beta: 3},
      actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 2},
      completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
      activePlayer: NexusPlayer.alpha,
    );

NexusNode node(String id, NexusPlayer owner, int q, int r) => NexusNode(
      id: id,
      owner: owner,
      position: HexCoord(q, r),
    );

void main() {
  group('Relay control', () {
    test('only connected nodes control Relays', () {
      final state = stateWithNodes([
        node('a-root', NexusPlayer.alpha, 3, -1),
        node('a-link', NexusPlayer.alpha, 2, -1),
        node('a-relay', NexusPlayer.alpha, 0, 0),
        node('b-relay', NexusPlayer.beta, 2, 0),
      ]);

      final snapshot = NexusObjectives.relayControl(state);
      expect(snapshot.alpha, isEmpty);
      expect(snapshot.beta, isEmpty);
    });

    test('counts a Relay occupied by a connected node', () {
      final state = stateWithNodes([
        node('a-root', NexusPlayer.alpha, 3, -1),
        node('a-relay', NexusPlayer.alpha, 2, 0),
      ]);

      expect(
        NexusObjectives.relayControl(state).alpha,
        contains(const HexCoord(2, 0)),
      );
    });
  });

  group('Constellation formations', () {
    test('detects an elementary connected TRIAD', () {
      final state = stateWithNodes([
        node('a1', NexusPlayer.alpha, 3, -1),
        node('a2', NexusPlayer.alpha, 2, -1),
        node('a3', NexusPlayer.alpha, 3, -2),
      ]);

      expect(
        NexusObjectives.formations(state).forPlayer(NexusPlayer.alpha),
        contains(NexusFormation.triad),
      );
    });

    test('does not count formations made only from disconnected nodes', () {
      final state = stateWithNodes([
        node('a1', NexusPlayer.alpha, 3, -1),
        node('a2', NexusPlayer.alpha, 0, 0),
        node('a3', NexusPlayer.alpha, 1, 0),
      ]);

      expect(
        NexusObjectives.formations(state).forPlayer(NexusPlayer.alpha),
        isEmpty,
      );
    });
  });

  group('Round accumulator', () {
    test('integrates relay control and network integrity by elapsed time', () {
      final state = stateWithNodes([
        node('a-root', NexusPlayer.alpha, 3, -1),
        node('a-relay', NexusPlayer.alpha, 2, 0),
      ]);
      final accumulator = NexusRoundAccumulator()..sample(state, seconds: 5);
      final performance = accumulator.performanceFor(NexusPlayer.alpha);
      expect(performance.outerRelayControlSeconds, 5);
      expect(performance.connectedNodeSeconds, 10);
      expect(performance.totalOwnedNodeSeconds, 10);
      expect(performance.rawFor(NexusJudgeCategory.networkIntegrity), 1);
    });

    test('central relay scores only after the opponent completes a response turn', () {
      final state = stateWithNodes([
        node('a-root', NexusPlayer.alpha, 3, -1),
        node('a-link', NexusPlayer.alpha, 2, -1),
        node('a-bridge', NexusPlayer.alpha, 1, -1),
        node('a-center', NexusPlayer.alpha, 0, 0),
      ]).copyWith(
        completedTurns: const {
          NexusPlayer.alpha: 1,
          NexusPlayer.beta: 0,
        },
      );
      final accumulator = NexusRoundAccumulator()..sample(state, seconds: 5);
      expect(
        accumulator.performanceFor(NexusPlayer.alpha).centralRelayControlSeconds,
        0,
      );

      final afterResponse = state.copyWith(
        completedTurns: const {
          NexusPlayer.alpha: 1,
          NexusPlayer.beta: 1,
        },
      );
      accumulator.sample(afterResponse, seconds: 3);
      expect(
        accumulator.performanceFor(NexusPlayer.alpha).centralRelayControlSeconds,
        3,
      );

      final centerLost = afterResponse.copyWith(
        nodes: {
          for (final entry in afterResponse.nodes.entries)
            if (entry.key != const HexCoord(0, 0)) entry.key: entry.value,
        },
      );
      accumulator.sample(centerLost, seconds: 1);
      accumulator.sample(afterResponse, seconds: 2);
      expect(
        accumulator.performanceFor(NexusPlayer.alpha).centralRelayControlSeconds,
        3,
      );
    });

    test('caps tactical impact and records each formation type once', () {
      final accumulator = NexusRoundAccumulator()
        ..recordTacticalImpact(NexusPlayer.alpha, 9)
        ..recordTacticalImpact(NexusPlayer.alpha, 9)
        ..recordFormation(NexusPlayer.alpha, NexusFormation.triad)
        ..recordFormation(NexusPlayer.alpha, NexusFormation.triad);
      final performance = accumulator.performanceFor(NexusPlayer.alpha);
      expect(performance.tacticalImpactUnits, 10);
      expect(performance.formationPoints, 1);
    });
  });

  group('Judge scorecard', () {
    const zero = NexusRoundPerformance(
      outerRelayControlSeconds: 0,
      connectedNodeSeconds: 0,
      centralRelayControlSeconds: 0,
      tacticalImpactUnits: 0,
      formationPoints: 0,
    );

    test('each round scorecard always totals exactly 100 points', () {
      final score = NexusJudgeScorecard.score(
        alpha: const NexusRoundPerformance(
          outerRelayControlSeconds: 40,
          connectedNodeSeconds: 20,
          centralRelayControlSeconds: 10,
          tacticalImpactUnits: 3,
          formationPoints: 2,
        ),
        beta: const NexusRoundPerformance(
          outerRelayControlSeconds: 20,
          connectedNodeSeconds: 10,
          centralRelayControlSeconds: 5,
          tacticalImpactUnits: 1,
          formationPoints: 1,
        ),
      );

      expect(score.alphaTotal + score.betaTotal, closeTo(100, 0.000001));
      expect(score.winner, NexusPlayer.alpha);
    });

    test('treats sub-micro-point differences as a judge draw', () {
      final score = NexusJudgeScorecard.score(
        alpha: const NexusRoundPerformance(
          outerRelayControlSeconds: 1000000,
          connectedNodeSeconds: 0,
          centralRelayControlSeconds: 0,
          tacticalImpactUnits: 0,
          formationPoints: 0,
        ),
        beta: const NexusRoundPerformance(
          outerRelayControlSeconds: 1000000.00001,
          connectedNodeSeconds: 0,
          centralRelayControlSeconds: 0,
          tacticalImpactUnits: 0,
          formationPoints: 0,
        ),
      );

      expect(score.alphaTotal - score.betaTotal, lessThan(0.000001));
      expect(score.winner, isNull);
    });

    test('splits an unearned category evenly instead of inventing an edge', () {
      final score = NexusJudgeScorecard.score(alpha: zero, beta: zero);

      expect(score.alphaTotal, 50);
      expect(score.betaTotal, 50);
      expect(score.winner, isNull);
    });

    test('does not allow negative performance values to reverse a category', () {
      final score = NexusJudgeScorecard.score(
        alpha: const NexusRoundPerformance(
          outerRelayControlSeconds: -20,
          connectedNodeSeconds: 0,
          centralRelayControlSeconds: 0,
          tacticalImpactUnits: 0,
          formationPoints: 0,
        ),
        beta: const NexusRoundPerformance(
          outerRelayControlSeconds: 10,
          connectedNodeSeconds: 0,
          centralRelayControlSeconds: 0,
          tacticalImpactUnits: 0,
          formationPoints: 0,
        ),
      );

      expect(score.alphaByCategory[NexusJudgeCategory.relayControl], 0);
      expect(score.betaByCategory[NexusJudgeCategory.relayControl], 40);
    });
  });

  group('Shared Dart/Worker multi-round match tie-break vectors', () {
    final fixture = jsonDecode(
      File('test/fixtures/nexus_match_tiebreak_vectors.json').readAsStringSync(),
    ) as Map<String, dynamic>;

    for (final rawCase in fixture['cases'] as List<dynamic>) {
      final scenario = rawCase as Map<String, dynamic>;
      test('matches ${scenario['id']}', () {
        final rounds = scenario['rounds'] as List<dynamic>;
        List<NexusRoundPerformance> performances(String seat) =>
            rounds.map((round) {
              final raw = (round as Map<String, dynamic>)['raw'] as Map<String, dynamic>;
              double value(String key) =>
                  ((raw[key] as Map<String, dynamic>)[seat] as num).toDouble();
              return NexusRoundPerformance(
                outerRelayControlSeconds: value('outerRelayMs'),
                connectedNodeSeconds: value('connectedNodeMs'),
                totalOwnedNodeSeconds: value('ownedNodeMs'),
                centralRelayControlSeconds: value('centerRelayMs'),
                tacticalImpactUnits: value('tactical'),
                formationPoints: 0,
              );
            }).toList(growable: false);
        final totals = scenario['totals'] as Map<String, dynamic>;
        final winner = NexusMatchTiebreaker.compare(
          alphaPoints: (totals['A'] as num).toDouble(),
          betaPoints: (totals['B'] as num).toDouble(),
          alphaRounds: performances('A'),
          betaRounds: performances('B'),
        );
        expect(winner?.shortCode ?? 'draw', scenario['expected']);
      });
    }
  });


}
