import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../app.dart';
import '../game/player_profile.dart';
import '../l10n/translations.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}
class _OnboardingScreenState extends State<OnboardingScreen> {
  final name = TextEditingController(), country = TextEditingController(), region = TextEditingController();
  int step = 0, lesson = 0;
  String? avatar;
  static const lessons = [
    ('THE BOARD', 'Two rivals share one 12×12 board. X and O take turns placing a mark in any empty cell.'),
    ('MAKE A LINE', 'Connect three of your own marks in a straight horizontal, vertical or diagonal line to score one point.'),
    ('THINK AHEAD', 'Read threats, defend key cells and create forks: positions with more than one scoring reply.'),
    ('WIN THE MATCH', 'When no playable cells remain, the higher score wins. Every distinct three-cell window counts.'),
  ];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await X12OProfileStore.load();
    if (!mounted) return;
    name.text = p.name == 'Player' ? '' : p.name; country.text = p.country; region.text = p.region; avatar = p.avatarPath; setState(() {});
  }
  Future<void> _photo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 900, imageQuality: 86);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final ext = picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
    final file = File(dir.path + '/x12o_avatar.' + ext);
    await File(picked.path).copy(file.path);
    if (mounted) setState(() => avatar = file.path);
  }
  Future<void> _next() async {
    if (step == 0) {
      if (name.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(x12oText(context, 'Choose a player name to continue.')))); return; }
      final p = await X12OProfileStore.load();
      await X12OProfileStore.save(p.copyWith(name: name.text.trim(), country: country.text.trim(), region: region.text.trim(), avatarPath: avatar, clearAvatar: avatar == null));
      if (mounted) setState(() => step = 1);
    } else if (lesson < lessons.length - 1) {
      setState(() => lesson++);
    } else {
      await X12OProfileStore.completeOnboarding();
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const HomeScreen()));
    }
  }
  @override
  void dispose() { name.dispose(); country.dispose(); region.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final profile = step == 0;
    final current = lessons[lesson];
    return Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Text('X12O', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 4, fontSize: 18)), const Spacer(), Text(profile ? '01 / 02' : '02 / 02', style: const TextStyle(color: Palette.muted))]),
      const SizedBox(height: 18),
      LinearProgressIndicator(value: profile ? .35 : .55 + (lesson + 1) / lessons.length * .45, color: Palette.cyan, backgroundColor: Palette.panel2),
      const SizedBox(height: 24),
      Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 280), child: profile ? _profile() : _lesson(current.$1, current.$2))),
      Row(children: [
        if (!profile) TextButton(onPressed: () => setState(() { if (lesson > 0) { lesson--; } else { step = 0; } }), child: Text(x12oText(context, 'BACK'))),
        const Spacer(),
        FilledButton(onPressed: _next, child: Text(x12oText(context, profile ? 'CONTINUE' : lesson == lessons.length - 1 ? 'ENTER X12O' : 'NEXT LESSON'))),
      ]),
    ]))));
  }
  Widget _profile() => ListView(key: const ValueKey('profile'), children: [
    Text(x12oText(context, 'CREATE YOUR IDENTITY'), style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900, letterSpacing: 2)),
    const SizedBox(height: 10), Text(x12oText(context, 'Every rival has a story.'), style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 8), Text(x12oText(context, 'Set up your player profile before entering the arena.'), style: const TextStyle(color: Palette.muted)),
    const SizedBox(height: 22),
    Center(child: GestureDetector(onTap: _photo, child: CircleAvatar(radius: 48, backgroundColor: Palette.panel2, backgroundImage: X12OProfileStore.avatarExists(avatar) ? FileImage(File(avatar!)) : null, child: X12OProfileStore.avatarExists(avatar) ? null : const Icon(Icons.add_a_photo, size: 34, color: Palette.cyan)))),
    const SizedBox(height: 18),
    TextField(controller: name, maxLength: 18, decoration: InputDecoration(labelText: x12oText(context, 'PLAYER NAME'))),
    const SizedBox(height: 10), TextField(controller: country, maxLength: 40, decoration: InputDecoration(labelText: x12oText(context, 'COUNTRY'))),
    const SizedBox(height: 10), TextField(controller: region, maxLength: 50, decoration: InputDecoration(labelText: x12oText(context, 'CITY / REGION (OPTIONAL)'))),
    Text(x12oText(context, 'Location is optional and shown on your profile.'), style: const TextStyle(color: Palette.muted, fontSize: 11)),
  ]);
  Widget _lesson(String title, String body) => ListView(key: ValueKey('lesson-' + lesson.toString()), children: [
    Text(x12oText(context, 'LEARN BEFORE YOU PLAY'), style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900, letterSpacing: 2)),
    const SizedBox(height: 12), Text(x12oText(context, title), style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 12), Text(x12oText(context, body), style: const TextStyle(color: Palette.muted, height: 1.7, fontSize: 14)),
    const SizedBox(height: 26),
    Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(22), border: Border.all(color: Palette.cyan.withValues(alpha: .25))), child: Column(children: [
      Icon([Icons.grid_4x4, Icons.linear_scale, Icons.psychology_alt, Icons.emoji_events][lesson], color: Palette.cyan, size: 45),
      const SizedBox(height: 20),
      if (lesson == 0) _miniBoard() else if (lesson == 1) _line() else if (lesson == 2) Text(x12oText(context, 'One threat can be blocked. Two threats can create a fork.'), textAlign: TextAlign.center, style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)) else const Icon(Icons.emoji_events, color: Palette.gold, size: 48),
    ])),
    const SizedBox(height: 20), Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(4, (i) => AnimatedContainer(duration: const Duration(milliseconds: 180), margin: const EdgeInsets.all(4), width: i == lesson ? 24 : 7, height: 7, decoration: BoxDecoration(color: i == lesson ? Palette.cyan : Palette.line, borderRadius: BorderRadius.circular(8))))),
  ]);
  Widget _miniBoard() => Column(children: List.generate(3, (r) => Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (c) { const marks = [['X', '', 'O'], ['', 'X', ''], ['O', '', '']]; return Container(width: 48, height: 48, margin: const EdgeInsets.all(3), decoration: BoxDecoration(color: Palette.ink, border: Border.all(color: Palette.line), borderRadius: BorderRadius.circular(8)), child: Center(child: Text(marks[r][c], style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900, fontSize: 22)))); }))));
  Widget _line() => Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (i) => Container(width: 54, height: 54, margin: const EdgeInsets.all(4), decoration: BoxDecoration(color: Palette.cyan.withValues(alpha: .12), border: Border.all(color: Palette.cyan), borderRadius: BorderRadius.circular(10)), child: const Center(child: Text('X', style: TextStyle(color: Palette.cyan, fontSize: 25, fontWeight: FontWeight.w900))))));
}
