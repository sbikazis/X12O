import 'dart:math';
import 'game_engine.dart';
import 'game_state.dart';


enum AiDifficulty { easy, medium, hard }

extension AiDifficultyProfile on AiDifficulty {
  String get styleName => switch (this) {
    AiDifficulty.easy => 'THE EXPLORER',
    AiDifficulty.medium => 'THE TACTICIAN',
    AiDifficulty.hard => 'THE GRANDMASTER',
  };

  String get styleDescription => switch (this) {
    AiDifficulty.easy => 'Builds simple patterns and sometimes overlooks a counter.',
    AiDifficulty.medium => 'Balances scoring, forks and immediate defence.',
    AiDifficulty.hard => 'Reads your strongest reply and protects high-value plans.',
  };
}

/// Deterministic, offline opponent. It evaluates immediate scoring windows,
/// threats and board control; no network or paid service is required.
abstract final class AiOpponent {
  static int chooseMove(GameState state, {AiDifficulty difficulty = AiDifficulty.medium, int seed = 12}) {
    if (state.finished) throw StateError('Cannot choose a move after the match ends.');
    final legal = <int>[for (var i = 0; i < GameEngine.cells; i++) if (state.board[i] == null) i];
    if (legal.isEmpty) throw StateError('No legal moves remain.');
    if (state.moves == 0) return 5 * GameEngine.size + 5;
    final candidates = legal.where((i) => _nearExisting(state.board, i)).toList();
    final pool = candidates.isEmpty ? legal : candidates;
    if (difficulty == AiDifficulty.easy) {
      // Easy recognises points but explores broadly and skips reply calculation.
      final ranked = pool.map((cell) => (
        cell: cell,
        score: _evaluate(state, cell, state.turn),
      )).toList()
        ..sort((a, b) => b.score.compareTo(a.score));
      final count = max(1, min(ranked.length, (ranked.length * .38).ceil()));
      final random = Random(seed + state.moves);
      if (random.nextInt(5) == 0 && pool.length > count) {
        return pool[random.nextInt(pool.length)];
      }
      return ranked[random.nextInt(count)].cell;
    }
    var best = pool.first;
    var bestScore = -double.infinity;
    for (final index in pool) {
      final score = _evaluate(
        state,
        index,
        state.turn,
        defendImmediateThreats: difficulty == AiDifficulty.hard,
      );
      if (score > bestScore || (score == bestScore && _centerDistance(index) < _centerDistance(best))) {
        best = index;
        bestScore = score;
      }
    }
    if (difficulty == AiDifficulty.medium) {
      final tied = pool.where((i) => _evaluate(state, i, state.turn) >= bestScore - 1.5).toList();
      return tied[Random(seed + state.moves).nextInt(tied.length)];
    }
    return best;
  }

  static double _evaluate(
    GameState state,
    int index,
    Mark mark, {
    bool defendImmediateThreats = false,
  }) {
    final board = state.board;
    final own = _windowPotential(board, index, mark);
    final block = _windowPotential(board, index, mark.other);
    final copy = List<Mark?>.of(board)..[index] = mark;
    final simulated = GameEngine.play(state, index);
    final immediate = mark == Mark.x
        ? simulated.xScore - state.xScore
        : simulated.oScore - state.oScore;
    var urgentThreatPenalty = 0.0;
    if (defendImmediateThreats) {
      var opponentBestImmediate = 0;
      for (var candidate = 0; candidate < GameEngine.cells; candidate++) {
        if (copy[candidate] != null) continue;
        final replyState = GameEngine.play(simulated, candidate);
        final threat = mark == Mark.x
            ? replyState.oScore - simulated.oScore
            : replyState.xScore - simulated.xScore;
        if (threat > opponentBestImmediate) opponentBestImmediate = threat;
      }
      // A hard opponent treats an immediate enemy scoring move as urgent.
      // Scoring two or more points can still outweigh blocking one point.
      urgentThreatPenalty = opponentBestImmediate * 1100.0;
    }
    return immediate * 1000 +
        own * 1.0 +
        block * .92 -
        urgentThreatPenalty -
        _centerDistance(index) * .015;
  }

  static double _windowPotential(List<Mark?> board, int index, Mark mark) {
    const directions = <(int, int)>[(0, 1), (1, 0), (1, 1), (1, -1)];
    final row = index ~/ GameEngine.size, col = index % GameEngine.size;
    var value = 0.0;
    for (final (dr, dc) in directions) {
      for (var start = -2; start <= 0; start++) {
        final sr = row + dr * start, sc = col + dc * start;
        final er = sr + dr * 2, ec = sc + dc * 2;
        if (sr < 0 || sr >= 12 || sc < 0 || sc >= 12 || er < 0 || er >= 12 || ec < 0 || ec >= 12) continue;
        var mine = 0, empty = 0, blocked = false;
        for (var step = 0; step < 3; step++) {
          final cell = board[(sr + dr * step) * 12 + sc + dc * step];
          if (cell == mark) { mine++; } else if (cell == null || (sr + dr * step) * 12 + sc + dc * step == index) { empty++; } else { blocked = true; }
        }
        if (!blocked && empty > 0) value += mine == 2 ? 24 : mine == 1 ? 3 : 0.4;
      }
    }
    return value;
  }

  static bool _nearExisting(List<Mark?> board, int index) {
    final row = index ~/ 12, col = index % 12;
    for (var r = max(0, row - 2); r <= min(11, row + 2); r++) {
      for (var c = max(0, col - 2); c <= min(11, col + 2); c++) {
        if (board[r * 12 + c] != null) return true;
      }
    }
    return false;
  }

  static int _centerDistance(int index) {
    final row = index ~/ 12, col = index % 12;
    return (row * 2 - 11).abs() + (col * 2 - 11).abs();
  }
}
