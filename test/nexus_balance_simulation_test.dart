import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

List<Set<NexusForce>> _allForcePairs() {
  const forces = NexusForce.values;
  return [
    for (var i = 0; i < forces.length; i++)
      for (var j = i + 1; j < forces.length; j++)
        {forces[i], forces[j]},
  ];
}

double _boardValue(NexusState state, NexusPlayer player) {
  final relays = NexusObjectives.relayControl(state).forPlayer(player).length;
  final connected = NexusEngine.connectedNodeIds(state, player).length;
  final formations = NexusObjectives.formations(state).forPlayer(player).length;
  return relays * 10 + connected * 2 + formations * 3 +
      state.energyFor(player) * .5;
}

// Deterministic offline sweep: 15 force pairs × 15 opponents × both first seats.
void main() {
  test('all force pairs survive deterministic match simulations from both starts', () {
    final pairs = _allForcePairs();
    expect(pairs, hasLength(15));

    var matches = 0;
    var decisive = 0;
    var draws = 0;
    var alphaScoreTotal = 0.0;
    var betaScoreTotal = 0.0;

    for (var a = 0; a < pairs.length; a++) {
      for (var b = 0; b < pairs.length; b++) {
        for (final alphaStarts in [true, false]) {
          final selected = <NexusPlayer, Set<NexusForce>>{
            NexusPlayer.alpha: pairs[a],
            NexusPlayer.beta: pairs[b],
          };
          var state = NexusEngine.initialState(selectedForces: selected);
          if (!alphaStarts) {
            state = state.copyWith(
              activePlayer: NexusPlayer.beta,
              actionPoints: const {
                NexusPlayer.alpha: 0,
                NexusPlayer.beta: 2,
              },
            );
          }

          var decisions = 0;
          while (decisions < 32) {
            final player = state.activePlayer;
            final persona = player == NexusPlayer.alpha
                ? NexusAiPersona.values[(a + b) % NexusAiPersona.values.length]
                : NexusAiPersona.values[(a + b + 1) % NexusAiPersona.values.length];
            final ability = NexusAi.chooseAbilityAction(
              state,
              difficulty: NexusAiDifficulty.strategist,
              persona: persona,
            );
            if (ability != null) {
              state = NexusAbilityEngine.apply(state, ability);
            } else {
              final action = NexusAi.chooseAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: persona,
              );
              state = NexusEngine.apply(state, action);
            }
            decisions++;

            expect(state.nodes.length, lessThanOrEqualTo(NexusBoard.cells.length));
            expect(state.energy.values.every((value) =>
                value >= 0 && value <= NexusEngine.maxEnergy), isTrue);
            expect(state.actionPoints.values.every((value) =>
                value >= 0 && value <= NexusEngine.actionsPerTurn), isTrue);
          }

          final alphaScore = _boardValue(state, NexusPlayer.alpha);
          final betaScore = _boardValue(state, NexusPlayer.beta);
          alphaScoreTotal += alphaScore;
          betaScoreTotal += betaScore;
          if (alphaScore == betaScore) {
            draws++;
          } else {
            decisive++;
          }
          matches++;
        }
      }
    }

    expect(matches, 450);
    expect(decisive + draws, matches);
    expect(alphaScoreTotal + betaScoreTotal, greaterThan(0));
  });
}
