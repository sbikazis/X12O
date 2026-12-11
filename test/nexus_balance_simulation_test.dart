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

void _runSeatHorizonDiagnostic() {
  final pairs = _allForcePairs();
  final results = <String, Map<String, num>>{};
  for (final horizon in [32, 64, 128]) {
    var firstSeatWins = 0;
    var secondSeatWins = 0;
    var draws = 0;
    var alphaScore = 0.0;
    var betaScore = 0.0;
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
          for (var decision = 0; decision < horizon; decision++) {
            final before = state;
            final actor = state.activePlayer;
            final ability = NexusAi.chooseAbilityAction(
              state,
              difficulty: NexusAiDifficulty.strategist,
              persona: NexusAiPersona.balanced,
            );
            if (ability != null) {
              state = NexusAbilityEngine.apply(state, ability);
              _recordTacticalImpact(round, before, state, actor, ability: ability);
            } else {
              final action = NexusAi.chooseAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: NexusAiPersona.balanced,
              );
              state = NexusEngine.apply(state, action);
              _recordTacticalImpact(round, before, state, actor, action: action);
            }
            round.sample(state, seconds: 1);
          }
          final formations = NexusObjectives.formations(state);
          for (final player in NexusPlayer.values) {
            for (final formation in formations.forPlayer(player)) {
              round.recordFormation(player, formation);
            }
          }
          final score = NexusJudgeScorecard.score(
            alpha: round.performanceFor(NexusPlayer.alpha),
            beta: round.performanceFor(NexusPlayer.beta),
          );
          alphaScore += score.alphaTotal;
          betaScore += score.betaTotal;
          if (score.winner == null) {
            draws++;
          } else if ((score.winner == NexusPlayer.alpha) == alphaStarts) {
            firstSeatWins++;
          } else {
            secondSeatWins++;
          }
        }
      }
    }
    results['$horizon'] = {
      'matches': pairs.length * pairs.length * 2,
      'firstSeatWins': firstSeatWins,
      'secondSeatWins': secondSeatWins,
      'draws': draws,
      'firstSeatWinRate': firstSeatWins / (firstSeatWins + secondSeatWins + draws),
      'meanAlphaScore': alphaScore / (pairs.length * pairs.length * 2),
      'meanBetaScore': betaScore / (pairs.length * pairs.length * 2),
    };
  }
  // ignore: avoid_print
  print('NEXUS_SEAT_HORIZON_DIAGNOSTIC ${jsonEncode(results)}');
}


void _runOpeningApDiagnostic() {
  final pairs = _allForcePairs();
  final reports = <String, Map<String, num>>{};
  for (final horizon in [32, 64, 128]) {
    for (final openingAp in [1, 2]) {
      var firstSeatWins = 0;
      var secondSeatWins = 0;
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
            final first = alphaStarts ? NexusPlayer.alpha : NexusPlayer.beta;
            final second = first.opponent;
            state = state.copyWith(
              activePlayer: first,
              actionPoints: {
                first: openingAp,
                second: 0,
              },
            );
            final round = NexusRoundAccumulator();
            for (var decision = 0; decision < horizon; decision++) {
              final before = state;
              final actor = state.activePlayer;
              final ability = NexusAi.chooseAbilityAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: NexusAiPersona.balanced,
              );
              if (ability != null) {
                state = NexusAbilityEngine.apply(state, ability);
                _recordTacticalImpact(round, before, state, actor, ability: ability);
              } else {
                final action = NexusAi.chooseAction(
                  state,
                  difficulty: NexusAiDifficulty.strategist,
                  persona: NexusAiPersona.balanced,
                );
                state = NexusEngine.apply(state, action);
                _recordTacticalImpact(round, before, state, actor, action: action);
              }
              round.sample(state, seconds: 1);
            }
            final formations = NexusObjectives.formations(state);
            for (final player in NexusPlayer.values) {
              for (final formation in formations.forPlayer(player)) {
                round.recordFormation(player, formation);
              }
            }
            final score = NexusJudgeScorecard.score(
              alpha: round.performanceFor(NexusPlayer.alpha),
              beta: round.performanceFor(NexusPlayer.beta),
            );
            alphaScoreTotal += score.alphaTotal;
            betaScoreTotal += score.betaTotal;
            if (score.winner == null) {
              draws++;
            } else if (score.winner == first) {
              firstSeatWins++;
            } else {
              secondSeatWins++;
            }
          }
        }
      }
      final matches = pairs.length * pairs.length * 2;
      reports['horizon=$horizon/openingAp=$openingAp'] = {
        'matches': matches,
        'firstSeatWins': firstSeatWins,
        'secondSeatWins': secondSeatWins,
        'draws': draws,
        'firstSeatWinRate': firstSeatWins / (firstSeatWins + secondSeatWins + draws),
        'meanAlphaScore': alphaScoreTotal / matches,
        'meanBetaScore': betaScoreTotal / matches,
      };
    }
  }
  // ignore: avoid_print
  print('NEXUS_OPENING_AP_DIAGNOSTIC ${jsonEncode(reports)}');
}


void _runOpeningCentralRelayDiagnostic() {
  final pairs = _allForcePairs();
  final reports = <String, Map<String, num>>{};
  const center = HexCoord(0, 0);

  for (final openingAp in [1, 2]) {
    var firstSeatControlsAfterOpening = 0;
    var secondSeatControlsAfterResponse = 0;
    var firstSeatRetainsAfterResponse = 0;
    var secondSeatTakesAfterResponse = 0;
    var centerEmptyAfterResponse = 0;
    var centerOccupiedAfterOpening = 0;

    for (var a = 0; a < pairs.length; a++) {
      for (var b = 0; b < pairs.length; b++) {
        for (final alphaStarts in [true, false]) {
          final selected = <NexusPlayer, Set<NexusForce>>{
            NexusPlayer.alpha: pairs[a],
            NexusPlayer.beta: pairs[b],
          };
          var state = NexusEngine.initialState(selectedForces: selected);
          final first = alphaStarts ? NexusPlayer.alpha : NexusPlayer.beta;
          final second = first.opponent;
          state = state.copyWith(
            activePlayer: first,
            actionPoints: {first: openingAp, second: 0},
          );

          void playCurrentTurn() {
            final actor = state.activePlayer;
            while (!state.finished && state.activePlayer == actor) {
              final ability = NexusAi.chooseAbilityAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: NexusAiPersona.balanced,
              );
              if (ability != null) {
                state = NexusAbilityEngine.apply(state, ability);
              } else {
                final action = NexusAi.chooseAction(
                  state,
                  difficulty: NexusAiDifficulty.strategist,
                  persona: NexusAiPersona.balanced,
                );
                state = NexusEngine.apply(state, action);
              }
            }
          }

          playCurrentTurn();
          final afterOpening = NexusObjectives.relayControl(state);
          final openingOwner = state.nodes[center]?.owner;
          if (openingOwner != null) centerOccupiedAfterOpening++;
          if (afterOpening.forPlayer(first).contains(center)) {
            firstSeatControlsAfterOpening++;
          }

          playCurrentTurn();
          final afterResponse = NexusObjectives.relayControl(state);
          if (afterResponse.forPlayer(second).contains(center)) {
            secondSeatControlsAfterResponse++;
            if (openingOwner == first) secondSeatTakesAfterResponse++;
          } else if (afterResponse.forPlayer(first).contains(center)) {
            firstSeatRetainsAfterResponse++;
          } else {
            centerEmptyAfterResponse++;
          }
        }
      }
    }

    const matches = 450;
    reports['openingAp=$openingAp'] = {
      'matches': matches,
      'centerOccupiedAfterOpening': centerOccupiedAfterOpening,
      'firstSeatControlsAfterOpening': firstSeatControlsAfterOpening,
      'firstSeatRetainsAfterResponse': firstSeatRetainsAfterResponse,
      'secondSeatControlsAfterResponse': secondSeatControlsAfterResponse,
      'secondSeatTakesAfterResponse': secondSeatTakesAfterResponse,
      'centerEmptyAfterResponse': centerEmptyAfterResponse,
    };
  }
  // ignore: avoid_print
  print('NEXUS_OPENING_CENTRAL_RELAY_DIAGNOSTIC ${jsonEncode(reports)}');
}

// Deterministic offline sweep: 15 force pairs × 15 opponents × both first seats; one simulation time unit per accepted decision.
void main() {
  test('opening central Relay control identifies first-response conversion', () {
    _runOpeningCentralRelayDiagnostic();
  }, skip: !const bool.fromEnvironment('NEXUS_RUN_EXTENDED_DIAGNOSTICS'));

  test('opening AP variants quantify first-seat advantage before changing rules', () {
    _runOpeningApDiagnostic();
  }, skip: !const bool.fromEnvironment('NEXUS_RUN_EXTENDED_DIAGNOSTICS'));

  test('seat advantage is measured across longer deterministic match horizons', () {
    _runSeatHorizonDiagnostic();
  }, skip: !const bool.fromEnvironment('NEXUS_RUN_EXTENDED_DIAGNOSTICS'));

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
            // One equal simulation-time interval belongs to every accepted
            // action's resulting state, including the final action. This avoids
            // systematically omitting the second seat's final move.
            round.sample(state, seconds: 1);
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
      var challengerScore = 0.0;
      var baselineScore = 0.0;
      final forcePairStats = <String, Map<String, num>>{
        for (final pair in pairs)
          _pairKey(pair): {
            'games': 0,
            'wins': 0,
            'losses': 0,
            'draws': 0,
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
                }
                // Count one equal interval after every action, including the
                // final action, so neither starting seat loses its last move.
                round.sample(state, seconds: 1);
              }

              final formations = NexusObjectives.formations(state);
              for (final player in NexusPlayer.values) {
                for (final formation in formations.forPlayer(player)) {
                  round.recordFormation(player, formation);
                }
              }
              final score = NexusJudgeScorecard.score(
                alpha: round.performanceFor(NexusPlayer.alpha),
                beta: round.performanceFor(NexusPlayer.beta),
              );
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

              final challengerIsFirstSeat = challengerIsAlpha == alphaStarts;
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

      final personaMatches = challengerWins + challengerLosses + draws;
      expect(personaMatches, 900, reason: persona.label);
      expect(
        forcePairStats.values.every((stats) => stats['games'] == 60),
        isTrue,
        reason: persona.label,
      );
      final challengerWinRate = challengerWins / personaMatches;
      expect(
        challengerWinRate,
        inInclusiveRange(.40, .60),
        reason: '${persona.label} must remain a distinct style, not a dominant or non-viable strategy',
      );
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
        'meanChallengerScore': challengerScore / personaMatches,
        'meanBalancedScore': baselineScore / personaMatches,
        'forcePairResults': {
          for (final entry in forcePairStats.entries)
            entry.key: {
              'games': entry.value['games'],
              'wins': entry.value['wins'],
              'losses': entry.value['losses'],
              'draws': entry.value['draws'],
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
    }
  });


  test('fixed-clock diagnostic attributes score and raw control to starting seats', () {
    // Six force pairs cover all six powers. Every ordered pairing is played
    // from both opening seats: 72 matches, each with a fixed 300-second clock.
    // AI actions are scheduled twice per second; judge evidence is sampled
    // only at integer-second boundaries, matching the live clock tick.
    final pairs = _allForcePairs().take(6).toList(growable: false);
    const durationSeconds = 300;
    const actionsPerSecond = 2;
    var firstSeatWins = 0;
    var secondSeatWins = 0;
    var draws = 0;
    final categoryTotals = <NexusJudgeCategory, Map<String, double>>{
      for (final category in NexusJudgeCategory.values)
        category: {'firstSeat': 0, 'secondSeat': 0},
    };
    final rawTotals = <String, Map<String, double>>{
      for (final metric in [
        'outerRelayControlSeconds',
        'centralRelayControlSeconds',
        'connectedNodeSeconds',
        'totalOwnedNodeSeconds',
        'tacticalImpactUnits',
        'formationPoints',
      ])
        metric: {'firstSeat': 0, 'secondSeat': 0},
    };
    final identityTotals = <NexusPlayer, Map<String, double>>{
      for (final player in NexusPlayer.values)
        player: {'centralRelayControlSeconds': 0, 'outerRelayControlSeconds': 0},
    };

    for (final alphaPair in pairs) {
      for (final betaPair in pairs) {
        for (final alphaStarts in [true, false]) {
          final selected = <NexusPlayer, Set<NexusForce>>{
            NexusPlayer.alpha: alphaPair,
            NexusPlayer.beta: betaPair,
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
          for (var second = 0; second < durationSeconds; second++) {
            round.sample(state);
            for (var actionSlot = 0; actionSlot < actionsPerSecond; actionSlot++) {
              if (state.finished) break;
              final actor = state.activePlayer;
              final before = state;
              final ability = NexusAi.chooseAbilityAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: NexusAiPersona.balanced,
              );
              if (ability != null) {
                state = NexusAbilityEngine.apply(state, ability);
                _recordTacticalImpact(round, before, state, actor, ability: ability);
              } else {
                final action = NexusAi.chooseAction(
                  state,
                  difficulty: NexusAiDifficulty.strategist,
                  persona: NexusAiPersona.balanced,
                );
                state = NexusEngine.apply(state, action);
                _recordTacticalImpact(round, before, state, actor, action: action);
              }
            }
          }

          final alpha = round.performanceFor(NexusPlayer.alpha);
          final beta = round.performanceFor(NexusPlayer.beta);
          final score = NexusJudgeScorecard.score(alpha: alpha, beta: beta);
          final firstPlayer = alphaStarts ? NexusPlayer.alpha : NexusPlayer.beta;
          final secondPlayer = firstPlayer.opponent;
          final performance = {
            NexusPlayer.alpha: alpha,
            NexusPlayer.beta: beta,
          };
          for (final category in NexusJudgeCategory.values) {
            categoryTotals[category]!['firstSeat'] =
                categoryTotals[category]!['firstSeat']! +
                (firstPlayer == NexusPlayer.alpha
                    ? score.alphaByCategory[category]!
                    : score.betaByCategory[category]!);
            categoryTotals[category]!['secondSeat'] =
                categoryTotals[category]!['secondSeat']! +
                (secondPlayer == NexusPlayer.alpha
                    ? score.alphaByCategory[category]!
                    : score.betaByCategory[category]!);
          }
          for (final player in NexusPlayer.values) {
            final p = performance[player]!;
            final seat = player == firstPlayer ? 'firstSeat' : 'secondSeat';
            rawTotals['outerRelayControlSeconds']![seat] =
                rawTotals['outerRelayControlSeconds']![seat]! + p.outerRelayControlSeconds;
            rawTotals['centralRelayControlSeconds']![seat] =
                rawTotals['centralRelayControlSeconds']![seat]! + p.centralRelayControlSeconds;
            rawTotals['connectedNodeSeconds']![seat] =
                rawTotals['connectedNodeSeconds']![seat]! + p.connectedNodeSeconds;
            rawTotals['totalOwnedNodeSeconds']![seat] =
                rawTotals['totalOwnedNodeSeconds']![seat]! + p.totalOwnedNodeSeconds;
            rawTotals['tacticalImpactUnits']![seat] =
                rawTotals['tacticalImpactUnits']![seat]! + p.tacticalImpactUnits;
            rawTotals['formationPoints']![seat] =
                rawTotals['formationPoints']![seat]! + p.formationPoints;
            identityTotals[player]!['centralRelayControlSeconds'] =
                identityTotals[player]!['centralRelayControlSeconds']! + p.centralRelayControlSeconds;
            identityTotals[player]!['outerRelayControlSeconds'] =
                identityTotals[player]!['outerRelayControlSeconds']! + p.outerRelayControlSeconds;
          }
          if (score.winner == null) {
            draws++;
          } else if (score.winner == firstPlayer) {
            firstSeatWins++;
          } else {
            secondSeatWins++;
          }
        }
      }
    }

    const matches = 72;
    expect(firstSeatWins + secondSeatWins + draws, matches);
    final report = {
      'matches': matches,
      'durationSeconds': durationSeconds,
      'actionsPerSecond': actionsPerSecond,
      'actionsPerMatch': durationSeconds * actionsPerSecond,
      'firstSeatWins': firstSeatWins,
      'secondSeatWins': secondSeatWins,
      'draws': draws,
      'categoryMeanPointsBySeat': {
        for (final category in NexusJudgeCategory.values)
          category.name: {
            'firstSeat': categoryTotals[category]!['firstSeat']! / matches,
            'secondSeat': categoryTotals[category]!['secondSeat']! / matches,
          },
      },
      'rawMeanBySeat': {
        for (final metric in rawTotals.keys)
          metric: {
            'firstSeat': rawTotals[metric]!['firstSeat']! / matches,
            'secondSeat': rawTotals[metric]!['secondSeat']! / matches,
          },
      },
      'rawMeanByPlayerIdentity': {
        for (final player in NexusPlayer.values)
          player.name: {
            for (final metric in identityTotals[player]!.keys)
              metric: identityTotals[player]![metric]! / matches,
          },
      },
    };
    // ignore: avoid_print
    print('NEXUS_FIXED_CLOCK_DIAGNOSTIC ${jsonEncode(report)}');
  }, skip: !const bool.fromEnvironment('NEXUS_RUN_EXTENDED_DIAGNOSTICS'));

  test('starting anchors and deployment cells are exact 180-degree mirrors', () {
    HexCoord rotate(HexCoord cell) => HexCoord(-cell.q, -cell.r);
    expect(rotate(NexusBoard.anchors[NexusPlayer.alpha]!),
        NexusBoard.anchors[NexusPlayer.beta]);
    expect(rotate(NexusBoard.anchors[NexusPlayer.beta]!),
        NexusBoard.anchors[NexusPlayer.alpha]);
    expect(
      NexusBoard.startingNodes[NexusPlayer.alpha]!.map(rotate),
      unorderedEquals(NexusBoard.startingNodes[NexusPlayer.beta]!),
    );
    expect(
      NexusBoard.startingNodes[NexusPlayer.beta]!.map(rotate),
      unorderedEquals(NexusBoard.startingNodes[NexusPlayer.alpha]!),
    );
    expect(NexusBoard.relays.map(rotate), unorderedEquals(NexusBoard.relays));
    expect(NexusBoard.cells.map(rotate), unorderedEquals(NexusBoard.cells));
  });



NexusState mirrorInitialState(NexusState state) {
  HexCoord rotate(HexCoord cell) => HexCoord(-cell.q, -cell.r);
  NexusPlayer swap(NexusPlayer player) => player.opponent;
  final nodes = <HexCoord, NexusNode>{};
  var alphaId = 1;
  var betaId = 1;
  for (final node in state.nodes.values) {
    final owner = swap(node.owner);
    final id = owner == NexusPlayer.alpha
        ? 'a-${alphaId++}'
        : 'b-${betaId++}';
    final position = rotate(node.position);
    nodes[position] = NexusNode(
      id: id,
      owner: owner,
      position: position,
      shielded: node.shielded,
      overcharged: node.overcharged,
    );
  }
  return NexusState(
    nodes: nodes,
    energy: {
      for (final player in NexusPlayer.values)
        swap(player): state.energyFor(player),
    },
    actionPoints: {
      for (final player in NexusPlayer.values)
        swap(player): state.actionPointsFor(player),
    },
    completedTurns: {
      for (final player in NexusPlayer.values)
        swap(player): state.completedTurnsFor(player),
    },
    activePlayer: swap(state.activePlayer),
    turnNumber: state.turnNumber,
    nextNodeSequence: state.nextNodeSequence,
    finished: state.finished,
    winner: state.winner == null ? null : swap(state.winner!),
    roundNumber: state.roundNumber,
    endlessMode: state.endlessMode,
    selectedForces: {
      for (final player in NexusPlayer.values)
        swap(player): state.forcesFor(player),
    },
  );
}

void runCrossedMirrorDiagnostic() {
  const pairs = <Set<NexusForce>>[
    {NexusForce.voidForce, NexusForce.tide},
    {NexusForce.nova, NexusForce.life},
    {NexusForce.chaos, NexusForce.chronos},
    {NexusForce.voidForce, NexusForce.chronos},
  ];
  const durationSeconds = 300;
  const actionsPerSecond = 2;
  const variants = 2;
  var matches = 0;
  var firstSeatWins = 0;
  var secondSeatWins = 0;
  var draws = 0;
  const rawMetrics = [
    'centralRelayControlSeconds',
    'outerRelayControlSeconds',
    'connectedNodeSeconds',
    'totalOwnedNodeSeconds',
    'tacticalImpactUnits',
    'formationPoints',
  ];
  final totals = <String, Map<String, double>>{};
  final sampleCounts = <String, int>{};
  // Anchor side is fixed by player identity in the current engine.
  // Only initialize reachable seat/player/anchor combinations; impossible
  // Cartesian combinations would have zero samples and produce NaN means.
  for (final factor in ['firstSeat', 'secondSeat']) {
    for (final player in ['alpha', 'beta']) {
      final side = player == 'alpha' ? 'alphaHome' : 'betaHome';
      for (final metric in rawMetrics) {
        final key = '$factor/$player/$side/$metric';
        totals[key] = {'sum': 0};
        sampleCounts[key] = 0;
      }
    }
  }
  final categoryTotals = <String, double>{
    for (final category in NexusJudgeCategory.values)
      for (final factor in ['firstSeat', 'secondSeat'])
        '$factor/${category.name}': 0,
  };

  for (final alphaPair in pairs) {
    for (final betaPair in pairs) {
      for (final alphaStarts in [true, false]) {
        final selected = <NexusPlayer, Set<NexusForce>>{
          NexusPlayer.alpha: alphaPair,
          NexusPlayer.beta: betaPair,
        };
        var opening = NexusEngine.initialState(selectedForces: selected);
        if (!alphaStarts) {
          opening = opening.copyWith(
            activePlayer: NexusPlayer.beta,
            actionPoints: const {
              NexusPlayer.alpha: 0,
              NexusPlayer.beta: 2,
            },
          );
        }

        for (var mirrorIndex = 0; mirrorIndex < variants; mirrorIndex++) {
          final mirrored = mirrorIndex == 1;
          var state = mirrored ? mirrorInitialState(opening) : opening;
          final firstPlayer = state.activePlayer;
          final round = NexusRoundAccumulator();
          for (var second = 0; second < durationSeconds; second++) {
            round.sample(state);
            for (var slot = 0; slot < actionsPerSecond; slot++) {
              if (state.finished) break;
              final actor = state.activePlayer;
              final before = state;
              final ability = NexusAi.chooseAbilityAction(
                state,
                difficulty: NexusAiDifficulty.strategist,
                persona: NexusAiPersona.balanced,
              );
              if (ability != null) {
                state = NexusAbilityEngine.apply(state, ability);
                _recordTacticalImpact(
                  round, before, state, actor, ability: ability,
                );
              } else {
                final action = NexusAi.chooseAction(
                  state,
                  difficulty: NexusAiDifficulty.strategist,
                  persona: NexusAiPersona.balanced,
                );
                state = NexusEngine.apply(state, action);
                _recordTacticalImpact(
                  round, before, state, actor, action: action,
                );
              }
            }
          }

          final alpha = round.performanceFor(NexusPlayer.alpha);
          final beta = round.performanceFor(NexusPlayer.beta);
          final score = NexusJudgeScorecard.score(alpha: alpha, beta: beta);
          final performances = {
            NexusPlayer.alpha: alpha,
            NexusPlayer.beta: beta,
          };
          for (final category in NexusJudgeCategory.values) {
            final firstPoints = firstPlayer == NexusPlayer.alpha
                ? score.alphaByCategory[category]!
                : score.betaByCategory[category]!;
            categoryTotals['firstSeat/${category.name}'] =
                categoryTotals['firstSeat/${category.name}']! + firstPoints;
            final secondPoints = firstPlayer == NexusPlayer.alpha
                ? score.betaByCategory[category]!
                : score.alphaByCategory[category]!;
            categoryTotals['secondSeat/${category.name}'] =
                categoryTotals['secondSeat/${category.name}']! + secondPoints;
          }

          for (final player in NexusPlayer.values) {
            final performance = performances[player]!;
            final seat = player == firstPlayer ? 'firstSeat' : 'secondSeat';
            // Anchors are fixed by player identity in NexusBoard. The
            // mirrored state rotates coordinates AND swaps owners, so Alpha
            // remains on Alpha's physical anchor side in both variants.
            final alphaHome = player == NexusPlayer.alpha;
            final side = alphaHome ? 'alphaHome' : 'betaHome';
            final playerName = player.name;
            final values = {
              'centralRelayControlSeconds':
                  performance.centralRelayControlSeconds,
              'outerRelayControlSeconds':
                  performance.outerRelayControlSeconds,
              'connectedNodeSeconds': performance.connectedNodeSeconds,
              'totalOwnedNodeSeconds': performance.totalOwnedNodeSeconds,
              'tacticalImpactUnits': performance.tacticalImpactUnits,
              'formationPoints': performance.formationPoints,
            };
            for (final entry in values.entries) {
              final key = '$seat/$playerName/$side/${entry.key}';
              totals[key]!['sum'] = totals[key]!['sum']! + entry.value;
              sampleCounts[key] = sampleCounts[key]! + 1;
            }
          }

          if (score.winner == null) {
            draws++;
          } else if (score.winner == firstPlayer) {
            firstSeatWins++;
          } else {
            secondSeatWins++;
          }
          matches++;
        }
      }
    }
  }

  final report = {
    'matches': matches,
    'baseForcePairings': pairs.length * pairs.length * 2,
    'mirrorVariantsPerPairing': variants,
    'durationSeconds': durationSeconds,
    'actionsPerSecond': actionsPerSecond,
    'firstSeatWins': firstSeatWins,
    'secondSeatWins': secondSeatWins,
    'draws': draws,
    'meanCategoryPointsBySeat': {
      for (final category in NexusJudgeCategory.values)
        category.name: {
          'firstSeat': categoryTotals['firstSeat/${category.name}']! / matches,
          'secondSeat': categoryTotals['secondSeat/${category.name}']! / matches,
        },
    },
    'meanRawMetricsBySeatIdentityAndAnchorSide': {
      for (final entry in totals.entries)
        entry.key: entry.value['sum']! / sampleCounts[entry.key]!,
    },
  };
  expect(matches, 64);
  expect(firstSeatWins + secondSeatWins + draws, matches);
  // ignore: avoid_print
  print('NEXUS_CROSSED_MIRROR_DIAGNOSTIC ${jsonEncode(report)}');
}

  test('crossed mirror diagnostic reports seat, identity, and fixed anchor side', () {
    runCrossedMirrorDiagnostic();
  }, skip: !const bool.fromEnvironment('NEXUS_RUN_EXTENDED_DIAGNOSTICS'));

}
