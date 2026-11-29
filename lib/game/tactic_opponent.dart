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

/// Offline DOMINION opponent. It values shared scoring bonuses, denies immediate
/// threats, and spends disruptive energy only when it removes multiple threats.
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
      final basePotential = _potential(game.board, mark);
      var bestShieldTarget = -1;
      var bestProtection = 7;
      for (var i = 0; i < GameEngine.cells; i++) {
        if (game.board[i] != mark || state.protectedCells.contains(i)) continue;
        final changed = List<Mark?>.of(game.board)..[i] = null;
        final protection = basePotential - _potential(changed, mark);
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
    if (legal.isEmpty) throw StateError('No legal TACTIC moves remain.');
    if (difficulty == AiDifficulty.easy) {
      return TacticAction.place(legal[Random(12 + game.totalMoves).nextInt(legal.length)]);
    }

    var bestCell = legal.first;
    var bestScore = -double.infinity;
    for (final cell in legal) {
      final next = GameEngine.play(game, cell, blockedCells: state.blockedCells);
      final gained = mark == Mark.x
          ? next.xScore - game.xScore
          : next.oScore - game.oScore;
      final replyThreats = _threatCells(next.board, mark.other, state.blockedCells).length;
      final ownPotential = _potential(next.board, mark);
      final threatWeight = difficulty == AiDifficulty.hard ? 900.0 : 620.0;
      final score = gained * 1200.0 +
          ownPotential * 2.0 -
          replyThreats * threatWeight -
          _centerDistance(cell) * .02;
      if (score > bestScore) {
        bestScore = score;
        bestCell = cell;
      }
    }
    return TacticAction.place(bestCell);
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

  static int _potential(List<Mark?> board, Mark mark) {
    const directions = <(int, int)>[(0, 1), (1, 0), (1, 1), (1, -1)];
    var value = 0;
    for (var row = 0; row < GameEngine.size; row++) {
      for (var col = 0; col < GameEngine.size; col++) {
        for (final (dr, dc) in directions) {
          final endRow = row + dr * 2, endCol = col + dc * 2;
          if (endRow < 0 || endRow >= GameEngine.size || endCol < 0 || endCol >= GameEngine.size) continue;
          var mine = 0, empty = 0, blocked = false;
          for (var step = 0; step < 3; step++) {
            final cell = board[(row + dr * step) * GameEngine.size + col + dc * step];
            if (cell == mark) {
              mine++;
            } else if (cell == null) {
              empty++;
            } else {
              blocked = true;
            }
          }
          if (!blocked && empty > 0) value += mine == 2 ? 8 : mine == 1 ? 2 : 0;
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
