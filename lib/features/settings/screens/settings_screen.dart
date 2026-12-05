import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../bluetooth/models/bluetooth_status.dart';
import '../../bluetooth/providers/bluetooth_providers.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../../speakers/providers/speaker_provider.dart';
import '../providers/settings_provider.dart';

/// Application settings covering Bluetooth permissions, connected devices,
/// appearance preferences, notifications, about, privacy, and version info.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final btStatus = ref.watch(bluetoothControllerProvider);
    final btController = ref.read(bluetoothControllerProvider.notifier);
    final connected = ref.watch(connectedSpeakersProvider);
    final saved = ref.watch(speakersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // Bluetooth Permissions
            Text(
              'Bluetooth & Permissions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bluetooth Permission Status'),
                      StatusBadge(
                        label: btStatus.permissionState.name.toUpperCase(),
                        color: btStatus.hasPermissions
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            if (btStatus.permissionState ==
                                BluetoothPermissionState.permanentlyDenied) {
                              await btController.openAppSettings();
                            } else {
                              await btController.requestPermissions();
                            }
                          },
                          child: Text(
                            btStatus.permissionState ==
                                    BluetoothPermissionState.permanentlyDenied
                                ? 'Open App Settings'
                                : 'Request Permissions',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: btController.openBluetoothSettings,
                          child: const Text('OS Bluetooth'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Connected Devices
            Text(
              'Connected Devices',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            GlassCard(
              onTap: () => context.go('/speakers'),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.speaker_rounded,
                    color: AppColors.primaryCyan,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${connected.length} Connected • ${saved.length} Saved',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        Text(
                          'Manage saved speakers, GATT services, and rename devices',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Appearance & Behavior
            Text(
              'App Appearance & Behavior',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Connection Notifications'),
                    subtitle: const Text(
                      'Display in-app connection & battery alerts',
                    ),
                    value: settings.notificationsEnabled,
                    onChanged: settingsNotifier.setNotificationsEnabled,
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show All BLE Peripherals'),
                    subtitle: const Text(
                      'Include unnamed beacons and non-audio BLE devices in scanner',
                    ),
                    value: settings.showAllBleDevices,
                    onChanged: settingsNotifier.setShowAllBleDevices,
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Compact Speaker Layout'),
                    subtitle: const Text(
                      'Prefer condensed speaker card density',
                    ),
                    value: settings.compactCards,
                    onChanged: settingsNotifier.setCompactCards,
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Theme'),
                    subtitle: const Text('Obsidian Dark Precision Audio (#080D18)'),
                    trailing: const StatusBadge(
                      label: 'Dark Active',
                      color: AppColors.secondaryPurple,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // About & Privacy
            Text(
              'About & Privacy',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primaryCyan,
                    ),
                    title: const Text('About SonicSync'),
                    subtitle: const Text(
                      'Clean-architecture Bluetooth LE & Classic audio companion',
                    ),
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'About SonicSync',
                      body:
                          'SonicSync discovers and manages compatible Bluetooth Low Energy (GATT) and Classic Bluetooth audio speakers.\n\n'
                          'Platform Reality Notice:\n'
                          '• Standard Classic Bluetooth A2DP streams to one active speaker at a time unless your hardware supports LE Audio Auracast, OEM Dual Audio, or manufacturer speaker-link firmware.\n'
                          '• Equalizer & system volume controls depend on Android AudioManager/AudioEffect or iOS AVAudioSession capabilities.\n'
                          '• Uses flutter_blue_plus (configured for ${AppConstants.bleLicense.name} license mode; commercial distribution requires a FlutterBluePlus commercial license).',
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.privacy_tip_outlined,
                      color: AppColors.secondaryPurple,
                    ),
                    title: const Text('Privacy Policy'),
                    subtitle: const Text(
                      'All device history stays locally on your device',
                    ),
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'Privacy Policy',
                      body:
                          'SonicSync stores your saved speaker names, identifiers, and speaker groups locally on your device using Hive and SharedPreferences.\n\n'
                          '• No cloud account or personal data upload is required.\n'
                          '• Bluetooth permissions are requested only when you initiate speaker discovery.\n'
                          '• On Android 11 and earlier, coarse/fine location permission is required by the OS solely to receive BLE scan results.',
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.replay_rounded,
                      color: AppColors.textSecondary,
                    ),
                    title: const Text('Replay Onboarding Walkthrough'),
                    onTap: () async {
                      await ref
                          .read(onboardingCompleteProvider.notifier)
                          .reset();
                      if (context.mounted) context.go('/onboarding');
                    },
                  ),
                  const Divider(),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.verified_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: Text('Version'),
                    trailing: Text(
                      '${AppConstants.appVersion} (${AppConstants.buildNumber})',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(body, style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
