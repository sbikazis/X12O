import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';

class TacticalAcademyScreen extends StatefulWidget {
  const TacticalAcademyScreen({super.key});
  @override
  State<TacticalAcademyScreen> createState() => _TacticalAcademyScreenState();
}

class _TacticalAcademyScreenState extends State<TacticalAcademyScreen> {
  int correct = 0;
  final Set<int> answered = {};
  static const lessons = <_Lesson>[
    _Lesson('01', 'READ THE WINDOWS', 'See threats before they become points', Icons.visibility_rounded, Palette.cyan,
      'Every distinct three-cell window scores once. A run of four contains two windows; a run of five contains three.',
      'Your rival has two marks in a straight window and the third cell is empty. What is your priority?',
      ['Ignore it and build elsewhere', 'Block the scoring cell', 'Spend energy randomly'], 1,
      'A defensive move can deny an immediate point. Inspect all four directions around the threat.'),
    _Lesson('02', 'CREATE FORKS', 'Make one move create several threats', Icons.call_split_rounded, Palette.violet,
      'A fork creates two or more scoring threats at once. Your opponent may only be able to answer one.',
      'You can score one point now, or create two threats for next turn. Which is stronger?',
      ['Always take the point now', 'Build the double threat if it is safe', 'Choose a random cell'], 1,
      'A fork creates pressure, but never ignore an immediate decisive threat to build one.'),
    _Lesson('03', 'CONTROL THE TEMPO', 'Spend abilities at the right moment', Icons.bolt_rounded, Palette.gold,
      'Energy is an opportunity budget. A powerful ability used too early may leave you unable to answer a critical threat.',
      'You can erase a rival mark, but it is not part of a scoring threat. What should you do?',
      ['Use the ability immediately', 'Save energy and improve your position', 'Spend energy without a target'], 1,
      'Do not spend energy just because you can. Save disruptive abilities for high-value moments.'),
    _Lesson('04', 'THINK IN PHASES', 'Opening, middle game and endgame', Icons.timeline_rounded, Palette.coral,
      'Early moves build flexible shapes. Late moves require exact point calculation and threat denial.',
      'Only a few empty cells remain and you lead by one point. What matters most?',
      ['Calculate your points and deny theirs', 'Build a distant pattern', 'Ignore the score'], 0,
      'In the endgame, calculate every legal move for both players. Denying two points can beat scoring one.'),
  ];

  void answer(int lesson, int choice) {
    if (answered.contains(lesson)) return;
    setState(() { answered.add(lesson); if (choice == lessons[lesson].correct) correct++; });
  }

  @override
  Widget build(BuildContext context) {
    final progress = answered.length / lessons.length;
    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(title: Text(x12oText(context, 'TACTICAL ACADEMY'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 34),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF253A56), Palette.panel, Color(0xFF17182B)]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Palette.violet.withValues(alpha: .38)),
              boxShadow: [BoxShadow(color: Palette.violet.withValues(alpha: .10), blurRadius: 28)],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x12oText(context, 'TRAIN YOUR INSTINCT.'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, height: 1.05)),
              const SizedBox(height: 8),
              const Text('Read patterns. Predict replies. Turn every ability into a deliberate decision.', style: TextStyle(color: Palette.muted, height: 1.5, fontSize: 12)),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: Palette.line, color: Palette.lime))),
                const SizedBox(width: 12),
                Text('${answered.length}/4', style: const TextStyle(color: Palette.lime, fontWeight: FontWeight.w900, fontSize: 11)),
              ]),
              const SizedBox(height: 6),
              Text('${correct} correct · ${lessons.length - answered.length} lessons remaining', style: const TextStyle(color: Palette.muted, fontSize: 10)),
            ]),
          ),
          const SizedBox(height: 22),
          Text(x12oText(context, 'FIELD MANUAL'), style: TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 10),
          for (var i = 0; i < lessons.length; i++) _lessonCard(i, lessons[i]),
          OutlinedButton.icon(onPressed: () => setState(() { correct = 0; answered.clear(); }), icon: const Icon(Icons.refresh_rounded), label: Text(x12oText(context, 'REPEAT TRAINING'))),
        ],
      ),
    );
  }

  Widget _lessonCard(int index, _Lesson lesson) {
    final done = answered.contains(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: done ? lesson.color.withValues(alpha: .38) : Palette.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: lesson.color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Icon(lesson.icon, color: lesson.color, size: 19)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('LESSON ${lesson.number} / ${lesson.title}', style: TextStyle(color: lesson.color, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .7)),
            const SizedBox(height: 3),
            Text(lesson.subtitle, style: const TextStyle(color: Palette.muted, fontSize: 10)),
          ])),
          if (done) Icon(Icons.check_circle_rounded, color: lesson.color, size: 18),
        ]),
        const SizedBox(height: 13),
        Text(lesson.principle, style: const TextStyle(fontSize: 12, height: 1.5)),
        const SizedBox(height: 14),
        Text(lesson.challenge, style: const TextStyle(color: Palette.gold, fontSize: 11, fontWeight: FontWeight.w800, height: 1.45)),
        const SizedBox(height: 10),
        for (var i = 0; i < lesson.answers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: InkWell(
              onTap: done ? null : () => answer(index, i),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: done && i == lesson.correct ? Palette.lime.withValues(alpha: .10) : Palette.panel2,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: done && i == lesson.correct ? Palette.lime.withValues(alpha: .55) : Palette.line),
                ),
                child: Row(children: [
                  Expanded(child: Text(lesson.answers[i], style: const TextStyle(fontSize: 11, height: 1.35))),
                  if (done && i == lesson.correct) const Icon(Icons.check_rounded, color: Palette.lime, size: 16),
                ]),
              ),
            ),
          ),
        if (done) Padding(padding: const EdgeInsets.only(top: 4), child: Text(lesson.explanation, style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.5))),
      ]),
    );
  }
}

class _Lesson {
  const _Lesson(this.number, this.title, this.subtitle, this.icon, this.color, this.principle, this.challenge, this.answers, this.correct, this.explanation);
  final String number, title, subtitle, principle, challenge, explanation;
  final IconData icon;
  final Color color;
  final List<String> answers;
  final int correct;
}
