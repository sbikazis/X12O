import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:x12o/accessibility_preferences.dart';
import 'package:x12o/screens/home_screen.dart';
import 'package:x12o/screens/match_setup_screen.dart';
import 'package:x12o/screens/nexus_force_selection_screen.dart';
import 'package:x12o/screens/nexus_trials_screen.dart';
import 'package:x12o/screens/accessibility_settings_screen.dart';
import 'package:x12o/screens/daily_challenge_screen.dart';
import 'package:x12o/screens/rules_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    X12OAccessibilityPreferences.textScale.value = 1.0;
    X12OAccessibilityPreferences.reduceMotion.value = false;
    X12OAccessibilityPreferences.highContrast.value = false;
    X12OAccessibilityPreferences.soundEnabled.value = true;
    X12OAccessibilityPreferences.hapticsEnabled.value = true;
  });

  testWidgets('NEXUS home entry reaches the NEXUS mode through setup',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('BUILD THE NEXUS.'), findsOneWidget);
    final battleLabel = find.text('CHOOSE YOUR BATTLE');
    await tester.ensureVisible(battleLabel);
    final battleTap = find.ancestor(
      of: battleLabel,
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(battleTap).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(MatchSetupScreen), findsOneWidget);
    expect(find.text('WHO WILL YOU FACE?'), findsOneWidget);

    await tester.ensureVisible(find.text('LOCAL DUEL'));
    final localCard = find.ancestor(
      of: find.text('LOCAL DUEL'),
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(localCard).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('CHOOSE YOUR GAME MODE'), findsOneWidget);

    await tester.ensureVisible(find.text('X12O — THE NEXUS'));
    final nexusCard = find.ancestor(
      of: find.text('X12O — THE NEXUS'),
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(nexusCard).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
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
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('PROVE YOUR\nCOMMAND OF THE NEXUS.'), findsOneWidget);
    expect(find.text('FIRST CONTACT'), findsOneWidget);
    await tester.tap(find.text('FIRST CONTACT'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('FIELD OPERATION'), findsOneWidget);
    expect(find.text('DEPLOY onto the highlighted outer Relay at (2, 0).'),
        findsOneWidget);
    await tester.tap(find.text('HINT'));
    await tester.pump();

    expect(find.textContaining('INTEL:'), findsOneWidget);
  });

  testWidgets('accessibility settings persist display, contrast, sound and haptic preferences',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: AccessibilitySettingsScreen(),
    ));

    expect(find.text('ACCESSIBILITY & DISPLAY'), findsOneWidget);
    expect(X12OAccessibilityPreferences.textScale.value, 1.0);
    expect(X12OAccessibilityPreferences.reduceMotion.value, isFalse);
    expect(X12OAccessibilityPreferences.highContrast.value, isFalse);

    for (final title in ['HIGH CONTRAST', 'REDUCED MOTION', 'INTERFACE SOUNDS', 'HAPTIC FEEDBACK']) {
      final label = find.text(title);
      await tester.ensureVisible(label);
      final toggle = find.descendant(of: find.ancestor(of: label, matching: find.byType(Semantics)).first, matching: find.byType(Switch));
      if (toggle.evaluate().isNotEmpty) {
        await tester.tap(toggle.first);
      } else {
        final labelledSwitch = find.bySemanticsLabel(title);
        expect(labelledSwitch, findsWidgets);
        await tester.tap(labelledSwitch.first);
      }
      await tester.pump();
    }

    await X12OAccessibilityPreferences.setTextScale(1.2);
    await tester.pump();
    expect(X12OAccessibilityPreferences.textScale.value, 1.2);
    expect(X12OAccessibilityPreferences.highContrast.value, isTrue);
    expect(X12OAccessibilityPreferences.reduceMotion.value, isTrue);
    expect(X12OAccessibilityPreferences.soundEnabled.value, isFalse);
    expect(X12OAccessibilityPreferences.hapticsEnabled.value, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('x12o_reduce_motion'), isTrue);
    expect(prefs.getDouble('x12o_accessibility_text_scale'), 1.2);
    expect(prefs.getBool('x12o_high_contrast'), isTrue);
    expect(prefs.getBool('x12o_sound_enabled'), isFalse);
    expect(prefs.getBool('x12o_haptics_enabled'), isFalse);

    await tester.tap(find.text('RESET ACCESSIBILITY SETTINGS'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(X12OAccessibilityPreferences.highContrast.value, isFalse);
    expect(X12OAccessibilityPreferences.reduceMotion.value, isFalse);
    expect(X12OAccessibilityPreferences.soundEnabled.value, isTrue);
    expect(X12OAccessibilityPreferences.hapticsEnabled.value, isTrue);
  });


  testWidgets('Home secondary destinations and settings open their screens',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.accessibility_new_rounded),
        matching: find.byType(IconButton),
      ).first,
    ).onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(AccessibilitySettingsScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.text('DAILY CHALLENGE'));
    final destinationDaily = find.ancestor(
      of: find.text('DAILY CHALLENGE'),
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(destinationDaily).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(DailyChallengeScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.text('NEXUS TRIALS'));
    final destinationTrials = find.ancestor(
      of: find.text('NEXUS TRIALS'),
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(destinationTrials).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(NexusTrialsScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.text('CLASSIC RULEBOOK'));
    final destinationRules = find.ancestor(
      of: find.text('CLASSIC RULEBOOK'),
      matching: find.byType(InkWell),
    ).first;
    tester.widget<InkWell>(destinationRules).onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RulesScreen), findsOneWidget);
  });

}
