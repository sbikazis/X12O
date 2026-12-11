import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/online/nexus_online_client.dart';

void main() {
  group('NEXUS presence updates', () {
    test('only updates the matching seat and preserves reconnect state', () {
      expect(nexusPresenceForSeat({'type': 'presence', 'seat': 'B', 'connected': false}, 'B'), false);
      expect(nexusPresenceForSeat({'type': 'presence', 'seat': 'B', 'connected': true}, 'B'), true);
      expect(nexusPresenceForSeat({'type': 'presence', 'seat': 'A', 'connected': false}, 'B'), isNull);
      expect(nexusPresenceForSeat({'type': 'state', 'seat': 'B'}, 'B'), isNull);
    });
  });

  group('NexusReplayData', () {
    test('parses versioned event streams in their authoritative order', () {
      final replay = NexusReplayData.fromJson({
        'replayVersion': 1,
        'match': {'id': '00000000-0000-4000-8000-000000000001'},
        'events': [
          {'sequence': 1, 'type': 'match_started', 'payload': {'initialState': {'revision': 0}}},
          {'sequence': 2, 'type': 'action', 'payload': {'command': {'type': 'deploy'}}},
        ],
      });
      expect(replay.match['id'], '00000000-0000-4000-8000-000000000001');
      expect(replay.events, hasLength(2));
      expect(replay.events.first['type'], 'match_started');
      expect(replay.events.last['sequence'], 2);
    });

    test('rejects unsupported replay versions and incomplete payloads', () {
      expect(
        () => NexusReplayData.fromJson({'replayVersion': 2, 'match': {}, 'events': []}),
        throwsFormatException,
      );
      expect(
        () => NexusReplayData.fromJson({'replayVersion': 1, 'match': {}}),
        throwsFormatException,
      );
    });
  });

  group('NexusQueueTicket', () {
    test('parses a matched public NEXUS session including its format', () {
      final ticket = NexusQueueTicket.fromJson({
        'status': 'matched',
        'ticket': 'public-queue-ticket',
        'session': {
          'protocol': 1,
          'roomCode': 'ABCDEFGH',
          'matchId': '00000000-0000-4000-8000-000000000002',
          'seat': 'A',
          'token': 'session-token',
          'inviteUrl': 'https://example.invalid/room',
          'state': {'status': 'playing', 'format': 'standard_nexus'},
        },
      });
      expect(ticket.status, 'matched');
      expect(ticket.session?.roomCode, 'ABCDEFGH');
      expect(ticket.session?.matchId, '00000000-0000-4000-8000-000000000002');
      expect(ticket.session?.state['format'], 'standard_nexus');
    });

    test('parses a waiting ticket without a session', () {
      final ticket = NexusQueueTicket.fromJson({
        'status': 'waiting',
        'ticket': 'waiting-ticket',
      });
      expect(ticket.status, 'waiting');
      expect(ticket.session, isNull);
    });
  });

  group('NexusOnlineSession', () {
    test('parses a versioned NEXUS session without exposing legacy board fields', () {
      final session = NexusOnlineSession.fromJson({
        'protocol': 1,
        'roomCode': 'ABCDEFG2',
        'seat': 'A',
        'token': 'private-room-token',
        'inviteUrl': 'https://example.test/nexus/ABCDEFG2',
        'state': {
          'protocol': 1,
          'status': 'playing',
          'revision': 0,
          'active': 'A',
          'nodes': const [],
        },
      });

      expect(session.protocol, 1);
      expect(session.roomCode, 'ABCDEFG2');
      expect(session.seat, 'A');
      expect(session.state['active'], 'A');
      expect(session.state.containsKey('board'), isFalse);
    });

    test('rejects an unsupported server protocol', () {
      expect(
        () => NexusOnlineSession.fromJson({
          'protocol': 2,
          'roomCode': 'ABCDEFG2',
          'seat': 'A',
          'token': 'private-room-token',
          'state': {'status': 'playing'},
        }),
        throwsFormatException,
      );
    });

    test('rejects a room session before an authoritative state exists', () {
      expect(
        () => NexusOnlineSession.fromJson({
          'protocol': 1,
          'roomCode': 'ABCDEFG2',
          'seat': 'A',
          'token': 'private-room-token',
          'state': null,
        }),
        throwsFormatException,
      );
    });
  });
}
