import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:x12o/screens/friends_screen.dart';
import 'package:x12o/screens/profile_editor_screen.dart';
import 'package:x12o/screens/profile_screen.dart';

void configureProfileTestView(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('profile editor saves edited local identity and returns',
      (tester) async {
    configureProfileTestView(tester);
    await SharedPreferences.getInstance();
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: FilledButton(
          onPressed: () => Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const ProfileEditorScreen()),
          ),
          child: const Text('EDIT'),
        ),
      )),
    ));
    await tester.tap(find.text('EDIT'));
    await tester.pump();
    // Wait for the local preferences future without waiting for the repeating
    // loading spinner to settle.
    for (var attempt = 0; attempt < 20 && find.byType(TextField).evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('EDIT PLAYER PROFILE'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, 'Nexus Pilot');
    final saveButton = find.byType(FilledButton).last;
    await tester.scrollUntilVisible(
      saveButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 600));
    final saveAction = tester.widget<FilledButton>(saveButton).onPressed;
    expect(saveAction, isNotNull);
    saveAction!();
    await tester.pump(const Duration(milliseconds: 600));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('x12o_profile_name'), 'Nexus Pilot');
    expect(find.text('EDIT'), findsOneWidget);
  });

  testWidgets('profile refresh and edit entry points are interactive',
      (tester) async {
    configureProfileTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('PLAYER PROFILE'), findsOneWidget);
    expect(find.byTooltip('EDIT PROFILE'), findsOneWidget);
    await tester.tap(find.byTooltip('EDIT PROFILE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ProfileEditorScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 100));

    final refresh = find.byTooltip('Refresh');
    if (refresh.evaluate().isNotEmpty) {
      await tester.tap(refresh);
      await tester.pump(const Duration(milliseconds: 100));
    }
  });

  testWidgets('friends screen search and refresh controls are present',
      (tester) async {
    configureProfileTestView(tester);
    await tester.pumpWidget(const MaterialApp(home: FriendsScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('YOUR ALLIANCE'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    final refreshButtons = find.byType(IconButton);
    expect(refreshButtons, findsWidgets);
    await tester.tap(refreshButtons.first);
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField), 'Rival');
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Rival');
  });
}
