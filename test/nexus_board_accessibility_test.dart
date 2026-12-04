import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_engine.dart';
import 'package:x12o/widgets/nexus_board_widget.dart';

void main() {
  testWidgets('NEXUS board exposes a labelled 37-cell semantic surface',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: NexusBoardWidget(
            state: NexusEngine.initialState(),
            onCellTap: (_) {},
          ),
        ),
      ),
    ));

    expect(
      find.bySemanticsLabel(RegExp(r'NEXUS strategy board\. 37 hexagonal cells')),
      findsOneWidget,
    );
    final node = tester.getSemantics(find.byType(NexusBoardWidget));
      expect(node.getSemanticsData().customSemanticsActionIds, hasLength(37));
    } finally {
      semantics.dispose();
    }
  });
}
