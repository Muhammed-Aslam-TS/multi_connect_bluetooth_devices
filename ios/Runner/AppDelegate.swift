import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var volumeObserver: NSKeyValueObservation?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SonicSyncClassicAudio") {
      let methodChannel = FlutterMethodChannel(
        name: "com.sonicsync.app/classic_audio",
        binaryMessenger: registrar.messenger()
      )
      methodChannel.setMethodCallHandler { [weak self] call, result in
        self?.handleMethodCall(call, result: result)
      }

      let eventChannel = FlutterEventChannel(
        name: "com.sonicsync.app/classic_audio_events",
        binaryMessenger: registrar.messenger()
      )
      eventChannel.setStreamHandler(self)
    }
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getClassicBluetoothDevices":
      result(currentBluetoothAudioRoutes())
    case "getAudioState":
      result(buildAudioStateMap())
    case "setVolume", "setMute", "setEqualizerEnabled", "setEqualizerBands", "setBassBoost", "sendMediaKey":
      // iOS does not expose programmatic system-wide volume write, global 5-band EQ,
      // or arbitrary remote media key injection to third-party apps.
      result(false)
    case "openBluetoothSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        DispatchQueue.main.async {
          UIApplication.shared.open(url, options: [:]) { success in
            result(success)
          }
        }
      } else {
        result(false)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func currentBluetoothAudioRoutes() -> [[String: Any]] {
    let session = AVAudioSession.sharedInstance()
    configureAudioSessionIfNeeded(session)
    return session.currentRoute.outputs.compactMap { output in
      let isBluetooth =
        output.portType == .bluetoothA2DP ||
        output.portType == .bluetoothHFP ||
        output.portType == .bluetoothLE
      guard isBluetooth else { return nil }
      return [
        "id": output.uid,
        "name": output.portName,
        "address": output.uid,
        "isBonded": true,
        "isConnected": true,
        "isActiveAudioRoute": true,
        "supportsA2dp": output.portType == .bluetoothA2DP,
        "supportsHfp": output.portType == .bluetoothHFP,
        "deviceCategory": "speaker",
      ]
    }
  }

  private func buildAudioStateMap() -> [String: Any] {
    let session = AVAudioSession.sharedInstance()
    configureAudioSessionIfNeeded(session)
    let volume = Double(session.outputVolume)

    let outputs: [[String: Any?]] = session.currentRoute.outputs.map { output in
      let transport: String
      switch output.portType {
      case .bluetoothA2DP:
        transport = "bluetooth_a2dp"
      case .bluetoothHFP:
        transport = "bluetooth_hfp"
      case .bluetoothLE:
        transport = "bluetooth_le_audio"
      case .builtInSpeaker, .builtInReceiver:
        transport = "builtin_speaker"
      case .headphones, .lineOut:
        transport = "wired"
      default:
        transport = "other"
      }
      return [
        "name": output.portName,
        "transport": transport,
        "address": output.uid,
      ]
    }

    return [
      "platform": "ios",
      "volume": min(max(volume, 0.0), 1.0),
      "volumeWritable": false,
      "isMuted": volume <= 0.001,
      "equalizerSupported": false,
      "equalizerEnabled": false,
      "minBandLevel": -1500,
      "maxBandLevel": 1500,
      "bands": [],
      "bassBoostSupported": false,
      "bassBoostStrength": 0,
      "mediaControlsSupported": false,
      "multiStreamAudioSupported": false,
      "multiStreamTechnology": "iOS AVAudioSession (Single active Bluetooth route; hardware Share Audio is system-managed)",
      "activeOutputs": outputs,
    ]
  }

  private func configureAudioSessionIfNeeded(_ session: AVAudioSession) {
    do {
      try session.setCategory(
        .playback,
        mode: .default,
        options: [.allowBluetoothA2DP, .mixWithOthers]
      )
      try session.setActive(true)
    } catch {
      // Non-fatal: reading currentRoute/outputVolume remains possible.
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    let session = AVAudioSession.sharedInstance()
    configureAudioSessionIfNeeded(session)

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleRouteChange),
      name: AVAudioSession.routeChangeNotification,
      object: session
    )

    volumeObserver = session.observe(\.outputVolume, options: [.new]) { [weak self] _, _ in
      self?.emitAudioState(reason: "output_volume_changed")
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    NotificationCenter.default.removeObserver(
      self,
      name: AVAudioSession.routeChangeNotification,
      object: AVAudioSession.sharedInstance()
    )
    volumeObserver?.invalidate()
    volumeObserver = nil
    eventSink = nil
    return nil
  }

  @objc private func handleRouteChange() {
    emitAudioState(reason: "route_changed")
  }

  private func emitAudioState(reason: String) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let sink = self.eventSink else { return }
      sink([
        "reason": reason,
        "audioState": self.buildAudioStateMap(),
      ])
    }
  }
}
