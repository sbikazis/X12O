import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/io.dart';

import '../game/player_profile.dart';

const _defaultApiBase = 'https://x12o-match.pubget.workers.dev';

class OnlineRoomState {
  const OnlineRoomState({
    required this.roomCode,
    required this.status,
    required this.mode,
    required this.totalMoves,
    required this.playerX,
    required this.playerO,
    required this.board,
    required this.turn,
    required this.xScore,
    required this.oScore,
    required this.moves,
    required this.revision,
    required this.lastMove,
    required this.winner,
    required this.xMomentum,
    required this.oMomentum,
    required this.hotZoneIndex,
    required this.hotZoneClaimedZone,
    required this.hotZoneClaimedEpoch,
    required this.hotZoneEpoch,
    required this.hotZoneClaimedBy,
    required this.finalClash,
    required this.lastMoveBonusPoints,
    required this.lastMoveEvents,
    required this.xEnergy,
    required this.oEnergy,
    required this.protectedCells,
    required this.blockedCells,
    required this.doubleMoveFor,
    required this.scannerPenaltyPlayers,
    required this.scannerHints,
  });

  final String roomCode;
  final String status;
  final String mode;
  final int totalMoves;
  final String? playerX;
  final String? playerO;
  final List<String?> board;
  final String turn;
  final int xScore;
  final int oScore;
  final int moves;
  final int revision;
  final int? lastMove;
  final String? winner;
  final int xMomentum;
  final int oMomentum;
  final int hotZoneIndex;
  final int hotZoneClaimedZone;
  final int hotZoneClaimedEpoch;
  final int hotZoneEpoch;
  final String? hotZoneClaimedBy;
  final bool finalClash;
  final int lastMoveBonusPoints;
  final List<String> lastMoveEvents;
  final int xEnergy;
  final int oEnergy;
  final List<int> protectedCells;
  final List<int> blockedCells;
  final String? doubleMoveFor;
  final List<String> scannerPenaltyPlayers;
  final List<int> scannerHints;

  factory OnlineRoomState.fromJson(Map<String, dynamic> json) {
    final players = Map<String, dynamic>.from(json['players'] as Map);
    final rawBoard = json['board'] as List<dynamic>;
    final moves = (json['moves'] as num).toInt();
    final totalMoves = (json['totalMoves'] as num? ?? moves).toInt();
    if (rawBoard.length != 144) {
      throw const FormatException('The room returned an invalid board.');
    }
    return OnlineRoomState(
      roomCode: json['roomCode'] as String,
      status: json['status'] as String,
      mode: json['mode'] as String? ?? 'classic',
      totalMoves: totalMoves,
      playerX: players['x'] as String?,
      playerO: players['o'] as String?,
      board: List.unmodifiable(rawBoard.map((mark) => mark as String?)),
      turn: json['turn'] as String,
      xScore: (json['xScore'] as num).toInt(),
      oScore: (json['oScore'] as num).toInt(),
      moves: moves,
      revision: (json['revision'] as num).toInt(),
      lastMove: (json['lastMove'] as num?)?.toInt(),
      winner: json['winner'] as String?,
      xMomentum: (json['xMomentum'] as num? ?? 0).toInt(),
      oMomentum: (json['oMomentum'] as num? ?? 0).toInt(),
      hotZoneIndex: (json['hotZoneIndex'] as num? ?? (totalMoves ~/ 12).clamp(0, 15)).toInt(),
      hotZoneClaimedZone: (json['hotZoneClaimedZone'] as num? ?? -1).toInt(),
      hotZoneClaimedEpoch: (json['hotZoneClaimedEpoch'] as num? ?? -1).toInt(),
      hotZoneEpoch: (json['hotZoneEpoch'] as num? ?? totalMoves ~/ 12).toInt(),
      hotZoneClaimedBy: json['hotZoneClaimedBy'] as String?,
      finalClash: json['finalClash'] as bool? ?? moves >= 132,
      lastMoveBonusPoints: (json['lastMoveBonusPoints'] as num? ?? 0).toInt(),
      lastMoveEvents: List<String>.unmodifiable((json['lastMoveEvents'] as List<dynamic>? ?? const []).map((event) => event.toString())),
      xEnergy: (json['xEnergy'] as num? ?? 2).toInt(),
      oEnergy: (json['oEnergy'] as num? ?? 2).toInt(),
      protectedCells: List<int>.unmodifiable((json['protectedCells'] as List<dynamic>? ?? const []).map((value) => (value as num).toInt())),
      blockedCells: List<int>.unmodifiable((json['blockedCells'] as List<dynamic>? ?? const []).map((value) => (value as num).toInt())),
      doubleMoveFor: json['doubleMoveFor'] as String?,
      scannerPenaltyPlayers: List<String>.unmodifiable((json['scannerPenaltyPlayers'] as List<dynamic>? ?? const []).map((value) => value.toString())),
      scannerHints: List<int>.unmodifiable((json['scannerHints'] as List<dynamic>? ?? const []).map((value) => (value as num).toInt())),
    );
  }
}

class OnlineRoomSession {
  const OnlineRoomSession({
    required this.roomCode,
    required this.seat,
    required this.token,
    required this.inviteUrl,
    required this.apiBase,
    required this.initialState,
  });

  final String roomCode;
  final String seat;
  final String token;
  final String inviteUrl;
  final String apiBase;
  final OnlineRoomState initialState;

  IOWebSocketChannel connect() {
    final uri = Uri.parse('$apiBase/v1/rooms/$roomCode/connect')
        .replace(scheme: 'wss');
    return IOWebSocketChannel.connect(
      uri,
      headers: {'Authorization': 'Bearer $token'},
      pingInterval: const Duration(seconds: 25),
    );
  }
}

abstract final class OnlineMatchClient {
  static const apiBase = String.fromEnvironment(
    'X12O_MATCH_API',
    defaultValue: _defaultApiBase,
  );

  static Future<Map<String, String>> _authHeaders() async {
    final token = await X12OProfileStore.ensureCloudToken();
    if (token == null) throw StateError('Your online player profile could not be verified. Check your connection and try again.');
    return {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'};
  }

  static Future<OnlineRoomSession> createRoom(String name, {String mode = 'classic'}) =>
      _requestRoom('/v1/rooms', name, method: 'POST', mode: mode);

  static Future<OnlineRoomSession> joinRoom(String code, String name) =>
      _requestRoom('/v1/rooms/${code.trim().toUpperCase()}/join', name, method: 'POST');


  static Future<OnlineRoomSession> findRandomMatch(String name, {String mode = 'classic', Duration timeout = const Duration(seconds: 120)}) async {
    final start = DateTime.now();
    final headers = await _authHeaders();
    final joined = await http.post(Uri.parse('$apiBase/v1/matchmaking/join'),
      headers: headers,
      body: jsonEncode({'name': name.trim(), 'mode': mode}),
    ).timeout(const Duration(seconds: 15));
    final first = jsonDecode(joined.body) as Map<String, dynamic>;
    if (joined.statusCode < 200 || joined.statusCode >= 300) {
      throw StateError(_friendlyError(first['error'] as String?));
    }
    if (first['status'] == 'matched') return _sessionFromJson(Map<String, dynamic>.from(first['session'] as Map));
    final ticket = first['ticket'] as String;
    try {
      while (DateTime.now().difference(start) < timeout) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final response = await http.get(Uri.parse('$apiBase/v1/matchmaking/$ticket'), headers: headers).timeout(const Duration(seconds: 10));
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (response.statusCode == 404) throw StateError('Matchmaking ticket expired. Please try again.');
        if (data['status'] == 'matched') return _sessionFromJson(Map<String, dynamic>.from(data['session'] as Map));
      }
      throw StateError('No rival found yet. Try again in a moment.');
    } finally {
      try { await http.delete(Uri.parse('$apiBase/v1/matchmaking/$ticket'), headers: headers).timeout(const Duration(seconds: 5)); } catch (_) {}
    }
  }

  static OnlineRoomSession sessionFromJson(Map<String, dynamic> decoded) => _sessionFromJson(decoded);

  static OnlineRoomSession _sessionFromJson(Map<String, dynamic> decoded) => OnlineRoomSession(
    roomCode: decoded['roomCode'] as String,
    seat: decoded['seat'] as String,
    token: decoded['token'] as String,
    inviteUrl: decoded['inviteUrl'] as String? ?? '$apiBase/invite/' + (decoded['roomCode'] as String),
    apiBase: apiBase,
    initialState: OnlineRoomState.fromJson(Map<String, dynamic>.from(decoded['state'] as Map)),
  );

  static Future<OnlineRoomSession> _requestRoom(
    String path,
    String name, {
    required String method,
    String mode = 'classic',
  }) async {
    final uri = Uri.parse('$apiBase$path');
    final headers = await _authHeaders();
    final response = method == 'POST'
        ? await http.post(
            uri,
            headers: headers,
            body: jsonEncode({'name': name.trim(), 'mode': mode}),
          ).timeout(const Duration(seconds: 15))
        : await http.get(uri).timeout(const Duration(seconds: 15));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The match server returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    return _sessionFromJson(decoded);
  }

  static String _friendlyError(String? code) => switch (code) {
    'ROOM_FULL' => 'This room already has two players.',
    'ROOM_NOT_FOUND' => 'Room not found. Check the code or create a new room.',
    'ROOM_CREATION_FAILED' => 'Could not create a room. Please try again.',
    _ => 'Could not connect to the room. Please try again.',
  };
}
