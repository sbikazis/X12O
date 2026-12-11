import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/online/nexus_online_client.dart';
import 'package:x12o/screens/nexus_online_match_screen.dart';
import 'package:x12o/screens/nexus_replay_screen.dart';

class _FakeConnection implements NexusOnlineConnection {
  final _messages = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get messages => _messages.stream;

  @override
  void sendAction({required int revision, required Map<String, dynamic> action}) {}

  @override
  void sendAbility({required int revision, required Map<String, dynamic> ability}) {}

  @override
  void surrender({required int revision}) {}

  @override
  Future<void> close() async {
    await _messages.close();
  }
}

void main() {
  const matchId = '00000000-0000-4000-8000-000000000001';

  Map<String, dynamic> finishedState({String? winner = 'A'}) => {
    'protocol': 1,
    'status': 'finished',
    'revision': 7,
    'players': {
      'A': {'name': 'Alpha'},
      'B': {'name': 'Beta'},
    },
    'nodes': const [],
    'energy': {'A': 3, 'B': 2},
    'ap': {'A': 0, 'B': 0},
    'completedTurns': {'A': 3, 'B': 2},
    'active': 'A',
    'turnNumber': 6,
    'nextNodeSequence': 3,
    'forces': {'A': ['VOID', 'TIDE'], 'B': ['NOVA', 'LIFE']},
    'usedForces': {'A': [], 'B': []},
    'lastForceTurn': {'A': {}, 'B': {}},
    'tideLinks': const [],
    'suppressedRelays': const [],
    'crownWardsUsed': const [],
    'lastMove': null,
    'lastDestruction': null,
    'endless': false,
    'winner': winner,
  };

  NexusOnlineSession session({String? replayId, String? winner = 'A'}) => NexusOnlineSession(
    protocol: 1,
    roomCode: 'ABCDEFGH',
    matchId: replayId,
    seat: 'A',
    token: 'test-token',
    inviteUrl: '',
    state: finishedState(winner: winner),
    apiBase: 'https://example.invalid',
  );

  Future<void> mount(WidgetTester tester, {String? replayId, String? winner = 'A'}) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: NexusOnlineMatchScreen(
        session: session(replayId: replayId, winner: winner),
        connectionBuilder: (_) => _FakeConnection(),
        replayLoader: (_) async => throw StateError('Replay fixture unavailable'),
      ),
    ));
    await tester.pump();
  }

  testWidgets('completed online match shows result and opens its replay', (tester) async {
    await mount(tester, replayId: matchId);

    expect(find.text('YOU WIN'), findsOneWidget);
    expect(find.textContaining('RESULT: Alpha'), findsOneWidget);
    expect(find.text('VIEW MATCH REPLAY'), findsOneWidget);

    await tester.tap(find.text('VIEW MATCH REPLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(NexusReplayScreen), findsOneWidget);
    expect(find.text('REPLAY UNAVAILABLE'), findsOneWidget);
    expect(find.textContaining('Replay fixture unavailable'), findsOneWidget);
  });

  testWidgets('completed online match without replay id hides replay action', (tester) async {
    await mount(tester);

    expect(find.text('YOU WIN'), findsOneWidget);
    expect(find.textContaining('RESULT: Alpha'), findsOneWidget);
    expect(find.text('VIEW MATCH REPLAY'), findsNothing);
  });
  testWidgets('completed drawn match is labelled as a draw', (tester) async {
    await mount(tester, winner: null);
    expect(find.text('MATCH DRAW'), findsOneWidget);
    expect(find.textContaining('RESULT: DRAW'), findsOneWidget);
  });

  testWidgets('empty replay id does not expose an inert replay action', (tester) async {
    await mount(tester, replayId: '');
    expect(find.text('VIEW MATCH REPLAY'), findsNothing);
  });

}
