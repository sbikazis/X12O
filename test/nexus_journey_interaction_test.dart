import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_types.dart';
import 'package:x12o/game/nexus/nexus_clock.dart';
import 'package:x12o/screens/nexus_force_selection_screen.dart';
import 'package:x12o/screens/nexus_match_screen.dart';
import 'package:x12o/screens/nexus_online_lobby_screen.dart';
import 'package:x12o/screens/nexus_tutorial_screen.dart';
import 'package:x12o/screens/match_setup_screen.dart';
import 'package:x12o/screens/game_screen.dart';
import 'package:x12o/screens/arena_screen.dart';
import 'package:x12o/screens/online_lobby_screen.dart';
import 'package:x12o/widgets/nexus_board_widget.dart';

void configureTestView(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> tapCardText(WidgetTester tester, String label) async {
  final text = find.text(label);
  await tester.ensureVisible(text);
  final target = find.ancestor(
    of: text,
    matching: find.byType(InkWell),
  ).first;
  final onTap = tester.widget<InkWell>(target).onTap;
  expect(onTap, isNotNull, reason: '$label must expose a live tap action');
  onTap!();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('NEXUS tutorial forward and back controls traverse all six steps',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: Center(child: FilledButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const NexusTutorialScreen(),
          )),
          child: const Text('OPEN GUIDE'),
        )),
      )),
    ));
    final openGuide = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'OPEN GUIDE'),
    );
    openGuide.onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('1 OF 6'), findsOneWidget);
    for (var step = 2; step <= 3; step++) {
      await tester.tap(find.text('CONTINUE'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('$step OF 6'), findsOneWidget);
    }
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 OF 6'), findsOneWidget);
    for (var step = 3; step <= 6; step++) {
      await tester.tap(find.text('CONTINUE'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('$step OF 6'), findsOneWidget);
    }

    await tester.tap(find.text('I’M READY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(NexusTutorialScreen), findsNothing);
  });

  testWidgets('local force selection requires both players and opens a match',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(
      home: NexusForceSelectionScreen(vsAi: false),
    ));

    final next = find.widgetWithText(FilledButton, 'NEXT: BETA FORCES');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);

    await tester.ensureVisible(find.text('VOID'));
    await tapCardText(tester, 'VOID');
    await tester.pump();
    await tester.ensureVisible(find.text('TIDE'));
    await tapCardText(tester, 'TIDE');
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);

    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('BETA · SELECT TWO FORCES'), findsOneWidget);

    await tester.ensureVisible(find.text('NOVA'));
    await tapCardText(tester, 'NOVA');
    await tester.pump();
    await tester.ensureVisible(find.text('LIFE'));
    await tapCardText(tester, 'LIFE');
    await tester.pump();
    expect(find.text('2 / 2 SELECTED'), findsOneWidget);
    final enterNexus = find.widgetWithText(FilledButton, 'ENTER THE NEXUS');
    expect(tester.widget<FilledButton>(enterNexus).onPressed, isNotNull);
    await tester.tap(enterNexus);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(NexusMatchScreen), findsOneWidget);
    expect(find.byType(NexusBoardWidget), findsOneWidget);
    expect(find.text('END TURN'), findsOneWidget);
    expect(find.text('WAIT'), findsOneWidget);
  });

  testWidgets('match WAIT and END TURN actions remain usable in a local match',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(MaterialApp(
      home: NexusMatchScreen(
        selectedForces: const {
          NexusPlayer.alpha: {NexusForce.voidForce, NexusForce.tide},
          NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
        },
        format: NexusMatchFormat.quickRift,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    final wait = find.widgetWithText(OutlinedButton, 'WAIT');
    expect(wait, findsOneWidget);
    expect(tester.widget<OutlinedButton>(wait).onPressed, isNotNull);
    await tester.tap(wait);
    await tester.pump(const Duration(milliseconds: 100));

    final endTurn = find.widgetWithText(FilledButton, 'END TURN');
    expect(endTurn, findsOneWidget);
    expect(tester.widget<FilledButton>(endTurn).onPressed, isNotNull);
    await tester.tap(endTurn);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('BETA'), findsWidgets);
  });


  testWidgets('NEXUS match guide, surrender confirmation and restart controls work',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(MaterialApp(
      home: NexusMatchScreen(
        selectedForces: const {
          NexusPlayer.alpha: {NexusForce.voidForce, NexusForce.tide},
          NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
        },
        format: NexusMatchFormat.quickRift,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    final fieldGuideButton = find.ancestor(
      of: find.byTooltip('Open field guide'),
      matching: find.byType(IconButton),
    ).first;
    tester.widget<IconButton>(fieldGuideButton).onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NexusTutorialScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Surrender match'));
    await tester.pump();
    expect(find.text('SURRENDER THIS MATCH?'), findsOneWidget);
    await tester.tap(find.text('KEEP PLAYING'));
    await tester.pump();
    expect(find.text('THE NEXUS'), findsOneWidget);

    await tester.tap(find.byTooltip('Restart local match'));
    await tester.pump();
    expect(find.text('END TURN'), findsOneWidget);
    expect(find.text('WAIT'), findsOneWidget);
  });

  testWidgets('NEXUS online lobby exposes room and public-match actions',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: NexusOnlineLobbyScreen()));

    expect(find.text('CREATE PRIVATE NEXUS ROOM'), findsOneWidget);
    expect(find.text('FIND PUBLIC RIVAL'), findsOneWidget);
    expect(find.text('JOIN A ROOM'), findsOneWidget);
    expect(find.text('JOIN NEXUS ROOM'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'CREATE PRIVATE NEXUS ROOM'),
      ).onPressed,
      isNotNull,
    );

    await tester.enterText(find.byType(TextField).last, 'ABCDEFGH');
    await tester.pump();
    expect(
      tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'JOIN NEXUS ROOM'),
      ).onPressed,
      isNotNull,
    );
  });

  testWidgets('local Classic setup opens the Classic board', (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: MatchSetupScreen()));
    await tester.ensureVisible(find.text('LOCAL DUEL'));
    await tapCardText(tester, 'LOCAL DUEL');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.text('CLASSIC'));
    await tapCardText(tester, 'CLASSIC');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('local Dominion setup opens the Arena board', (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: MatchSetupScreen()));
    await tester.ensureVisible(find.text('LOCAL DUEL'));
    await tapCardText(tester, 'LOCAL DUEL');
    await tester.ensureVisible(find.text('DOMINION'));
    await tapCardText(tester, 'DOMINION');
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ArenaScreen), findsOneWidget);
  });

  testWidgets('online NEXUS setup opens the NEXUS room lobby', (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: MatchSetupScreen()));
    await tester.ensureVisible(find.text('ONLINE RIVAL'));
    await tapCardText(tester, 'ONLINE RIVAL');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.text('X12O — THE NEXUS'));
    await tapCardText(tester, 'X12O — THE NEXUS');
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(NexusOnlineLobbyScreen), findsOneWidget);
  });

  testWidgets('online Classic setup opens the legacy room lobby', (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: MatchSetupScreen()));
    await tester.ensureVisible(find.text('ONLINE RIVAL'));
    await tapCardText(tester, 'ONLINE RIVAL');
    await tester.ensureVisible(find.text('CLASSIC'));
    await tapCardText(tester, 'CLASSIC');
    expect(find.byType(OnlineLobbyScreen), findsOneWidget);
  });

  testWidgets('force-selection guide button opens tutorial',
      (tester) async {
    configureTestView(tester);
    await tester.pumpWidget(const MaterialApp(
      home: NexusForceSelectionScreen(vsAi: true),
    ));
    tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'HOW TO PLAY'),
    ).onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(NexusTutorialScreen), findsOneWidget);
    expect(find.text('1 OF 6'), findsOneWidget);
  });
}
