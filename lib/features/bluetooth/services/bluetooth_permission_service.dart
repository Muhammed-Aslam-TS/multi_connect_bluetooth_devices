import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/bluetooth_status.dart';

/// Manages runtime Bluetooth permissions on Android and iOS.
/// Permissions are only requested on explicit user action.
class BluetoothPermissionService {
  const BluetoothPermissionService();

  Future<BluetoothPermissionState> checkPermissions() async {
    if (kIsWeb) return BluetoothPermissionState.granted;

    if (Platform.isAndroid) {
      final scanStatus = await Permission.bluetoothScan.status;
      final connectStatus = await Permission.bluetoothConnect.status;
      if (scanStatus.isGranted && connectStatus.isGranted) {
        return BluetoothPermissionState.granted;
      }
      if (scanStatus.isPermanentlyDenied || connectStatus.isPermanentlyDenied) {
        return BluetoothPermissionState.permanentlyDenied;
      }

      // On Android 11 and below, locationWhenInUse is used for BLE scanning.
      final locationStatus = await Permission.locationWhenInUse.status;
      if (scanStatus == PermissionStatus.denied &&
          connectStatus == PermissionStatus.denied &&
          locationStatus.isGranted) {
        return BluetoothPermissionState.granted;
      }
      return BluetoothPermissionState.denied;
    }

    if (Platform.isIOS) {
      final btStatus = await Permission.bluetooth.status;
      if (btStatus.isGranted || btStatus.isLimited) {
        return BluetoothPermissionState.granted;
      }
      if (btStatus.isPermanentlyDenied || btStatus.isRestricted) {
        return BluetoothPermissionState.permanentlyDenied;
      }
      return BluetoothPermissionState.denied;
    }

    return BluetoothPermissionState.granted;
  }

  Future<BluetoothPermissionState> requestPermissions() async {
    if (kIsWeb) return BluetoothPermissionState.granted;

    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      final scan = statuses[Permission.bluetoothScan];
      final connect = statuses[Permission.bluetoothConnect];
      final location = statuses[Permission.locationWhenInUse];

      // Android 12+ grants bluetoothScan + bluetoothConnect.
      if ((scan?.isGranted ?? false) && (connect?.isGranted ?? false)) {
        return BluetoothPermissionState.granted;
      }

      // Android 11 and lower relies on locationWhenInUse when BT runtime perms are unavailable.
      if ((location?.isGranted ?? false) &&
          !(scan?.isPermanentlyDenied ?? false) &&
          !(connect?.isPermanentlyDenied ?? false)) {
        return BluetoothPermissionState.granted;
      }

      if ((scan?.isPermanentlyDenied ?? false) ||
          (connect?.isPermanentlyDenied ?? false) ||
          (location?.isPermanentlyDenied ?? false)) {
        return BluetoothPermissionState.permanentlyDenied;
      }

      return BluetoothPermissionState.denied;
    }

    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      if (status.isGranted || status.isLimited) {
        return BluetoothPermissionState.granted;
      }
      if (status.isPermanentlyDenied || status.isRestricted) {
        return BluetoothPermissionState.permanentlyDenied;
      }
      return BluetoothPermissionState.denied;
    }

    return BluetoothPermissionState.granted;
  }

  Future<bool> openSystemAppSettings() {
    return openAppSettings();
  }
}
