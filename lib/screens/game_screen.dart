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
  String _playerName = 'Player';

  @override
  void initState() {
    super.initState();
    X12OProfileStore.load().then((profile) {
      if (mounted) setState(() => _playerName = profile.name);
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
    final command = MatchCommand.place(
      sequence: _revision,
      actor: state.turn,
      cell: index,
    );
    final transition = MatchReducer.apply(
      mode: MatchMode.classic,
      revision: _revision,
      game: state,
      command: command,
    );
    setState(() {
      state = transition.game;
      _revision = transition.revision;
      _commands.add(command);
      lastMovePoints = movePoints;
    });
    if (state.finished) {
      Future<void>.delayed(Duration(milliseconds: 420), () {
        if (mounted) _result();
      });
    } else if (widget.vsAi && state.turn == Mark.o) {
      _scheduleAiMove();
    }
  }

  void _scheduleAiMove() {
    setState(() => aiThinking = true);
    Future<void>.delayed(Duration(milliseconds: 520), () {
      if (!mounted || state.finished || state.turn != Mark.o) return;
      final index = AiOpponent.chooseMove(state, difficulty: difficulty);
      final movePoints = GameEngine.pointsForMove(
        List<Mark?>.of(state.board)..[index] = state.turn,
        index,
        state.turn,
      );
      HapticFeedback.selectionClick();
      if (movePoints > 0) HapticFeedback.mediumImpact();
      final command = MatchCommand.place(
        sequence: _revision,
        actor: state.turn,
        cell: index,
      );
      final transition = MatchReducer.apply(
        mode: MatchMode.classic,
        revision: _revision,
        game: state,
        command: command,
      );
      setState(() {
        state = transition.game;
        _revision = transition.revision;
        _commands.add(command);
        lastMovePoints = movePoints;
        aiThinking = false;
      });
      if (state.finished) {
        Future<void>.delayed(Duration(milliseconds: 420), () { if (mounted) _result(); });
      }
    });
  }

  Future<void> _result() async {
    if (!_recorded) {
      _recorded = true;
      await MatchRepository.record(mode: widget.vsAi ? 'AI / ' + difficulty.name : 'Classic local', xScore: state.xScore, oScore: state.oScore, moves: state.moves, replay: _commands);
    }
    if (!mounted) return;
    final title = state.winner == null ? x12oText(context, 'A PERFECT DRAW') : x12oText(context, 'PLAYER {mark} WINS').replaceAll('{mark}', state.winner!.symbol);
    showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => AlertDialog(
      backgroundColor: Palette.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 42),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
        SizedBox(height: 10),
        Text('X  ' + state.xScore.toString() + '   —   ' + state.oScore.toString() + '  O', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        SizedBox(height: 7),
        Text(x12oText(context, 'The board is full. Every line counted.'), textAlign: TextAlign.center, style: TextStyle(color: Palette.muted, fontSize: 12)),
      ]),
      actions: [
        FilledButton(onPressed: () { Navigator.pop(dialogContext); setState(() { state = GameState(); _recorded = false; aiThinking = false; lastMovePoints = 0; _revision = 0; _commands.clear(); }); }, child: Text(x12oText(context, 'PLAY AGAIN'))),
        TextButton(onPressed: () { Navigator.pop(dialogContext); Navigator.pop(context); }, child: Text(x12oText(context, 'HOME'))),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final xTurn = state.turn == Mark.x;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.arrow_back_rounded)),
        title: Text(x12oText(context, widget.vsAi ? 'AI CHALLENGE' : 'CLASSIC MATCH'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.7)),
        actions: [
          if (widget.vsAi) PopupMenuButton<AiDifficulty>(
            tooltip: x12oText(context, 'AI difficulty'),
            icon: Icon(Icons.tune_rounded),
            onSelected: (value) => setState(() { difficulty = value; state = GameState(); _recorded = false; aiThinking = false; lastMovePoints = 0; _revision = 0; _commands.clear(); }),
            itemBuilder: (_) => AiDifficulty.values.map((d) => PopupMenuItem(value: d, child: Text(x12oText(context, d.name.toUpperCase()) + (d == difficulty ? '  ✓' : '')))).toList(),
          ),
          IconButton(onPressed: () => setState(() { state = GameState(); _recorded = false; aiThinking = false; lastMovePoints = 0; _revision = 0; _commands.clear(); }), icon: Icon(Icons.refresh_rounded), tooltip: x12oText(context, 'Restart')),
        ],
      ),
      body: SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(13, 4, 13, 12), child: Column(children: [
        Row(children: [
          Expanded(child: _Score(mark: Mark.x, name: _playerName, score: state.xScore, active: xTurn && !state.finished)),
          SizedBox(width: 9),
          Expanded(child: _Score(mark: Mark.o, name: widget.vsAi ? 'X12O AI' : 'Opponent', score: state.oScore, active: !xTurn && !state.finished)),
        ]),
        SizedBox(height: 12),
        Container(width: double.infinity, padding: EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [xTurn ? Palette.cyan.withValues(alpha: .13) : Palette.coral.withValues(alpha: .13), Palette.panel]), borderRadius: BorderRadius.circular(14), border: Border.all(color: (xTurn ? Palette.cyan : Palette.coral).withValues(alpha: .45)), boxShadow: [BoxShadow(color: (xTurn ? Palette.cyan : Palette.coral).withValues(alpha: .08), blurRadius: 18)]),
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: xTurn ? Palette.cyan : Palette.coral)),
            SizedBox(width: 9),
            Expanded(child: Text(state.finished ? x12oText(context, 'MATCH COMPLETE') : x12oText(context, 'PLAYER {mark} — YOUR MOVE').replaceAll('{mark}', state.turn.symbol), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
            Text(widget.vsAi ? x12oText(context, difficulty.name.toUpperCase()) + ' · ' + state.moves.toString() + '/144' : state.moves.toString() + '/144 ' + x12oText(context, 'MOVES'), style: TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w800)),
          ]),
        ),
        SizedBox(height: 12),
        Expanded(child: Center(child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: screen.width - 26, maxHeight: screen.height * .64),
          child: AspectRatio(aspectRatio: 1, child: Container(
            padding: EdgeInsets.all(5),
            decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: Palette.line),
              boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: .05), blurRadius: 30, spreadRadius: 2)]),
            child: GridView.builder(
              physics: NeverScrollableScrollPhysics(),
              itemCount: GameEngine.cells,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 12, crossAxisSpacing: 3, mainAxisSpacing: 3),
              itemBuilder: (_, index) => _Cell(mark: state.board[index], last: state.lastMove == index, scored: state.lastMove == index && lastMovePoints > 0, onTap: () => _move(index)),
            ),
          )),
        ))),
        SizedBox(height: 10),
        Row(children: [
          Icon(Icons.lightbulb_outline_rounded, color: Palette.gold, size: 17),
          SizedBox(width: 7),
          Expanded(child: Text(x12oText(context, 'Every straight three-cell line scores one point.'), style: TextStyle(color: Palette.muted, fontSize: 10))),
          TextButton(onPressed: () => showModalBottomSheet<void>(context: context, backgroundColor: Palette.panel, showDragHandle: true,
            builder: (_) => Padding(padding: EdgeInsets.fromLTRB(22, 8, 22, 28), child: Text(
              'Three matching symbols in a straight horizontal, vertical or diagonal line score one point. Every distinct three-cell window counts: a run of four scores two points. Crossed lines count separately.',
              style: TextStyle(color: Palette.muted, height: 1.6),
            ))), child: Text(x12oText(context, 'SCORING'), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
        ]),
      ]))),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score({required this.mark, required this.name, required this.score, required this.active});
  final Mark mark; final String name; final int score; final bool active;
  @override
  Widget build(BuildContext context) {
    final tint = mark == Mark.x ? Palette.cyan : Palette.coral;
    return AnimatedContainer(duration: Duration(milliseconds: 260), curve: Curves.easeOutCubic, padding: EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: active ? [tint.withValues(alpha: .19), Palette.panel] : [Palette.panel2.withValues(alpha: .72), Palette.panel]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: active ? tint.withValues(alpha: .8) : Palette.line, width: active ? 1.5 : 1),
        boxShadow: active ? [BoxShadow(color: tint.withValues(alpha: .13), blurRadius: 18, spreadRadius: 1)] : null,
      ),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: tint.withValues(alpha: .13), borderRadius: BorderRadius.circular(11), border: Border.all(color: tint.withValues(alpha: .42))),
          child: Center(child: Text(mark.symbol, style: TextStyle(color: tint, fontSize: 23, fontWeight: FontWeight.w900, shadows: [Shadow(color: tint.withValues(alpha: .55), blurRadius: 9)])))),
        SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .15)),
          SizedBox(height: 2),
          Row(children: [
            Text(mark == Mark.x ? 'X PLAYER' : 'O PLAYER', style: TextStyle(color: tint, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .8)),
            if (active) ...[SizedBox(width: 5), Container(width: 5, height: 5, decoration: BoxDecoration(color: Palette.lime, shape: BoxShape.circle))],
          ]),
        ])),
        AnimatedSwitcher(duration: Duration(milliseconds: 260), transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
          child: Text(score.toString(), key: ValueKey<int>(score), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1, color: active ? tint : Colors.white))),
      ]),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.mark, required this.last, required this.scored, required this.onTap});
  final Mark? mark; final bool last; final bool scored; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final tint = mark == Mark.x ? Palette.cyan : Palette.coral;
    return GestureDetector(onTap: mark == null ? onTap : null, child: AnimatedContainer(
      duration: Duration(milliseconds: 170), curve: Curves.easeOut,
      decoration: BoxDecoration(gradient: mark == null ? LinearGradient(colors: [Palette.panel2.withValues(alpha: .72), Palette.panel]) : LinearGradient(colors: [tint.withValues(alpha: .20), tint.withValues(alpha: .08)]),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: last ? Palette.lime.withValues(alpha: .95) : mark != null ? tint.withValues(alpha: .28) : Colors.white.withValues(alpha: .045), width: last ? 1.2 : .5),
        boxShadow: last ? [BoxShadow(color: Palette.lime.withValues(alpha: .25), blurRadius: 9)] : mark != null ? [BoxShadow(color: tint.withValues(alpha: .07), blurRadius: 4)] : null),
      child: Center(child: AnimatedScale(scale: mark == null ? .6 : 1, duration: Duration(milliseconds: 190), curve: Curves.elasticOut,
        child: mark == null ? SizedBox.shrink() : FittedBox(child: Text(mark.symbol, style: TextStyle(color: tint, fontSize: 20, fontWeight: FontWeight.w900, height: 1))))),
    ));
  }
}
