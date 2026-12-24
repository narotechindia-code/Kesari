import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/user_settings.dart';
import '../services/firebase_service.dart';

class SettingsRepository {
  final FirebaseService _firebaseService;
  static const String _keySettings = 'kesari_user_settings';
  static const String _keyProfile = 'kesari_user_profile';

  SettingsRepository(this._firebaseService);

  Future<UserSettings> loadSettings() async {
    // 1. Instant local load
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keySettings);
    UserSettings settings = UserSettings();
    if (jsonStr != null) {
      try {
        settings = UserSettings.fromJson(jsonDecode(jsonStr));
      } catch (_) {}
    }

    // 2. Non-blocking remote sync
    _firebaseService.fetchSettings().then((remoteSettings) {
      if (remoteSettings != null) {
        _cacheSettingsLocally(remoteSettings);
      }
    }).catchError((_) {});

    return settings;
  }

  Future<void> saveSettings(UserSettings settings) async {
    await _cacheSettingsLocally(settings);
    await _firebaseService.saveSettings(settings);
  }

  Future<void> _cacheSettingsLocally(UserSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  Future<UserProfile> loadProfile() async {
    // 1. Instant local load
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyProfile);
    UserProfile profile = UserProfile();
    if (jsonStr != null) {
      try {
        profile = UserProfile.fromJson(jsonDecode(jsonStr));
      } catch (_) {}
    }

    // 2. Non-blocking remote sync
    _firebaseService.fetchProfile().then((remoteProfile) {
      if (remoteProfile != null) {
        _cacheProfileLocally(remoteProfile);
      }
    }).catchError((_) {});

    return profile;
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _cacheProfileLocally(profile);
    await _firebaseService.saveProfile(profile);
  }

  Future<void> _cacheProfileLocally(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProfile, jsonEncode(profile.toJson()));
  }
}
