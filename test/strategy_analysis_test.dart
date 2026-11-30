import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/game_state.dart';
import 'package:x12o/game/strategy_analysis.dart';

void main() {
  group('StrategyAnalysis', () {
    test('finds immediate scoring opportunities for both sides', () {
      final board = List<Mark?>.filled(144, null)
        ..[0] = Mark.x
        ..[1] = Mark.x
        ..[24] = Mark.o
        ..[25] = Mark.o;
      final analysis = StrategyAnalysis.analyze(
        GameState(board: board),
        player: Mark.x,
      );

      expect(analysis.playerScoringCells, contains(2));
      expect(analysis.opponentScoringCells, contains(26));
      expect(analysis.mustDefend, isTrue);
      expect(analysis.hasImmediateScore, isTrue);
    });

    test('ranks a move that denies a live scoring cell as a defensive option', () {
      final board = List<Mark?>.filled(144, null)
        ..[0] = Mark.o
        ..[1] = Mark.o;
      final analysis = StrategyAnalysis.analyze(
        GameState(board: board),
        player: Mark.x,
      );
      final defensive = analysis.rankedMoves.firstWhere((move) => move.cell == 2);
      expect(defensive.blocksImmediateThreat, isTrue);
    });

    test('respects occupied and blocked cells', () {
      final board = List<Mark?>.filled(144, null)..[0] = Mark.x;
      final analysis = StrategyAnalysis.analyze(
        GameState(board: board),
        player: Mark.o,
        blockedCells: const {1, 2},
      );
      expect(analysis.rankedMoves.any((move) => move.cell == 0), isFalse);
      expect(analysis.rankedMoves.any((move) => move.cell == 1), isFalse);
      expect(analysis.rankedMoves.any((move) => move.cell == 2), isFalse);
    });

    test('analysis never mutates the match board', () {
      final board = List<Mark?>.filled(144, null)
        ..[40] = Mark.x
        ..[41] = Mark.x;
      final before = List<Mark?>.of(board);
      StrategyAnalysis.analyze(GameState(board: board), player: Mark.x);
      expect(board, before);
    });

    test('reports no legal move after a full board', () {
      final state = GameState(board: List<Mark?>.filled(144, Mark.x));
      final analysis = StrategyAnalysis.analyze(state, player: Mark.o);
      expect(analysis.rankedMoves, isEmpty);
      expect(analysis.recommendedMove, isNull);
    });
  });
}
