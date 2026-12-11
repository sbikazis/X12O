import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../game/nexus/nexus_replay_engine.dart';
import '../widgets/nexus_board_widget.dart';
import '../online/nexus_online_client.dart';

class NexusReplayScreen extends StatefulWidget {
  const NexusReplayScreen({super.key, required this.matchId, this.replayLoader});
  final String matchId;
  final Future<NexusReplayData> Function(String matchId)? replayLoader;

  @override
  State<NexusReplayScreen> createState() => _NexusReplayScreenState();
}

class _NexusReplayScreenState extends State<NexusReplayScreen> {
  late Future<NexusReplayData> _replay;
  Timer? _playTimer;
  int _step = 0;
  bool _playing = false;

  @override
  void dispose() {
    _playTimer?.cancel();
    super.dispose();
  }

  void _seekTo(int step) {
    _playTimer?.cancel();
    setState(() {
      _playing = false;
      _step = step;
    });
  }

  void _togglePlayback(int maxStep) {
    if (_playing) {
      _playTimer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_step >= maxStep) setState(() => _step = 0);
    setState(() => _playing = true);
    _playTimer?.cancel();
    _playTimer = Timer.periodic(const Duration(milliseconds: 950), (timer) {
      if (!mounted) return;
      if (_step >= maxStep) {
        timer.cancel();
        setState(() => _playing = false);
      } else {
        setState(() => _step++);
      }
    });
  }

  Future<NexusReplayData> _loadReplay() =>
      widget.replayLoader?.call(widget.matchId) ??
      NexusOnlineClient.fetchReplay(widget.matchId);

  @override
  void initState() {
    super.initState();
    _replay = _loadReplay();
  }

  String _coord(dynamic value) {
    if (value is! List || value.length != 2) return '';
    return '(${value[0]}, ${value[1]})';
  }

  String _eventTitle(Map<String, dynamic> event) {
    final payload = Map<String, dynamic>.from(event['payload'] as Map? ?? const {});
    final command = Map<String, dynamic>.from(payload['command'] as Map? ?? const {});
    final type = event['type']?.toString() ?? 'event';
    switch (type) {
      case 'match_started':
        return 'THE RIFT OPENS';
      case 'round_started':
        return 'ROUND ${payload['round'] ?? ''} BEGINS';
      case 'round_judged':
        return 'ROUND ${payload['round'] ?? ''} JUDGED';
      case 'player_disconnected':
        return 'PLAYER CONNECTION LOST';
      case 'player_reconnected':
        return 'PLAYER RECONNECTED';
      case 'action_timeout':
        return 'ACTION DEADLINE — AUTO PASS';
      case 'forfeit':
        return 'FORFEIT — ${(payload['reason'] ?? 'MATCH ENDED').toString().replaceAll('_', ' ').toUpperCase()}';
      case 'match_finished':
        return 'MATCH CONCLUDED';
      case 'surrender':
        return 'SURRENDER';
      case 'ability':
        return '${(command['force'] ?? 'FORCE').toString()} ABILITY';
      case 'action':
        final action = command['type']?.toString() ?? 'action';
        return switch (action) {
          'deploy' => 'NODE DEPLOYED',
          'move' => 'NODE MOVED',
          'strike' => 'STRIKE',
          'fortify' => 'NODE FORTIFIED',
          'wait' => 'WAIT',
          _ => action.toUpperCase(),
        };
      default:
        return type.replaceAll('_', ' ').toUpperCase();
    }
  }

  String _eventDetail(Map<String, dynamic> event) {
    final payload = Map<String, dynamic>.from(event['payload'] as Map? ?? const {});
    final command = Map<String, dynamic>.from(payload['command'] as Map? ?? const {});
    final type = event['type']?.toString() ?? '';
    if (type == 'match_started') {
      final forces = Map<String, dynamic>.from(payload['forces'] as Map? ?? const {});
      return 'Format: ${(payload['format'] ?? 'NEXUS').toString().replaceAll('_', ' ').toUpperCase()} · '
          'ALPHA: ${(forces['A'] as List? ?? const []).join(' / ')} · '
          'BETA: ${(forces['B'] as List? ?? const []).join(' / ')}';
    }
    if (type == 'action') {
      final action = command['type']?.toString() ?? '';
      if (action == 'deploy' || action == 'fortify') {
        return 'Target ${_coord(command['target'])}';
      }
      if (action == 'move' || action == 'strike') {
        return '${_coord(command['source'])}  →  ${_coord(command['target'])}';
      }
      return 'Action point committed';
    }
    if (type == 'ability') {
      return 'Target ${_coord(command['target'])} · ${(command['force'] ?? '').toString()}';
    }
    if (type == 'round_judged') {
      final card = Map<String, dynamic>.from(payload['scorecard'] as Map? ?? const {});
      final scores = Map<String, dynamic>.from(card['scores'] as Map? ?? const {});
      return 'ALPHA ${scores['A'] ?? 0}  :  ${scores['B'] ?? 0} BETA';
    }
    if (type == 'forfeit' || type == 'match_finished') {
      return 'Winner: ${payload['winner'] ?? 'DRAW'}';
    }
    if (type == 'player_disconnected') {
      return '45-second reconnect window started';
    }
    if (type == 'player_reconnected') return 'Seat restored with the same credentials';
    if (type == 'action_timeout') return 'The server committed a WAIT action';
    return '';
  }

  String _elapsed(dynamic timestamp, dynamic startedAt) {
    final time = (timestamp as num?)?.toInt() ?? 0;
    final start = (startedAt as num?)?.toInt() ?? time;
    final seconds = ((time - start).clamp(0, 999999) / 1000).floor();
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('NEXUS MATCH RECAP', style: TextStyle(
        fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.4,
      )),
    ),
    body: FutureBuilder<NexusReplayData>(
      future: _replay,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Palette.cyan));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_clock_rounded, size: 38, color: Palette.muted),
                const SizedBox(height: 12),
                const Text('REPLAY UNAVAILABLE', style: TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(
                  snapshot.error?.toString() ?? 'This match recap could not be loaded.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Palette.muted, fontSize: 11),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    final retry = _loadReplay();
                    setState(() {
                      _replay = retry;
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('TRY AGAIN'),
                ),
              ]),
            ),
          );
        }
        final replay = snapshot.data!;
        final match = replay.match;
        final players = Map<String, dynamic>.from(match['players'] as Map? ?? const {});
        final scores = Map<String, dynamic>.from(match['scores'] as Map? ?? const {});
        final winner = match['winner']?.toString() ?? 'draw';
        final result = winner == 'draw'
            ? 'DRAW'
            : '${players[winner] ?? winner} VICTORIOUS';
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B3448), Palette.panel],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: Palette.cyan.withValues(alpha: .28)),
              ),
              child: Column(children: [
                const Text('FINAL VERDICT', style: TextStyle(
                  color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.8,
                )),
                const SizedBox(height: 8),
                Text(result, textAlign: TextAlign.center, style: const TextStyle(
                  color: Palette.gold, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: .6,
                )),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _score(players['A']?.toString() ?? 'ALPHA', scores['A'] ?? 0, winner == 'A')),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text(':', style: TextStyle(color: Palette.muted, fontSize: 22, fontWeight: FontWeight.w900))),
                  Expanded(child: _score(players['B']?.toString() ?? 'BETA', scores['B'] ?? 0, winner == 'B')),
                ]),
                const SizedBox(height: 12),
                Text(
                  '${(match['format'] ?? 'NEXUS').toString().replaceAll('_', ' ').toUpperCase()}  ·  ${replay.events.length} EVENTS',
                  style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .8),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            Builder(builder: (context) {
              final frames = NexusReplayEngine.reconstruct(replay.events);
              final selected = _step.clamp(0, frames.length - 1);
              final frame = frames[selected];
              final event = frame.event;
              return Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                decoration: BoxDecoration(
                  color: Palette.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Palette.line),
                ),
                child: Column(children: [
                  Row(children: [
                    const Icon(Icons.hexagon_rounded, color: Palette.cyan, size: 15),
                    const SizedBox(width: 7),
                    const Expanded(child: Text('BOARD PLAYBACK', style: TextStyle(
                      fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1,
                    ))),
                    Text('${selected + 1} / ${frames.length}', style: const TextStyle(
                      color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w800,
                    )),
                  ]),
                  const SizedBox(height: 6),
                  NexusBoardWidget(state: frame.state, onCellTap: (_) {}),
                  const SizedBox(height: 3),
                  Text(_eventTitle(event), textAlign: TextAlign.center, style: const TextStyle(
                    color: Palette.gold, fontSize: 10, fontWeight: FontWeight.w900,
                  )),
                  const SizedBox(height: 3),
                  Text(_eventDetail(event), textAlign: TextAlign.center, style: const TextStyle(
                    color: Palette.muted, fontSize: 9,
                  )),
                  Slider(
                    value: selected.toDouble(),
                    min: 0,
                    max: (frames.length - 1).toDouble(),
                    divisions: frames.length > 1 ? frames.length - 1 : null,
                    onChanged: (value) => _seekTo(value.round()),
                  ),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton(
                      onPressed: selected > 0 ? () => _seekTo(selected - 1) : null,
                      icon: const Icon(Icons.skip_previous_rounded),
                      color: Palette.cyan,
                      tooltip: 'PREVIOUS EVENT',
                    ),
                    IconButton.filled(
                      onPressed: () => _togglePlayback(frames.length - 1),
                      icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      style: IconButton.styleFrom(backgroundColor: Palette.cyan, foregroundColor: Palette.ink),
                      tooltip: _playing ? 'PAUSE REPLAY' : 'PLAY REPLAY',
                    ),
                    IconButton(
                      onPressed: selected < frames.length - 1 ? () => _seekTo(selected + 1) : null,
                      icon: const Icon(Icons.skip_next_rounded),
                      color: Palette.cyan,
                      tooltip: 'NEXT EVENT',
                    ),
                  ]),
                ]),
              );
            }),
            const SizedBox(height: 22),
            Row(children: [
              const Icon(Icons.timeline_rounded, color: Palette.cyan, size: 17),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'AUTHORITATIVE EVENT TIMELINE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1),
                ),
              ),
              const SizedBox(width: 8),
              Text('${replay.events.length} RECORDS', style: const TextStyle(color: Palette.muted, fontSize: 8, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            ...replay.events.asMap().entries.map((entry) {
              final event = entry.value;
              final eventIndex = entry.key;
              final actor = event['actor']?.toString();
              final isAlpha = actor == 'A';
              final color = actor == null ? Palette.gold : isAlpha ? Palette.cyan : Palette.violet;
              final detail = _eventDetail(event);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => _seekTo(eventIndex),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 42,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 13),
                      child: Text(
                        _elapsed(event['timestamp'], match['startedAt']),
                        style: const TextStyle(color: Palette.muted, fontSize: 9, fontFeatures: []),
                      ),
                    ),
                  ),
                  Container(
                    width: 25,
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      width: 9, height: 9,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [
                        BoxShadow(color: color.withValues(alpha: .35), blurRadius: 8),
                      ]),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Palette.panel,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: Palette.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(_eventTitle(event), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5))),
                          if (actor != null) Text(actor == 'A' ? 'ALPHA' : 'BETA', style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900)),
                        ]),
                        if (detail.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(detail, style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.35)),
                        ],
                        const SizedBox(height: 5),
                        Text('EVENT ${event['sequence'] ?? ''}  ·  REV ${event['revision'] ?? 0}', style: const TextStyle(color: Palette.muted, fontSize: 7, letterSpacing: .7)),
                      ]),
                    ),
                  ),
                    ]),
                  ),
                ),
              );
            }),
          ],
        );
      },
    ),
  );

  Widget _score(String name, dynamic score, bool winner) => Column(children: [
    Text(name.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: winner ? Palette.cyan : Palette.muted, fontSize: 9, fontWeight: FontWeight.w900)),
    const SizedBox(height: 4),
    Text(score.toString(), style: TextStyle(color: winner ? Palette.cyan : Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
  ]);
}
