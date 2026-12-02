import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../game/nexus/nexus_engine.dart';
import '../game/nexus/nexus_ai.dart';
import '../game/nexus/nexus_adjudicator.dart';
import '../game/nexus/nexus_clock.dart';
import '../game/nexus/nexus_abilities.dart';
import '../game/nexus/nexus_objectives.dart';
import '../game/nexus/nexus_state.dart';
import '../game/nexus/nexus_types.dart';
import '../widgets/nexus_board_widget.dart';
import 'nexus_tutorial_screen.dart';

class NexusMatchScreen extends StatefulWidget {
  const NexusMatchScreen({
    super.key,
    this.vsAi = false,
    this.selectedForces,
    this.format = NexusMatchFormat.standardNexus,
    this.aiDifficulty = NexusAiDifficulty.strategist,
    this.aiPersona = NexusAiPersona.balanced,
  });

  final bool vsAi;
  final Map<NexusPlayer, Set<NexusForce>>? selectedForces;
  final NexusMatchFormat format;
  final NexusAiDifficulty aiDifficulty;
  final NexusAiPersona aiPersona;

  @override
  State<NexusMatchScreen> createState() => _NexusMatchScreenState();
}

class _NexusMatchScreenState extends State<NexusMatchScreen> {
  late NexusState _state;
  late NexusClockState _clock;
  late Timer _clockTimer;
  NexusRoundAccumulator _roundAccumulator = NexusRoundAccumulator();
  NexusMatchAdjudicator _adjudicator = NexusMatchAdjudicator();
  NexusJudgeScorecard? _lastScorecard;
  NexusVictory? _victory;
  bool _draw = false;
  double _alphaMatchPoints = 0;
  double _betaMatchPoints = 0;
  NexusRoundPerformance _alphaAggregate = const NexusRoundPerformance(
    outerRelayControlSeconds: 0, connectedNodeSeconds: 0,
    centralRelayControlSeconds: 0, tacticalImpactUnits: 0, formationPoints: 0,
  );
  NexusRoundPerformance _betaAggregate = const NexusRoundPerformance(
    outerRelayControlSeconds: 0, connectedNodeSeconds: 0,
    centralRelayControlSeconds: 0, tacticalImpactUnits: 0, formationPoints: 0,
  );

  bool get _matchOver =>
      _victory != null || _draw || _clock.phase == NexusClockPhase.finished;

  @override
  void initState() {
    super.initState();
    _state = NexusEngine.initialState(
      selectedForces: widget.selectedForces,
      endlessMode: widget.format == NexusMatchFormat.endlessConvergence,
    );
    _clock = NexusClockState.start(widget.format);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onClockTick());
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  NexusRoundPerformance _addPerformance(
    NexusRoundPerformance a,
    NexusRoundPerformance b,
  ) => NexusRoundPerformance(
    outerRelayControlSeconds: a.outerRelayControlSeconds + b.outerRelayControlSeconds,
    connectedNodeSeconds: a.connectedNodeSeconds + b.connectedNodeSeconds,
    totalOwnedNodeSeconds: a.totalOwnedNodeSeconds + b.totalOwnedNodeSeconds,
    centralRelayControlSeconds: a.centralRelayControlSeconds + b.centralRelayControlSeconds,
    tacticalImpactUnits: a.tacticalImpactUnits + b.tacticalImpactUnits,
    formationPoints: a.formationPoints + b.formationPoints,
  );

  double _networkRatio(NexusRoundPerformance p) =>
      p.totalOwnedNodeSeconds > 0
          ? p.connectedNodeSeconds / p.totalOwnedNodeSeconds
          : 0;

  String get _roundClockLabel {
    if (_clock.phase == NexusClockPhase.breakTime) {
      return 'ROUND BREAK · ${_clock.breakSecondsRemaining}s';
    }
    if (_clock.phase == NexusClockPhase.roundEnded) return 'JUDGES DECIDING';
    if (widget.format == NexusMatchFormat.endlessConvergence) {
      return 'ENDLESS CONVERGENCE';
    }
    return 'ROUND ${_clock.roundNumber} · ${_formatClock(_clock.roundSecondsRemaining)}';
  }

  void _finishWithVictory(NexusVictory victory) {
    if (_victory != null || _draw) return;
    _victory = victory;
    _aiGeneration++;
    _aiThinking = false;
    _clock = _clock.copyWith(
      phase: NexusClockPhase.finished,
      winner: victory.winner,
    );
  }

  void _syncAfterStateChange(NexusPlayer previousPlayer) {
    if (_state.activePlayer != previousPlayer) {
      _clock = NexusMatchClock.switchTurn(_clock, _state.activePlayer);
      final collapse = _adjudicator.checkTurnStart(_state);
      if (collapse != null) _finishWithVictory(collapse);
    } else {
      _clock = NexusMatchClock.acceptedAction(_clock);
    }
    final dominance = _adjudicator.observeAfterAction(_state);
    if (dominance != null) _finishWithVictory(dominance);
  }

  void _recordBasicTacticalImpact(
    NexusState before,
    NexusState after,
    NexusAction action,
    NexusPlayer actor,
  ) {
    if (action.kind == NexusActionKind.strike && action.target != null) {
      final victim = before.nodes[action.target];
      _roundAccumulator.recordTacticalImpact(
        actor, victim?.shielded == true ? 0.5 : 2);
    }
    final enemyBefore = NexusEngine.connectedNodeIds(before, actor.opponent);
    final enemyAfter = NexusEngine.connectedNodeIds(after, actor.opponent);
    final stillPresentIds = after.nodes.values.map((node) => node.id).toSet();
    final newlyDisconnected = enemyBefore
        .difference(enemyAfter)
        .where(stillPresentIds.contains)
        .length;
    _roundAccumulator.recordTacticalImpact(actor, newlyDisconnected.toDouble());
  }

  void _recordAbilityTacticalImpact(
    NexusState before,
    NexusState after,
    NexusAbilityAction action,
    NexusPlayer actor,
  ) {
    final enemyBefore = NexusEngine.connectedNodeIds(before, actor.opponent);
    final enemyAfter = NexusEngine.connectedNodeIds(after, actor.opponent);
    final stillPresentIds = after.nodes.values.map((node) => node.id).toSet();
    final newlyDisconnected = enemyBefore
        .difference(enemyAfter)
        .where(stillPresentIds.contains)
        .length;
    _roundAccumulator.recordTacticalImpact(actor, newlyDisconnected.toDouble());
    if (action.force == NexusForce.voidForce &&
        before.nodes[action.source]?.shielded == true) {
      _roundAccumulator.recordTacticalImpact(actor, 0.5);
    }
  }

  void _onClockTick() {
    if (!mounted || _matchOver) return;
    if (_clock.phase == NexusClockPhase.breakTime) {
      setState(() {
        _clock = NexusMatchClock.tick(_clock).state;
        if (_clock.phase == NexusClockPhase.ready) {
          _clock = NexusMatchClock.startNextRound(_clock);
          _state = NexusAbilityEngine.beginNextRound(_state).copyWith(
            activePlayer: _clock.activePlayer,
            actionPoints: {
              NexusPlayer.alpha: _clock.activePlayer == NexusPlayer.alpha ? 2 : 0,
              NexusPlayer.beta: _clock.activePlayer == NexusPlayer.beta ? 2 : 0,
            },
          );
          _roundAccumulator = NexusRoundAccumulator();
          _lastScorecard = null;
        }
      });
      _scheduleAiTurn();
      return;
    }
    if (_clock.phase != NexusClockPhase.playing) return;

    _roundAccumulator.sample(_state);
    final tick = NexusMatchClock.tick(_clock);
    setState(() => _clock = tick.state);

    if (tick.state.phase == NexusClockPhase.finished) {
      setState(() {
        _finishWithVictory(_adjudicator.declareTimeForfeit(tick.state.activePlayer));
      });
      return;
    }

    if (tick.autoPass) {
      final previous = _state.activePlayer;
      try {
        setState(() {
          _state = NexusEngine.apply(_state, NexusAction.wait());
          _syncAfterStateChange(previous);
        });
        _scheduleAiTurn();
      } on NexusRuleViolation catch (error) {
        _message(error.message);
      }
    }

    if (tick.roundExpired && !_matchOver) _judgeRound();
  }

  void _judgeRound() {
    final alphaRound = _roundAccumulator.performanceFor(NexusPlayer.alpha);
    final betaRound = _roundAccumulator.performanceFor(NexusPlayer.beta);
    final score = NexusJudgeScorecard.score(
      alpha: alphaRound,
      beta: betaRound,
    );
    setState(() {
      _lastScorecard = score;
      _alphaMatchPoints += score.alphaTotal;
      _betaMatchPoints += score.betaTotal;
      _alphaAggregate = _addPerformance(_alphaAggregate, alphaRound);
      _betaAggregate = _addPerformance(_betaAggregate, betaRound);
      final finalRound = widget.format != NexusMatchFormat.endlessConvergence &&
          _clock.roundNumber >= widget.format.roundCount;
      NexusPlayer? matchWinner;
      if (finalRound) {
        const epsilon = 0.000001;
        var difference = _alphaMatchPoints - _betaMatchPoints;
        if (difference.abs() <= epsilon) {
          difference = _alphaAggregate.outerRelayControlSeconds -
              _betaAggregate.outerRelayControlSeconds;
        }
        if (difference.abs() <= epsilon) {
          difference = _alphaAggregate.centralRelayControlSeconds -
              _betaAggregate.centralRelayControlSeconds;
        }
        if (difference.abs() <= epsilon) {
          difference = _networkRatio(_alphaAggregate) - _networkRatio(_betaAggregate);
        }
        if (difference > epsilon) {
          matchWinner = NexusPlayer.alpha;
        } else if (difference < -epsilon) {
          matchWinner = NexusPlayer.beta;
        }
      }
      _clock = NexusMatchClock.finishRound(_clock, matchWinner: matchWinner);
      if (_clock.phase == NexusClockPhase.finished) {
        if (matchWinner == null) {
          _draw = true;
        } else {
          _finishWithVictory(NexusVictory(
            winner: matchWinner,
            reason: NexusVictoryReason.judgesDecision,
          ));
        }
      }
    });
  }
  NexusActionKind _action = NexusActionKind.deploy;
  HexCoord? _source;
  bool _aiThinking = false;
  int _aiGeneration = 0;
  NexusForce? _selectedForce;

  List<NexusAction> get _legalActions => NexusEngine.legalActions(_state);

  List<NexusAbilityAction> get _legalAbilityActions =>
      NexusAbilityEngine.legalActions(_state);

  Set<HexCoord> get _legalTargets {
    if (_selectedForce != null) {
      final actions = _legalAbilityActions.where((a) => a.force == _selectedForce);
      final needsSource = _selectedForce == NexusForce.voidForce ||
          _selectedForce == NexusForce.tide ||
          _selectedForce == NexusForce.chronos;
      if (needsSource && _source == null) {
        return actions.map((a) => a.source).whereType<HexCoord>().toSet();
      }
      return actions
          .where((a) => !needsSource || a.source == _source)
          .map((a) => a.target)
          .toSet();
    }
    return _legalActions
        .where((action) => action.kind == _action &&
            (_source == null || action.source == _source))
        .map((action) => action.target)
        .whereType<HexCoord>()
        .toSet();
  }

  void _tapCell(HexCoord cell) {
    if (_matchOver || _clock.phase != NexusClockPhase.playing ||
        _aiThinking || (widget.vsAi && _state.activePlayer == NexusPlayer.beta)) {
      return;
    }
    if (_selectedForce != null) {
      final candidates = _legalAbilityActions.where((a) => a.force == _selectedForce);
      final needsSource = _selectedForce == NexusForce.voidForce ||
          _selectedForce == NexusForce.tide ||
          _selectedForce == NexusForce.chronos;
      if (needsSource && _source == null) {
        if (candidates.any((a) => a.source == cell)) {
          setState(() => _source = cell);
        }
        return;
      }
      final ability = candidates.where((a) =>
          (!needsSource || a.source == _source) && a.target == cell).firstOrNull;
      if (ability != null) {
        _applyAbility(ability);
      } else if (needsSource && candidates.any((a) => a.source == cell)) {
        setState(() => _source = cell);
      } else {
        setState(() => _source = null);
      }
      return;
    }
    final candidates = _legalActions.where((action) => action.kind == _action);
    if (_action == NexusActionKind.deploy ||
        _action == NexusActionKind.fortify) {
      final action = candidates.where((item) => item.target == cell).firstOrNull;
      if (action != null) _apply(action);
      return;
    }

    if (_source == null) {
      final canStart = candidates.any((item) => item.source == cell);
      if (canStart) setState(() => _source = cell);
      return;
    }

    final action = candidates
        .where((item) => item.source == _source && item.target == cell)
        .firstOrNull;
    if (action != null) {
      _apply(action);
    } else if (candidates.any((item) => item.source == cell)) {
      setState(() => _source = cell);
    } else {
      setState(() => _source = null);
    }
  }

  void _apply(NexusAction action) {
    try {
      final previous = _state.activePlayer;
      setState(() {
        final beforeAction = _state;
        _state = NexusEngine.apply(beforeAction, action);
        _recordBasicTacticalImpact(beforeAction, _state, action, previous);
        _source = null;
        _syncAfterStateChange(previous);
      });
      _scheduleAiTurn();
    } on NexusRuleViolation catch (error) {
      _message(error.message);
    }
  }

  void _applyAbility(NexusAbilityAction action) {
    try {
      final previous = _state.activePlayer;
      setState(() {
        final beforeAction = _state;
        _state = NexusAbilityEngine.apply(beforeAction, action);
        _recordAbilityTacticalImpact(beforeAction, _state, action, previous);
        _source = null;
        _selectedForce = null;
        _syncAfterStateChange(previous);
      });
      _scheduleAiTurn();
    } on NexusRuleViolation catch (error) {
      _message(error.message);
    }
  }

  void _endTurn() {
    try {
      final previous = _state.activePlayer;
      setState(() {
        _state = NexusEngine.endTurn(_state);
        _source = null;
        _syncAfterStateChange(previous);
      });
      _scheduleAiTurn();
    } on NexusRuleViolation catch (error) {
      _message(error.message);
    }
  }

  Future<void> _confirmSurrender() async {
    if (_matchOver || _aiThinking ||
        (widget.vsAi && _state.activePlayer == NexusPlayer.beta)) {
      return;
    }
    final surrender = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Palette.panel,
        title: const Text('SURRENDER THIS MATCH?'),
        content: const Text(
          'The current match will end immediately and your opponent will be declared the winner.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP PLAYING'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Palette.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('SURRENDER'),
          ),
        ],
      ),
    );
    if (surrender != true || !mounted || _matchOver) return;
    setState(() {
      _finishWithVictory(_adjudicator.declareSurrender(_state.activePlayer));
    });
  }

  void _scheduleAiTurn() {
    if (!widget.vsAi || _state.activePlayer != NexusPlayer.beta ||
        _state.finished || _matchOver ||
        _clock.phase != NexusClockPhase.playing || _aiThinking) {
      return;
    }
    final generation = ++_aiGeneration;
    setState(() => _aiThinking = true);
    Future<void>.delayed(const Duration(milliseconds: 420), () {
      if (!mounted || generation != _aiGeneration) return;
      if (_state.activePlayer != NexusPlayer.beta ||
          _state.finished || _matchOver ||
          _clock.phase != NexusClockPhase.playing) {
        setState(() => _aiThinking = false);
        return;
      }
      try {
        final previous = _state.activePlayer;
        final ability = NexusAi.chooseAbilityAction(_state, difficulty: widget.aiDifficulty, persona: widget.aiPersona);
        if (ability != null) {
          setState(() {
            final beforeAction = _state;
            _state = NexusAbilityEngine.apply(beforeAction, ability);
            _recordAbilityTacticalImpact(beforeAction, _state, ability, previous);
            _source = null;
            _selectedForce = null;
            _aiThinking = false;
            _syncAfterStateChange(previous);
          });
        } else {
          final action = NexusAi.chooseAction(_state, difficulty: widget.aiDifficulty, persona: widget.aiPersona);
          setState(() {
            final beforeAction = _state;
            _state = NexusEngine.apply(beforeAction, action);
            _recordBasicTacticalImpact(beforeAction, _state, action, previous);
            _source = null;
            _selectedForce = null;
            _aiThinking = false;
            _syncAfterStateChange(previous);
          });
        }
        _scheduleAiTurn();
      } on NexusRuleViolation catch (error) {
        if (mounted) {
          setState(() => _aiThinking = false);
          _message(error.message);
        }
      }
    });
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _chooseAction(NexusActionKind action) {
    setState(() {
      _action = action;
      _source = null;
      _selectedForce = null;
    });
  }

  void _chooseForce(NexusForce force) {
    setState(() {
      _selectedForce = force;
      _source = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final control = NexusObjectives.relayControl(_state);
    final active = _state.activePlayer;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('THE NEXUS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
            Text(_clock.phase == NexusClockPhase.breakTime
                ? 'ROUND BREAK · ${_clock.breakSecondsRemaining}s'
                : _roundClockLabel,
              style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open field guide',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const NexusTutorialScreen(),
            )),
            icon: const Icon(Icons.school_outlined),
          ),
          if (!_matchOver)
            IconButton(
              tooltip: 'Surrender match',
              onPressed: _aiThinking ||
                      (widget.vsAi && active == NexusPlayer.beta)
                  ? null
                  : _confirmSurrender,
              icon: const Icon(Icons.flag_outlined, color: Palette.coral),
            ),
          IconButton(
            tooltip: 'Restart local match',
            onPressed: () => setState(() {
              _aiGeneration++;
              _aiThinking = false;
              _state = NexusEngine.initialState(
                selectedForces: widget.selectedForces,
                endlessMode: widget.format == NexusMatchFormat.endlessConvergence,
              );
              _clock = NexusClockState.start(widget.format);
              _roundAccumulator = NexusRoundAccumulator();
              _adjudicator = NexusMatchAdjudicator();
              _lastScorecard = null;
              _victory = null;
              _draw = false;
              _alphaMatchPoints = 0;
              _betaMatchPoints = 0;
              _alphaAggregate = const NexusRoundPerformance(
                outerRelayControlSeconds: 0, connectedNodeSeconds: 0,
                centralRelayControlSeconds: 0, tacticalImpactUnits: 0, formationPoints: 0,
              );
              _betaAggregate = const NexusRoundPerformance(
                outerRelayControlSeconds: 0, connectedNodeSeconds: 0,
                centralRelayControlSeconds: 0, tacticalImpactUnits: 0, formationPoints: 0,
              );
              _source = null;
              _action = NexusActionKind.deploy;
              _selectedForce = null;
            }),
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(child: _playerPanel(
                    player: NexusPlayer.alpha,
                    active: active == NexusPlayer.alpha,
                    relays: control.alpha.length,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _playerPanel(
                    player: NexusPlayer.beta,
                    active: active == NexusPlayer.beta,
                    relays: control.beta.length,
                  )),
                ],
              ),
            ),
            if (_lastScorecard != null) _scorecardPanel(),
            if (_victory != null || _draw) _resultPanel(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: NexusBoardWidget(
                    state: _state,
                    selectedCell: _source,
                    legalTargets: _aiThinking || _clock.phase != NexusClockPhase.playing || _matchOver
                        ? const {}
                        : _legalTargets,
                    onCellTap: _tapCell,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 5, 14, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _actionButton(NexusActionKind.deploy, 'DEPLOY', Icons.add_circle_outline)),
                      const SizedBox(width: 7),
                      Expanded(child: _actionButton(NexusActionKind.move, 'MOVE', Icons.open_with_rounded)),
                      const SizedBox(width: 7),
                      Expanded(child: _actionButton(NexusActionKind.strike, 'STRIKE', Icons.bolt_rounded)),
                      const SizedBox(width: 7),
                      Expanded(child: _actionButton(NexusActionKind.fortify, 'FORTIFY', Icons.shield_outlined)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final force in _state.forcesFor(active)) ...[
                        Expanded(child: _forceButton(force)),
                        if (force != _state.forcesFor(active).last) const SizedBox(width: 7),
                      ],
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _state.finished || _matchOver || _clock.phase != NexusClockPhase.playing || _aiThinking || (widget.vsAi && active == NexusPlayer.beta) ? null : () => _apply(NexusAction.wait()),
                          icon: const Icon(Icons.hourglass_empty_rounded, size: 17),
                          label: const Text('WAIT'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            foregroundColor: Palette.muted,
                            side: const BorderSide(color: Palette.line),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _state.finished || _matchOver || _clock.phase != NexusClockPhase.playing || _aiThinking || (widget.vsAi && active == NexusPlayer.beta) ? null : _endTurn,
                          icon: const Icon(Icons.skip_next_rounded, size: 18),
                          label: const Text('END TURN'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Palette.lime,
                            foregroundColor: Palette.ink,
                            minimumSize: const Size(0, 46),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _aiThinking
                        ? 'NEXUS TACTICIAN IS ANALYZING THE BOARD…'
                        : _selectedForce != null
                            ? (_source == null
                                ? 'Select the highlighted source or target for ${_selectedForce!.title}.'
                                : 'Select a highlighted destination for ${_selectedForce!.title}.')
                            : _source == null
                                ? 'Choose an action, then select a highlighted cell.'
                                : 'Choose a highlighted destination for the selected node.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Palette.muted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scorecardPanel() {
    final score = _lastScorecard!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Palette.gold.withValues(alpha: .35)),
      ),
      child: Row(children: [
        const Icon(Icons.gavel_rounded, color: Palette.gold, size: 17),
        const SizedBox(width: 8),
        Expanded(child: Text('ROUND ${_clock.roundNumber} · JUDGES',
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
        Text('${score.alphaTotal.toStringAsFixed(1)} : ${score.betaTotal.toStringAsFixed(1)}',
          style: const TextStyle(color: Palette.gold, fontSize: 12, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  Widget _resultPanel() {
    final winnerLabel =
        _victory?.winner == NexusPlayer.alpha ? 'ALPHA WINS' : 'BETA WINS';
    final title = _draw
        ? 'MATCH DRAW'
        : switch (_victory?.reason) {
            NexusVictoryReason.judgesDecision => '$winnerLabel · JUDGES',
            NexusVictoryReason.surrender => '$winnerLabel · SURRENDER',
            NexusVictoryReason.timeForfeit => '$winnerLabel · TIME FORFEIT',
            NexusVictoryReason.coreCollapse => '$winnerLabel · CORE COLLAPSE',
            NexusVictoryReason.nexusDominance => '$winnerLabel · NEXUS DOMINANCE',
            null => winnerLabel,
          };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Palette.gold.withValues(alpha: .55)),
      ),
      child: Row(children: [
        const Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 20),
        const SizedBox(width: 9),
        Expanded(child: Text(title,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900))),
        Text('${_alphaMatchPoints.toStringAsFixed(1)} : ${_betaMatchPoints.toStringAsFixed(1)}',
          style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  String _formatClock(int seconds) {
    final safe = seconds.clamp(0, 999999);
    final minutes = safe ~/ 60;
    final remainder = safe % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
  }

  Widget _playerPanel({
    required NexusPlayer player,
    required bool active,
    required int relays,
  }) {
    final color = player == NexusPlayer.alpha ? Palette.cyan : Palette.coral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: active ? color.withValues(alpha: .85) : Palette.line,
          width: active ? 1.5 : 1,
        ),
        boxShadow: active
            ? [BoxShadow(color: color.withValues(alpha: .10), blurRadius: 18)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 7, height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Text(player == NexusPlayer.alpha ? 'ALPHA' : (widget.vsAi ? 'NEXUS AI' : 'BETA'),
              style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2)),
            const Spacer(),
            if (active) const Text('ACTIVE', style: TextStyle(color: Palette.lime, fontSize: 8, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.bolt_rounded, color: Palette.gold, size: 15),
            const SizedBox(width: 3),
            Text('${_state.energyFor(player)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(width: 10),
            const Icon(Icons.hexagon_outlined, color: Palette.violet, size: 14),
            const SizedBox(width: 3),
            Text('$relays / 7', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const Spacer(),
            Text('AP ${_state.actionPointsFor(player)}', style: const TextStyle(color: Palette.muted, fontSize: 10)),
            const SizedBox(width: 7),
            Text(_formatClock(_clock.bankFor(player)),
              style: TextStyle(color: active ? Palette.lime : Palette.muted,
                fontSize: 9, fontWeight: FontWeight.w900)),
          ]),
        ],
      ),
    );
  }

  Widget _forceButton(NexusForce force) {
    final selected = _selectedForce == force;
    final available = !_matchOver && _clock.phase == NexusClockPhase.playing &&
        _legalAbilityActions.any((action) => action.force == force);
    final used = _state.usedForces(_state.activePlayer).contains(force);
    final color = switch (force) {
      NexusForce.voidForce => Palette.violet,
      NexusForce.tide => Palette.cyan,
      NexusForce.nova => Palette.gold,
      NexusForce.life => Palette.lime,
      NexusForce.chaos => Palette.coral,
      NexusForce.chronos => Colors.lightBlueAccent,
    };
    final icon = switch (force) {
      NexusForce.voidForce => Icons.blur_on_rounded,
      NexusForce.tide => Icons.water_rounded,
      NexusForce.nova => Icons.flare_rounded,
      NexusForce.life => Icons.spa_rounded,
      NexusForce.chaos => Icons.broken_image_rounded,
      NexusForce.chronos => Icons.history_rounded,
    };
    return Material(
      color: selected ? color.withValues(alpha: .18) : Palette.panel,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: available && !_aiThinking &&
            !(widget.vsAi && _state.activePlayer == NexusPlayer.beta)
            ? () => _chooseForce(force)
            : null,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: selected ? color : Palette.line),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: available ? color : Palette.muted.withValues(alpha: .35)),
            const SizedBox(height: 2),
            Text(used ? '${force.title} · USED' : force.title,
              style: TextStyle(fontSize: 7, fontWeight: FontWeight.w900,
                color: available ? Colors.white : Palette.muted.withValues(alpha: .4))),
          ]),
        ),
      ),
    );
  }

  Widget _actionButton(NexusActionKind kind, String label, IconData icon) {
    final selected = _action == kind;
    final enabled = !_matchOver && _clock.phase == NexusClockPhase.playing &&
        _legalActions.any((action) => action.kind == kind);
    final color = kind == NexusActionKind.strike
        ? Palette.coral
        : kind == NexusActionKind.fortify
            ? Palette.gold
            : Palette.cyan;
    return Material(
      color: selected ? color.withValues(alpha: .16) : Palette.panel,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled && !_aiThinking && !(widget.vsAi && _state.activePlayer == NexusPlayer.beta) ? () => _chooseAction(kind) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 55,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : Palette.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: enabled ? color : Palette.muted.withValues(alpha: .35)),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(
                fontSize: 8, fontWeight: FontWeight.w900,
                letterSpacing: .45,
                color: enabled ? Colors.white : Palette.muted.withValues(alpha: .4),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
