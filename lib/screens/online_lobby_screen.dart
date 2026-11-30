import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../online/online_match_client.dart';
import '../game/player_profile.dart';
import 'online_match_screen.dart';

class OnlineLobbyScreen extends StatefulWidget {
  const OnlineLobbyScreen({super.key, this.mode = 'classic'});
  final String mode;

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  final _nameController = TextEditingController(text: 'Player');
  final _codeController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    X12OProfileStore.load().then((profile) {
      if (mounted) setState(() => _nameController.text = profile.name);
    });
  }


  Future<void> _findRandomRival() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final name = _nameController.text.trim().isEmpty ? 'Player' : _nameController.text.trim();
      final session = await OnlineMatchClient.findRandomMatch(name, mode: widget.mode);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OnlineMatchScreen(session: session)));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRoom({required bool create}) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final name = _nameController.text.trim().isEmpty
          ? 'Player'
          : _nameController.text.trim();
      final session = create
          ? await OnlineMatchClient.createRoom(name, mode: widget.mode)
          : await OnlineMatchClient.joinRoom(_codeController.text, name);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => OnlineMatchScreen(session: session),
      ));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(x12oText(context, 'ONLINE ROOMS'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2)),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 14, 22, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Palette.cyan.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Palette.cyan.withValues(alpha: .3)),
              ),
              child: Icon(Icons.public_rounded, color: Palette.cyan, size: 29),
            ),
            SizedBox(height: 22),
            Text(x12oText(context, 'Bring your rival.'), style: Theme.of(context).textTheme.headlineLarge),
            SizedBox(height: 9),
            Text(
              'Play ${widget.mode == 'dominion' ? 'DOMINION' : 'CLASSIC'} online from two devices. Create a private room, share its invite code, and challenge your rival.',
              style: TextStyle(color: Palette.muted, height: 1.55),
            ),

            SizedBox(height: 27),
            _ActionPanel(
              title: 'FIND A RANDOM RIVAL',
              subtitle: 'Match with a player anywhere in the world.',
              icon: Icons.public_rounded,
              onTap: _busy ? null : _findRandomRival,
            ),
            SizedBox(height: 20),
            Center(child: Text(x12oText(context, 'OR PLAY WITH A FRIEND'), style: TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
            SizedBox(height: 20),
            Text(x12oText(context, 'YOUR PLAYER NAME'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            SizedBox(height: 9),
            TextField(
              controller: _nameController,
              maxLength: 18,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                counterText: '',
                hintText: x12oText(context, 'Enter a name'),
                filled: true,
                fillColor: Palette.panel,
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Palette.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Palette.line)),
              ),
            ),
            SizedBox(height: 22),
            _ActionPanel(
              title: 'CREATE A ROOM',
              subtitle: 'You play as X. Your friend joins as O.',
              icon: Icons.add_circle_outline_rounded,
              onTap: _busy ? null : () => _openRoom(create: true),
            ),
            SizedBox(height: 23),
            Row(children: [
              Expanded(child: Divider(color: Palette.line)),
              Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text(x12oText(context, 'OR JOIN A FRIEND'), style: TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
              Expanded(child: Divider(color: Palette.line)),
            ]),
            SizedBox(height: 20),
            Text(x12oText(context, 'ROOM INVITE CODE'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            SizedBox(height: 9),
            TextField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              onChanged: (value) {
                final normalized = value.toUpperCase().replaceAll(RegExp(r'[^A-HJ-NP-Z2-9]'), '');
                if (normalized != value) {
                  _codeController.value = _codeController.value.copyWith(
                    text: normalized,
                    selection: TextSelection.collapsed(offset: normalized.length),
                  );
                }
                setState(() {});
              },
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 5),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'ABCDEFGH',
                filled: true,
                fillColor: Palette.panel,
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Palette.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Palette.line)),
              ),
            ),
            SizedBox(height: 13),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy || _codeController.text.trim().length != 8
                    ? null
                    : () => _openRoom(create: false),
                icon: Icon(Icons.login_rounded),
                label: Text(x12oText(context, 'JOIN ROOM')),
              ),
            ),
            if (_busy) ...[
              SizedBox(height: 20),
              Center(child: CircularProgressIndicator(color: Palette.cyan)),
            ],
            if (_error != null) ...[
              SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(13),
                decoration: BoxDecoration(color: Palette.coral.withValues(alpha: .1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.coral.withValues(alpha: .3))),
                child: Text(x12oText(context, _error!), style: TextStyle(color: Palette.coral, fontSize: 12)),
              ),
            ],
            SizedBox(height: 24),
            Text(
              'Private rooms are for two players. Room codes expire after 24 hours. A disconnected player can reconnect using the same app session.',
              style: TextStyle(color: Palette.muted, fontSize: 10, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({required this.title, required this.subtitle, required this.icon, required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.panel,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: EdgeInsets.all(17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Palette.cyan.withValues(alpha: .32)),
        ),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: Palette.cyan.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: Palette.cyan)),
          SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x12oText(context, title), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            SizedBox(height: 4),
            Text(x12oText(context, subtitle), style: TextStyle(color: Palette.muted, fontSize: 10)),
          ])),
          Icon(Icons.arrow_forward_rounded, color: Palette.cyan),
        ]),
      ),
    ),
  );
}
