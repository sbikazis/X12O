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

void _recordTacticalImpact(
  NexusRoundAccumulator round,
  NexusState before,
  NexusState after,
  NexusPlayer actor, {
  NexusAction? action,
  NexusAbilityAction? ability,
}) {
  if (action?.kind == NexusActionKind.strike && action?.target != null) {
    final victim = before.nodes[action!.target];
    round.recordTacticalImpact(actor, victim?.shielded == true ? .5 : 2);
  }
  final enemyBefore = NexusEngine.connectedNodeIds(before, actor.opponent);
  final enemyAfter = NexusEngine.connectedNodeIds(after, actor.opponent);
  final stillPresent = after.nodes.values.map((node) => node.id).toSet();
  final newlyDisconnected = enemyBefore
      .difference(enemyAfter)
      .where(stillPresent.contains)
      .length;
  round.recordTacticalImpact(actor, newlyDisconnected.toDouble());
  if (ability?.force == NexusForce.voidForce &&
      before.nodes[ability?.source]?.shielded == true) {
    round.recordTacticalImpact(actor, .5);
  }
}

// Deterministic offline sweep: 15 force pairs × 15 opponents × both first seats; one simulation time unit per accepted decision.
void main() {
  test('all force pairs survive deterministic judge-scorecard simulations from both starts', () {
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

          final round = NexusRoundAccumulator();
          var decisions = 0;
          while (decisions < 32) {
            round.sample(state, seconds: 1);
            final before = state;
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
              _recordTacticalImpact(round, before, state, player, ability: ability);
            } else {
              final action = NexusAi.chooseAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: persona,
              );
              state = NexusEngine.apply(state, action);
              _recordTacticalImpact(round, before, state, player, action: action);
            }
            decisions++;

            expect(state.nodes.length, lessThanOrEqualTo(NexusBoard.cells.length));
            expect(state.energy.values.every((value) =>
                value >= 0 && value <= NexusEngine.maxEnergy), isTrue);
            expect(state.actionPoints.values.every((value) =>
                value >= 0 && value <= NexusEngine.actionsPerTurn), isTrue);
          }

          round.sample(state, seconds: 1);
          final scorecard = NexusJudgeScorecard.score(
            alpha: round.performanceFor(NexusPlayer.alpha),
            beta: round.performanceFor(NexusPlayer.beta),
          );
          alphaScoreTotal += scorecard.alphaTotal;
          betaScoreTotal += scorecard.betaTotal;
          if (scorecard.winner == null) {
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
