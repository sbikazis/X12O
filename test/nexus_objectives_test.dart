import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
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
}
