import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class X12OPlayerProfile {
  const X12OPlayerProfile({required this.name, required this.bio, required this.title, required this.avatarPath});
  final String name, bio, title;
  final String? avatarPath;
  static const defaults = X12OPlayerProfile(name: 'Player', bio: 'Ready for the next move.', title: 'Rising Rival', avatarPath: null);
  X12OPlayerProfile copyWith({String? name, String? bio, String? title, String? avatarPath, bool clearAvatar = false}) => X12OPlayerProfile(name: name ?? this.name, bio: bio ?? this.bio, title: title ?? this.title, avatarPath: clearAvatar ? null : avatarPath ?? this.avatarPath);
}

abstract final class X12OProfileStore {
  static const _nameKey = 'x12o_profile_name';
  static const _bioKey = 'x12o_profile_bio';
  static const _titleKey = 'x12o_profile_title';
  static const _avatarKey = 'x12o_profile_avatar';
  static Future<X12OPlayerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return X12OPlayerProfile(name: prefs.getString(_nameKey) ?? X12OPlayerProfile.defaults.name, bio: prefs.getString(_bioKey) ?? X12OPlayerProfile.defaults.bio, title: prefs.getString(_titleKey) ?? X12OPlayerProfile.defaults.title, avatarPath: prefs.getString(_avatarKey));
  }
  static Future<void> save(X12OPlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, profile.name.trim());
    await prefs.setString(_bioKey, profile.bio.trim());
    await prefs.setString(_titleKey, profile.title.trim());
    if (profile.avatarPath == null) { await prefs.remove(_avatarKey); } else { await prefs.setString(_avatarKey, profile.avatarPath!); }
  }
  static bool avatarExists(String? path) => path != null && path.isNotEmpty && File(path).existsSync();
}