import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';
import 'arena_screen.dart';
import 'nexus_force_selection_screen.dart';
import 'game_screen.dart';
import 'online_lobby_screen.dart';
import 'nexus_online_lobby_screen.dart';

enum _Opponent { local, ai, online }

class MatchSetupScreen extends StatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> {
  _Opponent? _opponent;
  bool _choosingMode = false;

  void _selectOpponent(_Opponent opponent) {
    setState(() {
      _opponent = opponent;
      _choosingMode = true;
    });
  }

  void _launch({required bool dominion}) {
    final opponent = _opponent;
    if (opponent == null) return;
    if (opponent == _Opponent.online) {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => OnlineLobbyScreen(mode: dominion ? 'dominion' : 'classic'),
      ));
      return;
    }
    final page = dominion
        ? ArenaScreen(vsAi: opponent == _Opponent.ai)
        : GameScreen(vsAi: opponent == _Opponent.ai);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(
        title: Text(x12oText(context, 'MATCH SETUP'),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        actions: [
          if (_choosingMode)
            TextButton.icon(
              onPressed: () => setState(() { _choosingMode = false; _opponent = null; }),
              icon: const Icon(Icons.edit_rounded, size: 15),
              label: Text(x12oText(context, 'CHANGE RIVAL')),
            ),
        ],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: !_choosingMode
              ? _opponentStep(context)
              : _modeStep(context),
        ),
      ),
    );
  }

  Widget _opponentStep(BuildContext context) => ListView(
    key: const ValueKey('opponent-step'),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
    children: [
      _eyebrow('STEP 01  /  THE RIVAL', Palette.cyan),
      const SizedBox(height: 9),
      Text(x12oText(context, 'WHO WILL YOU FACE?'),
        style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, height: 1.05)),
      const SizedBox(height: 8),
      Text(x12oText(context, 'Choose your opponent first. Your game mode comes next.'),
        style: const TextStyle(color: Palette.muted, fontSize: 12, height: 1.5)),
      const SizedBox(height: 22),
      _opponentCard(_Opponent.local, 'LOCAL DUEL', 'Two players · one phone', 'Take turns on the same device.', Icons.people_alt_rounded, Palette.cyan),
      _opponentCard(_Opponent.ai, 'X12O AI', 'A mind that adapts', 'Choose your challenge and test your strategy.', Icons.psychology_alt_rounded, Palette.gold),
      _opponentCard(_Opponent.online, 'ONLINE RIVAL', 'Two devices · one battle', 'Create a private room or join with a code.', Icons.public_rounded, Palette.violet),
    ],
  );

  Widget _modeStep(BuildContext context) => ListView(
    key: const ValueKey('mode-step'),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
    children: [
      _eyebrow('STEP 02  /  THE BATTLE', Palette.gold),
      const SizedBox(height: 9),
      Text(x12oText(context, 'CHOOSE YOUR GAME MODE'),
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.05)),
      const SizedBox(height: 8),
      Text(x12oText(context, 'Same scoring DNA. Two different ways to master the board.'),
        style: const TextStyle(color: Palette.muted, fontSize: 12, height: 1.5)),
      const SizedBox(height: 18),
      _modeCard(
          title: 'X12O — THE NEXUS',
          subtitle: 'The new hex strategy game',
          description: 'Build connected networks, capture seven Relays, and break the rival’s lines on a 37-cell cosmic battlefield.',
          icon: Icons.hub_rounded,
          color: Palette.violet,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => _opponent == _Opponent.online
                ? const NexusOnlineLobbyScreen()
                : NexusForceSelectionScreen(vsAi: _opponent == _Opponent.ai)),
          ),
          footnote: _opponent == _Opponent.online
              ? 'SERVER-AUTHORITATIVE ONLINE MODE'
              : 'NEW STRATEGY EXPERIENCE',
        ),
      const SizedBox(height: 12),
      _modeCard(
        title: 'CLASSIC',
        subtitle: 'Pure board mastery',
        description: 'Read patterns, create forks, deny points and control the Hot Zone. Combo, Momentum and Final Clash are active.',
        icon: Icons.grid_view_rounded,
        color: Palette.cyan,
        onTap: () => _launch(dominion: false),
      ),
      const SizedBox(height: 12),
      _modeCard(
        title: 'DOMINION',
        subtitle: 'Tactical control',
        description: 'Everything in Classic, plus energy, six abilities, shields, blocks, disruption and tactical counterplay.',
        icon: Icons.shield_moon_rounded,
        color: Palette.coral,
        onTap: () => _launch(dominion: true),
        footnote: _opponent == _Opponent.online ? 'PLAY DOMINION ONLINE' : 'TACTICAL RULESET',
      ),
      if (_opponent == _Opponent.ai) ...[
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(13), border: Border.all(color: Palette.line)),
          child: Row(children: [
            const Icon(Icons.tune_rounded, color: Palette.gold, size: 18),
            const SizedBox(width: 9),
            Expanded(child: Text(x12oText(context, 'AI DIFFICULTY CAN BE CHANGED INSIDE THE MATCH.'), style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.4))),
          ]),
        ),
      ],
    ],
  );

  Widget _eyebrow(String value, Color color) => Text(
    x12oText(context, value),
    style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.8),
  );

  Widget _opponentCard(_Opponent value, String title, String subtitle, String detail, IconData icon, Color color) {
    final selected = _opponent == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => _selectOpponent(value),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? color : color.withValues(alpha: .25), width: selected ? 1.5 : 1),
              boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: .10), blurRadius: 20)] : null,
            ),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color, size: 23)),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(x12oText(context, title), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .8)),
                const SizedBox(height: 4),
                Text(x12oText(context, subtitle), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(x12oText(context, detail), style: const TextStyle(color: Palette.muted, fontSize: 9, height: 1.4)),
              ])),
              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 15),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool enabled = true,
    String? footnote,
  }) => Opacity(
    opacity: enabled ? 1 : .55,
    child: Material(
      color: Palette.panel,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: .34)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 43, height: 43, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: color, size: 22)),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 3),
                Text(x12oText(context, subtitle), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
              ])),
              Icon(enabled ? Icons.arrow_forward_rounded : Icons.lock_outline_rounded, color: color),
            ]),
            const SizedBox(height: 12),
            Text(x12oText(context, description), style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.55)),
            if (footnote != null) ...[
              const SizedBox(height: 10),
              Text(x12oText(context, footnote), style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .9)),
            ],
          ]),
        ),
      ),
    ),
  );
}
