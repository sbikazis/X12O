import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/io.dart';

import '../game/player_profile.dart';

const _nexusApiBase = 'https://x12o-match.pubget.workers.dev';

class NexusOnlineSession {
  const NexusOnlineSession({
    required this.protocol,
    required this.roomCode,
    required this.seat,
    required this.token,
    required this.inviteUrl,
    required this.state,
    required this.apiBase,
  });

  final int protocol;
  final String roomCode;
  final String seat;
  final String token;
  final String inviteUrl;
  final Map<String, dynamic> state;
  final String apiBase;

  NexusOnlineConnection connect() {
    final uri = Uri.parse(apiBase + '/v2/nexus/rooms/' + roomCode + '/connect')
        .replace(scheme: 'wss');
    final channel = IOWebSocketChannel.connect(
      uri,
      headers: {'Authorization': 'Bearer ' + token},
      pingInterval: const Duration(seconds: 20),
    );
    return NexusOnlineConnection(channel);
  }

  factory NexusOnlineSession.fromJson(Map<String, dynamic> json) {
    final rawState = json['state'];
    if (rawState is! Map) {
      throw const FormatException('NEXUS session state is not available yet.');
    }
    final protocol = (json['protocol'] as num?)?.toInt() ?? 1;
    if (protocol != 1) {
      throw const FormatException('This NEXUS server protocol is not supported by this app version.');
    }
    return NexusOnlineSession(
      protocol: protocol,
      roomCode: json['roomCode'] as String,
      seat: json['seat'] as String,
      token: json['token'] as String,
      inviteUrl: json['inviteUrl'] as String? ?? '',
      state: Map<String, dynamic>.from(rawState),
      apiBase: NexusOnlineClient.apiBase,
    );
  }
}

class NexusOnlineConnection {
  NexusOnlineConnection(this._channel);

  final IOWebSocketChannel _channel;
  Stream<Map<String, dynamic>> get messages => _channel.stream.map((event) {
    final decoded = jsonDecode(event as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid NEXUS server message.');
    }
    return decoded;
  });

  void sendAction({required int revision, required Map<String, dynamic> action}) {
    _send({'protocol': 1, 'type': 'action', 'seq': revision, 'action': action});
  }

  void sendAbility({required int revision, required Map<String, dynamic> ability}) {
    _send({'protocol': 1, 'type': 'ability', 'seq': revision, 'ability': ability});
  }

  void surrender({required int revision}) {
    _send({'protocol': 1, 'type': 'surrender', 'seq': revision});
  }

  void _send(Map<String, dynamic> command) {
    _channel.sink.add(jsonEncode(command));
  }

  Future<void> close() => _channel.sink.close();
}

class NexusQueueTicket {
  const NexusQueueTicket({
    required this.ticket,
    required this.status,
    this.session,
  });

  final String ticket;
  final String status;
  final NexusOnlineSession? session;

  factory NexusQueueTicket.fromJson(Map<String, dynamic> json) {
    final rawSession = json['session'];
    return NexusQueueTicket(
      ticket: json['ticket'] as String? ?? '',
      status: json['status'] as String? ?? 'not_found',
      session: rawSession is Map
          ? NexusOnlineSession.fromJson(Map<String, dynamic>.from(rawSession))
          : null,
    );
  }
}

class NexusReplayData {
  const NexusReplayData({required this.match, required this.events});

  final Map<String, dynamic> match;
  final List<Map<String, dynamic>> events;

  factory NexusReplayData.fromJson(Map<String, dynamic> json) {
    if ((json['replayVersion'] as num?)?.toInt() != 1) {
      throw const FormatException('This NEXUS replay version is not supported.');
    }
    final rawMatch = json['match'];
    final rawEvents = json['events'];
    if (rawMatch is! Map || rawEvents is! List) {
      throw const FormatException('The NEXUS replay is incomplete.');
    }
    return NexusReplayData(
      match: Map<String, dynamic>.from(rawMatch),
      events: rawEvents.whereType<Map>().map(
        (event) => Map<String, dynamic>.from(event),
      ).toList(growable: false),
    );
  }
}

class NexusPublicQueueResult {
  const NexusPublicQueueResult({
    required this.status,
    required this.ticket,
    this.session,
  });

  final String status;
  final String ticket;
  final NexusOnlineSession? session;
}

abstract final class NexusOnlineClient {
  static const apiBase = String.fromEnvironment(
    'X12O_MATCH_API',
    defaultValue: _nexusApiBase,
  );

  static Future<Map<String, String>> _headers() async {
    final token = await X12OProfileStore.ensureCloudToken();
    if (token == null) {
      throw StateError('Your online player profile could not be verified.');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ' + token,
    };
  }

  static Future<NexusReplayData> fetchReplay(String matchId) async {
    final safeId = matchId.trim();
    if (!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(safeId)) {
      throw ArgumentError.value(matchId, 'matchId', 'Invalid NEXUS match ID.');
    }
    final response = await http.get(
      Uri.parse(apiBase + '/v2/nexus/matches/' + safeId + '/replay'),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 15));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS replay service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code = decoded['error'];
      throw StateError(switch (code) {
        'FORBIDDEN' => 'This match replay is private to its players.',
        'MATCH_NOT_FOUND' => 'The NEXUS replay could not be found.',
        'REPLAY_NOT_AVAILABLE' => 'This older match does not have a saved replay.',
        'UNAUTHORIZED' => 'Your online player profile could not be verified.',
        _ => 'Could not load the NEXUS replay. Please try again.',
      });
    }
    return NexusReplayData.fromJson(decoded);
  }

  static Future<NexusQueueTicket> enqueuePublicMatch(
    List<String> forces, {
    String format = 'standard_nexus',
  }) async {
    if (forces.length != 2 || forces.toSet().length != 2) {
      throw ArgumentError('Choose exactly two different NEXUS forces.');
    }
    final response = await http.post(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/join'),
      headers: await _headers(),
      body: jsonEncode({'forces': forces, 'format': format}),
    ).timeout(const Duration(seconds: 15));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS matchmaking service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    return NexusQueueTicket.fromJson(decoded);
  }

  static Future<NexusQueueTicket> pollPublicMatch(String ticket) async {
    final response = await http.get(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/' + Uri.encodeComponent(ticket)),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS matchmaking service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    return NexusQueueTicket.fromJson(decoded);
  }

  static Future<void> cancelPublicMatch(String ticket) async {
    final response = await http.delete(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/' + Uri.encodeComponent(ticket)),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Could not cancel the NEXUS matchmaking search.');
    }
  }

  static Future<NexusPublicQueueResult> enqueuePublicMatch(
    List<String> forces, {
    String format = 'standard_nexus',
  }) async {
    if (forces.length != 2 || forces.toSet().length != 2) {
      throw ArgumentError('Choose exactly two different NEXUS forces.');
    }
    final response = await http.post(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/join'),
      headers: await _headers(),
      body: jsonEncode({'forces': forces, 'format': format}),
    ).timeout(const Duration(seconds: 15));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS matchmaking service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    final rawSession = decoded['session'];
    return NexusPublicQueueResult(
      status: decoded['status'] as String? ?? 'not_found',
      ticket: decoded['ticket'] as String? ?? '',
      session: rawSession is Map
          ? NexusOnlineSession.fromJson(Map<String, dynamic>.from(rawSession))
          : null,
    );
  }

  static Future<NexusPublicQueueResult> pollPublicMatch(String ticket) async {
    final safeTicket = ticket.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{30,64}$').hasMatch(safeTicket)) {
      throw ArgumentError.value(ticket, 'ticket', 'Invalid NEXUS matchmaking ticket.');
    }
    final response = await http.get(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/' + safeTicket),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS matchmaking service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    final rawSession = decoded['session'];
    return NexusPublicQueueResult(
      status: decoded['status'] as String? ?? 'not_found',
      ticket: decoded['ticket'] as String? ?? safeTicket,
      session: rawSession is Map
          ? NexusOnlineSession.fromJson(Map<String, dynamic>.from(rawSession))
          : null,
    );
  }

  static Future<void> cancelPublicMatch(String ticket) async {
    final safeTicket = ticket.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{30,64}$').hasMatch(safeTicket)) {
      throw ArgumentError.value(ticket, 'ticket', 'Invalid NEXUS matchmaking ticket.');
    }
    final response = await http.delete(
      Uri.parse(apiBase + '/v2/nexus/matchmaking/' + safeTicket),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = jsonDecode(response.body);
      throw StateError(_friendlyError(
        decoded is Map<String, dynamic> ? decoded['error'] as String? : null,
      ));
    }
  }

  static Future<NexusOnlineSession> createRoom(
    List<String> forces, {
    String format = 'standard_nexus',
  }) => _roomRequest('/v2/nexus/rooms', forces, create: true, format: format);

  static Future<NexusOnlineSession> joinRoom(
    String roomCode,
    List<String> forces,
  ) => _roomRequest(
    '/v2/nexus/rooms/' + roomCode.trim().toUpperCase() + '/join',
    forces,
    create: false,
  );

  static Future<NexusOnlineSession> waitForOpponent(
    NexusOnlineSession hostSession, {
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final startedAt = DateTime.now();
    while (DateTime.now().difference(startedAt) < timeout) {
      final response = await http.get(
        Uri.parse(hostSession.apiBase + '/v2/nexus/rooms/' + hostSession.roomCode),
      ).timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(response.body);
      if (response.statusCode == 404) {
        throw StateError('The NEXUS room expired before a rival joined.');
      }
      if (decoded is! Map<String, dynamic> || decoded['state'] is! Map) {
        throw const FormatException('The NEXUS server returned an invalid room snapshot.');
      }
      final snapshot = Map<String, dynamic>.from(decoded['state'] as Map);
      final gameState = snapshot['state'];
      if (snapshot['status'] == 'playing' && gameState is Map) {
        return NexusOnlineSession(
          protocol: hostSession.protocol,
          roomCode: hostSession.roomCode,
          seat: hostSession.seat,
          token: hostSession.token,
          inviteUrl: hostSession.inviteUrl,
          state: Map<String, dynamic>.from(gameState),
          apiBase: hostSession.apiBase,
        );
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    throw TimeoutException('No rival joined the NEXUS room in time.');
  }

  static Future<NexusOnlineSession> _roomRequest(
    String path,
    List<String> forces, {
    required bool create,
    String? format,
  }) async {
    if (forces.length != 2 || forces.toSet().length != 2) {
      throw ArgumentError('Choose exactly two different NEXUS forces.');
    }
    final response = await http.post(
      Uri.parse(apiBase + path),
      headers: await _headers(),
      body: jsonEncode({
        'forces': forces,
        if (create && format != null) 'format': format,
      }),
    ).timeout(const Duration(seconds: 15));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The NEXUS server returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_friendlyError(decoded['error'] as String?));
    }
    final roomSnapshot = decoded['state'];
    final gameState = roomSnapshot is Map && roomSnapshot.containsKey('state')
        ? roomSnapshot['state']
        : roomSnapshot;
    final session = <String, dynamic>{...decoded, 'state': gameState};
    if (create && roomSnapshot is Map && roomSnapshot['status'] == 'waiting') {
      session['state'] = <String, dynamic>{'status': 'waiting', 'protocol': 1};
    }
    return NexusOnlineSession.fromJson(session);
  }

  static String _friendlyError(String? code) => switch (code) {
    'ROOM_FULL' => 'This NEXUS room already has two players.',
    'ROOM_NOT_FOUND' => 'NEXUS room not found or expired.',
    'INVALID_FORCE_SELECTION' => 'Choose exactly two different forces.',
    'INVALID_MATCH_FORMAT' => 'Choose a supported NEXUS match format.',
    'MATCHMAKING_UNAVAILABLE' => 'Public matchmaking is temporarily unavailable.',
    'QUEUE_TICKET_NOT_FOUND' => 'Your matchmaking search expired. Start a new search.',
    'CANNOT_JOIN_OWN_ROOM' => 'You cannot join your own room.',
    'UNAUTHORIZED' => 'Your online player profile could not be verified.',
    _ => 'Could not connect to the NEXUS room. Please try again.',
  };
}
