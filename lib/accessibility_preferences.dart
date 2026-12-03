import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class X12OAccessibilityPreferences {
  static final ValueNotifier<double> textScale = ValueNotifier(1.0);
  static final ValueNotifier<bool> reduceMotion = ValueNotifier(false);
  static final ValueNotifier<bool> highContrast = ValueNotifier(false);
  static final ValueNotifier<bool> soundEnabled = ValueNotifier(true);
  static final ValueNotifier<bool> hapticsEnabled = ValueNotifier(true);

  static Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    textScale.value = preferences.getDouble('x12o_accessibility_text_scale') ?? 1.0;
    reduceMotion.value = preferences.getBool('x12o_reduce_motion') ?? false;
    highContrast.value = preferences.getBool('x12o_high_contrast') ?? false;
    soundEnabled.value = preferences.getBool('x12o_sound_enabled') ?? true;
    hapticsEnabled.value = preferences.getBool('x12o_haptics_enabled') ?? true;
  }

  static Future<void> setTextScale(double value) async {
    final normalized = value.clamp(0.9, 1.3).toDouble();
    textScale.value = normalized;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble('x12o_accessibility_text_scale', normalized);
  }

  static Future<void> setReduceMotion(bool value) async {
    reduceMotion.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('x12o_reduce_motion', value);
  }

  static Future<void> setHighContrast(bool value) async {
    highContrast.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('x12o_high_contrast', value);
  }

  static Future<void> setSoundEnabled(bool value) async {
    soundEnabled.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('x12o_sound_enabled', value);
  }

  static Future<void> setHapticsEnabled(bool value) async {
    hapticsEnabled.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('x12o_haptics_enabled', value);
  }

  static Future<void> playTap() async {
    if (soundEnabled.value) {
      await SystemSound.play(SystemSoundType.click);
    }
    if (hapticsEnabled.value) {
      await HapticFeedback.selectionClick();
    }
  }

  static Future<void> reset() async {
    await setTextScale(1.0);
    await setReduceMotion(false);
    await setHighContrast(false);
    await setSoundEnabled(true);
    await setHapticsEnabled(true);
  }
}
