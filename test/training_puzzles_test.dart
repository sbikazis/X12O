import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/training_puzzles.dart';
import 'package:x12o/game/game_engine.dart';
import 'package:x12o/game/game_state.dart';

void main() {
  group('Tactical academy paths', () {
    test('all three paths contain playable challenges', () {
      for (final tier in TrainingTier.values) {
        expect(TrainingPuzzles.inTier(tier), isNotEmpty);
      }
      expect(TrainingPuzzles.inTier(TrainingTier.beginner), hasLength(3));
      expect(TrainingPuzzles.inTier(TrainingTier.advanced), hasLength(2));
      expect(TrainingPuzzles.inTier(TrainingTier.master), hasLength(2));
    });

    test('every authored solution is legal and engine-simulated', () {
      for (final puzzle in TrainingPuzzles.all) {
        expect(puzzle.initialState.board[puzzle.bestMove], isNull, reason: puzzle.id);
        expect(puzzle.result.board[puzzle.bestMove], puzzle.turn, reason: puzzle.id);
      }
    });

    test('quality grading rewards strong alternatives without requiring one square', () {
      final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == 'line-builder');
      expect(puzzle.qualityFor(39), 3);
      expect(puzzle.qualityFor(36), 2);
      expect(puzzle.qualityFor(35), 0);
    });

    test('Hot Zone puzzle move claims the zone and scores three', () {
      final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == 'hot-zone');
      final result = puzzle.result;
      expect(result.lastMoveBasePoints, 1);
      expect(result.lastMoveBonusPoints, 2);
      expect(result.lastMoveEvents, contains('HOT ZONE'));
      expect(puzzle.totalPoints, 3);
    });

    test('defence puzzle blocks the immediate O scoring cell', () {
      final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == 'defence');
      final defended = GameEngine.play(puzzle.initialState, puzzle.bestMove);
      expect(defended.board[54], Mark.x);
      expect(() => GameEngine.play(defended, 54), throwsStateError);
      final undefended = List<Mark?>.of(puzzle.initialState.board)..[54] = Mark.o;
      expect(GameEngine.pointsForMove(undefended, 54, Mark.o), 1);
    });

    test('Combo puzzles complete two windows and earn their bonus', () {
      for (final id in ['combo', 'crossfire']) {
        final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == id);
        expect(puzzle.basePoints, 2, reason: id);
        expect(puzzle.bonusPoints, 1, reason: id);
        expect(puzzle.result.lastMoveEvents, contains('COMBO'), reason: id);
      }
    });

    test('Momentum puzzle earns the third-turn streak bonus', () {
      final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == 'momentum');
      expect(puzzle.basePoints, 1);
      expect(puzzle.bonusPoints, 2);
      expect(puzzle.result.lastMoveEvents, contains('MOMENTUM'));
    });

    test('Master zone puzzle combines zone capture and momentum', () {
      final puzzle = TrainingPuzzles.all.firstWhere((p) => p.id == 'zone-momentum');
      expect(puzzle.basePoints, 1);
      expect(puzzle.result.lastMoveEvents, contains('HOT ZONE'));
      expect(puzzle.result.lastMoveEvents, contains('MOMENTUM'));
      expect(puzzle.bonusPoints, 3);
    });
  });
}
