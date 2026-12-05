import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/gatt_uuids.dart';
import '../../../core/errors/app_exception.dart';

/// Metadata extracted from standard BLE GATT services after connecting.
class GattDeviceMetadata {
  const GattDeviceMetadata({
    this.deviceName,
    this.batteryLevel,
    this.manufacturerName,
    this.modelNumber,
    this.firmwareRevision,
    this.hardwareRevision,
    this.supportsVolumeControlService = false,
    this.volumePercent,
    this.isMuted,
    this.discoveredServiceUuids = const [],
  });

  final String? deviceName;
  final int? batteryLevel;
  final String? manufacturerName;
  final String? modelNumber;
  final String? firmwareRevision;
  final String? hardwareRevision;
  final bool supportsVolumeControlService;
  final int? volumePercent;
  final bool? isMuted;
  final List<String> discoveredServiceUuids;
}

/// Manages BLE connections, GATT service discovery, characteristic R/W,
/// notification subscriptions, and reconnection logic.
class BleConnectionService {
  final Map<String, StreamSubscription<BluetoothConnectionState>>
      _connectionSubs = {};
  final Map<String, List<StreamSubscription<List<int>>>> _notifySubs = {};
  final Map<String, BluetoothCharacteristic> _volumeControlPoints = {};
  final Map<String, int> _volumeChangeCounters = {};

  BluetoothDevice deviceFromId(String deviceId) =>
      BluetoothDevice.fromId(deviceId);

  Stream<BluetoothConnectionState> connectionStateStream(String deviceId) {
    return deviceFromId(deviceId).connectionState;
  }

  Future<List<BluetoothService>> connectAndDiscover(
    String deviceId, {
    Duration timeout = AppConstants.connectionTimeout,
    void Function(BluetoothConnectionState state)? onConnectionChanged,
    void Function(int batteryPercent)? onBatteryUpdated,
  }) async {
    final device = deviceFromId(deviceId);

    try {
      await _connectionSubs[deviceId]?.cancel();
      _connectionSubs[deviceId] = device.connectionState.listen((state) {
        onConnectionChanged?.call(state);
        if (state == BluetoothConnectionState.disconnected) {
          _clearDeviceSubscriptions(deviceId);
        }
      });

      if (!device.isConnected) {
        await device.connect(
          license: AppConstants.bleLicense,
          timeout: timeout,
        );
      }

      final services = await device.discoverServices();
      await _subscribeBatteryNotifications(
        deviceId: deviceId,
        services: services,
        onBatteryUpdated: onBatteryUpdated,
      );
      return services;
    } catch (e) {
      throw AppException(
        code: 'BLE_CONNECT_FAILED',
        message: 'Failed to connect to device ($deviceId).',
        details: e.toString(),
      );
    }
  }

  Future<GattDeviceMetadata> inspectStandardGattMetadata(
    String deviceId,
    List<BluetoothService> services,
  ) async {
    String? deviceName;
    int? batteryLevel;
    String? manufacturer;
    String? modelNumber;
    String? firmwareRevision;
    String? hardwareRevision;
    bool supportsVcs = false;
    int? volumePercent;
    bool? isMuted;

    final serviceUuids = services.map((s) => s.uuid.str).toList(growable: false);

    for (final service in services) {
      final sUuid = service.uuid.str;

      if (GattUuids.matchesUuid(sUuid, GattUuids.genericAccessService)) {
        for (final c in service.characteristics) {
          if (GattUuids.matchesUuid(c.uuid.str, GattUuids.deviceNameChar) &&
              c.properties.read) {
            deviceName = _decodeUtf8(await _safeRead(c));
          }
        }
      }

      if (GattUuids.matchesUuid(sUuid, GattUuids.batteryService)) {
        for (final c in service.characteristics) {
          if (GattUuids.matchesUuid(c.uuid.str, GattUuids.batteryLevelChar) &&
              c.properties.read) {
            final bytes = await _safeRead(c);
            if (bytes != null && bytes.isNotEmpty) {
              batteryLevel = bytes.first.clamp(0, 100);
            }
          }
        }
      }

      if (GattUuids.matchesUuid(sUuid, GattUuids.deviceInformationService)) {
        for (final c in service.characteristics) {
          if (!c.properties.read) continue;
          final cUuid = c.uuid.str;
          if (GattUuids.matchesUuid(cUuid, GattUuids.manufacturerNameChar)) {
            manufacturer = _decodeUtf8(await _safeRead(c));
          } else if (GattUuids.matchesUuid(cUuid, GattUuids.modelNumberChar)) {
            modelNumber = _decodeUtf8(await _safeRead(c));
          } else if (GattUuids.matchesUuid(cUuid, GattUuids.firmwareRevisionChar)) {
            firmwareRevision = _decodeUtf8(await _safeRead(c));
          } else if (GattUuids.matchesUuid(cUuid, GattUuids.hardwareRevisionChar)) {
            hardwareRevision = _decodeUtf8(await _safeRead(c));
          }
        }
      }

      if (GattUuids.matchesUuid(sUuid, GattUuids.volumeControlService)) {
        supportsVcs = true;
        for (final c in service.characteristics) {
          if (GattUuids.matchesUuid(c.uuid.str, GattUuids.volumeStateChar) &&
              c.properties.read) {
            final bytes = await _safeRead(c);
            if (bytes != null && bytes.length >= 3) {
              // Volume Control Service Volume State: [Volume Setting (0-255), Mute (0/1), Change Counter]
              volumePercent = ((bytes[0] / 255.0) * 100).round().clamp(0, 100);
              isMuted = bytes[1] == 1;
              _volumeChangeCounters[deviceId] = bytes[2];
            }
          } else if (GattUuids.matchesUuid(
              c.uuid.str, GattUuids.volumeControlPointChar)) {
            _volumeControlPoints[deviceId] = c;
          }
        }
      }
    }

    final platformName = deviceFromId(deviceId).platformName.trim();
    final resolvedDeviceName =
        (deviceName != null && deviceName.isNotEmpty)
            ? deviceName
            : (platformName.isNotEmpty ? platformName : null);

    return GattDeviceMetadata(
      deviceName: resolvedDeviceName,
      batteryLevel: batteryLevel,
      manufacturerName: manufacturer,
      modelNumber: modelNumber,
      firmwareRevision: firmwareRevision,
      hardwareRevision: hardwareRevision,
      supportsVolumeControlService: supportsVcs,
      volumePercent: volumePercent,
      isMuted: isMuted,
      discoveredServiceUuids: serviceUuids,
    );
  }

  /// Writes absolute volume to an LE Audio Volume Control Service speaker if supported.
  Future<bool> writeLeAudioVolume(String deviceId, int volumePercent) async {
    final controlPoint = _volumeControlPoints[deviceId];
    if (controlPoint == null) return false;
    final changeCounter = _volumeChangeCounters[deviceId] ?? 0;
    final rawSetting = ((volumePercent.clamp(0, 100) / 100.0) * 255).round();
    try {
      // Opcode 0x04 = Set Absolute Volume: [opcode, changeCounter, volumeSetting]
      await writeCharacteristic(
        controlPoint,
        [0x04, changeCounter & 0xFF, rawSetting & 0xFF],
      );
      _volumeChangeCounters[deviceId] = (changeCounter + 1) & 0xFF;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<int>> readCharacteristic(BluetoothCharacteristic char) async {
    try {
      return await char.read();
    } catch (e) {
      throw AppException(
        code: 'GATT_READ_FAILED',
        message: 'Failed to read GATT characteristic ${char.uuid.str}.',
        details: e.toString(),
      );
    }
  }

  Future<void> writeCharacteristic(
    BluetoothCharacteristic char,
    List<int> value, {
    bool withoutResponse = false,
  }) async {
    try {
      await char.write(value, withoutResponse: withoutResponse);
    } catch (e) {
      throw AppException(
        code: 'GATT_WRITE_FAILED',
        message: 'Failed to write GATT characteristic ${char.uuid.str}.',
        details: e.toString(),
      );
    }
  }

  Future<StreamSubscription<List<int>>> subscribeToCharacteristic(
    String deviceId,
    BluetoothCharacteristic char,
    void Function(List<int> value) onData,
  ) async {
    await char.setNotifyValue(true);
    final sub = char.onValueReceived.listen(onData);
    _notifySubs.putIfAbsent(deviceId, () => []).add(sub);
    return sub;
  }

  Future<void> disconnect(String deviceId) async {
    _clearDeviceSubscriptions(deviceId);
    await _connectionSubs.remove(deviceId)?.cancel();
    final device = deviceFromId(deviceId);
    if (device.isConnected) {
      await device.disconnect();
    }
  }

  Future<void> _subscribeBatteryNotifications({
    required String deviceId,
    required List<BluetoothService> services,
    void Function(int batteryPercent)? onBatteryUpdated,
  }) async {
    if (onBatteryUpdated == null) return;
    for (final service in services) {
      if (GattUuids.matchesUuid(service.uuid.str, GattUuids.batteryService)) {
        for (final c in service.characteristics) {
          if (GattUuids.matchesUuid(c.uuid.str, GattUuids.batteryLevelChar) &&
              c.properties.notify) {
            try {
              await subscribeToCharacteristic(deviceId, c, (bytes) {
                if (bytes.isNotEmpty) {
                  onBatteryUpdated(bytes.first.clamp(0, 100));
                }
              });
            } catch (_) {
              // Some speakers expose Battery Level as read-only without CCCD notify.
            }
          }
        }
      }
    }
  }

  Future<List<int>?> _safeRead(BluetoothCharacteristic characteristic) async {
    try {
      return await characteristic.read();
    } catch (_) {
      return null;
    }
  }

  String? _decodeUtf8(List<int>? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    final decoded = utf8.decode(bytes, allowMalformed: true).trim();
    return decoded.isEmpty ? null : decoded;
  }

  void _clearDeviceSubscriptions(String deviceId) {
    final subs = _notifySubs.remove(deviceId);
    if (subs != null) {
      for (final sub in subs) {
        sub.cancel();
      }
    }
    _volumeControlPoints.remove(deviceId);
    _volumeChangeCounters.remove(deviceId);
  }

  Future<void> dispose() async {
    for (final sub in _connectionSubs.values) {
      await sub.cancel();
    }
    _connectionSubs.clear();
    for (final deviceId in _notifySubs.keys.toList()) {
      _clearDeviceSubscriptions(deviceId);
    }
  }
}
