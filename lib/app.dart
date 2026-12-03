import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:country_picker/country_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/translations.dart';
import 'accessibility_preferences.dart';
import 'screens/entry_gate.dart';

abstract final class Palette {
  static const ink = Color(0xFF070B13);
  static const panel = Color(0xFF101827);
  static const panel2 = Color(0xFF18263A);
  static const cyan = Color(0xFF48E7F2);
  static const coral = Color(0xFFFF5C75);
  static const gold = Color(0xFFFFC45C);
  static const lime = Color(0xFFB8FF5C);
  static const violet = Color(0xFFB58BFF);
  static const muted = Color(0xFFB8C7D8);
  static const line = Color(0xFF27374D);
}

class X12OApp extends StatelessWidget {
  const X12OApp({super.key});

  static final ValueNotifier<Locale> locale = ValueNotifier(const Locale('en'));

  static Future<void> setLocale(String languageCode) async {
    locale.value = Locale(languageCode);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('x12o_language', languageCode);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
    valueListenable: locale,
    builder: (context, selectedLocale, _) =>
      ValueListenableBuilder<double>(
        valueListenable: X12OAccessibilityPreferences.textScale,
        builder: (context, scale, _) =>
          ValueListenableBuilder<bool>(
            valueListenable: X12OAccessibilityPreferences.reduceMotion,
            builder: (context, reduceMotion, _) => MaterialApp(
              title: 'X12O',
              debugShowCheckedModeBanner: false,
              locale: selectedLocale,
              supportedLocales: x12oLocales,
              localizationsDelegates: const [
                CountryLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) => ValueListenableBuilder<bool>(
                valueListenable: X12OAccessibilityPreferences.highContrast,
                builder: (context, contrast, _) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: reduceMotion,
                    highContrast: contrast,
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                iconButtonTheme: IconButtonThemeData(
                  style: IconButton.styleFrom(minimumSize: const Size(48, 48), tapTargetSize: MaterialTapTargetSize.padded),
                ),
                scaffoldBackgroundColor: Palette.ink,
                colorScheme: ColorScheme.fromSeed(seedColor: Palette.cyan, brightness: Brightness.dark).copyWith(primary: Palette.cyan, secondary: Palette.coral, tertiary: Palette.gold, surface: Palette.panel),
                appBarTheme: const AppBarTheme(backgroundColor: Palette.ink, centerTitle: true, elevation: 0, scrolledUnderElevation: 0, foregroundColor: Colors.white),
                cardTheme: CardThemeData(color: Palette.panel, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)), side: BorderSide(color: Palette.line))),
                inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Palette.panel, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Palette.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Palette.line)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Palette.cyan, width: 1.5)), labelStyle: const TextStyle(color: Palette.muted)),
                textTheme: const TextTheme(
                  headlineLarge: TextStyle(fontSize: 35, fontWeight: FontWeight.w900, letterSpacing: -1.2),
                  headlineMedium: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                  titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  bodyMedium: TextStyle(color: Palette.muted, height: 1.5),
                ),
                filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
                  backgroundColor: Palette.lime, foregroundColor: Palette.ink,
                  minimumSize: const Size(0, 52), textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                )),
              ),
              home: const X12OEntryGate(),
            ),
          ),
      ),
  );
}
