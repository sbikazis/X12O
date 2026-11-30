import 'dart:math';

import 'arena_abilities.dart';
import 'arena_engine.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'ai_opponent.dart';

class TacticAction {
  const TacticAction.place(this.cell) : ability = null, target = null;
  const TacticAction.use(this.ability, {this.target}) : cell = null;

  final int? cell;
  final ArenaAbility? ability;
  final int? target;
}

/// Offline DOMINION opponent. It evaluates the real shared scoring engine,
/// plans around the active Hot Zone, and searches the strongest immediate reply.
abstract final class TacticOpponent {
  static TacticAction chooseAction(
    ArenaState state, {
    AiDifficulty difficulty = AiDifficulty.medium,
  }) {
    final game = state.game;
    final mark = game.turn;
    if (game.finished) throw StateError('Cannot choose an action after the match ends.');

    final threats = _threatCells(game.board, mark.other, state.blockedCells);
    if (difficulty != AiDifficulty.easy && threats.length >= 2 &&
        state.energyFor(mark) >= ArenaAbility.erase.cost) {
      var bestTarget = -1;
      var bestReduction = 1;
      for (var i = 0; i < GameEngine.cells; i++) {
        if (game.board[i] != mark.other || state.protectedCells.contains(i)) continue;
        final changed = List<Mark?>.of(game.board)..[i] = null;
        final remaining = _threatCells(changed, mark.other, state.blockedCells).length;
        final reduction = threats.length - remaining;
        if (reduction > bestReduction) {
          bestReduction = reduction;
          bestTarget = i;
        }
      }
      if (bestTarget >= 0) {
        return TacticAction.use(ArenaAbility.erase, target: bestTarget);
      }
    }

    final ownThreats = _threatCells(game.board, mark, state.blockedCells);
    if (difficulty != AiDifficulty.easy &&
        state.energyFor(mark) >= ArenaAbility.swap.cost) {
      final currentThreatCount = ownThreats.length;
      var bestSwapTarget = -1;
      var bestForkGain = 1;
      for (var i = 0; i < GameEngine.cells; i++) {
        if (game.board[i] != mark.other || state.protectedCells.contains(i)) continue;
        final changed = List<Mark?>.of(game.board)..[i] = mark;
        final forkGain = _threatCells(changed, mark, state.blockedCells).length - currentThreatCount;
        if (forkGain > bestForkGain) {
          bestForkGain = forkGain;
          bestSwapTarget = i;
        }
      }
      if (bestSwapTarget >= 0) {
        return TacticAction.use(ArenaAbility.swap, target: bestSwapTarget);
      }
    }

    if (difficulty == AiDifficulty.hard &&
        ownThreats.isEmpty &&
        threats.isEmpty &&
        state.energyFor(mark) >= ArenaAbility.shield.cost &&
        state.energyFor(mark.other) >= ArenaAbility.erase.cost) {
      final basePotential = _potential(
        game.board,
        mark,
        zoneIndex: game.hotZoneIndex,
        zoneUnclaimed: game.hotZoneClaimedEpoch != game.hotZoneEpoch,
      );
      var bestShieldTarget = -1;
      var bestProtection = 7.0;
      for (var i = 0; i < GameEngine.cells; i++) {
        if (game.board[i] != mark || state.protectedCells.contains(i)) continue;
        final changed = List<Mark?>.of(game.board)..[i] = null;
        final protection = basePotential - _potential(
          changed,
          mark,
          zoneIndex: game.hotZoneIndex,
          zoneUnclaimed: game.hotZoneClaimedEpoch != game.hotZoneEpoch,
        );
        if (protection > bestProtection) {
          bestProtection = protection;
          bestShieldTarget = i;
        }
      }
      if (bestShieldTarget >= 0) {
        return TacticAction.use(ArenaAbility.shield, target: bestShieldTarget);
      }
    }

    if (difficulty == AiDifficulty.hard &&
        state.energyFor(mark) >= ArenaAbility.doubleMove.cost &&
        state.doubleMoveFor == null &&
        game.moves < 84 &&
        threats.isEmpty) {
      return const TacticAction.use(ArenaAbility.doubleMove);
    }

    final legal = <int>[
      for (var i = 0; i < GameEngine.cells; i++)
        if (game.board[i] == null && !state.blockedCells.contains(i)) i,
    ];
    if (legal.isEmpty) throw StateError('No legal DOMINION moves remain.');
    if (difficulty == AiDifficulty.easy) {
      // Easy recognises immediate scoring but samples from a broad shortlist.
      final ranked = legal.map((cell) {
        final next = ArenaEngine.play(state, cell);
        final gained = mark == Mark.x
            ? next.game.xScore - game.xScore
            : next.game.oScore - game.oScore;
        return (cell: cell, score: gained * 1000.0 - _centerDistance(cell) * .04);
      }).toList()
        ..sort((a, b) => b.score.compareTo(a.score));
      final count = max(1, min(ranked.length, (ranked.length * .4).ceil()));
      final random = Random(12 + game.totalMoves);
      return TacticAction.place(ranked[random.nextInt(count)].cell);
    }

    var bestCell = legal.first;
    var bestScore = -double.infinity;
    for (final cell in legal) {
      // Simulate through ArenaEngine so energy, double moves and every shared
      // bonus use precisely the same rules as a real match.
      final next = ArenaEngine.play(state, cell);
      final gained = mark == Mark.x
          ? next.game.xScore - game.xScore
          : next.game.oScore - game.oScore;
      final zoneUnclaimed = next.game.hotZoneClaimedEpoch != next.game.hotZoneEpoch;
      final ownPotential = _potential(
        next.game.board,
        mark,
        zoneIndex: next.game.hotZoneIndex,
        zoneUnclaimed: zoneUnclaimed,
      );

      var replyPenalty = 0.0;
      var threatPenalty = 0.0;
      if (!next.game.finished && difficulty == AiDifficulty.hard) {
        if (next.game.turn == mark) {
          // A pre-armed Double Move grants a second placement immediately.
          replyPenalty = -_bestImmediateGain(next.game, state.blockedCells) * 900.0;
        } else {
          final replyThreats = _threatCells(next.game.board, mark.other, state.blockedCells);
          threatPenalty = replyThreats.length * 105.0;
          replyPenalty = _bestImmediateGain(next.game, state.blockedCells) * 1120.0;
        }
      } else if (!next.game.finished) {
        final replyThreats = _threatCells(next.game.board, mark.other, state.blockedCells);
        threatPenalty = replyThreats.length *
            (difficulty == AiDifficulty.hard ? 105.0 : 620.0);
      }

      final energyGain = next.energyFor(mark) - state.energyFor(mark);
      final score = gained * 1450.0 +
          ownPotential * 2.4 +
          energyGain * 24.0 -
          replyPenalty -
          threatPenalty -
          _centerDistance(cell) * .02;
      if (score > bestScore) {
        bestScore = score;
        bestCell = cell;
      }
    }
    return TacticAction.place(bestCell);
  }

  /// Highest number of points the side to move can score with one placement.
  /// GameEngine.play includes Combo, Momentum, Hot Zone and Final Clash.
  static int _bestImmediateGain(GameState state, Set<int> blocked) {
    if (state.finished) return 0;
    var best = 0;
    final mark = state.turn;
    for (var i = 0; i < GameEngine.cells; i++) {
      if (state.board[i] != null || blocked.contains(i)) continue;
      final next = GameEngine.play(state, i, blockedCells: blocked);
      final gain = mark == Mark.x
          ? next.xScore - state.xScore
          : next.oScore - state.oScore;
      if (gain > best) best = gain;
    }
    return best;
  }

  static List<int> _threatCells(List<Mark?> board, Mark mark, Set<int> blocked) {
    final threats = <int>[];
    for (var i = 0; i < GameEngine.cells; i++) {
      if (board[i] != null || blocked.contains(i)) continue;
      final candidate = List<Mark?>.of(board)..[i] = mark;
      if (GameEngine.pointsForMove(candidate, i, mark) > 0) threats.add(i);
    }
    return threats;
  }

  /// Evaluates unfinished scoring windows. Windows wholly inside the active,
  /// unclaimed 3x3 Hot Zone receive extra value so the AI can set up a claim,
  /// not merely react after a scoring cell appears.
  static double _potential(
    List<Mark?> board,
    Mark mark, {
    required int zoneIndex,
    required bool zoneUnclaimed,
  }) {
    const directions = <(int, int)>[(0, 1), (1, 0), (1, 1), (1, -1)];
    final zoneRow = (zoneIndex ~/ 4) * 3;
    final zoneCol = (zoneIndex % 4) * 3;
    var value = 0.0;
    for (var row = 0; row < GameEngine.size; row++) {
      for (var col = 0; col < GameEngine.size; col++) {
        for (final (dr, dc) in directions) {
          final endRow = row + dr * 2, endCol = col + dc * 2;
          if (endRow < 0 || endRow >= GameEngine.size ||
              endCol < 0 || endCol >= GameEngine.size) {
            continue;
          }
          var mine = 0, empty = 0, blocked = false;
          for (var step = 0; step < 3; step++) {
            final r = row + dr * step;
            final c = col + dc * step;
            final cell = board[r * GameEngine.size + c];
            if (cell == mark) {
              mine++;
            } else if (cell == null) {
              empty++;
            } else {
              blocked = true;
            }
          }
          if (blocked || empty == 0) continue;
          value += mine == 2 ? 8.0 : mine == 1 ? 2.0 : 0.0;
          final insideHotZone = zoneUnclaimed &&
              row >= zoneRow && row < zoneRow + 3 &&
              col >= zoneCol && col < zoneCol + 3 &&
              endRow >= zoneRow && endRow < zoneRow + 3 &&
              endCol >= zoneCol && endCol < zoneCol + 3;
          if (insideHotZone) {
            value += mine == 2 ? 7.0 : mine == 1 ? 2.0 : 0.0;
          }
        }
      }
    }
    return value;
  }

  static int _centerDistance(int index) {
    final row = index ~/ GameEngine.size, col = index % GameEngine.size;
    return (row * 2 - 11).abs() + (col * 2 - 11).abs();
  }
}
