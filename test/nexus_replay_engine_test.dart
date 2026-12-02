import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_replay_engine.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  group('NexusReplayEngine', () {
    final initialState = {
      'protocol': 1,
      'status': 'playing',
      'players': {'A': {'name': 'Alpha'}, 'B': {'name': 'Beta'}},
      'nodes': [
        {'id': 'a-1', 'owner': 'A', 'position': [3, -1], 'shielded': false, 'overcharged': false},
        {'id': 'a-2', 'owner': 'A', 'position': [2, -1], 'shielded': false, 'overcharged': false},
        {'id': 'b-1', 'owner': 'B', 'position': [-3, 1], 'shielded': false, 'overcharged': false},
        {'id': 'b-2', 'owner': 'B', 'position': [-2, 1], 'shielded': false, 'overcharged': false},
      ],
      'energy': {'A': 3, 'B': 3},
      'ap': {'A': 2, 'B': 0},
      'completedTurns': {'A': 0, 'B': 0},
      'active': 'A',
      'turnNumber': 1,
      'nextNodeSequence': 3,
      'forces': {'A': ['VOID', 'TIDE'], 'B': ['NOVA', 'LIFE']},
      'usedForces': {'A': [], 'B': []},
      'lastForceTurn': {'A': {}, 'B': {}},
      'tideLinks': [],
      'suppressedRelays': [],
      'crownWardsUsed': [],
      'lastMove': null,
      'lastDestruction': null,
      'endless': false,
      'revision': 0,
      'winner': null,
    };

    test('rebuilds the board through authoritative action and ability events', () {
      final frames = NexusReplayEngine.reconstruct([
        {
          'sequence': 1,
          'type': 'match_started',
          'payload': {'initialState': initialState},
        },
        {
          'sequence': 2,
          'type': 'action',
          'payload': {'command': {'type': 'deploy', 'target': [3, -2]}},
        },
        {
          'sequence': 3,
          'type': 'action',
          'payload': {'command': {'type': 'wait'}},
        },
        {
          'sequence': 4,
          'type': 'ability',
          'payload': {'command': {'force': 'NOVA', 'target': [-3, 1]}},
        },
      ]);

      expect(frames, hasLength(4));
      expect(frames[0].state.nodes, hasLength(4));
      expect(frames[1].state.nodes, hasLength(5));
      expect(frames[2].state.activePlayer, NexusPlayer.beta);
      expect(frames[3].state.nodes[const HexCoord(-3, 1)]?.overcharged, isTrue);
    });

    test('reconstructs surrender and disconnect forfeit winners', () {
      final surrendered = NexusReplayEngine.reconstruct([
        {
          'sequence': 1,
          'type': 'match_started',
          'payload': {'initialState': initialState},
        },
        {
          'sequence': 2,
          'type': 'surrender',
          'actor': 'A',
          'payload': {'command': {}},
        },
        {
          'sequence': 3,
          'type': 'match_finished',
          'payload': {'winner': 'B', 'finishReason': 'surrender'},
        },
      ]);
      expect(surrendered[1].state.winner, NexusPlayer.beta);
      expect(surrendered.last.state.winner, NexusPlayer.beta);

      final forfeited = NexusReplayEngine.reconstruct([
        {
          'sequence': 1,
          'type': 'match_started',
          'payload': {'initialState': initialState},
        },
        {
          'sequence': 2,
          'type': 'forfeit',
          'actor': 'B',
          'payload': {'reason': 'disconnect_forfeit', 'winner': 'A'},
        },
        {
          'sequence': 3,
          'type': 'match_finished',
          'payload': {'winner': 'A', 'finishReason': 'disconnect_forfeit'},
        },
      ]);
      expect(forfeited[1].state.winner, NexusPlayer.alpha);
      expect(forfeited.last.state.winner, NexusPlayer.alpha);
    });

    test('uses server round-start snapshots to reset round state', () {
      final roundTwo = Map<String, dynamic>.from(initialState)
        ..['active'] = 'B'
        ..['ap'] = {'A': 0, 'B': 2};
      final frames = NexusReplayEngine.reconstruct([
        {
          'sequence': 1,
          'type': 'match_started',
          'payload': {'initialState': initialState},
        },
        {
          'sequence': 2,
          'type': 'round_started',
          'payload': {'round': 2, 'state': roundTwo},
        },
      ]);
      expect(frames.last.state.roundNumber, 2);
      expect(frames.last.state.activePlayer, NexusPlayer.beta);
    });

    test('replays the authoritative same-board Sudden Convergence reset', () {
      final convergenceState = Map<String, dynamic>.from(initialState)
        ..['active'] = 'B'
        ..['ap'] = {'A': 2, 'B': 2}
        ..['revision'] = 12;
      final frames = NexusReplayEngine.reconstruct([
        {
          'sequence': 1,
          'type': 'match_started',
          'payload': {'initialState': initialState},
        },
        {
          'sequence': 2,
          'type': 'sudden_convergence_started',
          'payload': {
            'durationMs': 60000,
            'firstPlayer': 'B',
            'sameBoard': true,
            'state': convergenceState,
          },
        },
        {
          'sequence': 3,
          'type': 'match_finished',
          'payload': {'winner': 'B', 'finishReason': 'sudden_convergence'},
        },
      ]);

      expect(frames, hasLength(3));
      expect(frames[1].state.nodes, hasLength(4));
      expect(frames[1].state.activePlayer, NexusPlayer.beta);
      expect(frames[1].state.actionPoints[NexusPlayer.alpha], 2);
      expect(frames[1].state.actionPoints[NexusPlayer.beta], 2);
      expect(frames.last.state.finished, isTrue);
      expect(frames.last.state.winner, NexusPlayer.beta);
    });

    test('fails closed when the replay has no initial state event', () {
      expect(
        () => NexusReplayEngine.reconstruct([
          {'sequence': 1, 'type': 'action', 'payload': {}},
        ]),
        throwsFormatException,
      );
    });
  });
}
