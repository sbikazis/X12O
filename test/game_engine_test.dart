import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/game_engine.dart';
import 'package:x12o/game/game_state.dart';

void main() {
  group('Scoring rules', () {
    test('counts a horizontal triple', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x; board[1] = Mark.x; board[2] = Mark.x;
      expect(GameEngine.pointsForMove(board, 2, Mark.x), 1);
    });
    test('scores each newly completed window as a run grows to four', () {
      var state = GameState();
      state = GameEngine.play(state, 0);   // X
      state = GameEngine.play(state, 24);  // O
      state = GameEngine.play(state, 1);   // X
      state = GameEngine.play(state, 25);  // O
      state = GameEngine.play(state, 2);   // X completes first window
      expect(state.xScore, 3);
      state = GameEngine.play(state, 26);  // O
      state = GameEngine.play(state, 3);   // X completes the second window
      expect(state.xScore, 5);
    });
    test('counts diagonal triples', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x; board[13] = Mark.x; board[26] = Mark.x;
      expect(GameEngine.pointsForMove(board, 26, Mark.x), 1);
    });
    test('counts crossed lines separately', () {
      final board = List<Mark?>.filled(144, null);
      const center = 65;
      board[center] = Mark.x;
      board[center - 1] = Mark.x; board[center + 1] = Mark.x;
      board[center - 12] = Mark.x; board[center + 12] = Mark.x;
      expect(GameEngine.pointsForMove(board, center, Mark.x), 2);
    });
    test('does not count mixed marks', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x; board[1] = Mark.o; board[2] = Mark.x;
      expect(GameEngine.pointsForMove(board, 2, Mark.x), 0);
    });
  });

    test('awards Combo when one placement completes multiple windows', () {
      final board = List<Mark?>.filled(144, null);
      board[64] = Mark.x;
      board[66] = Mark.x;
      board[53] = Mark.x;
      board[77] = Mark.x;
      final state = GameEngine.play(GameState(board: board, turn: Mark.x, moves: 8, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0), 65);
      expect(state.lastMoveBasePoints, 2);
      expect(state.lastMoveBonusPoints, 1);
      expect(state.xScore, 3);
      expect(state.lastMoveEvents, contains('COMBO'));
    });
    test('awards Momentum on the second consecutive scoring turn', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x;
      board[1] = Mark.x;
      final state = GameEngine.play(GameState(board: board, turn: Mark.x, moves: 8, xMomentum: 1, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0), 2);
      expect(state.xMomentum, 2);
      expect(state.lastMoveBonusPoints, 1);
      expect(state.xScore, 2);
      expect(state.lastMoveEvents, contains('MOMENTUM'));
    });
    test('awards Hot Zone only once per active zone', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x;
      board[1] = Mark.x;
      board[12] = Mark.o;
      board[13] = Mark.o;
      final first = GameEngine.play(GameState(board: board, turn: Mark.x, moves: 8), 2);
      expect(first.lastMoveBonusPoints, 2);
      expect(first.hotZoneClaimedZone, 0);
      expect(first.hotZoneClaimedBy, Mark.x);
      final second = GameEngine.play(first, 14);
      expect(second.lastMoveBasePoints, 1);
      expect(second.lastMoveBonusPoints, 0);
      expect(second.oScore, 1);
      expect(second.hotZoneClaimedBy, Mark.x);
    });
    test('Final Clash adds a single event bonus when 12 cells remain', () {
      final board = List<Mark?>.filled(144, Mark.o);
      for (var i = 0; i < 12; i++) { board[i] = null; }
      board[81] = Mark.x;
      board[82] = Mark.x;
      board[83] = null;
      final state = GameEngine.play(GameState(board: board, turn: Mark.x, moves: 132, totalMoveCount: 132), 83);
      expect(state.finalClash, isTrue);
      expect(state.lastMoveBonusPoints, 3);
      expect(state.xScore, 4);
      expect(state.lastMoveEvents, contains('HOT ZONE'));
      expect(state.lastMoveEvents, contains('FINAL CLASH'));
    });
    test('allows a Hot Zone to be reclaimed when the 16-zone cycle repeats', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.x;
      board[1] = Mark.x;
      final state = GameEngine.play(GameState(
        board: board,
        turn: Mark.x,
        moves: 192,
        totalMoveCount: 192,
        hotZoneClaimedZone: 0,
        hotZoneClaimedEpoch: 0,
        hotZoneClaimedBy: Mark.o,
      ), 2);
      expect(state.hotZoneIndex, 0);
      expect(state.hotZoneEpoch, 16);
      expect(state.hotZoneClaimedEpoch, 16);
      expect(state.hotZoneClaimedBy, Mark.x);
      expect(state.lastMoveBonusPoints, 2);
    });
    test('Hot Zone rotates after every twelve total moves', () {
      final state = GameState(moves: 11);
      final next = GameEngine.play(state, 0);
      expect(state.hotZoneIndex, 0);
      expect(next.hotZoneIndex, 1);
    });
  group('Match flow', () {
    test('alternates turns', () {
      final one = GameEngine.play(GameState(), 0);
      expect(one.turn, Mark.o);
      final two = GameEngine.play(one, 1);
      expect(two.turn, Mark.x);
      expect(two.moves, 2);
    });
    test('rejects occupied cells', () {
      final one = GameEngine.play(GameState(), 0);
      expect(() => GameEngine.play(one, 0), throwsStateError);
    });
    test('ends after 144 moves', () {
      var state = GameState();
      for (var i = 0; i < 144; i++) { state = GameEngine.play(state, i); }
      expect(state.finished, isTrue);
      expect(state.moves, 144);
    });
  });
}
