import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../game/ai_opponent.dart';
import '../game/game_engine.dart';
import '../game/game_state.dart';
import '../game/match_repository.dart';
import '../game/match_protocol.dart';
import '../game/player_profile.dart';
import 'rules_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.vsAi = false});
  final bool vsAi;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameState state = GameState();
  bool aiThinking = false;
  bool _recorded = false;
  int lastMovePoints = 0;
  int _revision = 0;
  final List<MatchCommand> _commands = [];
  AiDifficulty difficulty = AiDifficulty.medium;
  X12OPlayerProfile _profile = X12OPlayerProfile.defaults;

  @override
  void initState() {
    super.initState();
    X12OProfileStore.load().then((profile) {
      if (mounted) setState(() => _profile = profile);
    });
  }

  bool _isHotZoneCell(int index, int zone) {
    final row = index ~/ GameEngine.size;
    final col = index % GameEngine.size;
    final top = (zone ~/ 4) * 3;
    final left = (zone % 4) * 3;
    return row >= top && row < top + 3 && col >= left && col < left + 3;
  }

  void _resetMatch() {
    setState(() {
      state = GameState();
      _recorded = false;
      aiThinking = false;
      lastMovePoints = 0;
      _revision = 0;
      _commands.clear();
    });
  }

  void _move(int index) {
    if (state.finished || state.board[index] != null || aiThinking || (widget.vsAi && state.turn == Mark.o)) return;
    final movePoints = GameEngine.pointsForMove(
      List<Mark?>.of(state.board)..[index] = state.turn,
      index,
      state.turn,
    );
    HapticFeedback.selectionClick();
    if (movePoints > 0) HapticFeedback.mediumImpact();
    final command = MatchCommand.place(sequence: _revision, actor: state.turn, cell: index);
    final transition = MatchReducer.apply(mode: MatchMode.classic, revision: _revision, game: state, command: command);
    final awarded = state.turn == Mark.x
        ? transition.game.xScore - state.xScore
        : transition.game.oScore - state.oScore;
    setState(() {
      state = transition.game;
      _revision = transition.revision;
      _commands.add(command);
      lastMovePoints = awarded;
    });
    if (state.finished) {
      Future<void>.delayed(const Duration(milliseconds: 650), () { if (mounted) _result(); });
    } else if (widget.vsAi && state.turn == Mark.o) {
      _scheduleAiMove();
    }
  }

  void _scheduleAiMove() {
    setState(() => aiThinking = true);
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (!mounted || state.finished || state.turn != Mark.o) return;
      final index = AiOpponent.chooseMove(state, difficulty: difficulty);
      final movePoints = GameEngine.pointsForMove(List<Mark?>.of(state.board)..[index] = state.turn, index, state.turn);
      HapticFeedback.selectionClick();
      if (movePoints > 0) HapticFeedback.mediumImpact();
      final command = MatchCommand.place(sequence: _revision, actor: state.turn, cell: index);
      final transition = MatchReducer.apply(mode: MatchMode.classic, revision: _revision, game: state, command: command);
      final awarded = state.turn == Mark.x
          ? transition.game.xScore - state.xScore
          : transition.game.oScore - state.oScore;
      setState(() {
        state = transition.game;
        _revision = transition.revision;
        _commands.add(command);
        lastMovePoints = awarded;
        aiThinking = false;
      });
      if (state.finished) {
        Future<void>.delayed(const Duration(milliseconds: 650), () { if (mounted) _result(); });
      }
    });
  }

  Future<void> _result() async {
    if (_recorded) return;
    _recorded = true;
    await MatchRepository.record(
      mode: widget.vsAi ? 'AI / ${difficulty.name}' : 'Classic local',
      xScore: state.xScore,
      oScore: state.oScore,
      moves: state.moves,
      replay: _commands,
    );
    if (!mounted) return;
    final isDraw = state.winner == null;
    final winnerName = state.winner == Mark.x ? _profile.name : widget.vsAi ? 'X12O AI' : x12oText(context, 'PLAYER TWO');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 25),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 25, 22, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF24324A), Palette.panel, Color(0xFF17182B)]),
            borderRadius: BorderRadius.circular(27),
            border: Border.all(color: (isDraw ? Palette.gold : Palette.lime).withValues(alpha: .55)),
            boxShadow: [BoxShadow(color: (isDraw ? Palette.gold : Palette.lime).withValues(alpha: .14), blurRadius: 35, spreadRadius: 2)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Palette.gold.withValues(alpha: .13), border: Border.all(color: Palette.gold.withValues(alpha: .5))),
              child: Icon(isDraw ? Icons.balance_rounded : Icons.emoji_events_rounded, color: Palette.gold, size: 35),
            ),
            const SizedBox(height: 17),
            Text(isDraw ? x12oText(context, 'A PERFECT DRAW') : x12oText(context, 'VICTORY').toUpperCase(), style: const TextStyle(color: Palette.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2.2)),
            const SizedBox(height: 7),
            Text(isDraw ? x12oText(context, 'MATCH DRAWN') : winnerName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 5),
            Text(isDraw ? x12oText(context, 'Both players held the line.') : x12oText(context, 'CLAIMED THE ARENA'), style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: _ResultScore(mark: Mark.x, name: _profile.name, score: state.xScore, winner: state.winner == Mark.x)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('VS', style: TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900))),
              Expanded(child: _ResultScore(mark: Mark.o, name: widget.vsAi ? 'X12O AI' : x12oText(context, 'PLAYER TWO'), score: state.oScore, winner: state.winner == Mark.o)),
            ]),
            const SizedBox(height: 22),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: () { Navigator.pop(dialogContext); _resetMatch(); },
              icon: const Icon(Icons.replay_rounded),
              label: Text(x12oText(context, 'PLAY AGAIN')),
            )),
            TextButton(onPressed: () { Navigator.pop(dialogContext); Navigator.pop(context); }, child: Text(x12oText(context, 'RETURN TO BASE'), style: const TextStyle(color: Palette.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final xTurn = state.turn == Mark.x;
    final boardSize = (screen.width - 28).clamp(220.0, 560.0).toDouble();
    final avatarExists = X12OProfileStore.avatarExists(_profile.avatarPath);
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: _MatchBackdrop()),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 4, 15, 9),
              child: Row(children: [
                _TopIcon(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(x12oText(context, widget.vsAi ? 'AI CHALLENGE' : 'CLASSIC MATCH'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.7)),
                  const SizedBox(height: 3),
                  Text(x12oText(context, 'SEASON 01  /  LIVE MATCH'), style: const TextStyle(color: Palette.cyan, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                ])),
                if (widget.vsAi)
                  PopupMenuButton<AiDifficulty>(
                    tooltip: x12oText(context, 'AI difficulty'),
                    icon: const Icon(Icons.tune_rounded, color: Palette.cyan),
                    onSelected: (value) { setState(() => difficulty = value); _resetMatch(); },
                    itemBuilder: (_) => AiDifficulty.values.map((d) => PopupMenuItem(value: d, child: SizedBox(width: 230, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text(x12oText(context, d.name.toUpperCase()) + (d == difficulty ? '  ✓' : ''), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11)), const SizedBox(height: 3), Text(x12oText(context, d.styleName), style: const TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w800)), Text(x12oText(context, d.styleDescription), style: const TextStyle(color: Palette.muted, fontSize: 9))])))).toList(),
                  ),
                IconButton(tooltip: x12oText(context, 'FIELD GUIDE'), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RulesScreen())), icon: const Icon(Icons.menu_book_rounded, color: Palette.gold)),
                _TopIcon(icon: Icons.refresh_rounded, onTap: _resetMatch),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                Expanded(child: _PlayerPanel(mark: Mark.x, name: _profile.name, score: state.xScore, active: xTurn && !state.finished, avatar: avatarExists ? FileImage(File(_profile.avatarPath!)) : null, isAi: false)),
                const SizedBox(width: 9),
                Expanded(child: _PlayerPanel(mark: Mark.o, name: widget.vsAi ? 'X12O AI' : x12oText(context, 'PLAYER TWO'), score: state.oScore, active: !xTurn && !state.finished, avatar: null, isAi: widget.vsAi)),
              ]),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [xTurn ? Palette.cyan.withValues(alpha: .14) : Palette.coral.withValues(alpha: .14), Palette.panel.withValues(alpha: .8)]),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: (xTurn ? Palette.cyan : Palette.coral).withValues(alpha: .36)),
                ),
                child: Row(children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: aiThinking ? Palette.gold : xTurn ? Palette.cyan : Palette.coral, boxShadow: [BoxShadow(color: (aiThinking ? Palette.gold : xTurn ? Palette.cyan : Palette.coral).withValues(alpha: .7), blurRadius: 8)])),
                  const SizedBox(width: 9),
                  Expanded(child: Text(aiThinking ? x12oText(context, 'AI IS THINKING') : state.finished ? x12oText(context, 'MATCH COMPLETE') : x12oText(context, 'PLAYER {mark} — YOUR MOVE').replaceAll('{mark}', state.turn.symbol), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .8))),
                  if (lastMovePoints > 0 && !state.finished)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(color: Palette.gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(7), border: Border.all(color: Palette.gold.withValues(alpha: .35))),
                      child: Text('+$lastMovePoints ${x12oText(context, 'POINTS')}', style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)),
                    ),
                  const SizedBox(width: 7),
                  Text('${state.moves}/144', style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900)),
                ]),
              ),
            ),
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                const Icon(Icons.local_fire_department_rounded, color: Palette.gold, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(
                  state.finalClash
                      ? x12oText(context, 'FINAL CLASH')
                      : x12oText(context, 'HOT ZONE') + '  ·  ${(state.hotZoneIndex ~/ 4) * 3 + 1}-${(state.hotZoneIndex ~/ 4) * 3 + 3} / ${(state.hotZoneIndex % 4) * 3 + 1}-${(state.hotZoneIndex % 4) * 3 + 3}' + (state.hotZoneClaimedEpoch == state.hotZoneEpoch && state.hotZoneClaimedBy != null ? '  ·  ${x12oText(context, "CLAIMED BY")} ${state.hotZoneClaimedBy!.symbol}' : '  ·  ${x12oText(context, "OPEN")}'),
                  style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .55),
                )),
                Text('${x12oText(context, 'STREAK')}  X ${state.xMomentum}  ·  O ${state.oMomentum}',
                    style: const TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w800)),
              ]),
            ),
            if (state.lastMoveEvents.isNotEmpty && lastMovePoints > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(state.lastMoveEvents.map((event) => x12oText(context, event)).join('  +  '),
                      style: const TextStyle(color: Palette.lime, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .6)),
                ),
              ),
            const SizedBox(height: 5),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: boardSize, maxHeight: screen.height * .62),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF24364A), Color(0xFF101B2A), Color(0xFF18243A)]),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: Palette.cyan.withValues(alpha: .35), width: 1.2),
                        boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .10), blurRadius: 28, spreadRadius: 1), const BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, 10))],
                      ),
                      child: GridView.builder(
                        key: const PageStorageKey<String>('x12o-classic-board'),
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: GameEngine.cells,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 12, crossAxisSpacing: 3, mainAxisSpacing: 3),
                        itemBuilder: (_, index) => _Cell(
                          mark: state.board[index],
                          last: state.lastMove == index,
                          hotZone: _isHotZoneCell(index, state.hotZoneIndex),
                          onTap: () => _move(index),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 5, 17, 12),
              child: Row(children: [
                const Icon(Icons.auto_awesome_rounded, color: Palette.gold, size: 16),
                const SizedBox(width: 7),
                Expanded(child: Text(x12oText(context, 'Every straight three-cell line scores one point.'), style: const TextStyle(color: Palette.muted, fontSize: 9))),
                TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: Palette.panel,
                    showDragHandle: true,
                    builder: (_) => Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                      child: Text(x12oText(context, 'Three matching symbols in a straight horizontal, vertical or diagonal line score one point. Every distinct three-cell window counts: a run of four scores two points. Crossed lines count separately.'), style: const TextStyle(color: Palette.muted, height: 1.6, fontSize: 12)),
                    ),
                  ),
                  child: Text(x12oText(context, 'SCORING'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Palette.cyan, letterSpacing: 1)),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _TopIcon extends StatelessWidget {
  const _TopIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Palette.panel2.withValues(alpha: .75),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: Container(width: 38, height: 38, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.line)), child: Icon(icon, size: 18, color: Palette.cyan))),
  );
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({required this.mark, required this.name, required this.score, required this.active, required this.avatar, required this.isAi});
  final Mark mark;
  final String name;
  final int score;
  final bool active;
  final ImageProvider? avatar;
  final bool isAi;

  @override
  Widget build(BuildContext context) {
    final tint = mark == Mark.x ? Palette.cyan : Palette.coral;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: active ? [tint.withValues(alpha: .18), Palette.panel] : [Palette.panel2.withValues(alpha: .75), Palette.panel]),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: active ? tint.withValues(alpha: .8) : Palette.line, width: active ? 1.4 : .8),
        boxShadow: active ? [BoxShadow(color: tint.withValues(alpha: .13), blurRadius: 18)] : null,
      ),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(shape: BoxShape.circle, color: tint.withValues(alpha: .12), border: Border.all(color: tint.withValues(alpha: .45))),
          child: avatar != null ? CircleAvatar(backgroundImage: avatar) : Center(child: isAi ? Icon(Icons.smart_toy_rounded, color: tint, size: 17) : Text(mark.symbol, style: TextStyle(color: tint, fontSize: 21, fontWeight: FontWeight.w900))),
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Row(children: [
            Text(mark == Mark.x ? 'X' : 'O', style: TextStyle(color: tint, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            if (active) ...[const SizedBox(width: 5), Container(width: 5, height: 5, decoration: const BoxDecoration(color: Palette.lime, shape: BoxShape.circle))],
          ]),
        ])),
        const SizedBox(width: 5),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
          child: Text(score.toString(), key: ValueKey<int>(score), style: TextStyle(color: active ? tint : Colors.white, fontSize: 23, fontWeight: FontWeight.w900, height: 1)),
        ),
      ]),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.mark, required this.last, required this.hotZone, required this.onTap});
  final Mark? mark;
  final bool last;
  final bool hotZone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = mark == Mark.x ? Palette.cyan : Palette.coral;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: mark == null ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: mark == null
              ? LinearGradient(colors: hotZone
                  ? [Palette.gold.withValues(alpha: .17), Palette.panel2.withValues(alpha: .9)]
                  : [Palette.panel2.withValues(alpha: .82), Palette.panel.withValues(alpha: .9)])
              : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [tint.withValues(alpha: .23), tint.withValues(alpha: .07)]),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: last ? Palette.lime.withValues(alpha: .95) : mark != null ? tint.withValues(alpha: .32) : hotZone ? Palette.gold.withValues(alpha: .32) : Colors.white.withValues(alpha: .055), width: last ? 1.25 : hotZone ? .85 : .55),
          boxShadow: last ? [BoxShadow(color: Palette.lime.withValues(alpha: .25), blurRadius: 9)] : mark != null ? [BoxShadow(color: tint.withValues(alpha: .07), blurRadius: 4)] : null,
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 210),
            switchInCurve: Curves.elasticOut,
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: FadeTransition(opacity: animation, child: child)),
            child: mark == null
                ? const SizedBox.expand(key: ValueKey<String>('empty'))
                : FittedBox(key: ValueKey<String>(mark!.symbol), child: Text(mark!.symbol, style: TextStyle(color: tint, fontSize: 20, fontWeight: FontWeight.w900, height: 1, shadows: [Shadow(color: tint.withValues(alpha: .55), blurRadius: 8)]))),
          ),
        ),
      ),
    );
  }
}

class _ResultScore extends StatelessWidget {
  const _ResultScore({required this.mark, required this.name, required this.score, required this.winner});
  final Mark mark;
  final String name;
  final int score;
  final bool winner;

  @override
  Widget build(BuildContext context) {
    final tint = mark == Mark.x ? Palette.cyan : Palette.coral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      decoration: BoxDecoration(color: tint.withValues(alpha: winner ? .14 : .06), borderRadius: BorderRadius.circular(13), border: Border.all(color: tint.withValues(alpha: winner ? .6 : .2))),
      child: Column(children: [
        Text(mark.symbol, style: TextStyle(color: tint, fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        Text(score.toString(), style: TextStyle(color: tint, fontSize: 24, fontWeight: FontWeight.w900)),
        if (winner) Text(x12oText(context, 'WINNER'), style: const TextStyle(color: Palette.lime, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1)),
      ]),
    );
  }
}

class _MatchBackdrop extends StatelessWidget {
  const _MatchBackdrop();

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _MatchBackdropPainter());
}

class _MatchBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = const Color(0xFF8FA6C4).withValues(alpha: .035)..strokeWidth = .6;
    for (double x = 0; x < size.width; x += 32) { canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid); }
    for (double y = 0; y < size.height; y += 32) { canvas.drawLine(Offset(0, y), Offset(size.width, y), grid); }
    final glow = Paint()..shader = RadialGradient(colors: [Palette.cyan.withValues(alpha: .12), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(size.width * .9, size.height * .1), radius: 230));
    canvas.drawRect(Offset.zero & size, glow);
    final coral = Paint()..shader = RadialGradient(colors: [Palette.coral.withValues(alpha: .07), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(size.width * .05, size.height * .9), radius: 210));
    canvas.drawRect(Offset.zero & size, coral);
  }

  @override
  bool shouldRepaint(covariant _MatchBackdropPainter oldDelegate) => false;
}
