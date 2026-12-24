import 'package:flutter/material.dart';

class UserSettings {
  final ThemeMode themeMode;
  final Color accentColor;
  final String language;
  final String thinkingMode; // 'Fast', 'Medium', 'High'
  final bool emojiUsage;
  final String aiCharacter;
  final bool pushNotifications;
  final bool locationEnabled;

  UserSettings({
    this.themeMode = ThemeMode.system,
    this.accentColor = const Color(0xFFFF9933),
    this.language = 'English',
    this.thinkingMode = 'Medium',
    this.emojiUsage = true,
    this.aiCharacter = 'Helpful Assistant',
    this.pushNotifications = true,
    this.locationEnabled = false,
  });

  UserSettings copyWith({
    ThemeMode? themeMode,
    Color? accentColor,
    String? language,
    String? thinkingMode,
    bool? emojiUsage,
    String? aiCharacter,
    bool? pushNotifications,
    bool? locationEnabled,
  }) {
    return UserSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      language: language ?? this.language,
      thinkingMode: thinkingMode ?? this.thinkingMode,
      emojiUsage: emojiUsage ?? this.emojiUsage,
      aiCharacter: aiCharacter ?? this.aiCharacter,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      locationEnabled: locationEnabled ?? this.locationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'accentColor': accentColor.toARGB32(),
        'language': language,
        'thinkingMode': thinkingMode,
        'emojiUsage': emojiUsage,
        'aiCharacter': aiCharacter,
        'pushNotifications': pushNotifications,
        'locationEnabled': locationEnabled,
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    ThemeMode mode = ThemeMode.system;
    if (json['themeMode'] == 'light') mode = ThemeMode.light;
    if (json['themeMode'] == 'dark') mode = ThemeMode.dark;

    return UserSettings(
      themeMode: mode,
      accentColor: Color(json['accentColor'] ?? 0xFFFF9933),
      language: json['language'] ?? 'English',
      thinkingMode: json['thinkingMode'] ?? 'Medium',
      emojiUsage: json['emojiUsage'] ?? true,
      aiCharacter: json['aiCharacter'] ?? 'Helpful Assistant',
      pushNotifications: json['pushNotifications'] ?? true,
      locationEnabled: json['locationEnabled'] ?? false,
    );
  }
}
