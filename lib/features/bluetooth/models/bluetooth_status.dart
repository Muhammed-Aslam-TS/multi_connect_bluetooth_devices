import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Current Bluetooth adapter and permission state.
enum BluetoothPermissionState {
  unknown,
  granted,
  denied,
  permanentlyDenied,
}

class BluetoothStatus {
  const BluetoothStatus({
    required this.isSupported,
    required this.adapterState,
    required this.permissionState,
    required this.isScanning,
    this.errorMessage,
  });

  const BluetoothStatus.initial()
      : isSupported = true,
        adapterState = BluetoothAdapterState.unknown,
        permissionState = BluetoothPermissionState.unknown,
        isScanning = false,
        errorMessage = null;

  final bool isSupported;
  final BluetoothAdapterState adapterState;
  final BluetoothPermissionState permissionState;
  final bool isScanning;
  final String? errorMessage;

  bool get isBluetoothOn => adapterState == BluetoothAdapterState.on;
  bool get hasPermissions => permissionState == BluetoothPermissionState.granted;
  bool get canScan => isSupported && isBluetoothOn && hasPermissions;

  BluetoothStatus copyWith({
    bool? isSupported,
    BluetoothAdapterState? adapterState,
    BluetoothPermissionState? permissionState,
    bool? isScanning,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BluetoothStatus(
      isSupported: isSupported ?? this.isSupported,
      adapterState: adapterState ?? this.adapterState,
      permissionState: permissionState ?? this.permissionState,
      isScanning: isScanning ?? this.isScanning,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
