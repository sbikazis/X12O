import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/arena_abilities.dart';
import 'package:x12o/game/arena_engine.dart';
import 'package:x12o/game/game_state.dart';
import 'package:x12o/game/match_protocol.dart';

void main() {
  group('Versioned match commands', () {
    test('round-trips a placement command', () {
      final command = MatchCommand.place(
        sequence: 4,
        actor: Mark.x,
        cell: 87,
      );
      final decoded = MatchCommand.fromJson(command.toJson());
      expect(decoded.sequence, 4);
      expect(decoded.actor, Mark.x);
      expect(decoded.type, MatchActionType.place);
      expect(decoded.cell, 87);
      expect(decoded.ability, isNull);
    });

    test('round-trips an Arena ability command', () {
      final command = MatchCommand.useAbility(
        sequence: 2,
        actor: Mark.o,
        ability: ArenaAbility.scanner,
      );
      final decoded = MatchCommand.fromJson(command.toJson());
      expect(decoded.ability, ArenaAbility.scanner);
      expect(decoded.cell, isNull);
    });

    test('rejects unsupported and malformed protocol versions', () {
      expect(
        () => MatchCommand.fromJson({'v': 9}),
        throwsFormatException,
      );
      expect(
        () => MatchCommand.fromJson({
          'v': 1,
          'seq': -1,
          'actor': 'x',
          'type': 'place',
          'cell': 0,
        }),
        throwsFormatException,
      );
    });

    test('rejects stale sequence numbers and wrong-turn actors', () {
      final game = GameState();
      final stale = MatchCommand.place(
        sequence: 1,
        actor: Mark.x,
        cell: 0,
      );
      expect(
        () => MatchReducer.apply(
          mode: MatchMode.classic,
          revision: 0,
          game: game,
          command: stale,
        ),
        throwsStateError,
      );

      final wrongActor = MatchCommand.place(
        sequence: 0,
        actor: Mark.o,
        cell: 0,
      );
      expect(
        () => MatchReducer.apply(
          mode: MatchMode.classic,
          revision: 0,
          game: game,
          command: wrongActor,
        ),
        throwsStateError,
      );
    });

    test('replays a Classic match to the same deterministic state', () {
      final commands = [
        MatchCommand.place(sequence: 0, actor: Mark.x, cell: 60),
        MatchCommand.place(sequence: 1, actor: Mark.o, cell: 0),
        MatchCommand.place(sequence: 2, actor: Mark.x, cell: 61),
        MatchCommand.place(sequence: 3, actor: Mark.o, cell: 1),
        MatchCommand.place(sequence: 4, actor: Mark.x, cell: 62),
      ];
      final replay = MatchReducer.replay(
        mode: MatchMode.classic,
        commands: commands,
      );
      expect(replay.revision, 5);
      expect(replay.game.board[60], Mark.x);
      expect(replay.game.xScore, 1);
      expect(replay.game.turn, Mark.o);
      expect(replay.arena, isNull);
    });

    test('replays Arena abilities and placements deterministically', () {
      final commands = [
        MatchCommand.place(sequence: 0, actor: Mark.x, cell: 60),
        MatchCommand.place(sequence: 1, actor: Mark.o, cell: 0),
        MatchCommand.useAbility(
          sequence: 2,
          actor: Mark.x,
          ability: ArenaAbility.shield,
          target: 60,
        ),
        MatchCommand.place(sequence: 3, actor: Mark.o, cell: 1),
      ];
      final replay = MatchReducer.replay(
        mode: MatchMode.arena,
        commands: commands,
      );
      expect(replay.revision, 4);
      expect(replay.arena!.protectedCells, contains(60));
      expect(replay.game.board[1], Mark.o);
      expect(replay.game.turn, Mark.x);
      expect(replay.arena!.xEnergy, 1);
      expect(replay.arena!.oEnergy, 4);
    });

    test('does not allow Arena abilities in Classic', () {
      final command = MatchCommand.useAbility(
        sequence: 0,
        actor: Mark.x,
        ability: ArenaAbility.scanner,
      );
      expect(
        () => MatchReducer.apply(
          mode: MatchMode.classic,
          revision: 0,
          game: GameState(),
          command: command,
        ),
        throwsStateError,
      );
    });

    test('empty replay produces a clean initial match', () {
      final replay = MatchReducer.replay(
        mode: MatchMode.arena,
        commands: const [],
      );
      expect(replay.revision, 0);
      expect(replay.command, isNull);
      expect(replay.arena!.game.moves, 0);
    });
  });
}
