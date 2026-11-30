import 'game_engine.dart';
import 'game_state.dart';

/// A read-only evaluation of one legal placement.
///
/// [followUpThreats] are potential scoring cells created by this placement.
/// They are not guaranteed points: the opponent still gets a response.
class TacticalMoveEvaluation {
  const TacticalMoveEvaluation({
    required this.cell,
    required this.immediatePoints,
    required this.blocksImmediateThreat,
    required this.followUpThreats,
    required this.value,
  });

  final int cell;
  final int immediatePoints;
  final bool blocksImmediateThreat;
  final int followUpThreats;
  final int value;

  bool get createsFork => followUpThreats >= 2;
}

/// Shared tactical reading for the board. This deliberately does not mutate
/// match state or award points; it gives the UI and AI the same vocabulary for
/// immediate scoring, defensive urgency and multi-threat setups.
class StrategyAnalysis {
  StrategyAnalysis._({
    required this.player,
    required this.opponentScoringCells,
    required this.playerScoringCells,
    required this.rankedMoves,
    required this.openWindows,
  });

  final Mark player;
  final List<int> opponentScoringCells;
  final List<int> playerScoringCells;
  final List<TacticalMoveEvaluation> rankedMoves;

  /// Number of unfinished three-cell windows containing this player's marks
  /// and at least one empty cell, with no opposing mark in the window.
  final int openWindows;

  bool get mustDefend => opponentScoringCells.isNotEmpty;
  bool get hasImmediateScore => playerScoringCells.isNotEmpty;
  bool get opponentHasFork => opponentScoringCells.length >= 2;

  TacticalMoveEvaluation? get recommendedMove =>
      rankedMoves.isEmpty ? null : rankedMoves.first;

  static StrategyAnalysis analyze(
    GameState state, {
    required Mark player,
    Set<int> blockedCells = const {},
  }) {
    if (state.board.length != GameEngine.cells) {
      throw ArgumentError.value(state.board.length, 'state.board.length');
    }

    final opponent = player.other;
    final playerThreats = _scoringCells(state.board, player, blockedCells);
    final opponentThreats = _scoringCells(state.board, opponent, blockedCells);
    final evaluations = <TacticalMoveEvaluation>[];

    for (var cell = 0; cell < GameEngine.cells; cell++) {
      if (state.board[cell] != null || blockedCells.contains(cell)) continue;
      final nextBoard = List<Mark?>.of(state.board)..[cell] = player;
      final immediate = GameEngine.pointsForMove(nextBoard, cell, player);
      final followUps = _scoringCells(nextBoard, player, blockedCells)
          .where((candidate) => candidate != cell)
          .length;
      final blocksThreat = opponentThreats.contains(cell);

      // Immediate points are valuable, but denying a live opponent score and
      // creating several future threats are also meaningful strategic choices.
      final value = immediate * 100 +
          (blocksThreat ? 85 : 0) +
          (followUps.clamp(0, 4).toInt() * 18) -
          _edgePenalty(cell);

      evaluations.add(TacticalMoveEvaluation(
        cell: cell,
        immediatePoints: immediate,
        blocksImmediateThreat: blocksThreat,
        followUpThreats: followUps,
        value: value,
      ));
    }

    evaluations.sort((a, b) {
      final byValue = b.value.compareTo(a.value);
      return byValue != 0 ? byValue : a.cell.compareTo(b.cell);
    });

    return StrategyAnalysis._(
      player: player,
      opponentScoringCells: List.unmodifiable(opponentThreats),
      playerScoringCells: List.unmodifiable(playerThreats),
      rankedMoves: List.unmodifiable(evaluations),
      openWindows: _countOpenWindows(state.board, player),
    );
  }

  static List<int> _scoringCells(
    List<Mark?> board,
    Mark mark,
    Set<int> blocked,
  ) {
    final result = <int>[];
    for (var cell = 0; cell < GameEngine.cells; cell++) {
      if (board[cell] != null || blocked.contains(cell)) continue;
      final candidate = List<Mark?>.of(board)..[cell] = mark;
      if (GameEngine.pointsForMove(candidate, cell, mark) > 0) {
        result.add(cell);
      }
    }
    return result;
  }

  static int _countOpenWindows(List<Mark?> board, Mark mark) {
    const directions = <(int, int)>[(0, 1), (1, 0), (1, 1), (1, -1)];
    var count = 0;
    for (var row = 0; row < GameEngine.size; row++) {
      for (var col = 0; col < GameEngine.size; col++) {
        for (final (dr, dc) in directions) {
          final endRow = row + dr * 2;
          final endCol = col + dc * 2;
          if (endRow < 0 || endRow >= GameEngine.size ||
              endCol < 0 || endCol >= GameEngine.size) {
            continue;
          }
          var mine = 0;
          var empty = 0;
          var blockedByRival = false;
          for (var step = 0; step < 3; step++) {
            final value = board[(row + dr * step) * GameEngine.size +
                col + dc * step];
            if (value == mark) {
              mine++;
            } else if (value == null) {
              empty++;
            } else {
              blockedByRival = true;
              break;
            }
          }
          if (!blockedByRival && mine > 0 && empty > 0) count++;
        }
      }
    }
    return count;
  }

  static int _edgePenalty(int cell) {
    final row = cell ~/ GameEngine.size;
    final col = cell % GameEngine.size;
    final rowDistance = (row * 2 - (GameEngine.size - 1)).abs();
    final colDistance = (col * 2 - (GameEngine.size - 1)).abs();
    return (rowDistance + colDistance) ~/ 8;
  }
}
