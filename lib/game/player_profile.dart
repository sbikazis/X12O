import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class X12OPlayerProfile {
  const X12OPlayerProfile({required this.name, required this.bio, required this.title, required this.avatarPath, this.country = '', this.region = ''});
  final String name, bio, title;
  final String? avatarPath;
  final String country, region;
  static const defaults = X12OPlayerProfile(name: 'Player', bio: 'Ready for the next move.', title: 'Rising Rival', avatarPath: null);
  X12OPlayerProfile copyWith({String? name, String? bio, String? title, String? avatarPath, String? country, String? region, bool clearAvatar = false}) => X12OPlayerProfile(name: name ?? this.name, bio: bio ?? this.bio, title: title ?? this.title, avatarPath: clearAvatar ? null : avatarPath ?? this.avatarPath, country: country ?? this.country, region: region ?? this.region);
}

class CloudProfileSnapshot {
  const CloudProfileSnapshot({required this.player, required this.leaderboard, required this.matches});
  final Map<String, dynamic> player;
  final List<Map<String, dynamic>> leaderboard;
  final List<Map<String, dynamic>> matches;
  int get rank {
    final index = leaderboard.indexWhere((entry) => entry['id'] == player['id']);
    return index < 0 ? 0 : index + 1;
  }
}

abstract final class X12OProfileStore {
  static const _nameKey = 'x12o_profile_name';
  static const _bioKey = 'x12o_profile_bio';
  static const _titleKey = 'x12o_profile_title';
  static const _avatarKey = 'x12o_profile_avatar';
  static const _countryKey = 'x12o_profile_country';
  static const _regionKey = 'x12o_profile_region';
  static const _onboardingKey = 'x12o_onboarding_v1';
  static const _cloudTokenKey = 'x12o_cloud_player_token';
  static const _apiBase = 'https://x12o-match.pubget.workers.dev';
  static Future<X12OPlayerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return X12OPlayerProfile(name: prefs.getString(_nameKey) ?? X12OPlayerProfile.defaults.name, bio: prefs.getString(_bioKey) ?? X12OPlayerProfile.defaults.bio, title: prefs.getString(_titleKey) ?? X12OPlayerProfile.defaults.title, avatarPath: prefs.getString(_avatarKey), country: prefs.getString(_countryKey) ?? '', region: prefs.getString(_regionKey) ?? '');
  }
  static Future<void> save(X12OPlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, profile.name.trim());
    await prefs.setString(_bioKey, profile.bio.trim());
    await prefs.setString(_titleKey, profile.title.trim());
    await prefs.setString(_countryKey, profile.country.trim());
    await prefs.setString(_regionKey, profile.region.trim());
    if (profile.avatarPath == null) { await prefs.remove(_avatarKey); } else { await prefs.setString(_avatarKey, profile.avatarPath!); }
    unawaited(_syncCloudProfile(prefs, profile));
  }

  static Future<String?> ensureCloudToken() async {
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString(_cloudTokenKey);
    final headers = <String, String>{'Content-Type': 'application/json'};
    try {
      if (token != null && token.isNotEmpty) {
        final check = await http.get(Uri.parse('$_apiBase/v1/players/me'),
          headers: {...headers, 'Authorization': 'Bearer $token'},
        ).timeout(const Duration(seconds: 8));
        if (check.statusCode == 200) return token;
        if (check.statusCode != 401) return null;
        await prefs.remove(_cloudTokenKey);
      }
      final profile = await load();
      final created = await http.post(Uri.parse('$_apiBase/v1/players'),
        headers: headers,
        body: jsonEncode({
          'name': profile.name, 'title': profile.title, 'bio': profile.bio,
          'country': profile.country, 'region': profile.region,
        }),
      ).timeout(const Duration(seconds: 8));
      if (created.statusCode != 201) return null;
      final data = jsonDecode(created.body) as Map<String, dynamic>;
      token = data['token'] as String?;
      if (token == null || token.isEmpty) return null;
      await prefs.setString(_cloudTokenKey, token);
      return token;
    } catch (_) {
      return null;
    }
  }

  static Future<CloudProfileSnapshot?> cloudSnapshot() async {
    final token = await ensureCloudToken();
    if (token == null) return null;
    final headers = {'Authorization': 'Bearer $token'};
    try {
      final responses = await Future.wait([
        http.get(Uri.parse('$_apiBase/v1/players/me'), headers: headers).timeout(const Duration(seconds: 10)),
        http.get(Uri.parse('$_apiBase/v1/leaderboard?limit=10')).timeout(const Duration(seconds: 10)),
        http.get(Uri.parse('$_apiBase/v1/players/me/matches?limit=8'), headers: headers).timeout(const Duration(seconds: 10)),
      ]);
      if (responses[0].statusCode != 200) return null;
      final profileData = jsonDecode(responses[0].body) as Map<String, dynamic>;
      final player = Map<String, dynamic>.from(profileData['player'] as Map);
      final leaderboardData = responses[1].statusCode == 200
          ? jsonDecode(responses[1].body) as Map<String, dynamic> : <String, dynamic>{};
      final historyData = responses[2].statusCode == 200
          ? jsonDecode(responses[2].body) as Map<String, dynamic> : <String, dynamic>{};
      final leaderboard = (leaderboardData['players'] as List<dynamic>? ?? const [])
          .map((entry) => Map<String, dynamic>.from(entry as Map)).toList();
      final matches = (historyData['matches'] as List<dynamic>? ?? const [])
          .map((entry) => Map<String, dynamic>.from(entry as Map)).toList();
      return CloudProfileSnapshot(player: player, leaderboard: leaderboard, matches: matches);
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> _friendApi(String path, {String method = 'GET', Map<String, dynamic>? body}) async {
    final token = await ensureCloudToken();
    if (token == null) return null;
    try {
      final uri = Uri.parse('$_apiBase$path');
      final headers = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
      final response = switch (method) {
        'POST' => await http.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 10)),
        'PATCH' => await http.patch(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 10)),
        'DELETE' => await http.delete(uri, headers: headers).timeout(const Duration(seconds: 10)),
        _ => await http.get(uri, headers: headers).timeout(const Duration(seconds: 10)),
      };
      final data = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body) as Map<String, dynamic>;
      return {'statusCode': response.statusCode, ...data};
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> searchPlayers(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];
    final result = await _friendApi('/v1/players/search?q=${Uri.encodeQueryComponent(q)}');
    return (result?['players'] as List<dynamic>? ?? const [])
        .map((entry) => Map<String, dynamic>.from(entry as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> friends() async {
    final result = await _friendApi('/v1/friends');
    return (result?['friends'] as List<dynamic>? ?? const [])
        .map((entry) => Map<String, dynamic>.from(entry as Map)).toList();
  }

  static Future<Map<String, dynamic>?> sendFriendRequest(String playerId) =>
      _friendApi('/v1/friends/requests', method: 'POST', body: {'playerId': playerId});

  static Future<Map<String, dynamic>?> respondFriendRequest(String playerId, {required bool accept}) =>
      _friendApi('/v1/friends/requests/$playerId', method: 'PATCH', body: {'action': accept ? 'accept' : 'decline'});

  static Future<Map<String, dynamic>?> removeFriend(String playerId) =>
      _friendApi('/v1/friends/$playerId', method: 'DELETE');

  static Future<List<Map<String, dynamic>>> challenges() async {
    final result = await _friendApi('/v1/challenges');
    return (result?['challenges'] as List<dynamic>? ?? const [])
        .map((entry) => Map<String, dynamic>.from(entry as Map)).toList();
  }

  static Future<Map<String, dynamic>?> sendChallenge(String playerId, {String mode = 'classic'}) =>
      _friendApi('/v1/challenges', method: 'POST', body: {'playerId': playerId, 'mode': mode});

  static Future<Map<String, dynamic>?> respondChallenge(String challengeId, {required String action}) =>
      _friendApi('/v1/challenges/$challengeId', method: 'PATCH', body: {'action': action});

  static Future<Map<String, dynamic>?> getChallenge(String challengeId) =>
      _friendApi('/v1/challenges/$challengeId');

  static Future<void> _syncCloudProfile(SharedPreferences prefs, X12OPlayerProfile profile) async {
    final uri = Uri.parse('$_apiBase/v1/players');
    final existingToken = prefs.getString(_cloudTokenKey);
    final headers = <String, String>{'Content-Type': 'application/json'};
    final payload = jsonEncode({
      'name': profile.name.trim(), 'title': profile.title.trim(),
      'bio': profile.bio.trim(), 'country': profile.country.trim(),
      'region': profile.region.trim(),
    });
    try {
      if (existingToken == null || existingToken.isEmpty) {
        final response = await http.post(uri, headers: headers, body: payload).timeout(const Duration(seconds: 8));
        if (response.statusCode == 201) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final token = data['token'];
          if (token is String && token.isNotEmpty) await prefs.setString(_cloudTokenKey, token);
        }
        return;
      }
      final response = await http.patch(Uri.parse('$_apiBase/v1/players/me'),
        headers: {...headers, 'Authorization': 'Bearer $existingToken'}, body: payload,
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode == 401) await prefs.remove(_cloudTokenKey);
    } catch (_) {
      // Local profile remains the source of truth while offline; retry on next save.
    }
  }
  static Future<bool> onboardingComplete() async => (await SharedPreferences.getInstance()).getBool(_onboardingKey) ?? false;
  static Future<void> completeOnboarding() async => (await SharedPreferences.getInstance()).setBool(_onboardingKey, true);
  static bool avatarExists(String? path) => path != null && path.isNotEmpty && File(path).existsSync();
}