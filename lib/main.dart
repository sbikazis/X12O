import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final savedLanguage = preferences.getString('x12o_language') ?? 'en';
  X12OApp.locale.value = Locale(savedLanguage);
  runApp(const X12OApp());
}
