import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/l10n/translations.dart';

const testLocalizationDelegates = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

void main() {
  test('exposes all requested languages', () {
    expect(x12oLocales.map((locale) => locale.languageCode).toSet(),
      containsAll(<String>{'ar', 'fr', 'ja', 'es', 'pt'}));
  });

  testWidgets('Arabic home copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(x12oText(context, 'THINK BIGGER.'))),
    ));
    expect(find.text('فكّر بشكل أكبر.'), findsOneWidget);
  });

  testWidgets('Japanese rulebook copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ja'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(x12oText(context, 'THE RULEBOOK'))),
    ));
    expect(find.text('ルールブック'), findsOneWidget);
  });

  testWidgets('Portuguese gameplay copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(x12oText(context, 'PLAY AGAIN'))),
    ));
    expect(find.text('JOGAR NOVAMENTE'), findsOneWidget);
  });

  testWidgets('French interface copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('fr'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(x12oText(context, 'PLAY AGAIN'))),
    ));
    expect(find.text('REJOUER'), findsOneWidget);
  });

  testWidgets('Spanish interface copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('es'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(x12oText(context, 'PLAY AGAIN'))),
    ));
    expect(find.text('JUGAR DE NUEVO'), findsOneWidget);
  });

  testWidgets('Arabic uses right-to-left directionality', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: x12oLocales,
      localizationsDelegates: testLocalizationDelegates,
      home: Builder(builder: (context) => Text(Directionality.of(context).toString())),
    ));
    expect(find.text('TextDirection.rtl'), findsOneWidget);
  });
}
