import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../widgets/training_challenge_lab.dart';

class TacticalAcademyScreen extends StatefulWidget {
  const TacticalAcademyScreen({super.key});
  @override
  State<TacticalAcademyScreen> createState() => _TacticalAcademyScreenState();
}

class _TacticalAcademyScreenState extends State<TacticalAcademyScreen> {
  int correct = 0;
  final Set<int> answered = {};
  final Map<int, int> selectedAnswers = {};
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

    _Lesson('05', 'CHAIN YOUR MOMENTUM', 'Keep scoring without losing the tempo', Icons.local_fire_department_rounded, Palette.gold,
      'Your own scoring streak grows across your turns: the second consecutive scoring turn earns +1, and the third onward earns +2. A move without points resets it.',
      'You have scored on your last two turns. Your next move can score one point. What is the bonus?',
      ['No bonus', '+1', '+2'], 2,
      'The third consecutive scoring turn starts the +2 tier. Momentum rewards sustained pressure, not just one lucky move.'),
    _Lesson('06', 'HUNT THE HOT ZONE', 'Turn the highlighted 3×3 into a contest', Icons.radar_rounded, Palette.coral,
      'The gold 3×3 zone rotates every 12 placements. The first player to complete a new scoring line fully inside it claims +2 once during that zone cycle.',
      'The Hot Zone is open. You can complete a line inside it or score elsewhere. What should you compare?',
      ['Only the base points', 'Base points plus the zone claim and the rival reply', 'The colour of the cell'], 1,
      'A Hot Zone claim is valuable, but never sacrifice a larger safe score or leave a decisive threat unanswered.'),
    _Lesson('07', 'MASTER THE COMBO', 'Make one placement complete multiple windows', Icons.call_merge_rounded, Palette.violet,
      'A move that completes two or three new scoring windows gets +1 Combo. Four or more gets +2 instead. The original points are never replaced.',
      'One placement completes four new three-cell windows. What is the total before other bonuses?',
      ['4 points', '5 points', '6 points'], 2,
      'Four base points plus a two-point Combo equals six before Momentum, Hot Zone or Final Clash.'),
    _Lesson('08', 'WIN THE FINAL CLASH', 'Calculate the last twelve playable cells', Icons.flag_rounded, Palette.cyan,
      'When twelve playable cells remain, Final Clash begins. If at least one other bonus triggers, add +1 to the bonus total. The per-move bonus is capped at +6.',
      'Final Clash is active, but your move creates no Combo, Momentum or Hot Zone claim. Do you receive its extra point?',
      ['Yes, every move gets +1', 'No, another bonus must trigger first', 'Only if you are behind'], 1,
      'Final Clash intensifies live opportunities; it does not grant a free point on every move.'),
    _Lesson('09', 'PROTECT THE ENGINE', 'Use Shield, Block and Eraser with intent', Icons.shield_rounded, Palette.cyan,
      'Shield protects a key mark, Block closes an empty cell, and Eraser removes an unprotected rival mark. Points already earned are banked.',
      'Your rival is about to complete two scoring windows through one mark. Which response is strongest if affordable?',
      ['Erase the key mark', 'Shield your unrelated mark', 'Block a random empty cell'], 0,
      'Target the single mark that breaks the most threats. Spend energy only when the tactical swing is worth the cost.'),
    _Lesson('10', 'TURN DEFENCE INTO A FORK', 'Swap and Double Move create pressure', Icons.account_tree_rounded, Palette.coral,
      'Swap converts an unshielded rival mark into yours. Double Move grants two consecutive placements after the rival takes their normal turn.',
      'You can use Swap to create two separate scoring threats. What makes this powerful?',
      ['It creates a fork the rival may not answer in one move', 'It immediately ends the match', 'It refunds all energy'], 0,
      'Look for actions that create multiple forced replies. The strongest tactic changes the shape of the next turn, not just the current score.'),
  ];

  void answer(int lesson, int choice) {
    if (answered.contains(lesson)) return;
    setState(() { answered.add(lesson); selectedAnswers[lesson] = choice; if (choice == lessons[lesson].correct) correct++; });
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
                Text('${answered.length}/${lessons.length}', style: const TextStyle(color: Palette.lime, fontWeight: FontWeight.w900, fontSize: 11)),
              ]),
              const SizedBox(height: 6),
              Text('$correct correct · ${lessons.length - answered.length} lessons remaining', style: const TextStyle(color: Palette.muted, fontSize: 10)),
            ]),
          ),
          const SizedBox(height: 22),
          const TrainingChallengeLab(),
          const SizedBox(height: 22),
          Text(x12oText(context, 'FIELD MANUAL'), style: TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 10),
          for (var i = 0; i < lessons.length; i++) _lessonCard(i, lessons[i]),
          OutlinedButton.icon(onPressed: () => setState(() { correct = 0; answered.clear(); selectedAnswers.clear(); }), icon: const Icon(Icons.refresh_rounded), label: Text(x12oText(context, 'REPEAT TRAINING'))),
        ],
      ),
    );
  }

  Widget _lessonCard(int index, _Lesson lesson) {
    final done = answered.contains(index);
    final selected = selectedAnswers[index];
    final wasCorrect = selected == lesson.correct;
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
                  color: done && i == lesson.correct ? Palette.lime.withValues(alpha: .10) : done && i == selected ? Palette.coral.withValues(alpha: .10) : Palette.panel2,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: done && i == lesson.correct ? Palette.lime.withValues(alpha: .55) : done && i == selected ? Palette.coral.withValues(alpha: .55) : Palette.line),
                ),
                child: Row(children: [
                  Expanded(child: Text(lesson.answers[i], style: const TextStyle(fontSize: 11, height: 1.35))),
                  if (done && i == lesson.correct) const Icon(Icons.check_rounded, color: Palette.lime, size: 16),
                  if (done && i == selected && !wasCorrect) const Icon(Icons.close_rounded, color: Palette.coral, size: 16),
                ]),
              ),
            ),
          ),
        if (done) Padding(padding: const EdgeInsets.only(top: 7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(wasCorrect ? 'GOOD READ' : 'TACTICAL REVIEW', style: TextStyle(color: wasCorrect ? Palette.lime : Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)), const SizedBox(height: 5), if (!wasCorrect) Text('BEST RESPONSE: ' + lesson.answers[lesson.correct], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text(lesson.explanation, style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.5))])),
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
