import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web_socket_channel/io.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../online/online_match_client.dart';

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
        if (mounted) setState(() => _state = next);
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
    _ => x12oText(context, 'That move could not be accepted.'),
  };

  void _play(int cell) {
    if (_state.status != 'playing' ||
        _state.turn != widget.session.seat ||
        _state.board[cell] != null ||
        _channel == null ||
        _connectionError != null) {
      return;
    }
    _channel!.sink.add(jsonEncode({
      'type': 'place',
      'seq': _state.revision,
      'cell': cell,
    }));
  }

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
        title: Text(x12oText(context, 'ROOM {code}').replaceAll('{code}', widget.session.roomCode), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [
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
                        final row = index ~/ 12, col = index % 12;
                        final zoneRow = (_state.hotZoneIndex ~/ 4) * 3, zoneCol = (_state.hotZoneIndex % 4) * 3;
                        final hot = row >= zoneRow && row < zoneRow + 3 && col >= zoneCol && col < zoneCol + 3;
                        final color = mark == 'x' ? Palette.cyan : Palette.coral;
                        return GestureDetector(
                          onTap: () => _play(index),
                          child: AnimatedContainer(
                            duration: Duration(milliseconds: 130),
                            decoration: BoxDecoration(
                              color: isLast ? Palette.panel2 : mark == null && hot ? Palette.gold.withValues(alpha: .13) : Palette.panel,
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: isLast ? color.withValues(alpha: .8) : hot ? Palette.gold.withValues(alpha: .38) : Palette.line.withValues(alpha: .55), width: isLast ? 1 : hot ? .8 : .45),
                            ),
                            child: mark == null ? null : Center(
                              child: FittedBox(
                                child: Text(mark.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15, height: 1)),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }),
            ),
          ),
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
