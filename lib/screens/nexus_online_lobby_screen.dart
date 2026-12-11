import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../game/nexus/nexus_types.dart';
import '../online/nexus_online_client.dart';
import 'nexus_online_match_screen.dart';
import 'nexus_tutorial_screen.dart';

class NexusOnlineLobbyScreen extends StatefulWidget {
  const NexusOnlineLobbyScreen({super.key});
  @override
  State<NexusOnlineLobbyScreen> createState() => _NexusOnlineLobbyScreenState();
}

class _NexusOnlineLobbyScreenState extends State<NexusOnlineLobbyScreen> {
  final _code = TextEditingController();
  final Set<NexusForce> _forces = {NexusForce.voidForce, NexusForce.tide};
  String _format = 'standard_nexus';
  NexusOnlineSession? _waitingSession;
  bool _busy = false;
  bool _searching = false;
  bool _cancelPrivateWait = false;
  String? _queueTicket;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _toggleForce(NexusForce force) {
    setState(() {
      if (_forces.contains(force)) {
        if (_forces.length > 1) _forces.remove(force);
      } else if (_forces.length < 2) {
        _forces.add(force);
      }
    });
  }

  Future<void> _create() async {
    if (_busy || _forces.length != 2) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _waitingSession = null;
      _cancelPrivateWait = false;
    });
    try {
      final session = await NexusOnlineClient.createRoom(
        _forces.map((force) => force.title).toList(),
        format: _format,
      );
      if (!mounted) {
        return;
      }
      setState(() { _waitingSession = session; _busy = true; });
      final ready = await NexusOnlineClient.waitForOpponent(
        session,
        shouldCancel: () => _cancelPrivateWait,
      );
      if (mounted && !_cancelPrivateWait) {
        await _openMatch(ready);
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _waitingSession = null;
          _cancelPrivateWait = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          if (!_cancelPrivateWait) {
            _error = error.toString().replaceFirst('Bad state: ', '');
          }
          _waitingSession = null;
          _cancelPrivateWait = false;
        });
      }
    }
  }

  Future<void> _findPublicRival() async {
    if (_busy || _forces.length != 2) return;
    setState(() {
      _busy = true;
      _searching = true;
      _queueTicket = null;
      _waitingSession = null;
      _error = null;
    });
    String? ticket;
    try {
      final queued = await NexusOnlineClient.enqueuePublicMatch(
        _forces.map((force) => force.title).toList(),
        format: _format,
      );
      ticket = queued.ticket;
      if (queued.status == 'matched' && queued.session != null) {
        await _openMatch(queued.session!);
        return;
      }
      if (ticket.isEmpty) throw StateError('The matchmaking queue returned no ticket.');
      if (mounted) setState(() => _queueTicket = ticket);
      final deadline = DateTime.now().add(const Duration(minutes: 2));
      while (mounted && _searching && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted || !_searching) return;
        final result = await NexusOnlineClient.pollPublicMatch(ticket);
        if (result.status == 'matched' && result.session != null) {
          setState(() => _searching = false);
          await _openMatch(result.session!);
          return;
        }
        if (result.status == 'not_found') {
          throw StateError('Your matchmaking ticket expired. Start a new search.');
        }
      }
      if (mounted && _searching) {
        await NexusOnlineClient.cancelPublicMatch(ticket);
        setState(() => _error = 'No rival found yet. Try again in a moment.');
      }
    } catch (error) {
      if (mounted && _searching) {
        setState(() => _error = error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _searching = false;
          _queueTicket = null;
        });
      }
    }
  }

  Future<void> _cancelPublicSearch() async {
    final ticket = _queueTicket;
    setState(() => _searching = false);
    if (ticket != null) {
      try {
        await NexusOnlineClient.cancelPublicMatch(ticket);
      } catch (_) {
        // The ticket expires automatically if cancellation races a match.
      }
    }
  }

  Future<void> _join() async {
    if (_busy || _forces.length != 2 || _code.text.trim().length != 8) {
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final session = await NexusOnlineClient.joinRoom(
        _code.text,
        _forces.map((force) => force.title).toList(),
      );
      if (mounted) {
        await _openMatch(session);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openMatch(NexusOnlineSession session) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => NexusOnlineMatchScreen(session: session),
    ));
  }

  void _cancelPrivateRoomWait() {
    if (!_busy || _waitingSession == null || _cancelPrivateWait) return;
    setState(() => _cancelPrivateWait = true);
  }

  Future<void> _copyCode() async {
    final session = _waitingSession;
    if (session == null) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: session.roomCode));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NEXUS room code copied.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.ink,
    appBar: AppBar(
      title: const Text('NEXUS ONLINE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
      actions: [
        IconButton(
          tooltip: 'How to play',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const NexusTutorialScreen(),
          )),
          icon: const Icon(Icons.school_outlined, size: 19),
        ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('TWO MINDS. ONE NEXUS.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          const Text('Choose your two forces, then create a private room or join a rival.', style: TextStyle(color: Palette.muted, height: 1.5, fontSize: 12)),
          const SizedBox(height: 20),
          const Text('YOUR TWO FORCES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: NexusForce.values.map((force) {
            final selected = _forces.contains(force);
            return ChoiceChip(
              label: Text(force.title),
              selected: selected,
              onSelected: _busy ? null : (_) => _toggleForce(force),
              selectedColor: Palette.violet.withValues(alpha: .35),
              labelStyle: TextStyle(color: selected ? Colors.white : Palette.muted, fontWeight: FontWeight.w900, fontSize: 10),
              side: BorderSide(color: selected ? Palette.violet : Palette.line),
            );
          }).toList()),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: _format,
            dropdownColor: Palette.panel,
            decoration: const InputDecoration(labelText: 'MATCH FORMAT', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'quick_rift', child: Text('QUICK RIFT · 1 × 5 MIN')),
              DropdownMenuItem(value: 'standard_nexus', child: Text('STANDARD · 3 × 3 MIN')),
              DropdownMenuItem(value: 'champions_rift', child: Text('CHAMPION · 3 × 5 MIN')),
              DropdownMenuItem(value: 'endless_convergence', child: Text('ENDLESS · 5 MIN BANK')),
            ],
            onChanged: _busy ? null : (value) {
              if (value != null) {
                setState(() => _format = value);
              }
            },
          ),
          const SizedBox(height: 18),
          SizedBox(height: 50, child: FilledButton.icon(
            onPressed: _busy || _forces.length != 2 ? null : _create,
            icon: const Icon(Icons.add_link_rounded),
            label: const Text('CREATE PRIVATE NEXUS ROOM', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
          )),
          const SizedBox(height: 10),
          SizedBox(height: 50, child: OutlinedButton.icon(
            onPressed: _busy || _forces.length != 2 ? null : _findPublicRival,
            icon: const Icon(Icons.radar_rounded),
            label: const Text('FIND PUBLIC RIVAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
          )),
          if (_searching) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Palette.panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Palette.violet.withValues(alpha: .5)),
              ),
              child: Row(children: [
                const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Palette.cyan)),
                const SizedBox(width: 12),
                const Expanded(child: Text(
                  'SEARCHING FOR A RIVAL…',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8),
                )),
                TextButton(onPressed: _cancelPublicSearch, child: const Text('CANCEL')),
              ]),
            ),
          ],
          if (_waitingSession != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Palette.cyan.withValues(alpha: .45))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('WAITING FOR YOUR RIVAL', style: TextStyle(color: Palette.cyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
                const SizedBox(height: 8),
                SelectableText(_waitingSession!.roomCode, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: 5)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(onPressed: _copyCode, icon: const Icon(Icons.copy_rounded), label: const Text('COPY ROOM CODE')),
                  TextButton.icon(
                    onPressed: _cancelPrivateWait ? null : _cancelPrivateRoomWait,
                    icon: const Icon(Icons.close_rounded),
                    label: Text(_cancelPrivateWait ? 'CANCELLING…' : 'CANCEL WAIT'),
                  ),
                ]),
                if (_cancelPrivateWait) ...[
                  const SizedBox(height: 8),
                  const Text('Stopping this device’s wait. The room remains joinable until it expires on the server.', style: TextStyle(color: Palette.muted, fontSize: 10)),
                ],
              ]),
            ),
          ],
          const SizedBox(height: 24),
          const Divider(color: Palette.line),
          const SizedBox(height: 18),
          const Text('JOIN A ROOM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            maxLength: 8,
            textCapitalization: TextCapitalization.characters,
            onChanged: (value) {
              final normalized = value.toUpperCase().replaceAll(RegExp(r'[^A-HJ-NP-Z2-9]'), '');
              if (normalized != value) {
                _code.value = _code.value.copyWith(text: normalized, selection: TextSelection.collapsed(offset: normalized.length));
              }
              setState(() {});
            },
            decoration: const InputDecoration(counterText: '', hintText: 'ROOM CODE', border: OutlineInputBorder()),
            style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 4),
          ),
          const SizedBox(height: 10),
          SizedBox(height: 48, child: OutlinedButton.icon(
            onPressed: _busy || _forces.length != 2 || _code.text.trim().length != 8 ? null : _join,
            icon: const Icon(Icons.login_rounded),
            label: const Text('JOIN NEXUS ROOM', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
          )),
          if (_busy) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator(color: Palette.cyan)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Palette.coral, fontSize: 11)),
          ],
          const SizedBox(height: 20),
          const Text('The server validates every move and owns the match clock. Reconnecting restores the latest board state.', style: TextStyle(color: Palette.muted, fontSize: 10, height: 1.5)),
        ],
      ),
    ),
  );
}
