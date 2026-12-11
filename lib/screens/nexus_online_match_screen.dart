import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../accessibility_preferences.dart';
import '../game/nexus/nexus_abilities.dart';
import '../game/nexus/nexus_engine.dart';
import '../game/nexus/nexus_state.dart';
import '../game/nexus/nexus_types.dart';
import '../online/nexus_online_client.dart';
import '../widgets/nexus_board_widget.dart';
import 'nexus_tutorial_screen.dart';
import 'nexus_replay_screen.dart';

class NexusOnlineMatchScreen extends StatefulWidget {
  const NexusOnlineMatchScreen({
    super.key,
    required this.session,
    this.connectionBuilder,
    this.replayLoader,
  });
  final NexusOnlineSession session;
  final NexusOnlineConnection Function(NexusOnlineSession)? connectionBuilder;
  final Future<NexusReplayData> Function(String matchId)? replayLoader;

  @override
  State<NexusOnlineMatchScreen> createState() => _NexusOnlineMatchScreenState();
}

class _NexusOnlineMatchScreenState extends State<NexusOnlineMatchScreen> {
  late NexusState _state;
  NexusOnlineConnection? _connection;
  StreamSubscription<Map<String, dynamic>>? _subscription;
  Map<String, dynamic> _clock = const {};
  DateTime _clockReceivedAt = DateTime.now();
  Timer? _ticker;
  bool _connecting = true;
  bool _rivalConnected = true;
  String? _connectionError;
  NexusActionKind _actionKind = NexusActionKind.deploy;
  NexusForce? _selectedForce;
  HexCoord? _source;
  bool _draw = false;
  int _revision = 0;
  Map<String, String> _playerNames = const {'A': 'ALPHA', 'B': 'BETA'};

  NexusPlayer get _mySeat =>
      widget.session.seat == 'A' ? NexusPlayer.alpha : NexusPlayer.beta;
  NexusPlayer get _rival => _mySeat.opponent;
  bool get _myTurn => !_state.finished && _state.activePlayer == _mySeat &&
      (_clock.isEmpty || _clock['status'] == 'playing');

  @override
  void initState() {
    super.initState();
    _revision = (widget.session.state['revision'] as num?)?.toInt() ?? 0;
    _playerNames = _readPlayerNames(widget.session.state);
    _state = _parseState(widget.session.state, const {});
    _connect();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _subscription?.cancel();
    _connection?.close();
    super.dispose();
  }

  NexusPlayer _player(String value) =>
      value == 'A' ? NexusPlayer.alpha : NexusPlayer.beta;

  Map<String, String> _readPlayerNames(Map<String, dynamic> json) {
    final players = Map<String, dynamic>.from(json['players'] as Map? ?? const {});
    return {
      'A': (players['A'] is Map ? (players['A'] as Map)['name'] : null) as String? ?? 'ALPHA',
      'B': (players['B'] is Map ? (players['B'] as Map)['name'] : null) as String? ?? 'BETA',
    };
  }

  NexusForce _force(String value) => NexusForce.values.firstWhere(
    (force) => force.title == value,
  );

  HexCoord? _coord(dynamic value) {
    if (value is! List || value.length != 2) {
      return null;
    }
    return HexCoord((value[0] as num).toInt(), (value[1] as num).toInt());
  }

  NexusState _parseState(Map<String, dynamic> json, Map<String, dynamic> clock) {
    final nodes = <HexCoord, NexusNode>{};
    for (final raw in (json['nodes'] as List? ?? const [])) {
      final node = Map<String, dynamic>.from(raw as Map);
      final position = _coord(node['position']);
      if (position == null) continue;
      nodes[position] = NexusNode(
        id: node['id'] as String,
        owner: _player(node['owner'] as String),
        position: position,
        shielded: node['shielded'] == true,
        overcharged: node['overcharged'] == true,
      );
    }
    Map<NexusPlayer, int> ints(String key) {
      final raw = Map<String, dynamic>.from(json[key] as Map? ?? const {});
      return {
        NexusPlayer.alpha: (raw['A'] as num?)?.toInt() ?? 0,
        NexusPlayer.beta: (raw['B'] as num?)?.toInt() ?? 0,
      };
    }
    Map<NexusPlayer, Set<NexusForce>> forceSets(String key) {
      final raw = Map<String, dynamic>.from(json[key] as Map? ?? const {});
      return {
        for (final player in NexusPlayer.values)
          player: ((raw[player.shortCode] as List?) ?? const [])
              .map((value) => _force(value as String)).toSet(),
      };
    }
    final lastForceTurnRaw = Map<String, dynamic>.from(
      json['lastForceTurn'] as Map? ?? const {},
    );
    final abilityTurns = <NexusPlayer, Map<NexusForce, int>>{};
    for (final player in NexusPlayer.values) {
      final raw = Map<String, dynamic>.from(
        lastForceTurnRaw[player.shortCode] as Map? ?? const {},
      );
      abilityTurns[player] = {
        for (final entry in raw.entries)
          _force(entry.key): (entry.value as num).toInt(),
      };
    }
    final tideLinks = ((json['tideLinks'] as List?) ?? const []).map((raw) {
      final link = Map<String, dynamic>.from(raw as Map);
      return NexusTideLink(
        owner: _player(link['owner'] as String),
        nodeId: link['nodeId'] as String,
        connectedNodeId: link['connectedNodeId'] as String?,
        connectsToAnchor: link['connectsToAnchor'] == true,
      );
    }).toList();
    final move = json['lastMove'] is Map
        ? Map<String, dynamic>.from(json['lastMove'] as Map)
        : null;
    final destruction = json['lastDestruction'] is Map
        ? Map<String, dynamic>.from(json['lastDestruction'] as Map)
        : null;
    final round = (clock['round'] as num?)?.toInt() ?? 1;
    final winnerValue = json['winner'];
    return NexusState(
      nodes: nodes,
      energy: ints('energy'),
      actionPoints: ints('ap'),
      completedTurns: ints('completedTurns'),
      activePlayer: _player(json['active'] as String? ?? 'A'),
      turnNumber: (json['turnNumber'] as num?)?.toInt() ?? 1,
      nextNodeSequence: (json['nextNodeSequence'] as num?)?.toInt() ?? 3,
      finished: json['status'] == 'finished',
      winner: winnerValue == 'A' || winnerValue == 'B'
          ? _player(winnerValue as String)
          : null,
      roundNumber: round,
      endlessMode: json['endless'] == true,
      selectedForces: forceSets('forces'),
      usedAbilities: forceSets('usedForces'),
      abilityLastUsedTurn: abilityTurns,
      tideLinks: tideLinks,
      suppressedRelays: ((json['suppressedRelays'] as List?) ?? const [])
          .map(_coord).whereType<HexCoord>().toSet(),
      crownWardsUsed: ((json['crownWardsUsed'] as List?) ?? const [])
          .map(_coord).whereType<HexCoord>().toSet(),
      lastMove: move == null ? null : NexusMoveRecord(
        owner: _player(move['owner'] as String),
        nodeId: move['nodeId'] as String,
        from: _coord(move['from'])!,
        to: _coord(move['to'])!,
        turnNumber: (move['turnNumber'] as num).toInt(),
      ),
      lastDestruction: destruction == null ? null : NexusDestructionRecord(
        owner: _player(destruction['owner'] as String),
        nodeId: destruction['nodeId'] as String,
        position: _coord(destruction['position'])!,
        destroyedBy: _player(destruction['destroyedBy'] as String),
        turnNumber: (destruction['turnNumber'] as num).toInt(),
      ),
    );
  }

  Future<void> _connect() async {
    await _subscription?.cancel();
    if (mounted) {
      setState(() { _connecting = true; _connectionError = null; });
    }
    try {
      await _connection?.close();
      _connection = widget.connectionBuilder?.call(widget.session) ?? widget.session.connect();
      _subscription = _connection!.messages.listen(
        _onMessage,
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _connecting = false;
              _connectionError = 'Connection interrupted. Reconnect to resync.';
            });
          }
        },
        onDone: () {
          if (mounted && !_state.finished) {
            setState(() {
              _connecting = false;
              _connectionError = 'Connection lost. Reconnect to continue.';
            });
          }
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _connectionError = 'Could not connect to the NEXUS server.';
        });
      }
    }
  }

  void _onMessage(Map<String, dynamic> message) {
    final rivalPresence = nexusPresenceForSeat(message, _rival.shortCode);
    if (rivalPresence != null) {
      if (mounted) setState(() => _rivalConnected = rivalPresence);
      return;
    }
    if (message['type'] == 'state' && message['state'] is Map) {
      final clock = message['clock'] is Map
          ? Map<String, dynamic>.from(message['clock'] as Map)
          : _clock;
      final next = _parseState(
        Map<String, dynamic>.from(message['state'] as Map),
        clock,
      );
      final incomingRevision =
          ((message['state'] as Map)['revision'] as num?)?.toInt() ?? _revision;
      final hasNewAction = incomingRevision > _revision;
      if (mounted) {
        setState(() {
          _state = next;
          _playerNames = _readPlayerNames(Map<String, dynamic>.from(message['state'] as Map));
          _revision = incomingRevision;
          _clock = clock;
          _clockReceivedAt = DateTime.now();
          _connecting = false;
          _connectionError = null;
          _source = null;
          _selectedForce = null;
          if (next.winner == null && next.finished) {
            _draw = true;
          }
        });
        if (hasNewAction) X12OAccessibilityPreferences.playTap();
      }
    } else if (message['type'] == 'error' && mounted) {
      final code = message['code'] as String? ?? 'INVALID_COMMAND';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(code)), backgroundColor: Palette.coral),
      );
    }
  }

  String _friendlyError(String code) => switch (code) {
    'NOT_YOUR_TURN' => 'It is your rival’s turn.',
    'STALE_COMMAND' => 'The board changed. Your game has resynced.',
    'NOT_ENOUGH_ENERGY' => 'Not enough Energy.',
    'NO_ACTION_POINTS' => 'No Action Points remain.',
    'INVALID_DEPLOY_TARGET' || 'DEPLOY_OUT_OF_NETWORK' => 'That deployment is outside your network.',
    'INVALID_MOVE_TARGET' || 'MOVE_REQUIRES_CONNECTED_NODE' => 'That move is not legal.',
    'INVALID_STRIKE_TARGET' || 'STRIKE_REQUIRES_CONNECTED_NODE' => 'That strike is not legal.',
    'FORCE_UNAVAILABLE' => 'That force is unavailable this round.',
    _ => 'The server rejected that command: $code',
  };

  List<NexusAction> get _legalActions => NexusEngine.legalActions(_state);
  List<NexusAbilityAction> get _legalAbilities => NexusAbilityEngine.legalActions(_state);

  Set<HexCoord> get _legalTargets {
    if (!_myTurn) {
      return const {};
    }
    if (_selectedForce != null) {
      final choices = _legalAbilities.where((action) => action.force == _selectedForce);
      if (choices.any((action) => action.source != null) && _source == null) {
        return choices.map((action) => action.source).whereType<HexCoord>().toSet();
      }
      return choices.where((action) => _source == null || action.source == _source)
          .map((action) => action.target).toSet();
    }
    final choices = _legalActions.where((action) => action.kind == _actionKind);
    if (_actionKind == NexusActionKind.move || _actionKind == NexusActionKind.strike) {
      if (_source == null) {
        return choices.map((action) => action.source).whereType<HexCoord>().toSet();
      }
      return choices.where((action) => action.source == _source)
          .map((action) => action.target).whereType<HexCoord>().toSet();
    }
    return choices.map((action) => action.target).whereType<HexCoord>().toSet();
  }

  void _tapCell(HexCoord cell) {
    if (!_myTurn || _connecting || _connectionError != null) {
      return;
    }
    if (_selectedForce != null) {
      final choices = _legalAbilities.where((action) => action.force == _selectedForce);
      final needsSource = choices.any((action) => action.source != null);
      if (needsSource && _source == null) {
        if (choices.any((action) => action.source == cell)) {
          setState(() => _source = cell);
        }
        return;
      }
      final action = choices.where((item) =>
        (_source == null || item.source == _source) && item.target == cell,
      ).firstOrNull;
      if (action == null) {
        return;
      }
      _connection!.sendAbility(
        revision: _revision,
        ability: {
          'force': action.force.title,
          if (action.source != null) 'source': [action.source!.q, action.source!.r],
          'target': [action.target.q, action.target.r],
        },
      );
      setState(() { _selectedForce = null; _source = null; });
      return;
    }

    final choices = _legalActions.where((action) => action.kind == _actionKind);
    if (_actionKind == NexusActionKind.move || _actionKind == NexusActionKind.strike) {
      if (_source == null) {
        if (choices.any((action) => action.source == cell)) {
          setState(() => _source = cell);
        }
        return;
      }
      final action = choices.where((item) => item.source == _source && item.target == cell).firstOrNull;
      if (action == null) {
        if (choices.any((item) => item.source == cell)) {
          setState(() => _source = cell);
        }
        return;
      }
      _sendBaseAction(action);
      return;
    }
    final action = choices.where((item) => item.target == cell).firstOrNull;
    if (action != null) {
      _sendBaseAction(action);
    }
  }

  void _sendBaseAction(NexusAction action) {
    _connection!.sendAction(revision: _revision, action: {
      'type': action.kind.name,
      if (action.source != null) 'source': [action.source!.q, action.source!.r],
      if (action.target != null) 'target': [action.target!.q, action.target!.r],
    });
    setState(() => _source = null);
  }

  void _wait() {
    if (!_myTurn || _connecting || _connectionError != null) {
      return;
    }
    _connection!.sendAction(revision: _revision, action: {'type': 'wait'});
    setState(() => _source = null);
  }

  Future<void> _openReplay() async {
    final matchId = widget.session.matchId;
    if (matchId == null || matchId.isEmpty) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => NexusReplayScreen(
        matchId: matchId,
        replayLoader: widget.replayLoader,
      ),
    ));
  }

  Future<void> _surrender() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.panel,
        title: const Text('SURRENDER THIS RIFT?'),
        content: const Text('Your rival will be declared the winner.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('KEEP PLAYING')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('SURRENDER')),
        ],
      ),
    );
    if (confirm == true && mounted && !_state.finished) {
      _connection!.surrender(revision: _revision);
    }
  }

  int _remaining(String key) {
    final value = (_clock[key] as num?)?.toInt() ?? 0;
    if (_clock['status'] != 'playing' && _clock['status'] != 'break') {
      return value;
    }
    final elapsed = DateTime.now().difference(_clockReceivedAt).inMilliseconds;
    return math.max(0, value - elapsed);
  }

  int _actionRemaining() {
    if (_clock['status'] != 'playing') {
      return 0;
    }
    final deadline = (_clock['actionDeadlineAt'] as num?)?.toInt();
    final lastTick = (_clock['lastTickAt'] as num?)?.toInt();
    if (deadline == null || lastTick == null) {
      return 25000;
    }
    final elapsed = DateTime.now().difference(_clockReceivedAt).inMilliseconds;
    return math.max(0, deadline - lastTick - elapsed);
  }

  String _timeLabel(int ms) {
    final seconds = (ms / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final activeBank = Map<String, dynamic>.from(_clock['banksMs'] as Map? ?? const {});
    final myName = _playerNames[_mySeat.shortCode] ?? _mySeat.shortCode;
    final rivalName = _playerNames[_rival.shortCode] ?? _rival.shortCode;
    final activeSeat = _state.activePlayer.shortCode;
    final scorecards = (_clock['scorecards'] as List? ?? const [])
        .whereType<Map>().toList();
    final totals = Map<String, dynamic>.from(_clock['totals'] as Map? ?? const {});
    final roundRemaining = _remaining('roundRemainingMs');
    final bankRemaining = math.max(0, ((activeBank[activeSeat] as num?)?.toInt() ?? 0) -
      (_clock['status'] == 'playing' ? DateTime.now().difference(_clockReceivedAt).inMilliseconds : 0));
    final sudden = _clock['suddenConvergence'] is Map
        ? Map<String, dynamic>.from(_clock['suddenConvergence'] as Map)
        : const <String, dynamic>{};
    final suddenRemaining = math.max(0,
      ((sudden['remainingMs'] as num?)?.toInt() ?? 0) -
      (_clock['status'] == 'playing' && sudden['result'] == null
          ? DateTime.now().difference(_clockReceivedAt).inMilliseconds : 0));
    final inSudden = sudden.isNotEmpty && sudden['result'] == null;
    final roundLabel = inSudden
        ? 'SUDDEN CONVERGENCE · ${_timeLabel(suddenRemaining)}'
        : _clock['status'] == 'break'
            ? 'ROUND BREAK · ${_timeLabel(_remaining('breakRemainingMs'))}'
            : _clock['rounds'] == 0
                ? 'ENDLESS CONVERGENCE'
                : 'ROUND ${_clock['round'] ?? 1} · ${_timeLabel(roundRemaining)}';
    final status = _state.finished
        ? (_draw || _state.winner == null) ? 'MATCH DRAW' : _state.winner == _mySeat ? 'YOU WIN' : 'RIVAL WINS'
        : _clock['status'] == 'break'
            ? 'ROUND BREAK'
            : _myTurn ? 'YOUR TURN' : 'RIVAL TURN';

    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('NEXUS ONLINE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          Text('ROOM ${widget.session.roomCode}', style: const TextStyle(fontSize: 8, color: Palette.muted, letterSpacing: 1.5)),
        ]),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const NexusTutorialScreen(),
            )),
            tooltip: 'How to play',
            icon: const Icon(Icons.school_outlined, size: 19),
          ),
          IconButton(onPressed: _surrender, tooltip: 'Surrender', icon: const Icon(Icons.flag_rounded, color: Palette.coral)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(children: [
              Expanded(child: _playerCard(myName, _mySeat, _myTurn)),
              const SizedBox(width: 8),
              Expanded(child: _playerCard(rivalName, _rival, !_myTurn && !_state.finished, connected: _rivalConnected)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: Row(children: [
              Expanded(child: Text(roundLabel, style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
              if (_myTurn) ...[
                Text('ACTION ${_timeLabel(_actionRemaining())}', style: const TextStyle(color: Palette.coral, fontSize: 9, fontWeight: FontWeight.w900)),
                const SizedBox(width: 7),
              ],
              if (!inSudden) Text('BANK ${_timeLabel(bankRemaining)}', style: const TextStyle(color: Palette.cyan, fontSize: 10, fontWeight: FontWeight.w900)),
            ]),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: .94,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: NexusBoardWidget(
                    state: _state,
                    onCellTap: _tapCell,
                    selectedCell: _source,
                    legalTargets: _legalTargets,
                  ),
                ),
              ),
            ),
          ),
          if (_connectionError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(children: [
                Expanded(child: Text(_connectionError!, style: const TextStyle(color: Palette.coral, fontSize: 10))),
                TextButton(onPressed: _connect, child: const Text('RECONNECT')),
              ]),
            ),
          if (_connecting)
            const Padding(padding: EdgeInsets.all(6), child: LinearProgressIndicator(color: Palette.cyan)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 3, 12, 10),
            child: Column(children: [
              Row(children: [
                Expanded(child: Text(status, style: TextStyle(color: _state.finished ? Palette.gold : _myTurn ? Palette.lime : Palette.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
                Text('ENERGY ${_state.energyFor(_mySeat)}  ·  AP ${_state.actionPointsFor(_mySeat)}', style: const TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 8),
              if (_myTurn && !_state.finished) ...[
                Row(children: [
                  Expanded(child: DropdownButtonFormField<NexusActionKind>(
                    value: _actionKind,
                    isDense: true,
                    dropdownColor: Palette.panel,
                    decoration: const InputDecoration(labelText: 'ACTION', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 7)),
                    items: const [
                      DropdownMenuItem(value: NexusActionKind.deploy, child: Text('DEPLOY')),
                      DropdownMenuItem(value: NexusActionKind.move, child: Text('MOVE')),
                      DropdownMenuItem(value: NexusActionKind.strike, child: Text('STRIKE')),
                      DropdownMenuItem(value: NexusActionKind.fortify, child: Text('FORTIFY')),
                    ],
                    onChanged: (value) => setState(() { _actionKind = value ?? NexusActionKind.deploy; _source = null; _selectedForce = null; }),
                  )),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: _wait, child: const Text('WAIT')),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: _state.forcesFor(_mySeat).map((force) {
                  final ready = _legalAbilities.any((action) => action.force == force);
                  return ActionChip(
                    label: Text(force.title, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
                    onPressed: ready ? () => setState(() { _selectedForce = _selectedForce == force ? null : force; _source = null; }) : null,
                    backgroundColor: _selectedForce == force ? Palette.violet : Palette.panel,
                    side: BorderSide(color: _selectedForce == force ? Palette.violet : Palette.line),
                  );
                }).toList()),
                if (_selectedForce != null)
                  const Padding(padding: EdgeInsets.only(top: 4), child: Text('SELECT A HIGHLIGHTED SOURCE OR TARGET ON THE BOARD', style: TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w900))),
              ],
              if (_state.finished)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Palette.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Palette.gold.withValues(alpha: .3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('RESULT: ${_playerNames[_state.winner?.shortCode] ?? 'DRAW'}  ·  ${scorecards.length} ROUNDS${sudden.isNotEmpty ? ' · SUDDEN CONVERGENCE' : ''}',
                        style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)),
                      if (scorecards.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text('JUDGES TOTAL  ${(totals['A'] as num? ?? 0).toStringAsFixed(1)} : ${(totals['B'] as num? ?? 0).toStringAsFixed(1)}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: scorecards.map((raw) {
                            final card = Map<String, dynamic>.from(raw);
                            final scores = Map<String, dynamic>.from(card['scores'] as Map? ?? const {});
                            return Text('R${card['round']}: ${(scores['A'] as num? ?? 0).toStringAsFixed(1)}–${(scores['B'] as num? ?? 0).toStringAsFixed(1)}',
                              style: const TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w800));
                          }).toList(),
                        ),
                      ],
                      if (widget.session.matchId != null && widget.session.matchId!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openReplay,
                            icon: const Icon(Icons.movie_outlined),
                            label: const Text('VIEW MATCH REPLAY'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _playerCard(String name, NexusPlayer player, bool active, {bool connected = true}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: Palette.panel,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: active ? (player == NexusPlayer.alpha ? Palette.cyan : Palette.coral) : Palette.line),
    ),
    child: Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(
        color: connected
            ? (player == NexusPlayer.alpha ? Palette.cyan : Palette.coral)
            : Palette.coral,
        shape: BoxShape.circle,
      )),
      if (!connected) ...[
        const SizedBox(width: 5),
        const Text('OFFLINE', style: TextStyle(color: Palette.coral, fontSize: 7, fontWeight: FontWeight.w900)),
      ],
      const SizedBox(width: 7),
      Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
      if (active) const Icon(Icons.bolt_rounded, size: 13, color: Palette.gold),
    ]),
  );
}
