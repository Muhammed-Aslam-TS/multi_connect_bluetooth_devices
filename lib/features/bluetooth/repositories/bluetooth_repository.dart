import '../models/bluetooth_status.dart';
import '../models/classic_audio_device.dart';
import '../models/discovered_device.dart';
import '../services/bluetooth_service.dart';

/// Repository abstracting Bluetooth discovery, permissions, and native Classic queries.
class BluetoothRepository {
  const BluetoothRepository(this._service);

  final BluetoothService _service;

  Stream<List<DiscoveredDevice>> get discoveredDevicesStream =>
      _service.discoveredDevicesStream;

  Future<bool> isBleSupported() => _service.isBleSupported();

  Future<BluetoothPermissionState> checkPermissions() =>
      _service.checkPermissions();

  Future<BluetoothPermissionState> requestPermissions() =>
      _service.requestPermissions();

  Future<void> startScan() => _service.startScan();

  Future<void> stopScan() => _service.stopScan();

  Stream<Map<String, dynamic>> get systemAudioEvents =>
      _service.systemAudioEvents;

  Future<List<ClassicAudioDevice>> getClassicAudioDevices() =>
      _service.getClassicAudioDevices();

  Future<bool> startClassicDiscovery() => _service.startClassicDiscovery();

  Future<bool> stopClassicDiscovery() => _service.stopClassicDiscovery();

  Future<bool> pairClassicDevice(String address) =>
      _service.pairClassicDevice(address);

  Future<bool> openBluetoothSettings() => _service.openBluetoothSettings();

  Future<bool> openAppSettings() => _service.openAppSettings();
}
