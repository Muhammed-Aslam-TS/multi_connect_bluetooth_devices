import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../onboarding/providers/onboarding_provider.dart';

class SettingsState {
  const SettingsState({
    required this.notificationsEnabled,
    required this.autoReconnectEnabled,
    required this.compactCards,
    required this.showAllBleDevices,
  });

  final bool notificationsEnabled;
  final bool autoReconnectEnabled;
  final bool compactCards;
  final bool showAllBleDevices;

  SettingsState copyWith({
    bool? notificationsEnabled,
    bool? autoReconnectEnabled,
    bool? compactCards,
    bool? showAllBleDevices,
  }) {
    return SettingsState(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      autoReconnectEnabled: autoReconnectEnabled ?? this.autoReconnectEnabled,
      compactCards: compactCards ?? this.compactCards,
      showAllBleDevices: showAllBleDevices ?? this.showAllBleDevices,
    );
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return SettingsState(
      notificationsEnabled:
          prefs.getBool(AppConstants.prefNotificationsEnabled) ?? true,
      autoReconnectEnabled:
          prefs.getBool(AppConstants.prefAutoReconnect) ?? true,
      compactCards: prefs.getBool(AppConstants.prefCompactCards) ?? false,
      showAllBleDevices:
          prefs.getBool(AppConstants.prefShowAllBleDevices) ?? false,
    );
  }

  Future<void> setNotificationsEnabled(bool value) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(AppConstants.prefNotificationsEnabled, value);
    state = state.copyWith(notificationsEnabled: value);
  }

  Future<void> setAutoReconnectEnabled(bool value) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(AppConstants.prefAutoReconnect, value);
    state = state.copyWith(autoReconnectEnabled: value);
  }

  Future<void> setCompactCards(bool value) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(AppConstants.prefCompactCards, value);
    state = state.copyWith(compactCards: value);
  }

  Future<void> setShowAllBleDevices(bool value) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(AppConstants.prefShowAllBleDevices, value);
    state = state.copyWith(showAllBleDevices: value);
  }
}
