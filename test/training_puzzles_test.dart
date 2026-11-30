import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/training_puzzles.dart';
import 'package:x12o/game/game_engine.dart';
import 'package:x12o/game/game_state.dart';

void main() {
  group('Playable tactical puzzle positions', () {
    test('Hot Zone puzzle move claims the zone and scores three', () {
      final puzzle = TrainingPuzzles.all[0];
      final result = puzzle.result;
      expect(puzzle.bestMove, 2);
      expect(result.lastMoveBasePoints, 1);
      expect(result.lastMoveBonusPoints, 2);
      expect(result.lastMoveEvents, contains('HOT ZONE'));
      expect(puzzle.totalPoints, 3);
    });

    test('defence puzzle blocks the immediate O scoring cell', () {
      final puzzle = TrainingPuzzles.all[1];
      final defended = GameEngine.play(puzzle.initialState, puzzle.bestMove);
      final opponentAfterBlock = List<Mark?>.of(defended.board)..[54] = Mark.o;
      expect(GameEngine.pointsForMove(opponentAfterBlock, 54, Mark.o), 0);
      final undefended = List<Mark?>.of(puzzle.initialState.board)..[54] = Mark.o;
      expect(GameEngine.pointsForMove(undefended, 54, Mark.o), 1);
    });

    test('Combo puzzle completes two windows and earns its bonus', () {
      final puzzle = TrainingPuzzles.all[2];
      expect(puzzle.basePoints, 2);
      expect(puzzle.bonusPoints, 1);
      expect(puzzle.totalPoints, 3);
      expect(puzzle.result.lastMoveEvents, contains('COMBO'));
    });

    test('Momentum puzzle earns the third-turn streak bonus', () {
      final puzzle = TrainingPuzzles.all[3];
      expect(puzzle.basePoints, 1);
      expect(puzzle.bonusPoints, 2);
      expect(puzzle.totalPoints, 3);
      expect(puzzle.result.lastMoveEvents, contains('MOMENTUM'));
    });
  });
}
