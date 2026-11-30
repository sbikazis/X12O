import 'package:flutter/material.dart';
import '../game/player_profile.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class X12OEntryGate extends StatelessWidget {
  const X12OEntryGate({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: X12OProfileStore.onboardingComplete(),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return snapshot.data == true ? const HomeScreen() : const OnboardingScreen();
    },
  );
}
