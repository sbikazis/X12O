import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class X12OAccessibilityPreferences {
  static final ValueNotifier<double> textScale = ValueNotifier(1.0);
  static final ValueNotifier<bool> reduceMotion = ValueNotifier(false);

  static Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    textScale.value = preferences.getDouble('x12o_accessibility_text_scale') ?? 1.0;
    reduceMotion.value = preferences.getBool('x12o_reduce_motion') ?? false;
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
}
