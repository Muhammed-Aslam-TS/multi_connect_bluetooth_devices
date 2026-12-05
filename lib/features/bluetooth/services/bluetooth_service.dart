import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/bluetooth_status.dart';
import '../models/classic_audio_device.dart';
import '../models/discovered_device.dart';
import 'ble_connection_service.dart';
import 'ble_scanner_service.dart';
import 'bluetooth_permission_service.dart';
import 'classic_bluetooth_service.dart';

/// Unified Bluetooth facade coordinating permissions, BLE scanning,
/// BLE GATT connections, and native Classic Bluetooth audio integration.
class BluetoothService {
  BluetoothService({
    required this.permissionService,
    required this.scannerService,
    required this.connectionService,
    required this.classicService,
  });

  final BluetoothPermissionService permissionService;
  final BleScannerService scannerService;
  final BleConnectionService connectionService;
  final ClassicBluetoothService classicService;

  Stream<BluetoothAdapterState> get adapterStateStream =>
      scannerService.adapterStateStream;

  Stream<bool> get isScanningStream => scannerService.isScanningStream;

  Stream<List<DiscoveredDevice>> get discoveredDevicesStream =>
      scannerService.discoveredDevicesStream;

  Future<bool> isBleSupported() => scannerService.isSupported();

  Future<BluetoothPermissionState> checkPermissions() =>
      permissionService.checkPermissions();

  Future<BluetoothPermissionState> requestPermissions() =>
      permissionService.requestPermissions();

  Future<void> startScan() => scannerService.startScan();

  Future<void> stopScan() => scannerService.stopScan();

  Stream<Map<String, dynamic>> get systemAudioEvents =>
      classicService.systemAudioEvents;

  Future<List<ClassicAudioDevice>> getClassicAudioDevices() =>
      classicService.getClassicAudioDevices();

  Future<bool> startClassicDiscovery() =>
      classicService.startClassicDiscovery();

  Future<bool> stopClassicDiscovery() =>
      classicService.stopClassicDiscovery();

  Future<bool> pairClassicDevice(String address) =>
      classicService.pairClassicDevice(address);

  Future<bool> openBluetoothSettings() =>
      classicService.openBluetoothSettings();

  Future<bool> openAppSettings() => permissionService.openSystemAppSettings();
}
