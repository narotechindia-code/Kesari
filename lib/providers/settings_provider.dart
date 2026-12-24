import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../models/user_settings.dart';
import '../repositories/settings_repository.dart';
import 'auth_provider.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return SettingsRepository(firebaseService);
});

class SettingsState {
  final UserSettings settings;
  final UserProfile profile;
  final bool isZenMode;
  final bool isLoading;

  SettingsState({
    required this.settings,
    required this.profile,
    this.isZenMode = false,
    this.isLoading = false,
  });

  SettingsState copyWith({
    UserSettings? settings,
    UserProfile? profile,
    bool? isZenMode,
    bool? isLoading,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      profile: profile ?? this.profile,
      isZenMode: isZenMode ?? this.isZenMode,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final SettingsRepository _repository;

  SettingsNotifier(this._repository)
      : super(SettingsState(
          settings: UserSettings(),
          profile: UserProfile(),
          isLoading: true,
        )) {
    loadData();
  }

  Future<void> loadData() async {
    final settings = await _repository.loadSettings();
    final profile = await _repository.loadProfile();
    state = state.copyWith(settings: settings, profile: profile, isLoading: false);
  }

  Future<void> updateSettings(UserSettings newSettings) async {
    state = state.copyWith(settings: newSettings);
    unawaited(_repository.saveSettings(newSettings).catchError((_) {}));
  }

  Future<void> updateProfile(UserProfile newProfile) async {
    state = state.copyWith(profile: newProfile);
    unawaited(_repository.saveProfile(newProfile).catchError((_) {}));
  }

  void toggleZenMode() {
    state = state.copyWith(isZenMode: !state.isZenMode);
  }
}

final settingsNotifierProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  return SettingsNotifier(repository);
});
