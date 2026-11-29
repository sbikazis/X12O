import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';
import 'arena_screen.dart';
import 'online_lobby_screen.dart';
import 'tactical_academy_screen.dart';
import 'rules_screen.dart';

class TacticModeScreen extends StatelessWidget {
  const TacticModeScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.ink,
    appBar: AppBar(
      title: Text(x12oText(context, 'TACTIC // DOMINION'),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF38283D), Palette.panel, Color(0xFF14283A)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Palette.coral.withValues(alpha: .38)),
            boxShadow: [BoxShadow(color: Palette.coral.withValues(alpha: .10), blurRadius: 28)],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x12oText(context, 'CONTROL THE BOARD.'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.05)),
            const SizedBox(height: 8),
            Text(x12oText(context, 'A tactical duel of energy, disruption, protection and timing. RIVALRY scoring is active in every match.'),
                style: TextStyle(color: Palette.muted, fontSize: 12, height: 1.5)),
            const SizedBox(height: 15),
            Row(children: [
              _pill(Icons.bolt_rounded, '6 ABILITIES', Palette.gold),
              const SizedBox(width: 7),
              _pill(Icons.local_fire_department_rounded, 'RIVALRY LIVE', Palette.coral),
            ]),
          ]),
        ),
        const SizedBox(height: 23),
        Text(x12oText(context, 'CHOOSE YOUR OPPONENT'), style: TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 10),
        _choice(
          context,
          number: '01',
          title: 'LOCAL DUEL',
          subtitle: 'Two players · one device',
          detail: 'Take turns on the same phone and use every tactical ability.',
          icon: Icons.people_alt_rounded,
          color: Palette.cyan,
          onTap: () => _open(context, const ArenaScreen()),
        ),
        _choice(
          context,
          number: '02',
          title: 'X12O AI RIVAL',
          subtitle: 'Challenge the tactical brain',
          detail: 'The AI reads threats, values RIVALRY bonuses and can use disruptive abilities.',
          icon: Icons.psychology_alt_rounded,
          color: Palette.gold,
          onTap: () => _open(context, const ArenaScreen(vsAi: true)),
        ),
        _choice(
          context,
          number: '03',
          title: 'ONLINE RIVAL',
          subtitle: 'Challenge a friend remotely',
          detail: 'Online rooms currently run Classic + RIVALRY. TACTIC abilities are not enabled online yet.',
          icon: Icons.public_rounded,
          color: Palette.violet,
          onTap: () => _open(context, const OnlineLobbyScreen()),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _open(context, const TacticalAcademyScreen()),
            icon: const Icon(Icons.school_rounded),
            label: Text(x12oText(context, 'TACTICAL ACADEMY')),
          )),
          const SizedBox(width: 9),
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _open(context, const RulesScreen()),
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(x12oText(context, 'FIELD GUIDE')),
          )),
        ]),
      ],
    ),
  );

  Widget _pill(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withValues(alpha: .28))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 12),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .7)),
    ]),
  );

  Widget _choice(
    BuildContext context, {
    required String number,
    required String title,
    required String subtitle,
    required String detail,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Palette.panel,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: color.withValues(alpha: .25))),
          child: Row(children: [
            Container(width: 45, height: 45, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: color, size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x12oText(context, title), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .8)),
              const SizedBox(height: 3),
              Text(x12oText(context, subtitle), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(x12oText(context, detail), style: const TextStyle(color: Palette.muted, fontSize: 9, height: 1.4)),
            ])),
            const SizedBox(width: 7),
            Text(number, style: TextStyle(color: color.withValues(alpha: .6), fontSize: 10, fontWeight: FontWeight.w900)),
          ]),
        ),
      ),
    ),
  );
}
