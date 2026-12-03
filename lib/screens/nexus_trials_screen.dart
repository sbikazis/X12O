import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../accessibility_preferences.dart';
import '../game/nexus/nexus_engine.dart';
import '../game/nexus/nexus_abilities.dart';
import '../game/nexus/nexus_state.dart';
import '../game/nexus/nexus_trials.dart';
import '../game/nexus/nexus_types.dart';
import '../widgets/nexus_board_widget.dart';
import 'nexus_tutorial_screen.dart';

class NexusTrialsScreen extends StatefulWidget {
  const NexusTrialsScreen({super.key});

  @override
  State<NexusTrialsScreen> createState() => _NexusTrialsScreenState();
}

class _NexusTrialsScreenState extends State<NexusTrialsScreen> {
  static const _progressKey = 'nexus_trials_progress_v1';

  NexusTrialsProgress _progress = NexusTrialsProgress();
  NexusTrial? _activeTrial;
  NexusState? _state;
  NexusActionKind? _selectedAction;
  NexusForce? _selectedForce;
  HexCoord? _source;
  bool _loading = true;
  bool _hintVisible = false;
  bool _solved = false;
  int _attempts = 0;
  int _solutionStep = 0;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _progress = NexusTrialsProgress({
          for (final entry in decoded.entries)
            entry.key: (entry.value as num).toInt(),
        });
      } catch (_) {
        _progress = NexusTrialsProgress();
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(_progress.bestStars));
  }

  void _startTrial(NexusTrial trial) {
    setState(() {
      _activeTrial = trial;
      _state = trial.initialState();
      _selectedAction = trial.isForceTrial ? null : trial.solution.first.kind;
      _selectedForce = trial.isForceTrial ? trial.abilitySolution.first.force : null;
      _source = null;
      _hintVisible = false;
      _solved = false;
      _attempts = 0;
      _solutionStep = 0;
      _feedback = null;
    });
  }

  void _resetTrial() {
    final trial = _activeTrial;
    if (trial == null) return;
    setState(() {
      _state = trial.initialState();
      _selectedAction = trial.isForceTrial ? null : trial.solution.first.kind;
      _selectedForce = trial.isForceTrial ? trial.abilitySolution.first.force : null;
      _source = null;
      _solved = false;
      _solutionStep = 0;
      // A reset restores the board, not the player's attempt or hint history.
      _feedback = 'BOARD RESTORED · FIND THE LINE';
    });
  }

  List<NexusAction> get _actions {
    final state = _state;
    final kind = _selectedAction;
    if (state == null || kind == null || _solved) return const [];
    return NexusEngine.legalActions(state)
        .where((action) => action.kind == kind)
        .toList(growable: false);
  }

  List<NexusAbilityAction> get _abilityActions {
    final state = _state;
    final force = _selectedForce;
    if (state == null || force == null || _solved) return const [];
    return NexusAbilityEngine.legalActions(state)
        .where((action) => action.force == force)
        .toList(growable: false);
  }

  Set<HexCoord> get _legalTargets {
    if (_selectedForce != null) {
      final actions = _abilityActions;
      final needsSource = _selectedForce == NexusForce.voidForce ||
          _selectedForce == NexusForce.tide ||
          _selectedForce == NexusForce.chronos;
      if (needsSource && _source == null) {
        return actions.map((action) => action.source).whereType<HexCoord>().toSet();
      }
      return actions
          .where((action) => !needsSource || action.source == _source)
          .map((action) => action.target).toSet();
    }
    final actions = _actions;
    if (_selectedAction == NexusActionKind.move ||
        _selectedAction == NexusActionKind.strike) {
      if (_source == null) {
        return actions.map((action) => action.source).whereType<HexCoord>().toSet();
      }
      return actions
          .where((action) => action.source == _source)
          .map((action) => action.target)
          .whereType<HexCoord>()
          .toSet();
    }
    return actions.map((action) => action.target).whereType<HexCoord>().toSet();
  }

  void _tapCell(HexCoord cell) {
    final state = _state;
    final trial = _activeTrial;
    if (state == null || trial == null || _solved) return;

    if (_selectedForce != null) {
      final candidates = _abilityActions;
      final needsSource = _selectedForce == NexusForce.voidForce ||
          _selectedForce == NexusForce.tide ||
          _selectedForce == NexusForce.chronos;
      if (needsSource && _source == null) {
        if (candidates.any((action) => action.source == cell)) {
          setState(() {
            _source = cell;
            _feedback = 'FORCE SOURCE LOCKED · SELECT TARGET';
          });
        } else {
          setState(() => _feedback = 'SELECT A HIGHLIGHTED FORCE SOURCE');
        }
        return;
      }
      final chosen = candidates.where((candidate) =>
          (!needsSource || candidate.source == _source) &&
          candidate.target == cell).firstOrNull;
      if (chosen == null) {
        if (needsSource && candidates.any((candidate) => candidate.source == cell)) {
          setState(() => _source = cell);
        } else {
          setState(() => _feedback = 'THAT CELL IS NOT A LEGAL FORCE TARGET');
        }
        return;
      }
      _attempts++;
      final next = NexusAbilityEngine.apply(state, chosen);
      if (!trial.isComplete(next)) {
        setState(() {
          _state = trial.initialState();
          _source = null;
          _feedback = 'FORCE EFFECT DID NOT SECURE THE OBJECTIVE · RETRY';
        });
        return;
      }
      setState(() {
        _state = next;
        _source = null;
        _solved = true;
        _feedback = 'FORCE MASTERY CONFIRMED · TRIAL CLEARED';
      });
      X12OAccessibilityPreferences.playTap();
      _recordClear(trial);
      return;
    }

    final candidates = _actions;
    final isSourceAction = _selectedAction == NexusActionKind.move ||
        _selectedAction == NexusActionKind.strike;
    if (isSourceAction && _source == null) {
      if (candidates.any((action) => action.source == cell)) {
        setState(() {
          _source = cell;
          _feedback = 'SOURCE LOCKED · SELECT YOUR TARGET';
        });
      } else {
        setState(() => _feedback = 'SELECT A HIGHLIGHTED CONNECTED NODE');
      }
      return;
    }

    final action = candidates.where((candidate) =>
        (!isSourceAction || candidate.source == _source) &&
        candidate.target == cell).firstOrNull;
    if (action == null) {
      if (isSourceAction && candidates.any((candidate) => candidate.source == cell)) {
        setState(() => _source = cell);
      } else {
        setState(() => _feedback = 'THAT CELL IS NOT A LEGAL TARGET');
      }
      return;
    }

    _attempts++;
    final next = NexusEngine.apply(state, action);
    final complete = trial.isComplete(next);
    final expected = trial.solution[_solutionStep];
    final matchesExpected = action.kind == expected.kind &&
        action.source == expected.source &&
        action.target == expected.target;
    if (!complete && matchesExpected && _solutionStep + 1 < trial.solution.length) {
      setState(() {
        _state = next;
        _source = null;
        _solutionStep++;
        _selectedAction = trial.solution[_solutionStep].kind;
        _feedback = 'SEQUENCE CONFIRMED · EXECUTE THE NEXT STEP';
      });
      X12OAccessibilityPreferences.playTap();
      return;
    }
    if (!complete) {
      setState(() {
        _state = trial.initialState();
        _source = null;
        _solutionStep = 0;
        _selectedAction = trial.isForceTrial ? null : trial.solution.first.kind;
        _selectedForce = trial.isForceTrial ? trial.abilitySolution.first.force : null;
        _feedback = 'OBJECTIVE NOT SECURED · REASSESS THE BOARD';
      });
      return;
    }
    setState(() {
      _state = next;
      _source = null;
      _solved = true;
      _feedback = 'TRIAL CLEARED · NETWORK OBJECTIVE CONFIRMED';
    });
    X12OAccessibilityPreferences.playTap();
    _recordClear(trial);
  }

  Future<void> _recordClear(NexusTrial trial) async {
    final stars = trial.starsFor(actionsUsed: _attempts, hintUsed: _hintVisible);
    _progress = _progress.record(trial.id, stars);
    await _saveProgress();
    if (mounted) setState(() {});
  }

  void _nextTrial() {
    final current = _activeTrial;
    if (current == null) return;
    final index = NexusTrial.all.indexWhere((trial) => trial.id == current.id);
    final next = index + 1 < NexusTrial.all.length
        ? NexusTrial.all[index + 1]
        : null;
    if (next != null && _progress.isUnlocked(next)) {
      _startTrial(next);
    } else {
      setState(() {
        _activeTrial = null;
        _state = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final trial = _activeTrial;
    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (trial != null) {
              setState(() {
                _activeTrial = null;
                _state = null;
              });
            } else {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          trial == null ? 'NEXUS TRIALS' : 'FIELD OPERATION',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Field guide',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const NexusTutorialScreen()),
            ),
            icon: const Icon(Icons.menu_book_rounded, color: Palette.violet),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Palette.cyan))
            : trial == null
                ? _catalogue()
                : _trialBoard(trial),
      ),
    );
  }

  Widget _catalogue() {
    final total = NexusTrial.all.length;
    final completed = _progress.completedCount;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF182A42), Color(0xFF17152E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Palette.violet.withValues(alpha: .35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: Palette.cyan, size: 17),
                  const SizedBox(width: 8),
                  Text('TACTICAL SIMULATION DIVISION',
                    style: TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                ],
              ),
              const SizedBox(height: 13),
              const Text('PROVE YOUR\nCOMMAND OF THE NEXUS.',
                style: TextStyle(fontSize: 27, height: 1.04, fontWeight: FontWeight.w900, letterSpacing: -.7)),
              const SizedBox(height: 9),
              const Text('Eleven authored operations. Master all six cosmic forces through real-engine tactical puzzles.',
                style: TextStyle(color: Palette.muted, fontSize: 12, height: 1.55)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: _metric('$completed / $total', 'OPERATIONS CLEARED')),
                  Expanded(child: _metric('${_progress.totalStars} / ${total * 3}', 'MASTERY STARS')),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : completed / total,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: .08),
                  color: Palette.cyan,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        for (final tier in NexusTrialTier.values) ...[
          Row(
            children: [
              Expanded(child: Text(tier.title,
                style: const TextStyle(color: Palette.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.7))),
              Expanded(child: Text(tier.subtitle, textAlign: TextAlign.right,
                style: const TextStyle(color: Palette.muted, fontSize: 9))),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in NexusTrial.all.where((trial) => trial.tier == tier))
            _trialTile(item),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _metric(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
    ],
  );

  Widget _trialTile(NexusTrial trial) {
    final unlocked = _progress.isUnlocked(trial);
    final stars = _progress.starsFor(trial.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: unlocked ? () => _startTrial(trial) : null,
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: unlocked ? Palette.line : Palette.line.withValues(alpha: .45)),
            ),
            child: Row(
              children: [
                Container(
                  width: 43, height: 43,
                  decoration: BoxDecoration(
                    color: (unlocked ? Palette.violet : Palette.muted).withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    !unlocked ? Icons.lock_rounded : stars > 0 ? Icons.verified_rounded : Icons.hexagon_rounded,
                    color: unlocked ? Palette.violet : Palette.muted,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trial.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(trial.brief, style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.4)),
                      const SizedBox(height: 7),
                      Row(children: List.generate(3, (index) => Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: Icon(Icons.star_rounded, size: 13,
                          color: index < stars ? Palette.gold : Palette.line),
                      ))),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(unlocked ? Icons.arrow_forward_ios_rounded : Icons.lock_outline_rounded,
                  size: 13, color: Palette.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _trialBoard(NexusTrial trial) {
    final state = _state!;
    final kinds = NexusEngine.legalActions(state)
        .map((action) => action.kind)
        .where((kind) => kind != NexusActionKind.wait)
        .toSet()
        .toList();
    final completeStars = _progress.starsFor(trial.id);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(trial.tier.title, style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                  const Spacer(),
                  Text('ATTEMPT ${_attempts + 1}', style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 5),
              Text(trial.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.5)),
              const SizedBox(height: 4),
              Text(trial.brief, style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.45)),
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Palette.cyan.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Palette.cyan.withValues(alpha: .24)),
                ),
                child: Text(trial.objectiveText,
                  style: const TextStyle(color: Palette.cyan, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
              if (_hintVisible) ...[
                const SizedBox(height: 8),
                Text('INTEL: ${trial.hint}',
                  style: const TextStyle(color: Palette.gold, fontSize: 10, height: 1.45)),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: NexusBoardWidget(
                  state: state,
                  selectedCell: _source,
                  legalTargets: _legalTargets,
                  onCellTap: _tapCell,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Column(
            children: [
              if (_feedback != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text(_feedback!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _solved ? Palette.lime : Palette.muted,
                      fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .7,
                    )),
                ),
              if (_solved)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: Palette.lime.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Palette.lime.withValues(alpha: .3)),
                  ),
                  child: Column(
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (index) =>
                        Icon(Icons.star_rounded, color: index < trial.starsFor(actionsUsed: _attempts, hintUsed: _hintVisible) ? Palette.gold : Palette.line, size: 20))),
                      const SizedBox(height: 5),
                      Text(trial.debrief, textAlign: TextAlign.center,
                        style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.45)),
                    ],
                  ),
                ),
              if (!_solved)
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => setState(() => _hintVisible = true),
                      icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
                      label: const Text('HINT'),
                      style: TextButton.styleFrom(foregroundColor: Palette.gold),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _resetTrial,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('RESET'),
                      style: TextButton.styleFrom(foregroundColor: Palette.muted),
                    ),
                  ],
                ),
              if (!_solved && trial.isForceTrial)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('FORCE PROTOCOL · ${trial.abilitySolution.first.force.title} / ${trial.abilitySolution.first.force.abilityName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Palette.violet, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                ),
              if (!_solved && !trial.isForceTrial)
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final kind in kinds)
                      ChoiceChip(
                        selected: _selectedAction == kind,
                        label: Text(kind.name.toUpperCase()),
                        onSelected: (_) => setState(() {
                          _selectedAction = kind;
                          _source = null;
                        }),
                        selectedColor: Palette.cyan.withValues(alpha: .18),
                        backgroundColor: Palette.panel,
                        labelStyle: TextStyle(
                          color: _selectedAction == kind ? Palette.cyan : Palette.muted,
                          fontSize: 9, fontWeight: FontWeight.w900,
                        ),
                        side: BorderSide(color: _selectedAction == kind ? Palette.cyan : Palette.line),
                      ),
                  ],
                ),
              if (_solved)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _nextTrial,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(completeStars > 0 && _progress.isUnlocked(
                      NexusTrial.all.firstWhere((item) => item.id == trial.id)) &&
                      NexusTrial.all.indexWhere((item) => item.id == trial.id) == NexusTrial.all.length - 1
                        ? 'RETURN TO OPERATIONS' : 'NEXT OPERATION'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
