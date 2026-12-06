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
    final pairAbilityUsage = <String, Map<String, int>>{
      for (final pair in pairs)
        _pairKey(pair): {
          'total': 0,
          for (final force in NexusForce.values) force.name: 0,
        },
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
          // Each accepted decision contributes one equal simulation interval.
          // Do not count the pre-action opening board as a decision interval.
          var decisions = 0;
          while (decisions < 32) {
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
              final usage = pairAbilityUsage[_pairKey(selected[player]!)]!;
              usage['total'] = usage['total']! + 1;
              usage[ability.force.name] = usage[ability.force.name]! + 1;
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
            // One equal interval represents a completed player turn, not each
            // individual action. The live accumulator is clock-driven; sampling
            // after both AP are spent avoids granting the opening player two
            // score snapshots before the opponent can respond.
            if (state.turnNumber != before.turnNumber) {
              round.sample(state, seconds: 1);
            }

            expect(state.nodes.length, lessThanOrEqualTo(NexusBoard.cells.length));
            expect(state.energy.values.every((value) =>
                value >= 0 && value <= NexusEngine.maxEnergy), isTrue);
            expect(state.actionPoints.values.every((value) =>
                value >= 0 && value <= NexusEngine.actionsPerTurn), isTrue);
          }

          // Exactly one interval is credited to each of the 32 accepted
          // decisions, including the final decision. Capture final formations
          // separately so they do not add another Relay/network interval.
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
    final novaUses = pairAbilityUsage.values.fold<int>(
      0,
      (total, usage) => total + usage[NexusForce.nova.name]!,
    );
    expect(novaUses, greaterThan(0),
        reason: 'BALANCED strategist must not leave NOVA unusable in every matchup');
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
            'winRate': entry.value['wins']! / entry.value['games']!,
            'meanJudgeScore': entry.value['score']! / entry.value['games']!,
            'abilityUsage': pairAbilityUsage[entry.key],
          },
      },
    };
    // Captured in GitHub Actions logs as the reproducible balance baseline.
    // ignore: avoid_print
    print('NEXUS_BALANCE_SWEEP ${jsonEncode(report)}');
  });

  test('persona challengers are measured against balanced baseline with force and seat splits', () {
    final pairs = _allForcePairs();
    final personaReport = <String, Map<String, Object>>{};
    var totalMatches = 0;
    const decisionsPerMatch = 32;

    for (final persona in NexusAiPersona.values) {
      var challengerWins = 0;
      var challengerLosses = 0;
      var draws = 0;
      var firstSeatWins = 0;
      var secondSeatWins = 0;
      var challengerFirstSeatWins = 0;
      var challengerSecondSeatWins = 0;
      var boundaryFirstSeatWins = 0;
      var boundarySecondSeatWins = 0;
      var perActionFirstSeatWins = 0;
      var perActionSecondSeatWins = 0;
      var challengerScore = 0.0;
      var baselineScore = 0.0;
      final firstSeatCategoryTotals = <NexusJudgeCategory, double>{
        for (final category in NexusJudgeCategory.values) category: 0,
      };
      final secondSeatCategoryTotals = <NexusJudgeCategory, double>{
        for (final category in NexusJudgeCategory.values) category: 0,
      };
      // Pair each simulation with its 180-degree board rotation and player swap.
      // A mirrored match must produce the same challenger outcome at the same relative seat.
      final mirrorOutcomes = <String, int>{};
      final forcePairStats = <String, Map<String, num>>{
        for (final pair in pairs)
          _pairKey(pair): {
            'games': 0,
            'wins': 0,
            'losses': 0,
            'draws': 0,
            'firstSeatGames': 0,
            'firstSeatWins': 0,
            'secondSeatGames': 0,
            'secondSeatWins': 0,
            'score': 0,
          },
      };

      for (var a = 0; a < pairs.length; a++) {
        for (var b = 0; b < pairs.length; b++) {
          for (final challengerIsAlpha in [true, false]) {
            for (final alphaStarts in [true, false]) {
              final challengerPlayer = challengerIsAlpha
                  ? NexusPlayer.alpha
                  : NexusPlayer.beta;
              final selected = <NexusPlayer, Set<NexusForce>>{
                NexusPlayer.alpha: challengerIsAlpha ? pairs[a] : pairs[b],
                NexusPlayer.beta: challengerIsAlpha ? pairs[b] : pairs[a],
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
              // The per-action accumulator reproduces the old test approximation.
              // The turn-boundary accumulator is the fair turn-based comparison:
              // one equal interval per completed turn, not per accepted action.
              final turnBoundaryRound = NexusRoundAccumulator();
              // Credit one equal simulation interval to each accepted action;
              // the opening board is not an action and receives no interval.
              for (var decision = 0; decision < decisionsPerMatch; decision++) {
                final actor = state.activePlayer;
                final actorPersona = actor == challengerPlayer
                    ? persona
                    : NexusAiPersona.balanced;
                final before = state;
                final ability = NexusAi.chooseAbilityAction(
                  state,
                  difficulty: NexusAiDifficulty.strategist,
                  persona: actorPersona,
                );
                if (ability != null) {
                  state = NexusAbilityEngine.apply(state, ability);
                  _recordTacticalImpact(
                    round, before, state, actor, ability: ability,
                  );
                  _recordTacticalImpact(
                    turnBoundaryRound, before, state, actor, ability: ability,
                  );
                } else {
                  final action = NexusAi.chooseAction(
                    state,
                    difficulty: NexusAiDifficulty.strategist,
                    persona: actorPersona,
                  );
                  state = NexusEngine.apply(state, action);
                  _recordTacticalImpact(
                    round, before, state, actor, action: action,
                  );
                  _recordTacticalImpact(
                    turnBoundaryRound, before, state, actor, action: action,
                  );
                }
                round.sample(state, seconds: 1);
                if (state.turnNumber != before.turnNumber) {
                  turnBoundaryRound.sample(state, seconds: 1);
                }
              }

              final formations = NexusObjectives.formations(state);
              for (final player in NexusPlayer.values) {
                for (final formation in formations.forPlayer(player)) {
                  round.recordFormation(player, formation);
                  turnBoundaryRound.recordFormation(player, formation);
                }
              }
              final perActionScore = NexusJudgeScorecard.score(
                alpha: round.performanceFor(NexusPlayer.alpha),
                beta: round.performanceFor(NexusPlayer.beta),
              );
              final boundaryScore = NexusJudgeScorecard.score(
                alpha: turnBoundaryRound.performanceFor(NexusPlayer.alpha),
                beta: turnBoundaryRound.performanceFor(NexusPlayer.beta),
              );
              final boundaryWinner = boundaryScore.winner;
              final perActionWinner = perActionScore.winner;
              if (boundaryWinner == null) {
                // A tie is not credited to either seat.
              } else if ((boundaryWinner == NexusPlayer.alpha) == alphaStarts) {
                boundaryFirstSeatWins++;
              } else {
                boundarySecondSeatWins++;
              }
              if (perActionWinner != null) {
                if ((perActionWinner == NexusPlayer.alpha) == alphaStarts) {
                  perActionFirstSeatWins++;
                } else {
                  perActionSecondSeatWins++;
                }
              }
              final score = boundaryScore;
              final challengerIsFirstSeat = challengerIsAlpha == alphaStarts;
              final challengerOutcome = score.winner == null
                  ? 0
                  : score.winner == challengerPlayer
                      ? 1
                      : -1;
              final mirrorKey = '$a:$b:$challengerIsFirstSeat';
              final mirroredOutcome = mirrorOutcomes.remove(mirrorKey);
              if (mirroredOutcome == null) {
                mirrorOutcomes[mirrorKey] = challengerOutcome;
              } else {
                expect(
                  challengerOutcome,
                  mirroredOutcome,
                  reason: 'Mirrored outcome mismatch for ${persona.label}, '
                      'force pairs ${_pairKey(pairs[a])}/${_pairKey(pairs[b])}, '
                      'challenger ${challengerIsFirstSeat ? "first" : "second"}',
                );
              }
              final challengerCategoryScores = challengerPlayer == NexusPlayer.alpha
                  ? score.alphaByCategory
                  : score.betaByCategory;
              final categoryTotals = challengerIsFirstSeat
                  ? firstSeatCategoryTotals
                  : secondSeatCategoryTotals;
              for (final category in NexusJudgeCategory.values) {
                categoryTotals[category] = categoryTotals[category]! +
                    challengerCategoryScores[category]!;
              }
              final challengerTotal = challengerPlayer == NexusPlayer.alpha
                  ? score.alphaTotal
                  : score.betaTotal;
              final baselineTotal = challengerPlayer == NexusPlayer.alpha
                  ? score.betaTotal
                  : score.alphaTotal;
              challengerScore += challengerTotal;
              baselineScore += baselineTotal;

              final challengerPair = challengerIsAlpha ? pairs[a] : pairs[b];
              final challengerStats = forcePairStats[_pairKey(challengerPair)]!;
              challengerStats['games'] = challengerStats['games']! + 1;
              challengerStats['score'] = challengerStats['score']! + challengerTotal;
              final seatKey = challengerIsFirstSeat ? 'firstSeat' : 'secondSeat';
              challengerStats['${seatKey}Games'] =
                  challengerStats['${seatKey}Games']! + 1;
              final winner = score.winner;
              if (winner == null) {
                draws++;
                challengerStats['draws'] = challengerStats['draws']! + 1;
              } else {
                if (winner == (alphaStarts
                    ? NexusPlayer.alpha
                    : NexusPlayer.beta)) {
                  firstSeatWins++;
                } else {
                  secondSeatWins++;
                }
                if (winner == challengerPlayer) {
                  challengerWins++;
                  challengerStats['wins'] = challengerStats['wins']! + 1;
                  challengerStats['${seatKey}Wins'] =
                      challengerStats['${seatKey}Wins']! + 1;
                  if (challengerIsFirstSeat) {
                    challengerFirstSeatWins++;
                  } else {
                    challengerSecondSeatWins++;
                  }
                } else {
                  challengerLosses++;
                  challengerStats['losses'] = challengerStats['losses']! + 1;
                }
              }
              totalMatches++;
            }
          }
        }
      }

      expect(mirrorOutcomes, isEmpty,
          reason: '${persona.label} mirror pairing must be complete');
      final personaMatches = challengerWins + challengerLosses + draws;
      expect(personaMatches, 900, reason: persona.label);
      expect(
        forcePairStats.values.every((stats) => stats['games'] == 60),
        isTrue,
        reason: persona.label,
      );
      final challengerWinRate = challengerWins / personaMatches;
      personaReport[persona.label] = {
        'matches': personaMatches,
        'challengerWinRate': challengerWinRate,
        'challengerWins': challengerWins,
        'challengerLosses': challengerLosses,
        'draws': draws,
        'firstSeatWins': firstSeatWins,
        'secondSeatWins': secondSeatWins,
        'challengerFirstSeatWins': challengerFirstSeatWins,
        'challengerSecondSeatWins': challengerSecondSeatWins,
        'challengerFirstSeatGames': personaMatches ~/ 2,
        'challengerSecondSeatGames': personaMatches ~/ 2,
        'challengerFirstSeatWinRate':
            challengerFirstSeatWins / (personaMatches ~/ 2),
        'challengerSecondSeatWinRate':
            challengerSecondSeatWins / (personaMatches ~/ 2),
        'turnBoundaryDiagnostic': {
          'firstSeatWins': boundaryFirstSeatWins,
          'secondSeatWins': boundarySecondSeatWins,
          'seatSplit': (boundaryFirstSeatWins - boundarySecondSeatWins).abs() /
              (personaMatches - draws),
        },
        'perActionDiagnostic': {
          'firstSeatWins': perActionFirstSeatWins,
          'secondSeatWins': perActionSecondSeatWins,
          'seatSplit': (perActionFirstSeatWins - perActionSecondSeatWins).abs() /
              (perActionFirstSeatWins + perActionSecondSeatWins),
        },
        'meanChallengerScore': challengerScore / personaMatches,
        'meanBalancedScore': baselineScore / personaMatches,
        'challengerCategoryMeansBySeat': {
          'first': {
            for (final category in NexusJudgeCategory.values)
              category.name: firstSeatCategoryTotals[category]! /
                  (personaMatches ~/ 2),
          },
          'second': {
            for (final category in NexusJudgeCategory.values)
              category.name: secondSeatCategoryTotals[category]! /
                  (personaMatches ~/ 2),
          },
        },
        'forcePairResults': {
          for (final entry in forcePairStats.entries)
            entry.key: {
              'games': entry.value['games'],
              'wins': entry.value['wins'],
              'losses': entry.value['losses'],
              'draws': entry.value['draws'],
              'firstSeatGames': entry.value['firstSeatGames'],
              'firstSeatWins': entry.value['firstSeatWins'],
              'secondSeatGames': entry.value['secondSeatGames'],
              'secondSeatWins': entry.value['secondSeatWins'],
              'firstSeatWinRate':
                  entry.value['firstSeatWins']! / entry.value['firstSeatGames']!,
              'secondSeatWinRate':
                  entry.value['secondSeatWins']! / entry.value['secondSeatGames']!,
              'seatSplit':
                  (entry.value['firstSeatWins']! / entry.value['firstSeatGames']! -
                          entry.value['secondSeatWins']! / entry.value['secondSeatGames']!)
                      .abs(),
              'winRate': entry.value['wins']! / entry.value['games']!,
              'meanJudgeScore':
                  entry.value['score']! / entry.value['games']!,
            },
        },
      };
    }

    expect(totalMatches, 4500);
    // Captured in CI logs. Each persona is the challenger on one side only;
    // its opponent always uses BALANCED, with side and starting seat swapped.
    // ignore: avoid_print
    print('NEXUS_PERSONA_TOURNAMENT ${jsonEncode({
      'matches': totalMatches,
      'decisionsPerMatch': decisionsPerMatch,
      'opponent': 'BALANCED',
      'personas': personaReport,
    })}');

    // A persona is a strategic style, not a hidden difficulty boost.
    for (final entry in personaReport.entries) {
      final wins = entry.value['challengerWins'] as int;
      final losses = entry.value['challengerLosses'] as int;
      final draws = entry.value['draws'] as int;
      final games = wins + losses + draws;
      expect(
        wins / games,
        inInclusiveRange(.40, .60),
        reason: '${entry.key} must remain a fair style variation against BALANCED',
      );
      final firstSeatRate =
          (entry.value['challengerFirstSeatWinRate'] as double);
      final secondSeatRate =
          (entry.value['challengerSecondSeatWinRate'] as double);
      expect(
        (firstSeatRate - secondSeatRate).abs(),
        lessThanOrEqualTo(.22),
        reason: '${entry.key} seat split exceeded the documented initiative tolerance',
      );
    }
  });

}
