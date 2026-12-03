import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:x12o/screens/home_screen.dart';
import 'package:x12o/screens/match_setup_screen.dart';
import 'package:x12o/screens/nexus_force_selection_screen.dart';
import 'package:x12o/screens/nexus_trials_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('NEXUS home entry reaches the NEXUS mode through setup',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('BUILD THE NEXUS.'), findsOneWidget);
    await tester.tap(find.text('37'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(MatchSetupScreen), findsOneWidget);
    expect(find.text('WHO WILL YOU FACE?'), findsOneWidget);

    await tester.tap(find.text('LOCAL DUEL'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('CHOOSE YOUR GAME MODE'), findsOneWidget);

    await tester.tap(find.text('X12O — THE NEXUS'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NexusForceSelectionScreen), findsOneWidget);
    expect(find.text('CHOOSE YOUR FORCES'), findsOneWidget);
  });

  testWidgets('AI force selection requires exactly two distinct forces',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: NexusForceSelectionScreen(vsAi: true),
    ));

    final continueFinder = find.widgetWithText(
      FilledButton,
      'ENTER THE NEXUS',
    );
    expect(continueFinder, findsOneWidget);
    expect(tester.widget<FilledButton>(continueFinder).onPressed, isNull);

    await tester.tap(find.text('VOID'));
    await tester.pump();
    expect(tester.widget<FilledButton>(continueFinder).onPressed, isNull);

    await tester.tap(find.text('TIDE'));
    await tester.pump();
    expect(tester.widget<FilledButton>(continueFinder).onPressed, isNotNull);
    expect(find.text('2 / 2 SELECTED'), findsOneWidget);
  });

  testWidgets('Trials catalogue opens the first engine-backed operation and hint',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: NexusTrialsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('PROVE YOUR\nCOMMAND OF THE NEXUS.'), findsOneWidget);
    expect(find.text('FIRST CONTACT'), findsOneWidget);
    await tester.tap(find.text('FIRST CONTACT'));
    await tester.pumpAndSettle();

    expect(find.text('FIELD OPERATION'), findsOneWidget);
    expect(find.text('DEPLOY onto the highlighted outer Relay at (2, 0).'),
        findsOneWidget);
    await tester.tap(find.text('HINT'));
    await tester.pump();

    expect(find.textContaining('INTEL:'), findsOneWidget);
  });
}
