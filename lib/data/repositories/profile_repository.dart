import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/user_skin_profile.dart';

/// SharedPreferences tabanlı kullanıcı cilt profili repository'si.
class ProfileRepository {
  const ProfileRepository();

  static const String storageKey = 'skinsafe_user_profile_v1';

  Future<UserSkinProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return UserSkinProfile.defaultProfile;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserSkinProfile.fromJson(map);
    } catch (_) {
      return UserSkinProfile.defaultProfile;
    }
  }

  Future<void> saveProfile(UserSkinProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(profile.toJson()));
  }

  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
