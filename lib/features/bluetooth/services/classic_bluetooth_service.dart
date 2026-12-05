import 'dart:async';

import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../models/classic_audio_device.dart';

/// Platform bridge to native Android Bluetooth/AudioManager and iOS AVAudioSession APIs.
class ClassicBluetoothService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.classicMethodChannel);
  static const EventChannel _eventsChannel =
      EventChannel(AppConstants.classicEventChannel);

  Stream<Map<String, dynamic>>? _cachedStream;

  Stream<Map<String, dynamic>> get systemAudioEvents {
    _cachedStream ??= _eventsChannel
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map))
        .handleError((_) {});
    return _cachedStream!;
  }

  Future<List<ClassicAudioDevice>> getClassicAudioDevices() async {
    try {
      final result = await _channel
          .invokeListMethod<dynamic>('getClassicBluetoothDevices');
      if (result == null) return const [];
      return result
          .whereType<Map<Object?, Object?>>()
          .map(ClassicAudioDevice.fromMap)
          .toList(growable: false);
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') {
        throw AppException(
          code: e.code,
          message: e.message ?? 'Bluetooth permission required.',
        );
      }
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<Map<String, dynamic>> getAudioState() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getAudioState');
      return map ?? const {};
    } on MissingPluginException {
      return const {};
    } on PlatformException {
      return const {};
    }
  }

  Future<bool> setVolume(double normalizedVolume) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setVolume',
        {'volume': normalizedVolume.clamp(0.0, 1.0)},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setMute(bool muted) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setMute',
        {'muted': muted},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setEqualizerEnabled(bool enabled) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setEqualizerEnabled',
        {'enabled': enabled},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setEqualizerBands(List<int> bandLevelsMillibels) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setEqualizerBands',
        {'bands': bandLevelsMillibels},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setBassBoost(int strength) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setBassBoost',
        {'strength': strength.clamp(0, 1000)},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> sendMediaKey(String action) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'sendMediaKey',
        {'action': action},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> startClassicDiscovery() async {
    try {
      final result = await _channel.invokeMethod<bool>('startClassicDiscovery');
      return result ?? false;
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') {
        throw AppException(
          code: e.code,
          message: e.message ?? 'Bluetooth permission required.',
        );
      }
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> stopClassicDiscovery() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopClassicDiscovery');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> pairClassicDevice(String address) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'pairClassicDevice',
        {'address': address},
      );
      return result ?? false;
    } on PlatformException catch (e) {
      throw AppException(
        code: e.code,
        message: e.message ?? 'Failed to initiate Bluetooth pairing.',
      );
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openBluetoothSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openBluetoothSettings');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
