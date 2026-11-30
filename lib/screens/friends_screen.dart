import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../game/player_profile.dart';
import '../l10n/translations.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _search = TextEditingController();
  Timer? _searchTimer;
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _results = [];
  bool _loading = true;
  bool _searching = false;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final friends = await X12OProfileStore.friends();
    if (!mounted) return;
    setState(() {
      _friends = friends;
      _loading = false;
    });
  }

  void _onSearch(String value) {
    _searchTimer?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchTimer = Timer(const Duration(milliseconds: 320), () async {
      final results = await X12OProfileStore.searchPlayers(value);
      if (mounted) {
        setState(() {
          _results = results;
          _searching = false;
        });
      }
    });
  }

  Future<void> _sendRequest(Map<String, dynamic> player) async {
    final id = player['id'].toString();
    setState(() => _busyId = id);
    final successMessage = x12oText(context, 'FRIEND REQUEST SENT');
    final acceptedMessage = x12oText(context, 'YOU ARE NOW FRIENDS');
    final errorMessage = x12oText(context, 'COULD NOT SEND REQUEST');
    final duplicateMessage = x12oText(context, 'ALREADY CONNECTED OR REQUEST SENT');
    final result = await X12OProfileStore.sendFriendRequest(id);
    if (!mounted) return;
    setState(() => _busyId = null);
    final status = result?['statusCode'] as int? ?? 0;
    if (status == 201 || result?['status'] == 'accepted') {
      _onSearch(_search.text);
      await _refresh();
      _message(status == 201 ? successMessage : acceptedMessage);
    } else {
      _message(status == 409 ? duplicateMessage : errorMessage);
    }
  }

  Future<void> _respond(Map<String, dynamic> player, {required bool accept}) async {
    final id = player['id'].toString();
    setState(() => _busyId = id);
    final successMessage = x12oText(context, accept ? 'FRIEND REQUEST ACCEPTED' : 'REQUEST DECLINED');
    final errorMessage = x12oText(context, 'ACTION FAILED. TRY AGAIN.');
    final result = await X12OProfileStore.respondFriendRequest(id, accept: accept);
    if (!mounted) return;
    setState(() => _busyId = null);
    if (result?['statusCode'] == 200) {
      await _refresh();
      _message(successMessage);
    } else {
      _message(errorMessage);
    }
  }

  Future<void> _remove(Map<String, dynamic> player) async {
    final id = player['id'].toString();
    setState(() => _busyId = id);
    final successMessage = x12oText(context, 'FRIEND REMOVED');
    final errorMessage = x12oText(context, 'ACTION FAILED. TRY AGAIN.');
    final result = await X12OProfileStore.removeFriend(id);
    if (!mounted) return;
    setState(() => _busyId = null);
    if (result?['statusCode'] == 200) {
      await _refresh();
      _message(successMessage);
    } else {
      _message(errorMessage);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final incoming = _friends.where((item) => item['direction'] == 'incoming').toList();
    final outgoing = _friends.where((item) => item['direction'] == 'outgoing').toList();
    final accepted = _friends.where((item) => item['direction'] == 'friend').toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(x12oText(context, 'YOUR ALLIANCE'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
        actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0A1421), Color(0xFF101E2D), Color(0xFF0A1421)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Palette.cyan))
            : RefreshIndicator(
                color: Palette.cyan,
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 34),
                  children: [
                    _intro(),
                    const SizedBox(height: 18),
                    _searchBox(),
                    if (_search.text.trim().length >= 2) ...[
                      const SizedBox(height: 13),
                      _sectionTitle('PLAYER DISCOVERY', _results.length),
                      if (_searching)
                        const Padding(padding: EdgeInsets.all(22), child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Palette.cyan)))
                      else if (_results.isEmpty)
                        _empty('NO PLAYERS FOUND')
                      else
                        ..._results.map(_searchResult),
                    ],
                    const SizedBox(height: 23),
                    _sectionTitle('INCOMING REQUESTS', incoming.length),
                    if (incoming.isEmpty) _empty('NO PENDING REQUESTS')
                    else ...incoming.map((player) => _playerTile(player, type: 'incoming')),
                    const SizedBox(height: 21),
                    _sectionTitle('YOUR FRIENDS', accepted.length),
                    if (accepted.isEmpty) _empty('YOUR ALLIANCE IS WAITING')
                    else ...accepted.map((player) => _playerTile(player, type: 'friend')),
                    if (outgoing.isNotEmpty) ...[
                      const SizedBox(height: 21),
                      _sectionTitle('SENT REQUESTS', outgoing.length),
                      ...outgoing.map((player) => _playerTile(player, type: 'outgoing')),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _intro() => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: Palette.violet.withValues(alpha: .35)),
      gradient: const LinearGradient(colors: [Color(0xFF30274E), Color(0xFF18283C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(color: Palette.violet.withValues(alpha: .17), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.groups_rounded, color: Palette.violet, size: 26)),
      const SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(x12oText(context, 'BUILD YOUR ALLIANCE'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .7)),
        const SizedBox(height: 5),
        Text(x12oText(context, 'Find rivals, connect with friends and prepare your next battle.'), style: const TextStyle(color: Palette.muted, fontSize: 10, height: 1.5)),
      ])),
    ]),
  );

  Widget _searchBox() => Container(
    decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Palette.line)),
    child: TextField(
      controller: _search,
      onChanged: _onSearch,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: x12oText(context, 'SEARCH PLAYER NAME'),
        prefixIcon: const Icon(Icons.search_rounded, color: Palette.cyan),
        suffixIcon: _search.text.isEmpty ? null : IconButton(onPressed: () {
          _search.clear();
          setState(() => _results = []);
        }, icon: const Icon(Icons.close_rounded, size: 18)),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
      ),
    ),
  );

  Widget _sectionTitle(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Text(x12oText(context, title), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Palette.muted)),
      const SizedBox(width: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: Palette.cyan.withValues(alpha: .12), borderRadius: BorderRadius.circular(8)), child: Text('$count', style: const TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900))),
    ]),
  );

  Widget _searchResult(Map<String, dynamic> player) {
    final status = player['friendship_status']?.toString() ?? 'none';
    final id = player['id'].toString();
    final busy = _busyId == id;
    final canAdd = status == 'none';
    final label = status == 'accepted' ? 'CONNECTED' : status == 'pending' ? 'REQUEST SENT' : status == 'incoming' ? 'THEY INVITED YOU' : 'ADD FRIEND';
    return _playerTile(player, type: 'search', trailing: busy
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Palette.cyan))
        : canAdd
            ? IconButton(onPressed: () => _sendRequest(player), icon: const Icon(Icons.person_add_alt_1_rounded, color: Palette.cyan))
            : Text(x12oText(context, label), style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Palette.cyan)));
  }

  Widget _playerTile(Map<String, dynamic> player, {required String type, Widget? trailing}) {
    final id = player['id'].toString();
    final busy = _busyId == id;
    final name = (player['name'] ?? 'Player').toString();
    final rating = (player['rating'] ?? 1000).toString();
    Widget action = trailing ?? const SizedBox.shrink();
    if (trailing == null && type == 'incoming') {
      action = busy
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Palette.cyan))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: x12oText(context, 'ACCEPT'), onPressed: () => _respond(player, accept: true), icon: const Icon(Icons.check_circle_rounded, color: Palette.lime, size: 20)),
              IconButton(tooltip: x12oText(context, 'DECLINE'), onPressed: () => _respond(player, accept: false), icon: const Icon(Icons.close_rounded, color: Palette.coral, size: 20)),
            ]);
    } else if (trailing == null && type == 'friend') {
      action = IconButton(tooltip: x12oText(context, 'REMOVE FRIEND'), onPressed: () => _remove(player), icon: const Icon(Icons.person_remove_alt_1_rounded, color: Palette.muted, size: 19));
    } else if (trailing == null && type == 'outgoing') {
      action = Text(x12oText(context, 'PENDING'), style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w900));
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(13), border: Border.all(color: Palette.line)),
      child: Row(children: [
        Container(width: 37, height: 37, decoration: BoxDecoration(color: Palette.cyan.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Center(child: Text(name.isNotEmpty ? name.characters.first.toUpperCase() : 'X', style: const TextStyle(color: Palette.cyan, fontSize: 15, fontWeight: FontWeight.w900)))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text('${player['title'] ?? 'Rising Rival'}  ·  ${player['country'] ?? 'WORLD'}  ·  $rating ELO', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 8)),
        ])),
        action,
      ]),
    );
  }

  Widget _empty(String label) => Container(
    margin: const EdgeInsets.only(bottom: 5),
    padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 14),
    decoration: BoxDecoration(color: Palette.panel.withValues(alpha: .55), borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.line)),
    child: Center(child: Text(x12oText(context, label), style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .6))),
  );
}
