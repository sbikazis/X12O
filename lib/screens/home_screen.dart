import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../accessibility_preferences.dart';
import '../game/match_repository.dart';
import '../game/player_profile.dart';
import '../l10n/translations.dart';
import 'daily_challenge_screen.dart';
import 'friends_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';
import 'match_setup_screen.dart';
import 'nexus_trials_screen.dart';
import 'accessibility_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _ambient;
  late final Future<PlayerStats> _stats;
  X12OPlayerProfile _profile = X12OPlayerProfile.defaults;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    _stats = MatchRepository.stats();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await X12OProfileStore.load();
    if (mounted) setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    X12OAccessibilityPreferences.playTap();
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 480),
      pageBuilder: (_, animation, __) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutQuart);
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .045), end: Offset.zero).animate(curve),
            child: child,
          ),
        );
      },
    )).then((_) => _loadProfile());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _CosmicArenaPainter())),
          Positioned(top: 80, right: -125, child: _GlowOrb(color: Palette.cyan.withValues(alpha: .16), size: 300)),
          Positioned(top: 520, left: -150, child: _GlowOrb(color: Palette.coral.withValues(alpha: .12), size: 280)),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _Header(
                        profile: _profile,
                        onProfile: () => _open(const ProfileScreen()),
                        onLanguage: X12OApp.setLocale,
                        onSettings: () => _open(const AccessibilitySettingsScreen()),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          Container(width: 7, height: 7, decoration: BoxDecoration(color: Palette.lime, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Palette.lime.withValues(alpha: .8), blurRadius: 12)])),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(x12oText(context, 'NEXUS PROTOCOL  /  01'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.lime, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2.4)),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(x12oText(context, 'THE NEXUS FIELD'), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(color: Palette.muted.withValues(alpha: .65), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        x12oText(context, 'BUILD THE NEXUS.'),
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontSize: 34, height: 1.02, letterSpacing: -1.6),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        x12oText(context, 'Connect your network. Control the Relays. Rewrite the board.'),
                        style: const TextStyle(color: Palette.muted, fontSize: 12, height: 1.6),
                      ),
                      const SizedBox(height: 22),
                      AnimatedBuilder(
                        animation: _ambient,
                        builder: (context, _) => _MainArenaCard(
                          phase: _ambient.value,
                          onTap: () => _open(const MatchSetupScreen()),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _DailyMissionCard(onTap: () => _open(const DailyChallengeScreen())),
                      const SizedBox(height: 12),
                      _FriendsPortal(onTap: () => _open(const FriendsScreen())),
                      const SizedBox(height: 27),
                      _SectionHeading(
                        eyebrow: x12oText(context, 'YOUR COMMAND CENTER'),
                        title: x12oText(context, 'The player behind the moves'),
                        trailing: const Icon(Icons.arrow_outward_rounded, color: Palette.violet, size: 17),
                      ),
                      const SizedBox(height: 12),
                      _PlayerCard(
                        profile: _profile,
                        stats: _stats,
                        onTap: () => _open(const ProfileScreen()),
                      ),
                      const SizedBox(height: 29),
                      _SectionHeading(
                        eyebrow: x12oText(context, 'ENTER THE NEXUS'),
                        title: x12oText(context, 'TRAIN & LEARN'),
                        trailing: const Icon(Icons.bolt_rounded, color: Palette.gold, size: 19),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(child: _ModeCard(index: '01', title: 'NEXUS TRIALS', subtitle: 'Solve tactical operations', icon: Icons.emoji_events_rounded, color: Palette.violet, tag: 'TACTICAL', onTap: () => _open(const NexusTrialsScreen()))),
                          const SizedBox(width: 11),
                          Expanded(child: _ModeCard(index: '02', title: 'CLASSIC RULEBOOK', subtitle: 'Legacy game rules', icon: Icons.auto_stories_rounded, color: Palette.gold, tag: 'CLASSIC', onTap: () => _open(const RulesScreen()))),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _PrincipleCard(),
                      const SizedBox(height: 24),
                      Center(
                        child: Column(
                          children: [
                            const Text('X12O', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 5, color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text(x12oText(context, 'CONNECT. CONTROL. CONVERGE.'), style: TextStyle(color: Palette.muted.withValues(alpha: .55), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendsPortal extends StatelessWidget {
  const _FriendsPortal({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(colors: [Color(0xFF252345), Color(0xFF17283A)], begin: Alignment.centerLeft, end: Alignment.centerRight),
          border: Border.all(color: Palette.violet.withValues(alpha: .32)),
        ),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: Palette.violet.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.groups_rounded, color: Palette.violet, size: 21)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x12oText(context, 'YOUR ALLIANCE'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            const SizedBox(height: 4),
            Text(x12oText(context, 'Find rivals and connect with friends'), style: const TextStyle(fontSize: 9, color: Palette.muted)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Palette.violet),
        ]),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.onProfile, required this.onLanguage, required this.onSettings});
  final X12OPlayerProfile profile;
  final VoidCallback onProfile;
  final ValueChanged<String> onLanguage;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final hasAvatar = X12OProfileStore.avatarExists(profile.avatarPath);
    return Row(
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Palette.lime, Palette.cyan]),
            boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .2), blurRadius: 20)],
          ),
          child: const Center(child: Text('X12', style: TextStyle(color: Palette.ink, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: -1.3))),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('X12O', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 3, height: 1)),
            const SizedBox(height: 4),
            Text(x12oText(context, 'THE TACTICAL GAME'), style: TextStyle(color: Palette.muted.withValues(alpha: .8), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          ]),
        ),
        Material(
          color: Palette.panel2.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: onProfile,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Palette.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Palette.ink,
                  backgroundImage: hasAvatar ? FileImage(File(profile.avatarPath!)) : null,
                  child: hasAvatar ? null : const Icon(Icons.person_rounded, size: 16, color: Palette.cyan),
                ),
                const SizedBox(width: 7),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 72), child: Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
              ]),
            ),
          ),
        ),
        IconButton(
          tooltip: x12oText(context, 'ACCESSIBILITY & DISPLAY'),
          onPressed: onSettings,
          icon: const Icon(Icons.accessibility_new_rounded, color: Palette.cyan, size: 20),
        ),
        const SizedBox(width: 2),
        PopupMenuButton<String>(
          tooltip: x12oText(context, 'Language'),
          icon: const Icon(Icons.language_rounded, color: Palette.cyan, size: 20),
          onSelected: onLanguage,
          itemBuilder: (_) => x12oLanguageNames.entries.map((entry) => PopupMenuItem<String>(value: entry.key, child: Text(entry.value))).toList(),
        ),
      ],
    );
  }
}

class _MainArenaCard extends StatelessWidget {
  const _MainArenaCard({required this.phase, required this.onTap});
  final double phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glow = .12 + ((phase < .5 ? phase : 1 - phase) * .38);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(27),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(27),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(27),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF173D4B), Color(0xFF101E30), Color(0xFF201B31)]),
            border: Border.all(color: Palette.cyan.withValues(alpha: .5), width: 1.1),
            boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: glow), blurRadius: 30, spreadRadius: 1), const BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 13))],
          ),
          child: Stack(
            children: [
              Positioned(right: -48, top: -68, child: _OrbitRings(size: 220, color: Palette.cyan.withValues(alpha: .13))),
              Positioned(right: 28, bottom: -88, child: _OrbitRings(size: 165, color: Palette.coral.withValues(alpha: .10))),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 18, 18, 17),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(color: Palette.lime.withValues(alpha: .13), borderRadius: BorderRadius.circular(7), border: Border.all(color: Palette.lime.withValues(alpha: .38))),
                      child: Text(x12oText(context, 'X12O  /  THE NEXUS'), style: const TextStyle(color: Palette.lime, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                    ),
                    const Spacer(),
                    const Icon(Icons.north_east_rounded, color: Palette.cyan, size: 20),
                  ]),
                  const SizedBox(height: 19),
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('37', style: const TextStyle(fontSize: 56, height: .90, fontWeight: FontWeight.w900, letterSpacing: -2.5)),
                      const SizedBox(height: 5),
                      Text(x12oText(context, 'HEX CELLS. SEVEN RELAYS.'), style: const TextStyle(color: Palette.cyan, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                      const SizedBox(height: 12),
                      Text(x12oText(context, 'Build connected networks, unleash six forces and outplay your rival.'), style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.55)),
                    ])),
                    const SizedBox(width: 4),
                    const _NexusBoardPreview(),
                  ]),
                  const SizedBox(height: 19),
                  Container(height: 1, color: Colors.white.withValues(alpha: .11)),
                  const SizedBox(height: 13),
                  Row(children: [
                    const Icon(Icons.play_circle_fill_rounded, color: Palette.lime, size: 20),
                    const SizedBox(width: 7),
                    Expanded(child: Text(x12oText(context, 'CHOOSE YOUR BATTLE'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.lime, fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: 1.5))),
                    const SizedBox(width: 8),
                    Flexible(child: Text('37 CELLS  /  7 RELAYS', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(color: Colors.white.withValues(alpha: .5), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .8))),
                  ]),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NexusBoardPreview extends StatelessWidget {
  const _NexusBoardPreview();

  @override
  Widget build(BuildContext context) => Container(
    width: 124,
    height: 124,
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .24),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.violet.withValues(alpha: .34)),
      boxShadow: [
        BoxShadow(color: Palette.violet.withValues(alpha: .16), blurRadius: 22),
      ],
    ),
    child: const CustomPaint(painter: _NexusBoardPreviewPainter()),
  );
}

class _NexusBoardPreviewPainter extends CustomPainter {
  const _NexusBoardPreviewPainter();

  static const _relays = <(int, int)>[
    (0, 0), (2, 0), (0, 2), (-2, 2), (-2, 0), (0, -2), (2, -2),
  ];
  static const _alpha = <(int, int)>[(3, -1), (2, -1)];
  static const _beta = <(int, int)>[(-3, 1), (-2, 1)];

  Offset _center(int q, int r, Offset origin) => Offset(
    origin.dx + math.sqrt(3) * (q + r / 2) * 10,
    origin.dy + r * 15,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height / 2);
    final fill = Paint()..style = PaintingStyle.fill;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = Colors.white.withValues(alpha: .12);

    for (var q = -3; q <= 3; q++) {
      for (var r = -3; r <= 3; r++) {
        if (q.abs() > 3 || r.abs() > 3 || (q + r).abs() > 3) continue;
        final center = _center(q, r, origin);
        final isRelay = _relays.contains((q, r));
        fill.color = isRelay
            ? Palette.gold.withValues(alpha: .13)
            : Colors.white.withValues(alpha: .035);
        final path = Path();
        for (var corner = 0; corner < 6; corner++) {
          final angle = corner * math.pi / 3;
          final point = Offset(
            center.dx + math.cos(angle) * 6.2,
            center.dy + math.sin(angle) * 6.2,
          );
          if (corner == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, outline);
        if (isRelay) {
          canvas.drawCircle(center, q == 0 && r == 0 ? 3.2 : 2.2,
            Paint()..color = Palette.gold.withValues(alpha: .95));
        }
      }
    }

    for (final (q, r) in _alpha) {
      canvas.drawCircle(_center(q, r, origin), 3.2,
        Paint()..color = Palette.cyan);
    }
    for (final (q, r) in _beta) {
      canvas.drawCircle(_center(q, r, origin), 3.2,
        Paint()..color = Palette.coral);
    }
    canvas.drawCircle(_center(3, 0, origin), 2.5,
      Paint()..color = Palette.cyan.withValues(alpha: .65));
    canvas.drawCircle(_center(-3, 0, origin), 2.5,
      Paint()..color = Palette.coral.withValues(alpha: .65));
  }

  @override
  bool shouldRepaint(covariant _NexusBoardPreviewPainter oldDelegate) => false;
}

class _DailyMissionCard extends StatelessWidget {
  const _DailyMissionCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF3A3020), Color(0xFF211E22)], begin: Alignment.centerLeft, end: Alignment.centerRight),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: Palette.gold.withValues(alpha: .38)),
          boxShadow: [BoxShadow(color: Palette.gold.withValues(alpha: .06), blurRadius: 20)],
        ),
        child: Row(children: [
          Container(width: 43, height: 43, decoration: BoxDecoration(color: Palette.gold.withValues(alpha: .14), borderRadius: BorderRadius.circular(13), border: Border.all(color: Palette.gold.withValues(alpha: .25))), child: const Icon(Icons.bolt_rounded, color: Palette.gold, size: 25)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x12oText(context, 'DAILY CHALLENGE'), style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
            const SizedBox(height: 4),
            Text(x12oText(context, 'A new mission. A fresh XP reward.'), style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ])),
          Text(x12oText(context, '+50 XP'), style: const TextStyle(color: Palette.gold, fontSize: 11, fontWeight: FontWeight.w900)),
          const Icon(Icons.chevron_right_rounded, color: Palette.gold),
        ]),
      ),
    ),
  );
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.profile, required this.stats, required this.onTap});
  final X12OPlayerProfile profile;
  final Future<PlayerStats> stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasAvatar = X12OProfileStore.avatarExists(profile.avatarPath);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF20233B), Color(0xFF111A29)]),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: Palette.violet.withValues(alpha: .27)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Palette.violet.withValues(alpha: .7), width: 1.5), boxShadow: [BoxShadow(color: Palette.violet.withValues(alpha: .12), blurRadius: 14)]),
              child: CircleAvatar(radius: 25, backgroundColor: Palette.ink, backgroundImage: hasAvatar ? FileImage(File(profile.avatarPath!)) : null, child: hasAvatar ? null : const Icon(Icons.person_rounded, color: Palette.cyan, size: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(profile.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 8),
              FutureBuilder<PlayerStats>(
                future: stats,
                builder: (context, snapshot) {
                  final value = snapshot.data;
                  return Row(children: [
                    _MiniStat(label: x12oText(context, 'LEVEL'), value: value?.level.toString() ?? '—', color: Palette.violet),
                    const SizedBox(width: 13),
                    _MiniStat(label: x12oText(context, 'MATCHES'), value: value?.matches.toString() ?? '—', color: Palette.cyan),
                    const SizedBox(width: 13),
                    _MiniStat(label: x12oText(context, 'WINS'), value: value?.wins.toString() ?? '—', color: Palette.lime),
                  ]);
                },
              ),
            ])),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios_rounded, color: Palette.violet, size: 13),
          ]),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w900)),
    const SizedBox(height: 1),
    Text(label, style: TextStyle(color: Palette.muted.withValues(alpha: .75), fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .7)),
  ]);
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title, required this.trailing});
  final String eyebrow;
  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(eyebrow, style: const TextStyle(color: Palette.cyan, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.7)),
      const SizedBox(height: 5),
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -.25)),
    ])),
    trailing,
  ]);
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.index, required this.title, required this.subtitle, required this.icon, required this.color, required this.tag, required this.onTap});
  final String index;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 14, 13, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .14), Palette.panel]),
          border: Border.all(color: color.withValues(alpha: .29)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 37, height: 37, decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(11), border: Border.all(color: color.withValues(alpha: .2))), child: Icon(icon, color: color, size: 20)),
            const Spacer(),
            Text(index, style: TextStyle(color: color.withValues(alpha: .65), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
          ]),
          const SizedBox(height: 14),
          Text(x12oText(context, title), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .65)),
          const SizedBox(height: 5),
          Text(x12oText(context, subtitle), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 9)),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(5)), child: Text(tag, style: TextStyle(color: color, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .9))),
        ]),
      ),
    ),
  );
}

class _PrincipleCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Palette.panel.withValues(alpha: .82),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.line.withValues(alpha: .85)),
    ),
    child: Row(children: [
      Container(width: 39, height: 39, decoration: BoxDecoration(color: Palette.lime.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.auto_awesome_rounded, color: Palette.lime, size: 20)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(x12oText(context, 'THE X12O PRINCIPLE'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Text(x12oText(context, 'A line is never just a line. Read the board, predict the next move, and turn every space into a decision.'), style: const TextStyle(color: Palette.muted, fontSize: 9, height: 1.5)),
      ])),
    ]),
  );
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: SizedBox(width: size, height: size, child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color, blurRadius: 100, spreadRadius: 42)]))));
}

class _OrbitRings extends StatelessWidget {
  const _OrbitRings({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: SizedBox(width: size, height: size, child: CustomPaint(painter: _RingPainter(color))));
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.1..color = color;
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(center, 34 + i * 19, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.color != color;
}

class _CosmicArenaPainter extends CustomPainter {
  const _CosmicArenaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = const Color(0xFF8FA6C4).withValues(alpha: .035)..strokeWidth = .6;
    const gap = 34.0;
    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final center = Offset(size.width * .92, size.height * .13);
    final rings = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Palette.cyan.withValues(alpha: .055);
    for (double radius = 50; radius < 205; radius += 24) {
      canvas.drawCircle(center, radius, rings);
    }
    final dots = Paint()..color = Colors.white.withValues(alpha: .11);
    for (var i = 0; i < 24; i++) {
      final x = (i * 73.0 + 19) % size.width;
      final y = (i * 131.0 + 47) % size.height;
      canvas.drawCircle(Offset(x, y), i % 4 == 0 ? 1.4 : .7, dots);
    }
  }

  @override
  bool shouldRepaint(covariant _CosmicArenaPainter oldDelegate) => false;
}
