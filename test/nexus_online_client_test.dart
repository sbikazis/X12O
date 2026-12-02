import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/online/nexus_online_client.dart';

void main() {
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
