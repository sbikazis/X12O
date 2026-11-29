import 'arena_abilities.dart';
import 'arena_engine.dart';
import 'game_engine.dart';
import 'game_state.dart';

/// Versioned, transport-independent commands for deterministic match replay.
///
/// A future online host can validate these commands with [MatchReducer]
/// instead of trusting a client-supplied score or board snapshot.
enum MatchMode { classic, arena }
enum MatchActionType { place, ability }

class MatchCommand {
  const MatchCommand._({
    required this.sequence,
    required this.actor,
    required this.type,
    this.cell,
    this.ability,
  });

  factory MatchCommand.place({
    required int sequence,
    required Mark actor,
    required int cell,
  }) => MatchCommand._(
    sequence: sequence,
    actor: actor,
    type: MatchActionType.place,
    cell: cell,
  );

  factory MatchCommand.useAbility({
    required int sequence,
    required Mark actor,
    required ArenaAbility ability,
    int? target,
  }) => MatchCommand._(
    sequence: sequence,
    actor: actor,
    type: MatchActionType.ability,
    ability: ability,
    cell: target,
  );

  final int sequence;
  final Mark actor;
  final MatchActionType type;
  final int? cell;
  final ArenaAbility? ability;

  Map<String, Object?> toJson() => {
    'v': 1,
    'seq': sequence,
    'actor': actor.name,
    'type': type.name,
    if (cell != null) 'cell': cell,
    if (ability != null) 'ability': ability!.name,
  };

  factory MatchCommand.fromJson(Map<String, dynamic> json) {
    if (json['v'] != 1) {
      throw FormatException('Unsupported match command version.');
    }
    final sequence = json['seq'];
    if (sequence is! int || sequence < 0) {
      throw const FormatException('Invalid command sequence.');
    }
    final actorName = json['actor'];
    final typeName = json['type'];
    if (actorName is! String || typeName is! String) {
      throw const FormatException('Missing command actor or type.');
    }
    final actor = Mark.values.where((value) => value.name == actorName);
    final type = MatchActionType.values.where((value) => value.name == typeName);
    if (actor.isEmpty || type.isEmpty) {
      throw const FormatException('Unknown command actor or type.');
    }
    final cell = json['cell'];
    if (cell != null && cell is! int) {
      throw const FormatException('Invalid command cell.');
    }
    final abilityName = json['ability'];
    ArenaAbility? ability;
    if (abilityName != null) {
      if (abilityName is! String) {
        throw const FormatException('Invalid ability name.');
      }
      final matches = ArenaAbility.values.where((value) => value.name == abilityName);
      if (matches.isEmpty) throw const FormatException('Unknown Arena ability.');
      ability = matches.first;
    }
    if (type.first == MatchActionType.place && (cell == null || ability != null)) {
      throw const FormatException('A placement needs one cell and no ability.');
    }
    if (type.first == MatchActionType.ability && ability == null) {
      throw const FormatException('An ability command needs an ability.');
    }
    return MatchCommand._(
      sequence: sequence,
      actor: actor.first,
      type: type.first,
      cell: cell as int?,
      ability: ability,
    );
  }
}

class MatchTransition {
  const MatchTransition({
    required this.mode,
    required this.revision,
    required this.game,
    this.arena,
    this.command,
  });

  final MatchMode mode;
  final int revision;
  final GameState game;
  final ArenaState? arena;
  final MatchCommand? command;
}

/// The same deterministic rules entry point can be used by local replay and
/// by a future trusted online match host.
abstract final class MatchReducer {
  static bool _sameGame(GameState a, GameState b) {
    if (a.turn != b.turn ||
        a.xScore != b.xScore ||
        a.oScore != b.oScore ||
        a.moves != b.moves ||
        a.totalMoves != b.totalMoves ||
        a.finished != b.finished ||
        a.lastMove != b.lastMove ||
        a.xMomentum != b.xMomentum ||
        a.oMomentum != b.oMomentum ||
        a.hotZoneClaimedZone != b.hotZoneClaimedZone ||
        a.hotZoneClaimedEpoch != b.hotZoneClaimedEpoch ||
        a.hotZoneClaimedBy != b.hotZoneClaimedBy ||
        a.lastMoveBasePoints != b.lastMoveBasePoints ||
        a.lastMoveBonusPoints != b.lastMoveBonusPoints ||
        a.lastMoveEvents.length != b.lastMoveEvents.length ||
        a.board.length != b.board.length) {
      return false;
    }
    for (var i = 0; i < a.board.length; i++) {
      if (a.board[i] != b.board[i]) return false;
    }
    for (var i = 0; i < a.lastMoveEvents.length; i++) {
      if (a.lastMoveEvents[i] != b.lastMoveEvents[i]) return false;
    }
    return true;
  }

  static MatchTransition apply({
    required MatchMode mode,
    required int revision,
    required GameState game,
    ArenaState? arena,
    required MatchCommand command,
  }) {
    if (command.sequence != revision) {
      throw StateError('Stale command: expected revision $revision.');
    }
    if (game.finished) throw StateError('Match has finished.');
    if (command.actor != game.turn) {
      throw StateError('Command actor does not own the current turn.');
    }

    var nextGame = game;
    ArenaState? nextArena = arena;
    switch (command.type) {
      case MatchActionType.place:
        final cell = command.cell;
        if (cell == null) throw StateError('Placement cell is required.');
        if (mode == MatchMode.classic) {
          if (arena != null) throw StateError('Classic match cannot contain Arena state.');
          nextGame = GameEngine.play(game, cell);
        } else {
          if (arena == null || !_sameGame(arena.game, game)) {
            throw StateError('Arena state is required and must match the game state.');
          }
          nextArena = ArenaEngine.play(arena, cell);
          nextGame = nextArena.game;
        }
        break;
      case MatchActionType.ability:
        if (mode != MatchMode.arena || arena == null) {
          throw StateError('Abilities are only available in Arena.');
        }
        if (!identical(arena.game, game)) {
          throw StateError('Arena state must match the game state.');
        }
        final ability = command.ability;
        if (ability == null) throw StateError('Arena ability is required.');
        nextArena = ArenaEngine.useAbility(arena, ability, target: command.cell);
        nextGame = nextArena.game;
        break;
    }

    return MatchTransition(
      mode: mode,
      revision: revision + 1,
      game: nextGame,
      arena: nextArena,
      command: command,
    );
  }

  static MatchTransition replay({
    required MatchMode mode,
    required Iterable<MatchCommand> commands,
  }) {
    var game = GameState();
    ArenaState? arena = mode == MatchMode.arena ? ArenaState(game: game) : null;
    var revision = 0;
    MatchCommand? lastCommand;
    for (final command in commands) {
      final transition = apply(
        mode: mode,
        revision: revision,
        game: game,
        arena: arena,
        command: command,
      );
      revision = transition.revision;
      game = transition.game;
      arena = transition.arena;
      lastCommand = command;
    }
    return MatchTransition(
      mode: mode,
      revision: revision,
      game: game,
      arena: arena,
      command: lastCommand,
    );
  }
}
