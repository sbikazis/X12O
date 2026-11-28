import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/online/online_match_client.dart';

void main() {
  test('parses a complete public online room snapshot', () {
    final state = OnlineRoomState.fromJson({
      'roomCode': 'ABCDEFGH',
      'status': 'playing',
      'players': {'x': 'Host', 'o': 'Guest'},
      'board': List<String?>.filled(144, null)..[65] = 'x',
      'turn': 'o',
      'xScore': 2,
      'oScore': 1,
      'moves': 1,
      'revision': 1,
      'lastMove': 65,
      'winner': null,
    });

    expect(state.roomCode, 'ABCDEFGH');
    expect(state.playerX, 'Host');
    expect(state.playerO, 'Guest');
    expect(state.board, hasLength(144));
    expect(state.board[65], 'x');
    expect(state.turn, 'o');
    expect(state.xScore, 2);
    expect(state.revision, 1);
  });

  test('rejects malformed board snapshots', () {
    expect(
      () => OnlineRoomState.fromJson({
        'roomCode': 'ABCDEFGH',
        'status': 'waiting',
        'players': {'x': 'Host', 'o': null},
        'board': List<String?>.filled(143, null),
        'turn': 'x',
        'xScore': 0,
        'oScore': 0,
        'moves': 0,
        'revision': 0,
        'lastMove': null,
        'winner': null,
      }),
      throwsFormatException,
    );
  });
}
