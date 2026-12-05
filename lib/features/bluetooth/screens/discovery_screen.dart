import 'package:material_ui/material_ui.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/rssi_utils.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/sound_wave_visualizer.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../settings/providers/settings_provider.dart';
import '../../speakers/providers/speaker_provider.dart';
import '../models/bluetooth_status.dart';
import '../models/classic_audio_device.dart';
import '../models/discovered_device.dart';
import '../providers/bluetooth_providers.dart';

/// Live Bluetooth Discovery screen supporting real BLE scanning and native
/// Classic Bluetooth audio device inspection. Never fabricates devices.
class DiscoveryScreen extends ConsumerStatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final Set<String> _connectingDeviceIds = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _connectionError;
  DiscoveredDevice? _lastFailedDevice;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleScan(BluetoothStatus btStatus) async {
    final controller = ref.read(bluetoothControllerProvider.notifier);
    if (btStatus.isScanning) {
      await controller.stopScan();
    } else {
      setState(() => _connectionError = null);
      await controller.startScan();
      await ref.read(classicAudioDevicesProvider.notifier).refresh();
    }
  }

  Future<void> _connectBleDevice(DiscoveredDevice device) async {
    setState(() {
      _connectingDeviceIds.add(device.id);
      _connectionError = null;
      _lastFailedDevice = null;
    });

    try {
      await ref.read(bluetoothControllerProvider.notifier).stopScan();
      await ref.read(classicAudioDevicesProvider.notifier).stopDiscovery();
      await ref
          .read(speakersProvider.notifier)
          .connectDiscoveredBleDevice(device);
      if (mounted) {
        final saved = ref.read(speakerByIdProvider(device.id));
        final connectedName = saved?.displayName ?? device.displayName;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connected to $connectedName'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _connectionError = 'Failed to connect to ${device.displayName}: $e';
          _lastFailedDevice = device;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _connectingDeviceIds.remove(device.id));
      }
    }
  }

  Future<void> _pairClassicDevice(ClassicAudioDevice classic) async {
    try {
      await ref.read(bluetoothControllerProvider.notifier).stopScan();
      final started = await ref
          .read(classicAudioDevicesProvider.notifier)
          .pairDevice(classic.address);
      if (!mounted) return;
      if (!classic.isBonded) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              started
                  ? 'Pairing requested for ${classic.name}. Confirm on your device if prompted.'
                  : 'Unable to start pairing for ${classic.name}. Try OS Bluetooth settings.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _connectionError = 'Failed to pair ${classic.name}: $e';
        });
      }
    }
  }

  Future<void> _connectClassicDevice(ClassicAudioDevice classic) async {
    await ref.read(speakersProvider.notifier).importClassicDevice(classic);
    if (!classic.isBonded) {
      await _pairClassicDevice(classic);
      return;
    }
    await ref.read(bluetoothControllerProvider.notifier).openBluetoothSettings();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${classic.name}. Select it in Bluetooth settings to route audio.',
          ),
        ),
      );
    }
  }

  Future<void> _disconnectBleDevice(String deviceId) async {
    await ref.read(speakersProvider.notifier).disconnectSpeaker(deviceId);
  }

  @override
  Widget build(BuildContext context) {
    final btStatus = ref.watch(bluetoothControllerProvider);
    final scanAsync = ref.watch(discoveredDevicesProvider);
    final classicDevices = ref.watch(classicAudioDevicesProvider);
    final isClassicDiscovering = ref.watch(isClassicDiscoveringProvider);
    final savedSpeakers = ref.watch(speakersProvider);
    final settings = ref.watch(settingsProvider);

    final connectedIds = savedSpeakers
        .where((s) => s.isConnected)
        .map((s) => s.id)
        .toSet();

    final classicNamesById = <String, String>{
      for (final c in classicDevices)
        if (c.name.trim().isNotEmpty && !c.name.startsWith('Bluetooth Audio ('))
          c.id.toUpperCase(): c.name.trim(),
    };
    final savedNamesById = <String, String>{
      for (final s in savedSpeakers)
        if (s.displayName.trim().isNotEmpty &&
            s.displayName != 'Unnamed BLE Device' &&
            s.displayName != 'Bluetooth Speaker')
          s.id.toUpperCase(): s.displayName.trim(),
    };

    final allScanned = (scanAsync.asData?.value ?? const <DiscoveredDevice>[])
        .map((d) {
          if (d.name.trim().isNotEmpty) return d;
          final key = d.id.toUpperCase();
          final fallbackName = classicNamesById[key] ?? savedNamesById[key];
          return fallbackName != null ? d.copyWith(name: fallbackName) : d;
        })
        .toList(growable: false);

    final query = _searchQuery.trim().toLowerCase();
    final filteredScanned = allScanned.where((d) {
      if (query.isNotEmpty) {
        return d.displayName.toLowerCase().contains(query) ||
            d.id.toLowerCase().contains(query);
      }
      if (settings.showAllBleDevices) return true;
      return d.isCompatibleCandidate || d.name.trim().isNotEmpty;
    }).toList(growable: false);

    final filteredClassic = query.isEmpty
        ? classicDevices
        : classicDevices
            .where((c) =>
                c.name.toLowerCase().contains(query) ||
                c.address.toLowerCase().contains(query))
            .toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Discover Speakers'),
        actions: [
          IconButton(
            tooltip: settings.showAllBleDevices
                ? 'Showing all BLE devices'
                : 'Showing named & audio devices',
            onPressed: () {
              ref
                  .read(settingsProvider.notifier)
                  .setShowAllBleDevices(!settings.showAllBleDevices);
            },
            icon: Icon(
              settings.showAllBleDevices
                  ? Icons.filter_alt_off_outlined
                  : Icons.filter_alt_outlined,
              color: settings.showAllBleDevices
                  ? AppColors.primaryCyan
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // Scan control card
            GlassCard(
              highlighted: btStatus.isScanning,
              gradient: AppColors.cardGlowGradient,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: (btStatus.isScanning
                                  ? AppColors.primaryCyan
                                  : AppColors.surfaceElevated)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: btStatus.isScanning
                                ? AppColors.primaryCyan
                                : AppColors.borderHighlight,
                          ),
                        ),
                        child: Icon(
                          btStatus.isScanning
                              ? Icons.bluetooth_searching_rounded
                              : Icons.radar_rounded,
                          color: btStatus.isScanning
                              ? AppColors.primaryCyan
                              : AppColors.textSecondary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              btStatus.isScanning
                                  ? 'Scanning Nearby BLE...'
                                  : 'BLE Speaker Scanner',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              btStatus.isScanning
                                  ? 'Listening for Bluetooth Low Energy advertisements'
                                  : 'Tap Scan to request permissions if needed and discover peripherals',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (btStatus.isScanning) ...[
                    const SizedBox(height: 16),
                    const SoundWaveVisualizer(
                      barCount: 21,
                      height: 32,
                      barWidth: 3.5,
                      spacing: 4,
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _toggleScan(btStatus),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: btStatus.isScanning
                            ? AppColors.surfaceElevated
                            : AppColors.primaryCyan,
                        foregroundColor: btStatus.isScanning
                            ? AppColors.textPrimary
                            : AppColors.background,
                      ),
                      icon: Icon(
                        btStatus.isScanning
                            ? Icons.stop_rounded
                            : Icons.search_rounded,
                      ),
                      label: Text(
                        btStatus.isScanning ? 'Stop Scanning' : 'Start BLE Scan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Search by device name or MAC/ID
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search by device name or ID...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),

            // Bluetooth disabled banner
            if (btStatus.adapterState == BluetoothAdapterState.off)
              _AlertBanner(
                icon: Icons.bluetooth_disabled_rounded,
                color: AppColors.warning,
                title: 'Bluetooth is Turned Off',
                message:
                    'Enable Bluetooth in system settings to scan and connect to speakers.',
                actionLabel: 'Bluetooth Settings',
                onAction: () => ref
                    .read(bluetoothControllerProvider.notifier)
                    .openBluetoothSettings(),
              ),

            // Permission denied banner
            if (btStatus.permissionState == BluetoothPermissionState.denied ||
                btStatus.permissionState ==
                    BluetoothPermissionState.permanentlyDenied)
              _AlertBanner(
                icon: Icons.lock_outline_rounded,
                color: AppColors.warning,
                title: btStatus.permissionState ==
                        BluetoothPermissionState.permanentlyDenied
                    ? 'Bluetooth Permission Permanently Denied'
                    : 'Bluetooth Permission Required',
                message: btStatus.permissionState ==
                        BluetoothPermissionState.permanentlyDenied
                    ? 'Please enable Bluetooth permissions in system App Settings.'
                    : 'SonicSync needs Bluetooth permission to scan nearby BLE peripherals.',
                actionLabel: btStatus.permissionState ==
                        BluetoothPermissionState.permanentlyDenied
                    ? 'Open App Settings'
                    : 'Grant Permission',
                onAction: () async {
                  final controller =
                      ref.read(bluetoothControllerProvider.notifier);
                  if (btStatus.permissionState ==
                      BluetoothPermissionState.permanentlyDenied) {
                    await controller.openAppSettings();
                  } else {
                    await controller.requestPermissions();
                  }
                },
              ),

            // Scan or connection error banner
            if (btStatus.errorMessage != null || _connectionError != null)
              _AlertBanner(
                icon: Icons.error_outline_rounded,
                color: AppColors.error,
                title: 'Connection / Scan Error',
                message: _connectionError ?? btStatus.errorMessage!,
                actionLabel: _lastFailedDevice != null ? 'Retry' : 'Dismiss',
                onAction: () {
                  if (_lastFailedDevice != null) {
                    _connectBleDevice(_lastFailedDevice!);
                  } else {
                    setState(() => _connectionError = null);
                  }
                },
              ),

            // BLE Results Section
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nearby BLE Devices (${filteredScanned.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  settings.showAllBleDevices ? 'All' : 'Filtered',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryCyan,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (filteredScanned.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.sensors_off_rounded,
                      size: 32,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      btStatus.isScanning
                          ? 'Searching for nearby BLE speakers...'
                          : 'No BLE devices discovered yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Put your speaker in pairing/discovery mode and tap Start BLE Scan. Note: Classic-only A2DP speakers must be paired in system Bluetooth settings first.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            else
              ...filteredScanned.map((device) {
                final isConnected =
                    device.isConnected || connectedIds.contains(device.id);
                final isConnecting = _connectingDeviceIds.contains(device.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DiscoveredBleTile(
                    device: device,
                    isConnected: isConnected,
                    isConnecting: isConnecting,
                    onConnect: () => _connectBleDevice(device),
                    onDisconnect: () => _disconnectBleDevice(device.id),
                  ),
                );
              }),

            // Native Classic Bluetooth Audio Devices Section
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Classic Audio Devices (${filteredClassic.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final notifier =
                        ref.read(classicAudioDevicesProvider.notifier);
                    if (isClassicDiscovering) {
                      await notifier.stopDiscovery();
                    } else {
                      await ref
                          .read(bluetoothControllerProvider.notifier)
                          .stopScan();
                      await notifier.startDiscovery();
                    }
                  },
                  icon: isClassicDiscovering
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bluetooth_searching_rounded, size: 16),
                  label: Text(isClassicDiscovering ? 'Stop' : 'Scan Classic'),
                ),
                TextButton.icon(
                  onPressed: () => ref
                      .read(bluetoothControllerProvider.notifier)
                      .openBluetoothSettings(),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('OS BT'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (filteredClassic.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  query.isNotEmpty
                      ? 'No Classic audio devices matching "$_searchQuery".'
                      : 'No active or bonded Classic Bluetooth A2DP speakers reported yet. Tap "Scan Classic" to search nearby speakers or pair in OS Bluetooth settings.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ...filteredClassic.map(
                (classic) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ClassicDeviceTile(
                    device: classic,
                    isSaved: savedSpeakers.any((s) => s.id == classic.id),
                    onConnect: () => _connectClassicDevice(classic),
                    onSave: () async {
                      await ref
                          .read(speakersProvider.notifier)
                          .importClassicDevice(classic);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Saved ${classic.name} to My Speakers'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscoveredBleTile extends StatelessWidget {
  const _DiscoveredBleTile({
    required this.device,
    required this.isConnected,
    required this.isConnecting,
    required this.onConnect,
    required this.onDisconnect,
  });

  final DiscoveredDevice device;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final signalColor = RssiUtils.signalColor(device.rssi);
    final bars = RssiUtils.signalBars(device.rssi);

    return GlassCard(
      highlighted: isConnected,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (device.isCompatibleCandidate
                          ? AppColors.primaryCyan
                          : AppColors.textMuted)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  device.isCompatibleCandidate
                      ? Icons.speaker_rounded
                      : Icons.bluetooth_rounded,
                  color: device.isCompatibleCandidate
                      ? AppColors.primaryCyan
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.displayName,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'ID: ${device.id}',
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _SignalBars(bars: bars, color: signalColor),
                  const SizedBox(height: 3),
                  Text(
                    '${device.rssi} dBm',
                    style: TextStyle(
                      fontSize: 11,
                      color: signalColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (device.isCompatibleCandidate)
                const StatusBadge(
                  label: 'Audio Compatible',
                  color: AppColors.primaryCyan,
                  icon: Icons.verified_rounded,
                )
              else
                const StatusBadge(
                  label: 'BLE Peripheral',
                  color: AppColors.textMuted,
                ),
              const SizedBox(width: 8),
              if (device.serviceUuids.isNotEmpty)
                StatusBadge(
                  label: '${device.serviceUuids.length} Services',
                  color: AppColors.secondaryPurple,
                ),
              const Spacer(),
              if (isConnected)
                OutlinedButton(
                  onPressed: onDisconnect,
                  child: const Text('Disconnect'),
                )
              else
                ElevatedButton(
                  onPressed: (isConnecting || !device.connectable)
                      ? null
                      : onConnect,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  child: Text(
                    isConnecting
                        ? 'Connecting...'
                        : (device.connectable ? 'Connect' : 'Non-connectable'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClassicDeviceTile extends StatelessWidget {
  const _ClassicDeviceTile({
    required this.device,
    required this.isSaved,
    required this.onConnect,
    required this.onSave,
  });

  final ClassicAudioDevice device;
  final bool isSaved;
  final VoidCallback onConnect;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      highlighted: device.isConnected,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (device.isConnected
                          ? AppColors.success
                          : AppColors.secondaryPurple)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.headphones_rounded,
                  color: device.isConnected
                      ? AppColors.success
                      : AppColors.secondaryPurple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.isConnected ? 'Active Classic Audio' : (device.isBonded ? 'Paired Classic' : 'Nearby Classic')} • ${device.address}',
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (device.isConnected)
                const StatusBadge.connected()
              else if (device.isBonded)
                const StatusBadge(
                  label: 'Paired',
                  color: AppColors.secondaryPurple,
                )
              else
                const StatusBadge(
                  label: 'Unpaired',
                  color: AppColors.textMuted,
                ),
              if (isSaved) ...[
                const SizedBox(width: 8),
                const StatusBadge(
                  label: 'Saved',
                  color: AppColors.success,
                  icon: Icons.check_rounded,
                ),
              ],
              const Spacer(),
              if (!isSaved) ...[
                OutlinedButton(
                  onPressed: onSave,
                  child: const Text('Save'),
                ),
                const SizedBox(width: 8),
              ],
              if (!device.isConnected)
                ElevatedButton(
                  onPressed: onConnect,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: Text(device.isBonded ? 'Connect' : 'Pair'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.bars, required this.color});

  final int bars;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (index) {
        final active = index < bars;
        return Container(
          width: 3.5,
          height: 6.0 + index * 3.5,
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            color: active ? color : AppColors.borderHighlight,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: color,
                          fontSize: 14,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                    ),
                    onPressed: onAction,
                    child: Text(
                      actionLabel,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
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
}
