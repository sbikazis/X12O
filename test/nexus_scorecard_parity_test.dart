import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/nexus_scorecard_vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('Shared Dart/Worker NEXUS judge scorecard parity', () {
    for (final rawCase in fixture['cases'] as List<dynamic>) {
      final scenario = rawCase as Map<String, dynamic>;
      test('matches ${scenario['id']}', () {
        final raw = scenario['raw'] as Map<String, dynamic>;
        Map<String, double> values(String key) {
          final map = raw[key] as Map<String, dynamic>;
          return {
            'A': (map['A'] as num).toDouble(),
            'B': (map['B'] as num).toDouble(),
          };
        }

        final outer = values('outerRelayMs');
        final center = values('centerRelayMs');
        final connected = values('connectedNodeMs');
        final owned = values('ownedNodeMs');
        final tactical = values('tactical');
        final formations = values('formations');

        final score = NexusJudgeScorecard.score(
          alpha: NexusRoundPerformance(
            outerRelayControlSeconds: outer['A']!,
            connectedNodeSeconds: connected['A']!,
            totalOwnedNodeSeconds: owned['A']!,
            centralRelayControlSeconds: center['A']!,
            tacticalImpactUnits: tactical['A']!,
            formationPoints: formations['A']!,
          ),
          beta: NexusRoundPerformance(
            outerRelayControlSeconds: outer['B']!,
            connectedNodeSeconds: connected['B']!,
            totalOwnedNodeSeconds: owned['B']!,
            centralRelayControlSeconds: center['B']!,
            tacticalImpactUnits: tactical['B']!,
            formationPoints: formations['B']!,
          ),
        );

        final expected = scenario['expected'] as Map<String, dynamic>;
        expect(score.alphaTotal, closeTo((expected['A'] as num).toDouble(), 0.000001));
        expect(score.betaTotal, closeTo((expected['B'] as num).toDouble(), 0.000001));
        expect(score.alphaTotal + score.betaTotal, closeTo(100, 0.000001));
        final winner = score.winner == null
            ? 'draw'
            : score.winner == NexusPlayer.alpha ? 'A' : 'B';
        expect(winner, expected['winner']);
      });
    }
  });
}
