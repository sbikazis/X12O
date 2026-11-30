import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../game/game_engine.dart';
import '../game/game_state.dart';
import '../game/training_puzzles.dart';

class TrainingChallengeLab extends StatefulWidget {
  const TrainingChallengeLab({super.key});

  @override
  State<TrainingChallengeLab> createState() => _TrainingChallengeLabState();
}

class _TrainingChallengeLabState extends State<TrainingChallengeLab> {
  int active = 0;
  TrainingTier selectedTier = TrainingTier.beginner;
  int? selectedCell;
  bool showHint = false;
  final Map<String, int> starsByPuzzle = {};
  int trainingXp = 0;
  int attempts = 0;
  bool usedHint = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      trainingXp = prefs.getInt('x12o_training_xp') ?? 0;
      for (final puzzle in TrainingPuzzles.all) {
        final stars = prefs.getInt('x12o_training_stars_${puzzle.id}');
        if (stars != null && stars > 0) starsByPuzzle[puzzle.id] = stars;
      }
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('x12o_training_xp', trainingXp);
    for (final entry in starsByPuzzle.entries) {
      await prefs.setInt('x12o_training_stars_${entry.key}', entry.value);
    }
  }

  int get completedCount => starsByPuzzle.length;

  @override
  Widget build(BuildContext context) {
    final visiblePuzzles = TrainingPuzzles.inTier(selectedTier);
    final puzzle = visiblePuzzles[active];
    final state = puzzle.initialState;
    final cleared = starsByPuzzle.containsKey(puzzle.id);
    final stars = starsByPuzzle[puzzle.id] ?? 0;
    final correctSelected = selectedCell == puzzle.bestMove;
    final boardWidth = MediaQuery.sizeOf(context).width - 66;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palette.cyan.withValues(alpha: .38)),
        boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .07), blurRadius: 24)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.grid_on_rounded, color: Palette.cyan, size: 18),
          const SizedBox(width: 8),
          const Expanded(child: Text('LIVE BOARD CHALLENGES', style: TextStyle(color: Palette.cyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
          Text('$completedCount/${TrainingPuzzles.all.length}', style: const TextStyle(color: Palette.lime, fontSize: 10, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _progressMetric(Icons.bolt_rounded, '$trainingXp XP', 'TRAINING XP', Palette.gold)),
          const SizedBox(width: 8),
          Expanded(child: _progressMetric(Icons.workspace_premium_rounded, '${starsByPuzzle.values.fold<int>(0, (sum, value) => sum + value)} / ${TrainingPuzzles.all.length * 3}', 'STARS EARNED', Palette.violet)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: completedCount / TrainingPuzzles.all.length, minHeight: 5, backgroundColor: Palette.line, color: Palette.lime)),
        const SizedBox(height: 8),
        const Text('No multiple choice. Read the position, choose a cell, and prove your tactical instinct.', style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.45)),
        const SizedBox(height: 13),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final tier in TrainingTier.values)
            ChoiceChip(
              label: Text(tier.title, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
              selected: selectedTier == tier,
              onSelected: (_) => setState(() { selectedTier = tier; active = 0; selectedCell = null; showHint = false; attempts = 0; usedHint = false; }),
              selectedColor: Palette.violet.withValues(alpha: .20),
              backgroundColor: Palette.panel2,
              side: BorderSide(color: selectedTier == tier ? Palette.violet : Palette.line),
              labelStyle: TextStyle(color: selectedTier == tier ? Palette.violet : Palette.muted),
              visualDensity: VisualDensity.compact,
            ),
        ]),
        const SizedBox(height: 7),
        Text(selectedTier.subtitle, style: const TextStyle(color: Palette.muted, fontSize: 10)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < visiblePuzzles.length; i++)
            ChoiceChip(
              label: Text('${i + 1}. ${visiblePuzzles[i].title}', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
              selected: active == i,
              onSelected: (_) => setState(() { active = i; selectedCell = null; showHint = false; attempts = 0; usedHint = false; }),
              selectedColor: Palette.cyan.withValues(alpha: .16),
              backgroundColor: Palette.panel2,
              side: BorderSide(color: active == i ? Palette.cyan : Palette.line),
              labelStyle: TextStyle(color: active == i ? Palette.cyan : Palette.muted),
              avatar: starsByPuzzle.containsKey(visiblePuzzles[i].id) ? const Icon(Icons.check_circle_rounded, size: 13, color: Palette.lime) : null,
              visualDensity: VisualDensity.compact,
            ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Text(puzzle.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900))),
          if (cleared) Text('★' * stars, style: const TextStyle(color: Palette.gold, fontSize: 15, letterSpacing: 1)),
        ]),
        const SizedBox(height: 4),
        Text(puzzle.goal, style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.45)),
        const SizedBox(height: 11),
        Row(children: [
          _turnBadge('X', state.turn == Mark.x, Palette.cyan),
          const SizedBox(width: 6),
          _turnBadge('O', state.turn == Mark.o, Palette.coral),
          const Spacer(),
          const Text('12 × 12 BOARD', style: TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 9),
        Center(
          child: SizedBox(
            width: boardWidth,
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 12, crossAxisSpacing: 2, mainAxisSpacing: 2),
                itemCount: GameEngine.cells,
                itemBuilder: (context, index) {
                  final mark = state.board[index];
                  final chosen = selectedCell == index;
                  final best = cleared && puzzle.bestMove == index;
                  final inHotZone = state.hotZoneIndex == 0 && index ~/ 12 < 3 && index % 12 < 3;
                  return InkWell(
                    onTap: mark == null && !cleared ? () => setState(() => selectedCell = index) : null,
                    borderRadius: BorderRadius.circular(3),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        color: best ? Palette.lime.withValues(alpha: .24)
                            : chosen ? Palette.cyan.withValues(alpha: .25)
                            : inHotZone ? Palette.gold.withValues(alpha: .10)
                            : Palette.panel2,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: best ? Palette.lime : chosen ? Palette.cyan : inHotZone ? Palette.gold.withValues(alpha: .48) : Palette.line.withValues(alpha: .5),
                          width: best || chosen ? 1.4 : .5,
                        ),
                      ),
                      child: Center(
                        child: mark == Mark.x
                            ? const Icon(Icons.close_rounded, color: Palette.cyan, size: 12)
                            : mark == Mark.o
                                ? const Icon(Icons.circle_outlined, color: Palette.coral, size: 9)
                                : chosen
                                    ? const Icon(Icons.add_rounded, color: Palette.cyan, size: 11)
                                    : best
                                        ? const Icon(Icons.check_rounded, color: Palette.lime, size: 11)
                                        : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 11, runSpacing: 5, children: [
          _legend(Palette.cyan, 'X'),
          _legend(Palette.coral, 'O'),
          _legend(Palette.gold, 'HOT ZONE'),
          _legend(Palette.lime, 'BEST MOVE'),
        ]),
        if (showHint && !cleared) Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(puzzle.hint, style: const TextStyle(color: Palette.gold, fontSize: 11, height: 1.5)),
        ),
        if (cleared) Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Palette.lime.withValues(alpha: .08), borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.lime.withValues(alpha: .35))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.verified_rounded, color: Palette.lime, size: 16),
              SizedBox(width: 7),
              Text('TACTICAL SUCCESS', style: TextStyle(color: Palette.lime, fontWeight: FontWeight.w900, fontSize: 10)),
            ]),
            const SizedBox(height: 6),
            Text(puzzle.explanation, style: const TextStyle(fontSize: 11, height: 1.5)),
            const SizedBox(height: 8),
            Text('${stars == 3 ? 'PERFECT SOLVE' : stars == 2 ? 'STRONG SOLVE' : 'PARTIAL CREDIT'}  ·  +${stars == 3 ? 50 : stars == 2 ? 35 : 25} XP',
                style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)),
            if (puzzle.id != 'defence') Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('ENGINE VERIFIED  ·  +${puzzle.totalPoints} POINTS', style: const TextStyle(color: Palette.lime, fontSize: 9, fontWeight: FontWeight.w900)),
            ),
          ]),
        ) else if (selectedCell != null) Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Text(correctSelected ? 'Strong candidate. Analyze it to reveal the engine result.' : 'Cell ${selectedCell! + 1} selected. Check whether it solves the tactical objective.', style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.4)),
        ),
        const SizedBox(height: 11),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: cleared ? null : () => setState(() { showHint = !showHint; if (showHint) usedHint = true; }),
            icon: const Icon(Icons.lightbulb_outline_rounded, size: 15),
            label: Text(showHint ? 'HIDE HINT' : 'HINT', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
          )),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: FilledButton.icon(
            onPressed: cleared || selectedCell == null ? null : () {
              final quality = puzzle.qualityFor(selectedCell!);
              if (quality >= 1) {
                final earnedStars = quality == 3 && attempts == 0 && !usedHint ? 3 : quality >= 2 && !usedHint ? 2 : 1;
                setState(() {
                  if (!starsByPuzzle.containsKey(puzzle.id)) {
                    starsByPuzzle[puzzle.id] = earnedStars;
                    trainingXp += earnedStars == 3 ? 50 : earnedStars == 2 ? 35 : 25;
                  }
                });
                _saveProgress();
              } else {
                setState(() => attempts++);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('That move does not meet the tactical objective. Re-read the position and try again.'),
                  duration: Duration(milliseconds: 1400),
                ));
              }
            },
            icon: const Icon(Icons.bolt_rounded, size: 15),
            label: Text(cleared ? 'CHALLENGE CLEARED' : 'ANALYZE MOVE', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
          )),
        ]),
        if (cleared && visiblePuzzles.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() { active = (active + 1) % visiblePuzzles.length.toInt(); selectedCell = null; showHint = false; attempts = 0; usedHint = false; }),
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: const Text('NEXT CHALLENGE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
            ),
          ),
      ]),
    );
  }

  Widget _progressMetric(IconData icon, String value, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(color: color.withValues(alpha: .08), borderRadius: BorderRadius.circular(11), border: Border.all(color: color.withValues(alpha: .22))),
    child: Row(children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 7),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(color: Palette.muted, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .6)),
      ])),
    ]),
  );

  Widget _turnBadge(String mark, bool active, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: active ? color.withValues(alpha: .14) : Palette.panel2, borderRadius: BorderRadius.circular(8), border: Border.all(color: active ? color : Palette.line)),
    child: Text('$mark TO MOVE', style: TextStyle(color: active ? color : Palette.muted, fontSize: 8, fontWeight: FontWeight.w900)),
  );

  Widget _legend(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: Palette.muted, fontSize: 7, fontWeight: FontWeight.w800)),
  ]);
}
