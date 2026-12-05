import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Utilities for interpreting BLE RSSI signal strength values.
abstract final class RssiUtils {
  /// Returns a normalized 0..4 bar count for an RSSI dBm reading.
  static int signalBars(int rssi) {
    if (rssi >= -55) return 4;
    if (rssi >= -68) return 3;
    if (rssi >= -80) return 2;
    if (rssi >= -92) return 1;
    return 0;
  }

  /// Human-readable quality label for a given RSSI.
  static String qualityLabel(int rssi) {
    if (rssi >= -55) return 'Excellent';
    if (rssi >= -68) return 'Good';
    if (rssi >= -80) return 'Fair';
    if (rssi >= -92) return 'Weak';
    return 'Very Weak';
  }

  /// Color associated with the RSSI strength.
  static Color signalColor(int rssi) {
    if (rssi >= -68) return AppColors.success;
    if (rssi >= -82) return AppColors.warning;
    return AppColors.error;
  }
}
