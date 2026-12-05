import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../models/discovered_device.dart';

/// Handles real BLE scanning via [FlutterBluePlus].
class BleScannerService {
  const BleScannerService();

  Stream<BluetoothAdapterState> get adapterStateStream async* {
    try {
      if (!await isSupported()) {
        yield BluetoothAdapterState.unavailable;
        return;
      }
      yield* FlutterBluePlus.adapterState;
    } catch (_) {
      yield BluetoothAdapterState.unavailable;
    }
  }

  Stream<bool> get isScanningStream async* {
    try {
      if (!await isSupported()) {
        yield false;
        return;
      }
      yield* FlutterBluePlus.isScanning;
    } catch (_) {
      yield false;
    }
  }

  Stream<List<DiscoveredDevice>> get discoveredDevicesStream async* {
    try {
      if (!await isSupported()) {
        yield const [];
        return;
      }
      yield* FlutterBluePlus.scanResults.map((results) {
        final byId = <String, DiscoveredDevice>{};

        for (final result in results) {
          final advName = result.advertisementData.advName.trim();
          final platformName = result.device.platformName.trim();
          final resolvedName = advName.isNotEmpty ? advName : platformName;
          final id = result.device.remoteId.str;
          byId[id] = DiscoveredDevice(
            id: id,
            name: resolvedName,
            rssi: result.rssi,
            serviceUuids: result.advertisementData.serviceUuids
                .map((g) => g.str)
                .toList(growable: false),
            connectable: result.advertisementData.connectable,
            lastSeen: result.timeStamp,
            manufacturerIds: result.advertisementData.manufacturerData.keys
                .toList(growable: false),
            isConnected: result.device.isConnected,
          );
        }

        for (final connected in FlutterBluePlus.connectedDevices) {
          final id = connected.remoteId.str;
          final platformName = connected.platformName.trim();
          final existing = byId[id];
          if (existing == null) {
            byId[id] = DiscoveredDevice(
              id: id,
              name: platformName,
              rssi: -50,
              serviceUuids: connected.servicesList
                  .map((s) => s.uuid.str)
                  .toList(growable: false),
              connectable: true,
              lastSeen: DateTime.now(),
              isConnected: true,
            );
          } else if (existing.name.trim().isEmpty && platformName.isNotEmpty) {
            byId[id] = existing.copyWith(
              name: platformName,
              isConnected: true,
            );
          }
        }

        final mapped = byId.values.toList();

        mapped.sort((a, b) {
          if (a.isCompatibleCandidate != b.isCompatibleCandidate) {
            return a.isCompatibleCandidate ? -1 : 1;
          }
          return b.rssi.compareTo(a.rssi);
        });
        return mapped;
      });
    } catch (_) {
      yield const [];
    }
  }

  Future<bool> isSupported() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<void> startScan({
    Duration timeout = AppConstants.defaultScanDuration,
    List<Guid> withServices = const [],
  }) async {
    try {
      final supported = await isSupported();
      if (!supported) {
        throw const AppException(
          code: 'BLE_UNSUPPORTED',
          message: 'Bluetooth Low Energy is not supported on this device.',
        );
      }

      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        throw const AppException(
          code: 'BLUETOOTH_DISABLED',
          message: 'Please enable Bluetooth to scan for nearby speakers.',
        );
      }

      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }

      await FlutterBluePlus.startScan(
        withServices: withServices,
        timeout: timeout,
        androidScanMode: AndroidScanMode.lowLatency,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(
        code: 'SCAN_FAILED',
        message: 'Unable to start BLE scan.',
        details: e.toString(),
      );
    }
  }

  Future<void> stopScan() async {
    try {
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }
    } catch (_) {
      // Stopping an inactive scan should not crash caller cleanup.
    }
  }
}
