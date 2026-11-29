import 'game_state.dart';

abstract final class GameEngine {
  static const size = 12;
  static const cells = 144;
  static const _directions = <(int, int)>[(0, 1), (1, 0), (1, 1), (1, -1)];

  // Each distinct contiguous three-cell window scores once.
  static int pointsForMove(List<Mark?> board, int index, Mark mark) {
    if (board.length != cells || index < 0 || index >= cells) {
      throw RangeError('Invalid board or cell index.');
    }
    var points = 0;
    final row = index ~/ size;
    final col = index % size;
    for (final (dr, dc) in _directions) {
      for (var offset = -2; offset <= 0; offset++) {
        final sr = row + dr * offset;
        final sc = col + dc * offset;
        final er = sr + dr * 2;
        final ec = sc + dc * 2;
        if (!_inside(sr, sc) || !_inside(er, ec)) continue;
        var match = true;
        for (var step = 0; step < 3; step++) {
          if (board[(sr + dr * step) * size + sc + dc * step] != mark) {
            match = false;
            break;
          }
        }
        if (match) points++;
      }
    }
    return points;
  }

  static bool _scoresInsideHotZone(List<Mark?> board, int index, Mark mark, int zone) {
    final zoneRow = (zone ~/ 4) * 3;
    final zoneCol = (zone % 4) * 3;
    final row = index ~/ size;
    final col = index % size;
    for (final (dr, dc) in _directions) {
      for (var offset = -2; offset <= 0; offset++) {
        final sr = row + dr * offset;
        final sc = col + dc * offset;
        final er = sr + dr * 2;
        final ec = sc + dc * 2;
        if (!_inside(sr, sc) || !_inside(er, ec)) continue;
        var match = true;
        for (var step = 0; step < 3; step++) {
          final r = sr + dr * step;
          final c = sc + dc * step;
          if (r < zoneRow || r >= zoneRow + 3 || c < zoneCol || c >= zoneCol + 3 ||
              board[r * size + c] != mark) {
            match = false;
            break;
          }
        }
        if (match) return true;
      }
    }
    return false;
  }

  static GameState play(GameState state, int index, {Set<int> blockedCells = const {}}) {
    if (state.finished) throw StateError('Match has finished.');
    if (index < 0 || index >= cells) throw RangeError.index(index, state.board);
    if (state.board[index] != null) throw StateError('Cell is occupied.');

    final board = List<Mark?>.of(state.board)..[index] = state.turn;
    final base = pointsForMove(board, index, state.turn);
    final zone = state.hotZoneIndex;
    final zoneEpoch = state.hotZoneEpoch;
    final events = <String>[];
    var comboBonus = 0;
    if (base >= 4) {
      comboBonus = 2;
      events.add('COMBO x4');
    } else if (base >= 2) {
      comboBonus = 1;
      events.add('COMBO');
    }

    final previousMomentum = state.momentumFor(state.turn);
    final nextMomentum = base > 0 ? previousMomentum + 1 : 0;
    final momentumBonus = nextMomentum >= 3 ? 2 : nextMomentum == 2 ? 1 : 0;
    if (momentumBonus > 0) events.add('MOMENTUM');

    var zoneBonus = 0;
    if (state.hotZoneClaimedEpoch != zoneEpoch &&
        _scoresInsideHotZone(board, index, state.turn, zone)) {
      zoneBonus = 2;
      events.add('HOT ZONE');
    }

    // Final Clash starts once 12 cells remain. It adds one tactical point
    // when at least one RIVALRY event is triggered, without multiplying base score.
    final playableEmptyCells = board.asMap().entries.where((entry) => entry.value == null && !blockedCells.contains(entry.key)).length;
    final finalClash = playableEmptyCells <= 12;
    var bonus = comboBonus + momentumBonus + zoneBonus;
    if (finalClash && bonus > 0) {
      bonus += 1;
      events.add('FINAL CLASH');
    }
    if (bonus > 6) bonus = 6;

    final moves = state.moves + 1;
    final claimedZone = zoneBonus > 0 ? zone : state.hotZoneClaimedZone;
    return GameState(
      board: board,
      turn: state.turn.other,
      xScore: state.xScore + (state.turn == Mark.x ? base + bonus : 0),
      oScore: state.oScore + (state.turn == Mark.o ? base + bonus : 0),
      moves: moves,
      totalMoveCount: state.totalMoves + 1,
      finished: moves == cells,
      lastMove: index,
      xMomentum: state.turn == Mark.x ? nextMomentum : state.xMomentum,
      oMomentum: state.turn == Mark.o ? nextMomentum : state.oMomentum,
      hotZoneClaimedZone: claimedZone,
      hotZoneClaimedEpoch: zoneBonus > 0 ? zoneEpoch : state.hotZoneClaimedEpoch,
      hotZoneClaimedBy: zoneBonus > 0 ? state.turn : state.hotZoneClaimedBy,
      lastMoveBasePoints: base,
      lastMoveBonusPoints: bonus,
      lastMoveEvents: events,
    );
  }

  static bool _inside(int row, int col) => row >= 0 && row < size && col >= 0 && col < size;
}
