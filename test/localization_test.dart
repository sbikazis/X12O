import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/l10n/translations.dart';

void main() {
  test('exposes all requested languages', () {
    expect(x12oLocales.map((locale) => locale.languageCode).toSet(),
      containsAll(<String>{'ar', 'fr', 'ja', 'es', 'pt'}));
  });

  testWidgets('Arabic home copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      home: Builder(builder: (context) => Text(x12oText(context, 'THINK BIGGER.'))),
    ));
    expect(find.text('فكّر بشكل أكبر.'), findsOneWidget);
  });

  testWidgets('Japanese rulebook copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ja'),
      home: Builder(builder: (context) => Text(x12oText(context, 'THE RULEBOOK'))),
    ));
    expect(find.text('ルールブック'), findsOneWidget);
  });

  testWidgets('Portuguese gameplay copy is translated', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      home: Builder(builder: (context) => Text(x12oText(context, 'PLAY AGAIN'))),
    ));
    expect(find.text('JOGAR NOVAMENTE'), findsOneWidget);
  });
}
