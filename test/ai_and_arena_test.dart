import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/ai_opponent.dart';
import 'package:x12o/game/arena_abilities.dart';
import 'package:x12o/game/arena_engine.dart';
import 'package:x12o/game/tactic_opponent.dart';
import 'package:x12o/game/game_engine.dart';
import 'package:x12o/game/game_state.dart';

void main() {
  group('Offline AI', () {
    test('chooses a legal opening move', () {
      final move = AiOpponent.chooseMove(GameState());
      expect(move, inInclusiveRange(0, 143));
    });
    test('takes an immediate scoring opportunity', () {
      final board = List<Mark?>.filled(144, null);
      board[60] = Mark.o; board[61] = Mark.o;
      final state = GameState(board: board, turn: Mark.o, moves: 2);
      expect(AiOpponent.chooseMove(state, difficulty: AiDifficulty.hard), 62);
    });
    test('hard AI blocks an immediate opponent scoring move', () {
      final board = List<Mark?>.filled(144, null)
        ..[59] = Mark.o
        ..[60] = Mark.x
        ..[61] = Mark.x;
      final state = GameState(board: board, turn: Mark.o, moves: 3);
      expect(AiOpponent.chooseMove(state, difficulty: AiDifficulty.hard), 62);
    });
    test('never chooses an occupied cell', () {
      final state = GameEngine.play(GameState(), 65);
      final move = AiOpponent.chooseMove(state);
      expect(state.board[move], isNull);
    });
    test('difficulty profiles expose distinct strategic identities', () {
      expect(AiDifficulty.easy.styleName, 'THE EXPLORER');
      expect(AiDifficulty.medium.styleName, 'THE TACTICIAN');
      expect(AiDifficulty.hard.styleName, 'THE GRANDMASTER');
      expect(AiDifficulty.easy.styleDescription, isNot(AiDifficulty.hard.styleDescription));
    });
    test('easy AI still takes an immediate scoring move', () {
      final board = List<Mark?>.filled(144, null)..[60] = Mark.o..[61] = Mark.o;
      final state = GameState(board: board, turn: Mark.o, moves: 2);
      expect(AiOpponent.chooseMove(state, difficulty: AiDifficulty.easy), 62);
    });
  });
  group('Arena resource rules', () {
    test('enforces ability costs and caps energy', () {
      expect(ArenaRules.canAfford(2, ArenaAbility.erase), isFalse);
      expect(ArenaRules.spend(4, ArenaAbility.erase), 1);
      expect(ArenaRules.afterNormalMove(6), 6);
      expect(() => ArenaRules.spend(1, ArenaAbility.shield), throwsStateError);
    });
    test('only permits erasing an opponent mark', () {
      final board = List<Mark?>.filled(144, null)..[20] = Mark.o;
      expect(() => ArenaRules.validateTarget(board, 20, currentPlayer: Mark.x, ability: ArenaAbility.erase), returnsNormally);
      expect(() => ArenaRules.validateTarget(board, 20, currentPlayer: Mark.o, ability: ArenaAbility.erase), throwsStateError);
    });
    test('shield and block enforce valid targets', () {
      final board = List<Mark?>.filled(144, null)..[10] = Mark.x;
      expect(() => ArenaRules.validateTarget(board, 10, currentPlayer: Mark.x, ability: ArenaAbility.shield), returnsNormally);
      expect(() => ArenaRules.validateTarget(board, 10, currentPlayer: Mark.x, ability: ArenaAbility.block), throwsStateError);
    });
  });
  group('TACTIC opponent', () {
    test('takes an immediate RIVALRY scoring move', () {
      final board = List<Mark?>.filled(144, null);
      board[0] = Mark.o;
      board[1] = Mark.o;
      final state = ArenaState(game: GameState(board: board, turn: Mark.o, moves: 8, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0));
      final action = TacticOpponent.chooseAction(state);
      expect(action.cell, 2);
      expect(action.ability, isNull);
    });

    test('hard AI chooses the active Hot Zone claim over an ordinary scoring line', () {
      final board = List<Mark?>.filled(144, null)
        ..[0] = Mark.o
        ..[1] = Mark.o
        ..[60] = Mark.o
        ..[61] = Mark.o;
      final state = ArenaState(
        game: GameState(board: board, turn: Mark.o, moves: 4, totalMoveCount: 4),
      );
      final action = TacticOpponent.chooseAction(state, difficulty: AiDifficulty.hard);
      expect(action.cell, 2);
      expect(action.ability, isNull);
      final result = ArenaEngine.play(state, action.cell!);
      expect(result.game.lastMoveEvents, contains('HOT ZONE'));
      expect(result.game.lastMoveBonusPoints, greaterThanOrEqualTo(2));
    });

    test('hard AI values Momentum when choosing between equal base scoring moves', () {
      final board = List<Mark?>.filled(144, null)
        ..[60] = Mark.o
        ..[61] = Mark.o
        ..[72] = Mark.o
        ..[73] = Mark.o;
      final state = ArenaState(
        game: GameState(
          board: board,
          turn: Mark.o,
          moves: 4,
          totalMoveCount: 4,
          oMomentum: 2,
        ),
      );
      final action = TacticOpponent.chooseAction(state, difficulty: AiDifficulty.hard);
      expect(action.cell, 62);
      final result = ArenaEngine.play(state, action.cell!);
      expect(result.game.lastMoveEvents, contains('MOMENTUM'));
    });

    test('uses Eraser when one mark removes multiple immediate threats', () {
      final board = List<Mark?>.filled(144, null)
        ..[0] = Mark.x
        ..[1] = Mark.x
        ..[12] = Mark.x
        ..[13] = Mark.x;
      final state = ArenaState(
        game: GameState(board: board, turn: Mark.o, moves: 4),
        oEnergy: 3,
      );
      final action = TacticOpponent.chooseAction(state);
      expect(action.ability, ArenaAbility.erase);
      expect(action.target, 0);
    });

    test('uses Swap to create a fork with two scoring threats', () {
      final board = List<Mark?>.filled(144, null)
        ..[65] = Mark.x
        ..[64] = Mark.o
        ..[53] = Mark.o;
      final state = ArenaState(game: GameState(board: board, turn: Mark.o, moves: 3), oEnergy: 4);
      final action = TacticOpponent.chooseAction(state);
      expect(action.ability, ArenaAbility.swap);
      expect(action.target, 65);
    });

    test('shields a key mark when the rival can disrupt it', () {
      final board = List<Mark?>.filled(144, null)..[65] = Mark.o;
      final state = ArenaState(
        game: GameState(board: board, turn: Mark.o, moves: 1),
        xEnergy: 3,
        oEnergy: 2,
      );
      final action = TacticOpponent.chooseAction(state, difficulty: AiDifficulty.hard);
      expect(action.ability, ArenaAbility.shield);
      expect(action.target, 65);
    });

    test('arms Double Move when the board is safe and energy is ready', () {
      final state = ArenaState(game: GameState(turn: Mark.o, moves: 4), oEnergy: 5);
      final action = TacticOpponent.chooseAction(state, difficulty: AiDifficulty.hard);
      expect(action.ability, ArenaAbility.doubleMove);
    });
  });
}
