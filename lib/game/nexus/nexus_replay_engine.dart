import 'nexus_abilities.dart';
import 'nexus_engine.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

class NexusReplayFrame {
  const NexusReplayFrame({required this.event, required this.state});
  final Map<String, dynamic> event;
  final NexusState state;
}

/// Rebuilds board states from the server's versioned event stream.
/// The server remains authoritative; this is a deterministic playback view.
abstract final class NexusReplayEngine {
  static List<NexusReplayFrame> reconstruct(List<Map<String, dynamic>> events) {
    if (events.isEmpty || events.first['type'] != 'match_started') {
      throw const FormatException('NEXUS replay is missing its initial state.');
    }
    final startPayload = _map(events.first['payload']);
    var state = parsePublicState(_map(startPayload['initialState']));
    final frames = <NexusReplayFrame>[
      NexusReplayFrame(event: events.first, state: state),
    ];

    for (final event in events.skip(1)) {
      final type = event['type']?.toString() ?? '';
      final payload = _map(event['payload']);
      try {
        if (type == 'action') {
          final command = _map(payload['command']);
          state = _applyAction(state, command);
        } else if (type == 'ability') {
          final command = _map(payload['command']);
          state = _applyAbility(state, command);
        } else if (type == 'action_timeout') {
          state = NexusEngine.apply(state, NexusAction.wait());
        } else if (type == 'round_started') {
          state = parsePublicState(
            _map(payload['state']),
            roundNumber: (payload['round'] as num?)?.toInt() ?? state.roundNumber + 1,
          );
        } else if (type == 'sudden_convergence_started') {
          // This event carries the authoritative same-board reset and the
          // alternating first player. Replaying prior-round actions into this
          // state would diverge from the server's final tie-break sequence.
          state = parsePublicState(
            _map(payload['state']),
            roundNumber: state.roundNumber,
          );
        } else if (type == 'surrender') {
          final surrenderingPlayer = _playerOrNull(event['actor']);
          state = state.copyWith(
            finished: true,
            winner: surrenderingPlayer?.opponent,
          );
        } else if (type == 'forfeit' || type == 'match_finished') {
          final winner = _playerOrNull(payload['winner']);
          state = state.copyWith(finished: true, winner: winner);
        }
      } on Object catch (error) {
        throw FormatException(
          'Could not reconstruct NEXUS event ${event['sequence']}: $error',
        );
      }
      frames.add(NexusReplayFrame(event: event, state: state));
    }
    return List.unmodifiable(frames);
  }

  static NexusState _applyAction(
    NexusState state,
    Map<String, dynamic> command,
  ) {
    final type = command['type'];
    final target = _coord(command['target']);
    final source = _coord(command['source']);
    return switch (type) {
      'deploy' => NexusEngine.apply(state, NexusAction.deploy(_required(target))),
      'move' => NexusEngine.apply(state, NexusAction.move(_required(source), _required(target))),
      'strike' => NexusEngine.apply(state, NexusAction.strike(_required(source), _required(target))),
      'fortify' => NexusEngine.apply(state, NexusAction.fortify(_required(target))),
      'wait' => NexusEngine.apply(state, NexusAction.wait()),
      _ => throw const FormatException('Unknown NEXUS action in replay.'),
    };
  }

  static NexusState _applyAbility(
    NexusState state,
    Map<String, dynamic> command,
  ) => NexusAbilityEngine.apply(
    state,
    NexusAbilityAction(
      force: _force(command['force']),
      source: _coord(command['source']),
      target: _required(_coord(command['target'])),
    ),
  );

  static NexusState parsePublicState(
    Map<String, dynamic> json, {
    int roundNumber = 1,
  }) {
    final nodes = <HexCoord, NexusNode>{};
    for (final raw in (json['nodes'] as List? ?? const [])) {
      final node = _map(raw);
      final position = _coord(node['position']);
      if (position == null) continue;
      nodes[position] = NexusNode(
        id: node['id'] as String,
        owner: _player(node['owner']),
        position: position,
        shielded: node['shielded'] == true,
        overcharged: node['overcharged'] == true,
      );
    }
    Map<NexusPlayer, int> ints(String key) {
      final raw = _map(json[key]);
      return {
        NexusPlayer.alpha: (raw['A'] as num?)?.toInt() ?? 0,
        NexusPlayer.beta: (raw['B'] as num?)?.toInt() ?? 0,
      };
    }
    Map<NexusPlayer, Set<NexusForce>> forceSets(String key) {
      final raw = _map(json[key]);
      return {
        for (final player in NexusPlayer.values)
          player: ((raw[player.shortCode] as List?) ?? const [])
              .map(_force).toSet(),
      };
    }
    final lastForceTurnRaw = _map(json['lastForceTurn']);
    final abilityTurns = <NexusPlayer, Map<NexusForce, int>>{};
    for (final player in NexusPlayer.values) {
      final raw = _map(lastForceTurnRaw[player.shortCode]);
      abilityTurns[player] = {
        for (final entry in raw.entries)
          _force(entry.key): (entry.value as num).toInt(),
      };
    }
    final tideLinks = ((json['tideLinks'] as List?) ?? const []).map((raw) {
      final link = _map(raw);
      return NexusTideLink(
        owner: _player(link['owner']),
        nodeId: link['nodeId'] as String,
        connectedNodeId: link['connectedNodeId'] as String?,
        connectsToAnchor: link['connectsToAnchor'] == true,
      );
    }).toList();
    final move = json['lastMove'] is Map ? _map(json['lastMove']) : null;
    final lastMovesRaw = _map(json['lastMoves']);
    final lastMovesByPlayer = <NexusPlayer, NexusMoveRecord>{};
    for (final player in NexusPlayer.values) {
      final raw = lastMovesRaw[player.shortCode];
      if (raw is Map) {
        final record = _map(raw);
        lastMovesByPlayer[player] = NexusMoveRecord(
          owner: _player(record['owner']),
          nodeId: record['nodeId'] as String,
          from: _required(_coord(record['from'])),
          to: _required(_coord(record['to'])),
          turnNumber: (record['turnNumber'] as num).toInt(),
        );
      }
    }
    final destruction = json['lastDestruction'] is Map ? _map(json['lastDestruction']) : null;
    return NexusState(
      nodes: nodes,
      energy: ints('energy'),
      actionPoints: ints('ap'),
      completedTurns: ints('completedTurns'),
      activePlayer: _player(json['active'] ?? 'A'),
      turnNumber: (json['turnNumber'] as num?)?.toInt() ?? 1,
      nextNodeSequence: (json['nextNodeSequence'] as num?)?.toInt() ?? 3,
      finished: json['status'] == 'finished',
      winner: _playerOrNull(json['winner']),
      roundNumber: roundNumber,
      endlessMode: json['endless'] == true,
      selectedForces: forceSets('forces'),
      usedAbilities: forceSets('usedForces'),
      abilityLastUsedTurn: abilityTurns,
      tideLinks: tideLinks,
      suppressedRelays: ((json['suppressedRelays'] as List?) ?? const [])
          .map(_coord).whereType<HexCoord>().toSet(),
      crownWardsUsed: ((json['crownWardsUsed'] as List?) ?? const [])
          .map(_coord).whereType<HexCoord>().toSet(),
      lastMove: move == null ? null : NexusMoveRecord(
        owner: _player(move['owner']),
        nodeId: move['nodeId'] as String,
        from: _required(_coord(move['from'])),
        to: _required(_coord(move['to'])),
        turnNumber: (move['turnNumber'] as num).toInt(),
      ),
      lastMovesByPlayer: lastMovesByPlayer,
      lastDestruction: destruction == null ? null : NexusDestructionRecord(
        owner: _player(destruction['owner']),
        nodeId: destruction['nodeId'] as String,
        position: _required(_coord(destruction['position'])),
        destroyedBy: _player(destruction['destroyedBy']),
        turnNumber: (destruction['turnNumber'] as num).toInt(),
      ),
    );
  }

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static HexCoord? _coord(dynamic value) => value is List && value.length == 2
      ? HexCoord((value[0] as num).toInt(), (value[1] as num).toInt())
      : null;

  static HexCoord _required(HexCoord? value) =>
      value ?? (throw const FormatException('Missing coordinate in NEXUS replay.'));

  static NexusPlayer _player(dynamic value) =>
      value == 'B' ? NexusPlayer.beta : NexusPlayer.alpha;

  static NexusPlayer? _playerOrNull(dynamic value) =>
      value == 'A' ? NexusPlayer.alpha : value == 'B' ? NexusPlayer.beta : null;

  static NexusForce _force(dynamic value) => NexusForce.values.firstWhere(
    (force) => force.title == value,
    orElse: () => throw FormatException('Unknown NEXUS force: $value'),
  );
}
