import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multi_connect_bluetooth_speakers/app/app.dart';
import 'package:multi_connect_bluetooth_speakers/features/audio/screens/audio_control_screen.dart';
import 'package:multi_connect_bluetooth_speakers/features/bluetooth/models/classic_audio_device.dart';
import 'package:multi_connect_bluetooth_speakers/features/bluetooth/models/discovered_device.dart';
import 'package:multi_connect_bluetooth_speakers/features/bluetooth/providers/bluetooth_providers.dart';
import 'package:multi_connect_bluetooth_speakers/features/bluetooth/screens/discovery_screen.dart';
import 'package:multi_connect_bluetooth_speakers/features/dashboard/screens/dashboard_screen.dart';
import 'package:multi_connect_bluetooth_speakers/features/groups/models/speaker_group_model.dart';
import 'package:multi_connect_bluetooth_speakers/features/groups/providers/speaker_group_provider.dart';
import 'package:multi_connect_bluetooth_speakers/features/groups/repositories/speaker_group_repository.dart';
import 'package:multi_connect_bluetooth_speakers/features/groups/screens/groups_screen.dart';
import 'package:multi_connect_bluetooth_speakers/features/onboarding/providers/onboarding_provider.dart';
import 'package:multi_connect_bluetooth_speakers/features/settings/screens/settings_screen.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/models/speaker_model.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/providers/speaker_provider.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/repositories/speaker_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySpeakerRepository extends SpeakerRepository {
  final Map<String, SpeakerModel> _store = {};

  @override
  List<SpeakerModel> getAllSpeakers() => _store.values.toList();

  @override
  SpeakerModel? getById(String id) => _store[id];

  @override
  Future<void> saveSpeaker(SpeakerModel speaker) async {
    _store[speaker.id] = speaker;
  }

  @override
  Future<void> removeSpeaker(String id) async {
    _store.remove(id);
  }
}

class _InMemoryGroupRepository extends SpeakerGroupRepository {
  final Map<String, SpeakerGroupModel> _store = {};

  @override
  List<SpeakerGroupModel> getAllGroups() => _store.values.toList();

  @override
  Future<void> saveGroup(SpeakerGroupModel group) async {
    _store[group.id] = group;
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    _store.remove(groupId);
  }
}

Future<ProviderScope> _buildTestScope({
  required Widget child,
  bool onboardingComplete = true,
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_complete': onboardingComplete,
  });
  final prefs = await SharedPreferences.getInstance();

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      speakerRepositoryProvider.overrideWithValue(_InMemorySpeakerRepository()),
      speakerGroupRepositoryProvider
          .overrideWithValue(_InMemoryGroupRepository()),
    ],
    child: child,
  );
}

void main() {
  testWidgets('SonicSyncApp launches splash and transitions to onboarding',
      (WidgetTester tester) async {
    final scope = await _buildTestScope(
      onboardingComplete: false,
      child: const SonicSyncApp(),
    );

    await tester.pumpWidget(scope);
    expect(find.text('Precision Multi-Speaker Audio Control'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Discover Nearby Speakers'), findsOneWidget);
  });

  testWidgets('Dashboard renders real empty state and navigation actions',
      (WidgetTester tester) async {
    final scope = await _buildTestScope(
      child: const MaterialApp(home: DashboardScreen()),
    );

    await tester.pumpWidget(scope);
    await tester.pump();

    expect(find.text('SonicSync'), findsOneWidget);
    expect(find.text('Find Speakers'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No Saved Speakers Yet'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No Saved Speakers Yet'), findsOneWidget);
  });

  testWidgets('GroupsScreen shows honest multi-speaker sync capability banner',
      (WidgetTester tester) async {
    final scope = await _buildTestScope(
      child: const MaterialApp(home: GroupsScreen()),
    );

    await tester.pumpWidget(scope);
    await tester.pump();

    expect(find.text('Speaker Groups'), findsOneWidget);
    expect(find.text('Multi-Speaker Sync Capability'), findsOneWidget);
    expect(find.text('No Speaker Groups Created'), findsOneWidget);
  });

  testWidgets('AudioControlScreen renders presets and honest EQ availability',
      (WidgetTester tester) async {
    final scope = await _buildTestScope(
      child: const MaterialApp(home: AudioControlScreen()),
    );

    await tester.pumpWidget(scope);
    await tester.pump();

    expect(find.text('Audio Control'), findsOneWidget);
    expect(find.text('Master Volume'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bass Boost'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bass Boost'), findsOneWidget);
    expect(find.text('Classical'), findsOneWidget);
  });

  testWidgets('SettingsScreen renders ListTiles inside GlassCard without errors',
      (WidgetTester tester) async {
    final scope = await _buildTestScope(
      child: const MaterialApp(home: SettingsScreen()),
    );

    await tester.pumpWidget(scope);
    await tester.pump();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Connection Notifications'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'DiscoveryScreen enriches unnamed BLE from Classic name and filters by name',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_complete': true});
    final prefs = await SharedPreferences.getInstance();

    final bleDevices = [
      DiscoveredDevice(
        id: 'AA:BB:CC:DD:EE:01',
        name: '',
        rssi: -58,
        serviceUuids: const ['180a'],
        connectable: true,
        lastSeen: DateTime(2026, 1, 1),
      ),
      DiscoveredDevice(
        id: 'AA:BB:CC:DD:EE:02',
        name: 'Sony SRS-XB33',
        rssi: -68,
        serviceUuids: const ['180f'],
        connectable: true,
        lastSeen: DateTime(2026, 1, 1),
      ),
    ];

    final classicDevices = [
      const ClassicAudioDevice(
        id: 'AA:BB:CC:DD:EE:01',
        name: 'JBL Charge 5',
        address: 'AA:BB:CC:DD:EE:01',
        isBonded: true,
        isConnected: false,
        isActiveAudioRoute: false,
        supportsA2dp: true,
        supportsHfp: false,
        deviceCategory: 'speaker',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          speakerRepositoryProvider
              .overrideWithValue(_InMemorySpeakerRepository()),
          speakerGroupRepositoryProvider
              .overrideWithValue(_InMemoryGroupRepository()),
          discoveredDevicesProvider.overrideWith(
            (ref) => Stream.value(bleDevices),
          ),
          classicAudioDevicesProvider.overrideWith(
            () => _StubClassicAudioDevicesNotifier(classicDevices),
          ),
        ],
        child: const MaterialApp(home: DiscoveryScreen()),
      ),
    );
    await tester.pump();

    // Unnamed BLE device with matching Classic MAC gets Classic name 'JBL Charge 5'
    expect(find.text('JBL Charge 5'), findsOneWidget);
    expect(find.text('Sony SRS-XB33'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Classic Audio Devices (1)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('JBL Charge 5'), findsAtLeastNWidgets(1));

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Sony');
    await tester.pump();

    expect(find.text('Sony SRS-XB33'), findsOneWidget);
    expect(find.text('JBL Charge 5'), findsNothing);
  });

  testWidgets(
      'GroupsScreen create sheet disposes controller cleanly and SonicScaffold exits cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_complete': true});
    final prefs = await SharedPreferences.getInstance();

    final speakerRepo = _InMemorySpeakerRepository();
    await speakerRepo.saveSpeaker(
      const SpeakerModel(
        id: 'AA:BB:CC:DD:EE:10',
        name: 'JBL PartyBox',
        transport: SpeakerTransport.ble,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          speakerRepositoryProvider.overrideWithValue(speakerRepo),
          speakerGroupRepositoryProvider
              .overrideWithValue(_InMemoryGroupRepository()),
        ],
        child: const SonicSyncApp(),
      ),
    );

    // Wait for splash -> /dashboard
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Switch to Groups tab
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Groups'),
      ),
    );
    await tester.pumpAndSettle();

    // Open Create Group modal sheet, type group name, select speaker, submit
    await tester.tap(find.byTooltip('Create Group'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Living Room');
    await tester.tap(find.text('JBL PartyBox'));
    await tester.pump();
    await tester.tap(find.text('Create Group'));
    await tester.pumpAndSettle();

    expect(find.text('Living Room'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Navigate to Settings -> Replay Onboarding (unmounts SonicScaffold)
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Replay Onboarding Walkthrough'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Replay Onboarding Walkthrough'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replay Onboarding Walkthrough'));
    await tester.pumpAndSettle();

    expect(find.text('Discover Nearby Speakers'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _StubClassicAudioDevicesNotifier extends ClassicAudioDevicesNotifier {
  _StubClassicAudioDevicesNotifier(this._devices);

  final List<ClassicAudioDevice> _devices;

  @override
  List<ClassicAudioDevice> build() => _devices;
}
