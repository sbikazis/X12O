import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web_socket_channel/io.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../online/online_match_client.dart';
import '../game/arena_abilities.dart';
import 'rules_screen.dart';
import 'tactical_academy_screen.dart';

class OnlineMatchScreen extends StatefulWidget {
  const OnlineMatchScreen({super.key, required this.session});
  final OnlineRoomSession session;

  @override
  State<OnlineMatchScreen> createState() => _OnlineMatchScreenState();
}

class _OnlineMatchScreenState extends State<OnlineMatchScreen> {
  late OnlineRoomState _state;
  IOWebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  bool _connecting = true;
  String? _connectionError;
  ArenaAbility? _selectedAbility;

  @override
  void initState() {
    super.initState();
    _state = widget.session.initialState;
    _connect();
  }

  Future<void> _connect() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    if (mounted) setState(() { _connecting = true; _connectionError = null; });
    try {
      final channel = widget.session.connect();
      _channel = channel;
      await channel.ready.timeout(Duration(seconds: 12));
      if (!mounted) {
        await channel.sink.close();
        return;
      }
      setState(() { _connecting = false; _connectionError = null; });
      _subscription = channel.stream.listen(
        _onMessage,
        onError: (Object error) {
          if (mounted) setState(() { _connecting = false; _connectionError = 'Connection interrupted. Try reconnecting.'; });
        },
        onDone: () {
          if (mounted && _state.status != 'finished') {
            setState(() { _connecting = false; _connectionError = 'Connection lost. Reconnect to continue.'; });
          }
        },
      );
    } catch (_) {
      await _channel?.sink.close();
      if (mounted) setState(() { _connecting = false; _connectionError = 'Could not connect to the match server.'; });
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw as String) as Map<String, dynamic>;
      if (decoded['type'] == 'state') {
        final next = OnlineRoomState.fromJson(Map<String, dynamic>.from(decoded['state'] as Map));
        if (mounted) setState(() { _state = next; _selectedAbility = null; });
      } else if (decoded['type'] == 'error' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(x12oText(context, _friendlyError(decoded['message'] as String?))),
          backgroundColor: Palette.coral,
        ));
      }
    } catch (_) {
      if (mounted) setState(() => _connectionError = x12oText(context, 'Received an invalid update from the match server.'));
    }
  }

  String _friendlyError(String? message) => switch (message) {
    'NOT_YOUR_TURN' => x12oText(context, 'It is your rival’s turn.'),
    'CELL_OCCUPIED' => x12oText(context, 'That cell is already taken.'),
    'STALE_COMMAND' => x12oText(context, 'The board updated. Try your move again.'),
    'ROOM_EXPIRED' => x12oText(context, 'This room has expired.'),
    'NOT_ENOUGH_ENERGY' => x12oText(context, 'Not enough energy.'),
    'CELL_BLOCKED' => x12oText(context, 'That cell is blocked.'),
    'INVALID_TARGET' => x12oText(context, 'Choose a valid target.'),
    'TARGET_PROTECTED_OR_BLOCKED' => x12oText(context, 'That target is protected.'),
    'ABILITIES_NOT_AVAILABLE' => x12oText(context, 'Abilities are not available in this mode.'),
    _ => x12oText(context, 'That move could not be accepted.'),
  };

  bool _canTargetAbility(int cell) {
    final ability = _selectedAbility;
    if (ability == null || _state.blockedCells.contains(cell)) return false;
    final mark = _state.board[cell];
    final own = widget.session.seat;
    final rival = own == 'x' ? 'o' : 'x';
    return switch (ability) {
      ArenaAbility.block => mark == null,
      ArenaAbility.shield => mark == own && !_state.protectedCells.contains(cell),
      ArenaAbility.erase || ArenaAbility.swap => mark == rival && !_state.protectedCells.contains(cell),
      ArenaAbility.doubleMove || ArenaAbility.scanner => false,
    };
  }

  void _play(int cell) {
    if (_state.status != 'playing' || _state.turn != widget.session.seat ||
        _channel == null || _connectionError != null || _connecting) { return; }
    final ability = _selectedAbility;
    if (ability != null) {
      if (!_canTargetAbility(cell)) { return; }
      _channel!.sink.add(jsonEncode({
        'type': 'ability', 'seq': _state.revision,
        'ability': ability.name, 'target': cell,
      }));
      setState(() => _selectedAbility = null);
      HapticFeedback.mediumImpact();
      return;
    }
    if (_state.board[cell] != null || _state.blockedCells.contains(cell)) { return; }
    _channel!.sink.add(jsonEncode({
      'type': 'place', 'seq': _state.revision, 'cell': cell,
    }));
  }

  void _useAbility(ArenaAbility ability) {
    if (_state.mode != 'dominion' || _state.status != 'playing' ||
        _state.turn != widget.session.seat || _channel == null ||
        _connectionError != null || _connecting) { return; }
    final energy = widget.session.seat == 'x' ? _state.xEnergy : _state.oEnergy;
    if (energy < ability.cost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(x12oText(context, 'Not enough energy.'))),
      );
      return;
    }
    if (ability == ArenaAbility.scanner || ability == ArenaAbility.doubleMove) {
      _channel!.sink.add(jsonEncode({
        'type': 'ability', 'seq': _state.revision, 'ability': ability.name,
      }));
      HapticFeedback.selectionClick();
    } else {
      setState(() => _selectedAbility = _selectedAbility == ability ? null : ability);
    }
  }

  Color _abilityColor(ArenaAbility ability) => switch (ability) {
    ArenaAbility.erase => Palette.coral,
    ArenaAbility.shield => Palette.cyan,
    ArenaAbility.block => Palette.violet,
    ArenaAbility.swap => Palette.gold,
    ArenaAbility.doubleMove => Palette.lime,
    ArenaAbility.scanner => Palette.violet,
  };

  IconData _abilityIcon(ArenaAbility ability) => switch (ability) {
    ArenaAbility.erase => Icons.bolt_rounded,
    ArenaAbility.shield => Icons.shield_rounded,
    ArenaAbility.block => Icons.grid_3x3_rounded,
    ArenaAbility.swap => Icons.swap_horiz_rounded,
    ArenaAbility.doubleMove => Icons.double_arrow_rounded,
    ArenaAbility.scanner => Icons.radar_rounded,
  };

  Future<void> _copyInvite() async {
    await Clipboard.setData(ClipboardData(text: widget.session.inviteUrl));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(x12oText(context, 'Invite link copied. Send it to your rival.'))),
      );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myTurn = _state.status == 'playing' && _state.turn == widget.session.seat;
    final myName = widget.session.seat == 'x' ? _state.playerX : _state.playerO;
    final rivalName = widget.session.seat == 'x' ? _state.playerO : _state.playerX;
    final status = _state.status == 'waiting'
        ? 'WAITING FOR YOUR RIVAL'
        : _state.status == 'finished'
            ? _state.winner == 'draw'
                ? 'MATCH DRAW'
                : _state.winner == widget.session.seat ? 'YOU WIN' : 'RIVAL WINS'
            : myTurn ? 'YOUR TURN — MAKE IT COUNT' : 'RIVAL IS THINKING';

    return Scaffold(
      appBar: AppBar(
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(x12oText(context, 'ROOM {code}').replaceAll('{code}', widget.session.roomCode), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2)),
          Text(_state.mode == 'dominion' ? 'DOMINION' : 'CLASSIC', style: TextStyle(fontSize: 8, color: _state.mode == 'dominion' ? Palette.coral : Palette.cyan, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        ]),
        actions: [
          if (_state.mode == 'dominion') IconButton(tooltip: 'TACTICAL ACADEMY', onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TacticalAcademyScreen())), icon: const Icon(Icons.school_rounded, color: Palette.violet)),
          IconButton(tooltip: 'FIELD GUIDE', onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RulesScreen())), icon: const Icon(Icons.menu_book_rounded, color: Palette.gold)),
          IconButton(onPressed: _copyInvite, tooltip: x12oText(context, 'Copy invite link'), icon: Icon(Icons.ios_share_rounded, color: Palette.cyan)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14, 5, 14, 10),
            child: Row(children: [
              Expanded(child: _PlayerPanel(name: myName ?? 'You', mark: widget.session.seat, score: widget.session.seat == 'x' ? _state.xScore : _state.oScore, active: myTurn, isMe: true)),
              SizedBox(width: 9),
              Expanded(child: _PlayerPanel(name: rivalName ?? 'Waiting…', mark: widget.session.seat == 'x' ? 'o' : 'x', score: widget.session.seat == 'x' ? _state.oScore : _state.xScore, active: _state.status == 'playing' && !myTurn, isMe: false)),
            ]),
          ),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 14),
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 11, horizontal: 14),
            decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.line)),
            child: Row(children: [
              if (_connecting) SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: Palette.cyan))
              else Icon(_connectionError == null ? Icons.circle : Icons.wifi_off_rounded, color: _connectionError == null ? Palette.cyan : Palette.coral, size: 12),
              SizedBox(width: 9),
              Expanded(child: Text(x12oText(context, status), style: TextStyle(color: myTurn ? Palette.cyan : Palette.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .7))),
              Text(x12oText(context, '${_state.moves}/144'), style: TextStyle(color: Palette.muted, fontSize: 10, fontWeight: FontWeight.w800)),
            ]),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(color: Palette.gold.withValues(alpha: .06), borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.gold.withValues(alpha: .20))),
            child: Row(children: [
              const Icon(Icons.local_fire_department_rounded, color: Palette.gold, size: 13),
              const SizedBox(width: 6),
              Expanded(child: Text(_state.finalClash ? x12oText(context, 'FINAL CLASH') : x12oText(context, 'HOT ZONE') + ' · ${(_state.hotZoneIndex ~/ 4) * 3 + 1}-${(_state.hotZoneIndex ~/ 4) * 3 + 3} / ${(_state.hotZoneIndex % 4) * 3 + 1}-${(_state.hotZoneIndex % 4) * 3 + 3}' + (_state.hotZoneClaimedEpoch == _state.hotZoneEpoch && _state.hotZoneClaimedBy != null ? ' · ${x12oText(context, "CLAIMED BY")} ${_state.hotZoneClaimedBy!.toUpperCase()}' : ' · ${x12oText(context, "OPEN")}'), style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w900))),
              Text('${x12oText(context, 'STREAK')} X ${_state.xMomentum} · O ${_state.oMomentum}', style: const TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w800)),
            ]),
          ),
          if (_state.lastMoveEvents.isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(15, 4, 15, 0), child: Align(alignment: Alignment.centerLeft, child: Text(_state.lastMoveEvents.map((event) => x12oText(context, event)).join(' + '), style: const TextStyle(color: Palette.lime, fontSize: 8, fontWeight: FontWeight.w900)))),
          if (_connectionError != null)
            Padding(
              padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(children: [
                Expanded(child: Text(x12oText(context, _connectionError!), style: TextStyle(color: Palette.coral, fontSize: 11))),
                TextButton(onPressed: _connect, child: Text(x12oText(context, 'RECONNECT'))),
              ]),
            ),
          SizedBox(height: 9),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(7, 0, 7, 7),
              child: LayoutBuilder(builder: (context, constraints) {
                final cellSize = (constraints.maxWidth - 22) / 12;
                return Center(
                  child: SizedBox(
                    width: cellSize * 12 + 22,
                    height: cellSize * 12 + 22,
                    child: GridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.all(4),
                      itemCount: 144,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 12,
                        crossAxisSpacing: 1.5,
                        mainAxisSpacing: 1.5,
                      ),
                      itemBuilder: (context, index) {
                        final mark = _state.board[index];
                        final isLast = _state.lastMove == index;
                        final blocked = _state.blockedCells.contains(index);
                        final shielded = _state.protectedCells.contains(index);
                        final scanned = _state.scannerHints.contains(index);
                        final targetable = _canTargetAbility(index);
                        final row = index ~/ 12, col = index % 12;
                        final zoneRow = (_state.hotZoneIndex ~/ 4) * 3, zoneCol = (_state.hotZoneIndex % 4) * 3;
                        final hot = row >= zoneRow && row < zoneRow + 3 && col >= zoneCol && col < zoneCol + 3;
                        final color = mark == 'x' ? Palette.cyan : Palette.coral;
                        return GestureDetector(
                          onTap: () => _play(index),
                          child: AnimatedContainer(
                            duration: Duration(milliseconds: 130),
                            decoration: BoxDecoration(
                              color: blocked ? Palette.coral.withValues(alpha: .22) : scanned ? Palette.gold.withValues(alpha: .2) : shielded ? Palette.cyan.withValues(alpha: .16) : targetable ? Palette.gold.withValues(alpha: .2) : isLast ? Palette.panel2 : mark == null && hot ? Palette.gold.withValues(alpha: .13) : Palette.panel,
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: targetable ? Palette.gold : blocked ? Palette.coral : shielded ? Palette.cyan : scanned ? Palette.gold : isLast ? color.withValues(alpha: .8) : hot ? Palette.gold.withValues(alpha: .38) : Palette.line.withValues(alpha: .55), width: targetable || blocked || shielded || scanned || isLast ? 1 : hot ? .8 : .45),
                            ),
                            child: Center(child: FittedBox(child: Text(blocked ? '×' : mark?.toUpperCase() ?? (scanned ? '!' : shielded ? '◆' : targetable ? '·' : ''), style: TextStyle(color: blocked ? Palette.coral : scanned || targetable ? Palette.gold : shielded ? Palette.cyan : color, fontWeight: FontWeight.w900, fontSize: 15, height: 1)))),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }),
            ),
          ),
          if (_state.mode == 'dominion') ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.bolt_rounded, color: Palette.gold, size: 14),
                  const SizedBox(width: 6),
                  Expanded(child: Text(x12oText(context, 'TACTICAL ABILITIES'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
                  Text((widget.session.seat == 'x' ? _state.xEnergy : _state.oEnergy).toString() + '/6 ENERGY', style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: ArenaAbility.values.map((ability) {
                  final color = _abilityColor(ability);
                  final energy = widget.session.seat == 'x' ? _state.xEnergy : _state.oEnergy;
                  final selected = _selectedAbility == ability;
                  return SizedBox(
                    width: (MediaQuery.sizeOf(context).width - 46) / 3,
                    child: Material(color: Palette.panel, borderRadius: BorderRadius.circular(9), child: InkWell(
                      onTap: myTurn && !_connecting ? () => _useAbility(ability) : null,
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: selected ? color : color.withValues(alpha: .28))),
                        child: Column(children: [
                          Icon(_abilityIcon(ability), color: color, size: 15),
                          const SizedBox(height: 3),
                          Text(x12oText(context, ability.title.toUpperCase()), style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w900)),
                          Text(ability.cost.toString() + ' ENERGY', style: TextStyle(color: energy >= ability.cost ? color : Palette.muted, fontSize: 7, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    )),
                  );
                }).toList()),
                if (_selectedAbility != null)
                  TextButton(onPressed: () => setState(() => _selectedAbility = null), child: Text(x12oText(context, 'CANCEL TARGET'))),
              ]),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(children: [
              Icon(Icons.lock_outline_rounded, color: Palette.muted, size: 13),
              SizedBox(width: 7),
              Expanded(child: Text(x12oText(context, 'Moves are verified by the X12O server.'), style: TextStyle(color: Palette.muted, fontSize: 9))),
              if (_state.status == 'finished')
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(x12oText(context, 'BACK TO HOME'))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({required this.name, required this.mark, required this.score, required this.active, required this.isMe});
  final String name;
  final String mark;
  final int score;
  final bool active;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final color = mark == 'x' ? Palette.cyan : Palette.coral;
    return AnimatedContainer(
      duration: Duration(milliseconds: 180),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: .1) : Palette.panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: active ? color.withValues(alpha: .65) : Palette.line),
      ),
      child: Row(children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(10)), child: Center(child: Text(mark.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 18)))),
        SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
          Text(x12oText(context, isMe ? 'YOU' : 'RIVAL'), style: TextStyle(color: Palette.muted, fontSize: 8, letterSpacing: 1)),
        ])),
        Text(x12oText(context, '$score'), style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}
