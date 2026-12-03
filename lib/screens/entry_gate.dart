import 'package:flutter/material.dart';

import '../accessibility_preferences.dart';
import '../game/player_profile.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class X12OEntryGate extends StatefulWidget {
  const X12OEntryGate({super.key});

  @override
  State<X12OEntryGate> createState() => _X12OEntryGateState();
}

class _X12OEntryGateState extends State<X12OEntryGate> {
  late final Future<bool> _ready = _initialize();

  Future<bool> _initialize() async {
    await X12OAccessibilityPreferences.load();
    return X12OProfileStore.onboardingComplete();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return snapshot.data == true
              ? const HomeScreen()
              : const OnboardingScreen();
        },
      );
}
