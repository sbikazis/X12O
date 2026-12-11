import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/online/nexus_online_client.dart';
import 'package:x12o/screens/nexus_replay_screen.dart';

void main() {
  final initialState = <String, dynamic>{
    'protocol': 1,
    'status': 'playing',
    'players': {
      'A': {'name': 'Alpha'},
      'B': {'name': 'Beta'},
    },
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

  final replay = NexusReplayData(
    match: {
      'id': '00000000-0000-4000-8000-000000000001',
      'players': {'A': 'Alpha', 'B': 'Beta'},
      'scores': {'A': 3, 'B': 1},
      'winner': 'A',
      'format': 'standard_nexus',
      'startedAt': 1000,
    },
    events: [
      {
        'sequence': 1,
        'type': 'match_started',
        'timestamp': 1000,
        'payload': {'initialState': initialState},
      },
      {
        'sequence': 2,
        'type': 'action',
        'timestamp': 2000,
        'actor': 'A',
        'payload': {'command': {'type': 'wait'}},
      },
      {
        'sequence': 3,
        'type': 'action_timeout',
        'timestamp': 3000,
        'actor': 'B',
        'payload': {'autoAction': {'type': 'wait'}, 'violation': 1},
      },
    ],
  );

  testWidgets('replay controls seek, pause playback, and jump from timeline', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: NexusReplayScreen(
        matchId: '00000000-0000-4000-8000-000000000001',
        replayLoader: (_) async => replay,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('1 / 3'), findsOneWidget);

    await tester.tap(find.byTooltip('NEXT EVENT'));
    await tester.pump();
    expect(find.text('2 / 3'), findsOneWidget);

    final finalEvent = find.text('EVENT 3  ·  REV 0');
    await tester.scrollUntilVisible(finalEvent, 240);
    await tester.tap(finalEvent);
    await tester.pump();
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.byTooltip('PLAY REPLAY'));
    await tester.pump();
    expect(find.byTooltip('PAUSE REPLAY'), findsOneWidget);

    // Starting playback from the final frame restarts from the first frame.
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.byTooltip('PLAY REPLAY'), findsOneWidget);
  });

  testWidgets('replay unavailable state retries and recovers', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
      home: NexusReplayScreen(
        matchId: '00000000-0000-4000-8000-000000000001',
        replayLoader: (_) async {
          attempts++;
          if (attempts == 1) throw StateError('temporary network failure');
          return replay;
        },
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('REPLAY UNAVAILABLE'), findsOneWidget);
    expect(find.textContaining('temporary network failure'), findsOneWidget);

    await tester.tap(find.text('TRY AGAIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(attempts, 2);
    expect(find.text('FINAL VERDICT'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
  });

}
