import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart' show BluetoothAdapterState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../models/bluetooth_status.dart';
import '../models/classic_audio_device.dart';
import '../models/discovered_device.dart';
import '../repositories/bluetooth_repository.dart';
import '../services/ble_connection_service.dart';
import '../services/ble_scanner_service.dart';
import '../services/bluetooth_permission_service.dart';
import '../services/bluetooth_service.dart';
import '../services/classic_bluetooth_service.dart';

final bluetoothPermissionServiceProvider =
    Provider<BluetoothPermissionService>((ref) {
  return const BluetoothPermissionService();
});

final bleScannerServiceProvider = Provider<BleScannerService>((ref) {
  return const BleScannerService();
});

final bleConnectionServiceProvider = Provider<BleConnectionService>((ref) {
  final service = BleConnectionService();
  ref.onDispose(service.dispose);
  return service;
});

final classicBluetoothServiceProvider =
    Provider<ClassicBluetoothService>((ref) {
  return ClassicBluetoothService();
});

final bluetoothServiceProvider = Provider<BluetoothService>((ref) {
  return BluetoothService(
    permissionService: ref.watch(bluetoothPermissionServiceProvider),
    scannerService: ref.watch(bleScannerServiceProvider),
    connectionService: ref.watch(bleConnectionServiceProvider),
    classicService: ref.watch(classicBluetoothServiceProvider),
  );
});

final bluetoothRepositoryProvider = Provider<BluetoothRepository>((ref) {
  return BluetoothRepository(ref.watch(bluetoothServiceProvider));
});

/// Stream of real BLE scan results from FlutterBluePlus.
final discoveredDevicesProvider =
    StreamProvider<List<DiscoveredDevice>>((ref) {
  return ref.watch(bluetoothRepositoryProvider).discoveredDevicesStream;
});

/// Controls adapter state monitoring, permission checks, and BLE scanning.
final bluetoothControllerProvider =
    NotifierProvider<BluetoothController, BluetoothStatus>(
  BluetoothController.new,
);

class BluetoothController extends Notifier<BluetoothStatus> {
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<bool>? _scanSub;

  @override
  BluetoothStatus build() {
    final service = ref.watch(bluetoothServiceProvider);

    _adapterSub?.cancel();
    _adapterSub = service.adapterStateStream.listen((adapterState) {
      state = state.copyWith(
        adapterState: adapterState,
        clearError: adapterState == BluetoothAdapterState.on,
      );
    });

    _scanSub?.cancel();
    _scanSub = service.isScanningStream.listen((scanning) {
      state = state.copyWith(isScanning: scanning);
    });

    ref.onDispose(() {
      _adapterSub?.cancel();
      _scanSub?.cancel();
    });

    Future.microtask(_initializeStatus);
    return const BluetoothStatus.initial();
  }

  BluetoothRepository get _repo => ref.read(bluetoothRepositoryProvider);

  Future<void> _initializeStatus() async {
    try {
      final supported = await _repo.isBleSupported();
      final permissionState = await _repo.checkPermissions();
      state = state.copyWith(
        isSupported: supported,
        permissionState: permissionState,
      );
    } catch (_) {
      // Keep safe defaults in environments without Bluetooth hardware (e.g. tests).
    }
  }

  Future<BluetoothPermissionState> refreshPermissions() async {
    final permissionState = await _repo.checkPermissions();
    state = state.copyWith(permissionState: permissionState);
    return permissionState;
  }

  Future<BluetoothPermissionState> requestPermissions() async {
    final permissionState = await _repo.requestPermissions();
    state = state.copyWith(
      permissionState: permissionState,
      clearError: permissionState == BluetoothPermissionState.granted,
    );
    return permissionState;
  }

  Future<void> startScan() async {
    var perm = await _repo.checkPermissions();
    if (perm != BluetoothPermissionState.granted) {
      perm = await requestPermissions();
      if (perm != BluetoothPermissionState.granted) {
        state = state.copyWith(
          errorMessage: perm == BluetoothPermissionState.permanentlyDenied
              ? 'Bluetooth permissions are permanently denied. Open app settings to allow scanning.'
              : 'Bluetooth permissions are required to scan for nearby speakers.',
        );
        return;
      }
    }

    try {
      state = state.copyWith(clearError: true);
      await _repo.startScan();
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message, isScanning: false);
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to start Bluetooth scan: $e',
        isScanning: false,
      );
    }
  }

  Future<void> stopScan() async {
    await _repo.stopScan();
    state = state.copyWith(isScanning: false);
  }

  Future<void> openBluetoothSettings() => _repo.openBluetoothSettings();

  Future<void> openAppSettings() => _repo.openAppSettings();
}

/// Manages paired and discovered Classic Bluetooth audio devices queried via native APIs.
final classicAudioDevicesProvider =
    NotifierProvider<ClassicAudioDevicesNotifier, List<ClassicAudioDevice>>(
  ClassicAudioDevicesNotifier.new,
);

final isClassicDiscoveringProvider =
    NotifierProvider<ClassicDiscoveryStateNotifier, bool>(
  ClassicDiscoveryStateNotifier.new,
);

class ClassicDiscoveryStateNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setDiscovering(bool value) {
    state = value;
  }
}

class ClassicAudioDevicesNotifier extends Notifier<List<ClassicAudioDevice>> {
  StreamSubscription<Map<String, dynamic>>? _eventsSub;

  @override
  List<ClassicAudioDevice> build() {
    final repo = ref.watch(bluetoothRepositoryProvider);
    _eventsSub?.cancel();
    _eventsSub = repo.systemAudioEvents.listen((event) {
      final reason = event['reason'] as String?;
      if (reason == 'classic_discovery_finished') {
        ref.read(isClassicDiscoveringProvider.notifier).setDiscovering(false);
      }
      if (reason == 'classic_device_found' ||
          reason == 'classic_discovery_finished' ||
          reason == 'android.bluetooth.device.action.BOND_STATE_CHANGED' ||
          reason == 'android.bluetooth.a2dp.profile.action.CONNECTION_STATE_CHANGED' ||
          reason == 'profile_connected') {
        refresh();
      }
    });
    ref.onDispose(() {
      _eventsSub?.cancel();
    });

    Future.microtask(refresh);
    return const [];
  }

  Future<void> refresh() async {
    try {
      final devices =
          await ref.read(bluetoothRepositoryProvider).getClassicAudioDevices();
      state = devices;
    } catch (_) {
      // Permission or unsupported platform; return empty list cleanly.
    }
  }

  Future<bool> startDiscovery() async {
    try {
      ref.read(isClassicDiscoveringProvider.notifier).setDiscovering(true);
      final started = await ref
          .read(bluetoothRepositoryProvider)
          .startClassicDiscovery();
      if (!started) {
        ref.read(isClassicDiscoveringProvider.notifier).setDiscovering(false);
      }
      return started;
    } catch (_) {
      ref.read(isClassicDiscoveringProvider.notifier).setDiscovering(false);
      return false;
    }
  }

  Future<void> stopDiscovery() async {
    ref.read(isClassicDiscoveringProvider.notifier).setDiscovering(false);
    await ref.read(bluetoothRepositoryProvider).stopClassicDiscovery();
  }

  Future<bool> pairDevice(String address) async {
    final started = await ref
        .read(bluetoothRepositoryProvider)
        .pairClassicDevice(address);
    await refresh();
    return started;
  }
}
