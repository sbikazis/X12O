import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_trials.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  group('NEXUS Trials catalogue', () {
    test('contains a complete path across all three difficulty tiers', () {
      for (final tier in NexusTrialTier.values) {
        expect(NexusTrial.all.where((trial) => trial.tier == tier), isNotEmpty);
      }
      expect(NexusTrial.all, hasLength(11));
      expect(NexusTrial.all.map((trial) => trial.id).toSet(), hasLength(11));
      expect(NexusTrial.all.where((trial) => trial.isForceTrial), hasLength(6));
    });

    test('every authored solution is legal and satisfies its objective', () {
      for (final trial in NexusTrial.all) {
        var state = trial.initialState();
        for (final ability in trial.abilitySolution) {
          expect(
            NexusAbilityEngine.legalActions(state).any((legal) =>
                legal.force == ability.force &&
                legal.source == ability.source &&
                legal.target == ability.target),
            isTrue,
            reason: '${trial.id}: authored force ability must be legal',
          );
          state = NexusAbilityEngine.apply(state, ability);
        }
        for (final action in trial.solution) {
          expect(
            NexusEngine.legalActions(state).any((legal) =>
                legal.kind == action.kind &&
                legal.source == action.source &&
                legal.target == action.target),
            isTrue,
            reason: '${trial.id}: authored action must be legal',
          );
          state = NexusEngine.apply(state, action);
        }
        expect(trial.isComplete(state), isTrue, reason: trial.id);
      }
    });

    test('all six cosmic force trials execute their real ability and satisfy their objective', () {
      final forceTrials = NexusTrial.all.where((trial) => trial.isForceTrial).toList();
      expect(forceTrials.map((trial) => trial.abilitySolution.single.force).toSet(),
          NexusForce.values.toSet());
      for (final trial in forceTrials) {
        final ability = trial.abilitySolution.single;
        final result = NexusAbilityEngine.apply(trial.initialState(), ability);
        expect(trial.isComplete(result), isTrue, reason: trial.id);
        expect(result.usedForces(NexusPlayer.alpha), contains(ability.force), reason: trial.id);
      }
    });

    test('network disruption puzzle strands the enemy outpost without deleting it', () {
      final trial = NexusTrial.all.firstWhere((item) => item.id == 'cut-the-thread');
      final result = NexusEngine.apply(trial.initialState(), trial.solution.single);
      expect(result.nodes.containsKey(const HexCoord(-1, 2)), isTrue);
      expect(NexusEngine.connectedNodeIds(result, NexusPlayer.beta), hasLength(2));
      expect(trial.isComplete(result), isTrue);
    });

    test('formation trials award the real engine rewards', () {
      final triad = NexusTrial.all.firstWhere((item) => item.id == 'triad-awakening');
      final triadState = NexusEngine.apply(triad.initialState(), triad.solution.single);
      expect(triadState.triadRewarded, contains(NexusPlayer.alpha));
      expect(triadState.energyFor(NexusPlayer.alpha), 3);

      final bridge = NexusTrial.all.firstWhere((item) => item.id == 'bridge-of-light');
      final bridgeState = NexusEngine.apply(bridge.initialState(), bridge.solution.single);
      expect(bridgeState.bridgeRewarded, contains(NexusPlayer.alpha));
      expect(bridgeState.bridgeMoveDiscountReady, contains(NexusPlayer.alpha));

      final crown = NexusTrial.all.firstWhere((item) => item.id == 'crown-protocol');
      expect(crown.solution, hasLength(2));
      final firstProng = NexusEngine.apply(crown.initialState(), crown.solution.first);
      expect(crown.isComplete(firstProng), isFalse);
      final crownState = NexusEngine.apply(firstProng, crown.solution.last);
      expect(crown.isComplete(crownState), isTrue);
    });

    test('stars reward clean first-try solves and preserve best results', () {
      final trial = NexusTrial.all.first;
      expect(trial.starsFor(actionsUsed: 1, hintUsed: false), 3);
      expect(trial.starsFor(actionsUsed: 1, hintUsed: true), 2);
      expect(trial.starsFor(actionsUsed: 3, hintUsed: false), 1);

      final progress = NexusTrialsProgress()
          .record(trial.id, 2)
          .record(trial.id, 1)
          .record(trial.id, 3);
      expect(progress.starsFor(trial.id), 3);
      expect(progress.totalStars, 3);
      expect(progress.completedCount, 1);
    });

    test('trial progression unlocks one mission at a time', () {
      final progress = NexusTrialsProgress();
      expect(progress.isUnlocked(NexusTrial.all.first), isTrue);
      expect(progress.isUnlocked(NexusTrial.all[1]), isFalse);

      final next = progress.record(NexusTrial.all.first.id, 1);
      expect(next.isUnlocked(NexusTrial.all[1]), isTrue);
      expect(next.isUnlocked(NexusTrial.all[2]), isFalse);
    });
  });
}
