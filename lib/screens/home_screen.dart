import 'dart:io';

import 'package:flutter/material.dart';

import '../app.dart';
import '../game/player_profile.dart';
import '../l10n/translations.dart';
import 'arena_screen.dart';
import 'daily_challenge_screen.dart';
import 'game_screen.dart';
import 'online_lobby_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  X12OPlayerProfile _profile = X12OPlayerProfile.defaults;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await X12OProfileStore.load();
    if (mounted) setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, animation, __) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutQuart);
        return FadeTransition(opacity: curve, child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, .035), end: Offset.zero).animate(curve),
          child: child,
        ));
      },
    )).then((_) => _loadProfile());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      const Positioned.fill(child: CustomPaint(painter: _ArenaBackdrop())),
      Positioned(top: -150, right: -115, child: _AmbientGlow(color: Palette.cyan.withValues(alpha: .13), size: 310)),
      Positioned(top: 420, left: -180, child: _AmbientGlow(color: Palette.coral.withValues(alpha: .10), size: 330)),
      SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _TopBar(
            profile: _profile,
            onProfile: () => _open(context, const ProfileScreen()),
            onLanguage: (code) => X12OApp.setLocale(code),
          ),
          const SizedBox(height: 27),
          Row(children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(color: Palette.lime, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Palette.lime.withValues(alpha: .8), blurRadius: 9)])),
            const SizedBox(width: 9),
            Text(x12oText(context, 'THINK BIGGER.'), style: const TextStyle(color: Palette.lime, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 3.2)),
            const Spacer(),
            Text('SEASON 01  /  ORIGIN', style: TextStyle(color: Palette.muted.withValues(alpha: .7), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
          ]),
          const SizedBox(height: 11),
          Text(x12oText(context, 'A new way\nto play XO.'), style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontSize: 39, height: .98, letterSpacing: -1.8)),
          const SizedBox(height: 11),
          Text(x12oText(context, 'A 12×12 battlefield. Every move matters. Every line changes the game.'), style: const TextStyle(color: Palette.muted, fontSize: 12, height: 1.55)),
          const SizedBox(height: 23),
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) => _MainArenaCard(
              glow: .18 + _pulse.value * .20,
              onTap: () => _open(context, const GameScreen()),
            ),
          ),
          const SizedBox(height: 14),
          _DailyMissionCard(onTap: () => _open(context, const DailyChallengeScreen())),
          const SizedBox(height: 29),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x12oText(context, 'YOUR ARENA'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
              const SizedBox(height: 4),
              Text('CHOOSE YOUR BATTLE MODE', style: TextStyle(color: Palette.muted.withValues(alpha: .8), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            ])),
            const Icon(Icons.bolt_rounded, color: Palette.gold, size: 18),
          ]),
          const SizedBox(height: 13),
          Row(children: [
            Expanded(child: _ModeTile(number: '01', icon: Icons.flash_on_rounded, title: 'ARENA', subtitle: 'Abilities & tactics', accent: Palette.coral, onTap: () => _open(context, const ArenaScreen()))),
            const SizedBox(width: 11),
            Expanded(child: _ModeTile(number: '02', icon: Icons.public_rounded, title: 'ONLINE ROOMS', subtitle: 'Invite a rival', accent: Palette.cyan, onTap: () => _open(context, const OnlineLobbyScreen()))),
          ]),
          const SizedBox(height: 11),
          Row(children: [
            Expanded(child: _ModeTile(number: '03', icon: Icons.psychology_alt_rounded, title: 'AI CHALLENGE', subtitle: 'Face the X12O brain', accent: Palette.gold, onTap: () => _open(context, const GameScreen(vsAi: true)))),
            const SizedBox(width: 11),
            Expanded(child: _ModeTile(number: '04', icon: Icons.menu_book_rounded, title: 'HOW TO PLAY', subtitle: 'Master the rules', accent: Palette.violet, onTap: () => _open(context, const RulesScreen()))),
          ]),
          const SizedBox(height: 23),
          _JourneyStrip(onTap: () => _open(context, const ProfileScreen())),
          const SizedBox(height: 22),
          Center(child: Column(children: [
            Text('X12O  •  THINK. PLACE. DOMINATE.', style: TextStyle(color: Palette.muted.withValues(alpha: .65), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
            const SizedBox(height: 5),
            Text(x12oText(context, 'BUILT FOR THE NEXT MOVE'), style: TextStyle(color: Palette.muted.withValues(alpha: .4), fontSize: 8, letterSpacing: 2)),
          ])),
        ]),
      )),
    ]),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.profile, required this.onProfile, required this.onLanguage});
  final X12OPlayerProfile profile;
  final VoidCallback onProfile;
  final ValueChanged<String> onLanguage;

  @override
  Widget build(BuildContext context) {
    final hasAvatar = X12OProfileStore.avatarExists(profile.avatarPath);
    return Row(children: [
      Container(width: 42, height: 42, decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Palette.lime, Palette.cyan]),
        boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .22), blurRadius: 18, spreadRadius: 1)],
      ), child: const Center(child: Text('X12', style: TextStyle(color: Palette.ink, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: -1)))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('X12O', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 2.8, height: 1)),
        const SizedBox(height: 4),
        Text('TACTICAL ARENA', style: TextStyle(color: Palette.muted.withValues(alpha: .8), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
      ])),
      Material(color: Palette.panel2.withValues(alpha: .85), borderRadius: BorderRadius.circular(13), child: InkWell(
        onTap: onProfile, borderRadius: BorderRadius.circular(13),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7), decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: Palette.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 13, backgroundColor: Palette.ink, backgroundImage: hasAvatar ? FileImage(File(profile.avatarPath!)) : null,
              child: hasAvatar ? null : const Icon(Icons.person_rounded, size: 15, color: Palette.cyan)),
            const SizedBox(width: 7),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 76), child: Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
          ]),
        ),
      )),
      const SizedBox(width: 4),
      PopupMenuButton<String>(
        tooltip: x12oText(context, 'Language'),
        icon: const Icon(Icons.language_rounded, color: Palette.cyan, size: 20),
        onSelected: onLanguage,
        itemBuilder: (_) => x12oLanguageNames.entries.map((entry) => PopupMenuItem<String>(value: entry.key, child: Text(entry.value))).toList(),
      ),
    ]);
  }
}

class _MainArenaCard extends StatelessWidget {
  const _MainArenaCard({required this.glow, required this.onTap});
  final double glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(27),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(27), child: Ink(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF173747), Color(0xFF111F30), Color(0xFF171A2C)]),
        border: Border.all(color: Palette.cyan.withValues(alpha: .48), width: 1.1),
        boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: glow), blurRadius: 27, spreadRadius: 1), const BoxShadow(color: Colors.black54, blurRadius: 22, offset: Offset(0, 12))],
      ),
      child: Stack(children: [
        Positioned(right: -26, top: -30, child: _RingArt(color: Palette.cyan.withValues(alpha: .12), size: 190)),
        Positioned(right: 10, bottom: -52, child: _RingArt(color: Palette.coral.withValues(alpha: .09), size: 130)),
        Padding(padding: const EdgeInsets.fromLTRB(20, 19, 18, 19), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), decoration: BoxDecoration(color: Palette.lime.withValues(alpha: .13), borderRadius: BorderRadius.circular(7), border: Border.all(color: Palette.lime.withValues(alpha: .4))),
              child: Text(x12oText(context, 'THE CLASSIC'), style: const TextStyle(color: Palette.lime, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.6))),
            const Spacer(),
            const Icon(Icons.north_east_rounded, color: Palette.cyan, size: 20),
          ]),
          const SizedBox(height: 18),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x12oText(context, '12×12'), style: const TextStyle(fontSize: 43, height: .95, fontWeight: FontWeight.w900, letterSpacing: -2)),
              const SizedBox(height: 6),
              Text(x12oText(context, 'THE BIG BOARD'), style: const TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
              const SizedBox(height: 13),
              Text(x12oText(context, 'Connect three. Claim the point.\nOutscore your rival.'), style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.55)),
            ])),
            const SizedBox(width: 6),
            const _TacticalBoard(),
          ]),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: .10)),
          const SizedBox(height: 13),
          Row(children: [
            const Icon(Icons.play_arrow_rounded, color: Palette.lime, size: 19),
            const SizedBox(width: 4),
            Text(x12oText(context, 'START MATCH'), style: const TextStyle(color: Palette.lime, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.8)),
            const Spacer(),
            Text('144 CELLS  /  4 AXES', style: TextStyle(color: Colors.white.withValues(alpha: .48), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
          ]),
        ])),
      ]),
    )),
  );
}

class _TacticalBoard extends StatelessWidget {
  const _TacticalBoard();

  @override
  Widget build(BuildContext context) {
    const marks = <String>['X', '', 'O', '', 'X', '', '', 'O', 'X', '', 'O', '', '', 'X', '', 'O', '', ''];
    return Container(width: 126, height: 126, padding: const EdgeInsets.all(9), decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .24), borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.cyan.withValues(alpha: .26)),
      boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .10), blurRadius: 20)],
    ), child: GridView.builder(physics: const NeverScrollableScrollPhysics(), itemCount: marks.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, crossAxisSpacing: 4, mainAxisSpacing: 4),
      itemBuilder: (_, i) {
        final mark = marks[i];
        final color = mark == 'X' ? Palette.cyan : Palette.coral;
        return Container(decoration: BoxDecoration(color: Colors.white.withValues(alpha: .045), borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.white.withValues(alpha: .035))),
          child: Center(child: mark.isEmpty ? null : Text(mark, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900, shadows: [Shadow(color: color.withValues(alpha: .8), blurRadius: 7)]))));
      },
    ));
  }
}

class _DailyMissionCard extends StatelessWidget {
  const _DailyMissionCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(color: Colors.transparent, borderRadius: BorderRadius.circular(18), child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(18), child: Ink(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF342B20), Color(0xFF211E20)], begin: Alignment.centerLeft, end: Alignment.centerRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.gold.withValues(alpha: .36)),
      ),
      child: Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: Palette.gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(13), border: Border.all(color: Palette.gold.withValues(alpha: .22))),
          child: const Icon(Icons.bolt_rounded, color: Palette.gold, size: 25)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(x12oText(context, 'DAILY CHALLENGE'), style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          const SizedBox(height: 4),
          Text(x12oText(context, 'A new mission. A fresh XP reward.'), style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ])),
        Text(x12oText(context, '+50 XP'), style: const TextStyle(color: Palette.gold, fontSize: 11, fontWeight: FontWeight.w900)),
        const SizedBox(width: 3),
        const Icon(Icons.chevron_right_rounded, color: Palette.gold),
      ]),
    ),
  ));
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.number, required this.icon, required this.title, required this.subtitle, required this.accent, required this.onTap});
  final String number;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(color: Palette.panel, borderRadius: BorderRadius.circular(19), child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(19), child: Ink(
      padding: const EdgeInsets.fromLTRB(14, 14, 13, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withValues(alpha: .105), Palette.panel]),
        border: Border.all(color: accent.withValues(alpha: .24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(color: accent.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: accent, size: 19)),
          const Spacer(),
          Text(number, style: TextStyle(color: accent.withValues(alpha: .55), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ]),
        const SizedBox(height: 13),
        Text(x12oText(context, title), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .5)),
        const SizedBox(height: 5),
        Text(x12oText(context, subtitle), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 9)),
      ]),
    ),
  ));
}

class _JourneyStrip extends StatelessWidget {
  const _JourneyStrip({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(color: Colors.transparent, borderRadius: BorderRadius.circular(17), child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(17), child: Ink(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Palette.panel2.withValues(alpha: .62), borderRadius: BorderRadius.circular(17), border: Border.all(color: Palette.violet.withValues(alpha: .25))),
      child: Row(children: [
        const Icon(Icons.military_tech_rounded, color: Palette.gold, size: 25),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(x12oText(context, 'YOUR JOURNEY STARTS HERE'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: .7)),
          const SizedBox(height: 4),
          Text(x12oText(context, 'Play your first match to build your record.'), style: const TextStyle(color: Palette.muted, fontSize: 9)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Palette.violet),
      ]),
    ),
  ));
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color, blurRadius: 105, spreadRadius: 45)])));
}

class _RingArt extends StatelessWidget {
  const _RingArt({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 1.2))));
}

class _ArenaBackdrop extends CustomPainter {
  const _ArenaBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = const Color(0xFF8FA6C4).withValues(alpha: .035)..strokeWidth = .6;
    const gap = 34.0;
    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final center = Offset(size.width * .92, size.height * .15);
    final ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Palette.cyan.withValues(alpha: .055);
    for (double radius = 52; radius < 180; radius += 24) {
      canvas.drawCircle(center, radius, ring);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
