import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_abilities.dart';
import 'package:x12o/game/nexus/nexus_ai.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/game/nexus/nexus_objectives.dart';
import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

String _pairKey(Set<NexusForce> pair) {
  final names = pair.map((force) => force.name).toList()..sort();
  return names.join('+');
}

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
    var firstSeatWins = 0;
    var secondSeatWins = 0;
    final pairStats = <String, Map<String, num>>{
      for (final pair in pairs)
        _pairKey(pair): {'games': 0, 'wins': 0, 'draws': 0, 'losses': 0, 'score': 0},
    };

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
            // Hold persona constant so this sweep isolates force-pair
            // balance and starting-seat effects rather than style matchups.
            const persona = NexusAiPersona.balanced;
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

          // The 32 pre-action samples represent exactly 32 equal time
          // intervals. Do not add a post-buzzer sample that would favor the
          // player who made the final move. Capture final formations without
          // awarding extra Relay/network control time.
          final finalFormations = NexusObjectives.formations(state);
          for (final player in NexusPlayer.values) {
            for (final formation in finalFormations.forPlayer(player)) {
              round.recordFormation(player, formation);
            }
          }
          final scorecard = NexusJudgeScorecard.score(
            alpha: round.performanceFor(NexusPlayer.alpha),
            beta: round.performanceFor(NexusPlayer.beta),
          );
          alphaScoreTotal += scorecard.alphaTotal;
          betaScoreTotal += scorecard.betaTotal;
          final alphaStats = pairStats[_pairKey(pairs[a])]!;
          final betaStats = pairStats[_pairKey(pairs[b])]!;
          alphaStats['games'] = alphaStats['games']! + 1;
          betaStats['games'] = betaStats['games']! + 1;
          alphaStats['score'] = alphaStats['score']! + scorecard.alphaTotal;
          betaStats['score'] = betaStats['score']! + scorecard.betaTotal;
          if (scorecard.winner == null) {
            draws++;
            alphaStats['draws'] = alphaStats['draws']! + 1;
            betaStats['draws'] = betaStats['draws']! + 1;
          } else {
            decisive++;
            if (scorecard.winner == NexusPlayer.alpha) {
              alphaStats['wins'] = alphaStats['wins']! + 1;
              betaStats['losses'] = betaStats['losses']! + 1;
            } else {
              alphaStats['losses'] = alphaStats['losses']! + 1;
              betaStats['wins'] = betaStats['wins']! + 1;
            }
            if ((scorecard.winner == NexusPlayer.alpha) == alphaStarts) {
              firstSeatWins++;
            } else {
              secondSeatWins++;
            }
          }
          matches++;
        }
      }
    }

    expect(matches, 450);
    expect(decisive + draws, matches);
    expect(firstSeatWins + secondSeatWins + draws, matches);
    expect(pairStats.values.every((stats) => stats['games'] == 60), isTrue);
    expect(alphaScoreTotal + betaScoreTotal, greaterThan(0));

    final report = {
      'matches': matches,
      'decisionsPerMatch': 32,
      'firstSeatWins': firstSeatWins,
      'secondSeatWins': secondSeatWins,
      'draws': draws,
      'meanAlphaScore': alphaScoreTotal / matches,
      'meanBetaScore': betaScoreTotal / matches,
      'forcePairResults': {
        for (final entry in pairStats.entries)
          entry.key: {
            'games': entry.value['games'],
            'wins': entry.value['wins'],
            'draws': entry.value['draws'],
            'losses': entry.value['losses'],
            'meanJudgeScore': entry.value['score']! / entry.value['games']!,
          },
      },
    };
    // Captured in GitHub Actions logs as the reproducible balance baseline.
    // ignore: avoid_print
    print('NEXUS_BALANCE_SWEEP ${jsonEncode(report)}');
  });
}
