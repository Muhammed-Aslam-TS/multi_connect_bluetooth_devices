/// Classic Bluetooth audio device or active route reported by native Android/iOS APIs.
class ClassicAudioDevice {
  const ClassicAudioDevice({
    required this.id,
    required this.name,
    required this.address,
    required this.isBonded,
    required this.isConnected,
    required this.isActiveAudioRoute,
    required this.supportsA2dp,
    required this.supportsHfp,
    required this.deviceCategory,
  });

  factory ClassicAudioDevice.fromMap(Map<Object?, Object?> map) {
    return ClassicAudioDevice(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Bluetooth Audio Device',
      address: (map['address'] as String?) ?? '',
      isBonded: (map['isBonded'] as bool?) ?? false,
      isConnected: (map['isConnected'] as bool?) ?? false,
      isActiveAudioRoute: (map['isActiveAudioRoute'] as bool?) ?? false,
      supportsA2dp: (map['supportsA2dp'] as bool?) ?? false,
      supportsHfp: (map['supportsHfp'] as bool?) ?? false,
      deviceCategory: (map['deviceCategory'] as String?) ?? 'speaker',
    );
  }

  final String id;
  final String name;
  final String address;
  final bool isBonded;
  final bool isConnected;
  final bool isActiveAudioRoute;
  final bool supportsA2dp;
  final bool supportsHfp;
  final String deviceCategory;
}
