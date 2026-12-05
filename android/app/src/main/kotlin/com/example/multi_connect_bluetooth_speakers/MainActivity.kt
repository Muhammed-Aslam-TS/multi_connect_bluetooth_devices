package com.example.multi_connect_bluetooth_speakers

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothClass
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothHeadset
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothStatusCodes
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.KeyEvent
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "com.sonicsync.app/classic_audio"
        private const val EVENT_CHANNEL = "com.sonicsync.app/classic_audio_events"
    }

    private var eventSink: EventChannel.EventSink? = null
    private var a2dpProxy: BluetoothA2dp? = null
    private var headsetProxy: BluetoothHeadset? = null
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var equalizerAvailable: Boolean = false
    private var receiverRegistered: Boolean = false
    private var audioDeviceCallback: AudioDeviceCallback? = null
    private val discoveredClassicDevices = linkedMapOf<String, BluetoothDevice>()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val bluetoothManager: BluetoothManager?
        get() = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager

    private val bluetoothAdapter: BluetoothAdapter?
        get() = bluetoothManager?.adapter

    private val audioManager: AudioManager?
        get() = getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    private val profileListener = object : BluetoothProfile.ServiceListener {
        override fun onServiceConnected(profile: Int, proxy: BluetoothProfile?) {
            when (profile) {
                BluetoothProfile.A2DP -> a2dpProxy = proxy as? BluetoothA2dp
                BluetoothProfile.HEADSET -> headsetProxy = proxy as? BluetoothHeadset
            }
            emitAudioEvent("profile_connected")
        }

        override fun onServiceDisconnected(profile: Int) {
            when (profile) {
                BluetoothProfile.A2DP -> a2dpProxy = null
                BluetoothProfile.HEADSET -> headsetProxy = null
            }
            emitAudioEvent("profile_disconnected")
        }
    }

    private val systemReceiver = object : BroadcastReceiver() {
        @SuppressLint("MissingPermission")
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                BluetoothDevice.ACTION_FOUND -> {
                    val device = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        intent.getParcelableExtra(
                            BluetoothDevice.EXTRA_DEVICE,
                            BluetoothDevice::class.java
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
                    }
                    if (device != null && hasBluetoothConnectPermission()) {
                        val name = try {
                            device.name?.trim()
                        } catch (_: SecurityException) {
                            null
                        }
                        if (isAudioCapableDevice(device) || !name.isNullOrBlank()) {
                            discoveredClassicDevices[device.address] = device
                            emitAudioEvent("classic_device_found")
                        }
                    }
                }
                BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> {
                    emitAudioEvent("classic_discovery_finished")
                }
                BluetoothDevice.ACTION_BOND_STATE_CHANGED,
                BluetoothAdapter.ACTION_STATE_CHANGED,
                BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED,
                BluetoothHeadset.ACTION_CONNECTION_STATE_CHANGED,
                "android.media.VOLUME_CHANGED_ACTION" -> {
                    emitAudioEvent(intent.action ?: "system_change")
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        initializeAudioProfiles()
        initializeAudioEffects()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleMethodCall(call, result)
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    registerSystemListeners()
                }

                override fun onCancel(arguments: Any?) {
                    unregisterSystemListeners()
                    eventSink = null
                }
            })
    }

    override fun onDestroy() {
        unregisterSystemListeners()
        releaseAudioEffects()
        val adapter = bluetoothAdapter
        if (adapter != null) {
            a2dpProxy?.let { adapter.closeProfileProxy(BluetoothProfile.A2DP, it) }
            headsetProxy?.let { adapter.closeProfileProxy(BluetoothProfile.HEADSET, it) }
        }
        super.onDestroy()
    }

    private fun initializeAudioProfiles() {
        val adapter = bluetoothAdapter ?: return
        try {
            adapter.getProfileProxy(this, profileListener, BluetoothProfile.A2DP)
            adapter.getProfileProxy(this, profileListener, BluetoothProfile.HEADSET)
        } catch (_: SecurityException) {
            // Permission may not yet be granted; re-queried dynamically when called.
        }
    }

    private fun initializeAudioEffects() {
        if (equalizer != null) return
        try {
            val eq = Equalizer(0, 0)
            eq.enabled = false
            equalizer = eq
            equalizerAvailable = eq.numberOfBands > 0
        } catch (_: Exception) {
            equalizerAvailable = false
        }

        try {
            val bb = BassBoost(0, 0)
            bb.enabled = false
            bassBoost = bb
        } catch (_: Exception) {
            bassBoost = null
        }
    }

    private fun releaseAudioEffects() {
        try {
            equalizer?.release()
        } catch (_: Exception) {
        }
        try {
            bassBoost?.release()
        } catch (_: Exception) {
        }
        equalizer = null
        bassBoost = null
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getClassicBluetoothDevices" -> handleGetClassicDevices(result)
            "startClassicDiscovery" -> handleStartClassicDiscovery(result)
            "stopClassicDiscovery" -> handleStopClassicDiscovery(result)
            "pairClassicDevice" -> {
                val address = call.argument<String>("address") ?: ""
                handlePairClassicDevice(address, result)
            }
            "getAudioState" -> result.success(buildAudioStateMap())
            "setVolume" -> {
                val volume = call.argument<Double>("volume") ?: 0.5
                result.success(setSystemVolume(volume))
            }
            "setMute" -> {
                val muted = call.argument<Boolean>("muted") ?: false
                result.success(setSystemMute(muted))
            }
            "setEqualizerEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                result.success(setEqEnabled(enabled))
            }
            "setEqualizerBands" -> {
                val bands = call.argument<List<Int>>("bands") ?: emptyList()
                result.success(applyEqualizerBands(bands))
            }
            "setBassBoost" -> {
                val strength = call.argument<Int>("strength") ?: 0
                result.success(applyBassBoost(strength))
            }
            "sendMediaKey" -> {
                val action = call.argument<String>("action") ?: ""
                result.success(dispatchMediaKey(action))
            }
            "openBluetoothSettings" -> {
                val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun hasBluetoothConnectPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_CONNECT
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun hasBluetoothScanPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_SCAN
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION
            ) == PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ) == PackageManager.PERMISSION_GRANTED
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleStartClassicDiscovery(result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null || !adapter.isEnabled) {
            result.success(false)
            return
        }
        if (!hasBluetoothScanPermission() || !hasBluetoothConnectPermission()) {
            result.error(
                "PERMISSION_DENIED",
                "Bluetooth scan/connect permission is required to discover Classic Bluetooth devices.",
                null
            )
            return
        }
        try {
            if (!receiverRegistered) {
                registerSystemListeners()
            }
            if (adapter.isDiscovering) {
                adapter.cancelDiscovery()
            }
            discoveredClassicDevices.clear()
            result.success(adapter.startDiscovery())
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.localizedMessage, null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleStopClassicDiscovery(result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null || !hasBluetoothScanPermission()) {
            result.success(false)
            return
        }
        try {
            if (adapter.isDiscovering) {
                result.success(adapter.cancelDiscovery())
            } else {
                result.success(true)
            }
        } catch (_: SecurityException) {
            result.success(false)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handlePairClassicDevice(address: String, result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null || address.isBlank()) {
            result.success(false)
            return
        }
        if (!hasBluetoothConnectPermission()) {
            result.error(
                "PERMISSION_DENIED",
                "BLUETOOTH_CONNECT permission is required to pair devices.",
                null
            )
            return
        }
        try {
            if (hasBluetoothScanPermission() && adapter.isDiscovering) {
                adapter.cancelDiscovery()
            }
            val device = adapter.getRemoteDevice(address)
            if (device.bondState == BluetoothDevice.BOND_BONDED) {
                result.success(true)
            } else {
                result.success(device.createBond())
            }
        } catch (e: Exception) {
            result.error("PAIR_FAILED", e.localizedMessage, null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleGetClassicDevices(result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null) {
            result.error("NO_ADAPTER", "Bluetooth adapter is unavailable on this device.", null)
            return
        }
        if (!hasBluetoothConnectPermission()) {
            result.error(
                "PERMISSION_DENIED",
                "BLUETOOTH_CONNECT permission is required to query paired Classic Bluetooth audio devices.",
                null
            )
            return
        }

        if (a2dpProxy == null || headsetProxy == null) {
            initializeAudioProfiles()
        }

        val activeAddresses = getActiveBluetoothAudioAddresses()
        val a2dpConnected = safeConnectedDevices(a2dpProxy)
        val headsetConnected = safeConnectedDevices(headsetProxy)

        val devices = try {
            val bondedAudio = adapter.bondedDevices.orEmpty()
                .filter { isAudioCapableDevice(it) }
            val byAddress = linkedMapOf<String, BluetoothDevice>()
            for (d in bondedAudio) {
                byAddress[d.address] = d
            }
            for ((addr, d) in discoveredClassicDevices) {
                byAddress.putIfAbsent(addr, d)
            }

            byAddress.values.map { device ->
                val isA2dp = a2dpConnected.any { it.address == device.address }
                val isHfp = headsetConnected.any { it.address == device.address }
                val isActiveRoute = activeAddresses.contains(device.address)
                val deviceName = device.name?.trim()
                mapOf(
                    "id" to device.address,
                    "name" to (if (!deviceName.isNullOrEmpty()) deviceName else "Bluetooth Audio (${device.address})"),
                    "address" to device.address,
                    "isBonded" to (device.bondState == BluetoothDevice.BOND_BONDED),
                    "isConnected" to (isA2dp || isHfp || isActiveRoute),
                    "isActiveAudioRoute" to isActiveRoute,
                    "supportsA2dp" to isA2dp,
                    "supportsHfp" to isHfp,
                    "deviceCategory" to classifyDevice(device),
                )
            }
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.localizedMessage, null)
            return
        }

        result.success(devices)
    }

    @SuppressLint("MissingPermission")
    private fun safeConnectedDevices(profile: BluetoothProfile?): List<BluetoothDevice> {
        if (profile == null || !hasBluetoothConnectPermission()) return emptyList()
        return try {
            profile.connectedDevices ?: emptyList()
        } catch (_: Exception) {
            emptyList()
        }
    }

    @SuppressLint("MissingPermission")
    private fun isAudioCapableDevice(device: BluetoothDevice): Boolean {
        val btClass = device.bluetoothClass ?: return false
        if (btClass.majorDeviceClass == BluetoothClass.Device.Major.AUDIO_VIDEO) {
            return true
        }
        return btClass.hasService(BluetoothClass.Service.AUDIO) ||
            btClass.hasService(BluetoothClass.Service.RENDER)
    }

    @SuppressLint("MissingPermission")
    private fun classifyDevice(device: BluetoothDevice): String {
        val btClass = device.bluetoothClass ?: return "speaker"
        return when (btClass.deviceClass) {
            BluetoothClass.Device.AUDIO_VIDEO_LOUDSPEAKER,
            BluetoothClass.Device.AUDIO_VIDEO_PORTABLE_AUDIO,
            BluetoothClass.Device.AUDIO_VIDEO_HIFI_AUDIO -> "speaker"
            BluetoothClass.Device.AUDIO_VIDEO_HEADPHONES,
            BluetoothClass.Device.AUDIO_VIDEO_WEARABLE_HEADSET,
            BluetoothClass.Device.AUDIO_VIDEO_HANDSFREE -> "headphones"
            BluetoothClass.Device.AUDIO_VIDEO_CAR_AUDIO -> "carAudio"
            else -> "speaker"
        }
    }

    private fun getActiveBluetoothAudioAddresses(): Set<String> {
        val am = audioManager ?: return emptySet()
        val outputs = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        val addresses = mutableSetOf<String>()
        for (info in outputs) {
            if (info.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                info.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    (info.type == AudioDeviceInfo.TYPE_BLE_SPEAKER ||
                        info.type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                        info.type == AudioDeviceInfo.TYPE_BLE_BROADCAST))
            ) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && info.address.isNotBlank()) {
                    addresses.add(info.address)
                }
            }
        }
        return addresses
    }

    private fun getActiveOutputDescriptions(): List<Map<String, Any?>> {
        val am = audioManager ?: return emptyList()
        return am.getDevices(AudioManager.GET_DEVICES_OUTPUTS).map { info ->
            val transport = when (info.type) {
                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> "bluetooth_a2dp"
                AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "bluetooth_hfp"
                AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> "builtin_speaker"
                AudioDeviceInfo.TYPE_WIRED_HEADSET,
                AudioDeviceInfo.TYPE_WIRED_HEADPHONES -> "wired"
                else -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    (info.type == AudioDeviceInfo.TYPE_BLE_SPEAKER ||
                        info.type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                        info.type == AudioDeviceInfo.TYPE_BLE_BROADCAST)
                ) {
                    "bluetooth_le_audio"
                } else {
                    "other"
                }
            }
            mapOf(
                "name" to info.productName.toString(),
                "transport" to transport,
                "address" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.address else null,
            )
        }
    }

    private fun buildAudioStateMap(): Map<String, Any?> {
        val am = audioManager
        val maxVol = am?.getStreamMaxVolume(AudioManager.STREAM_MUSIC) ?: 15
        val curVol = am?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 0
        val normalized = if (maxVol > 0) curVol.toDouble() / maxVol.toDouble() else 0.0
        val isMuted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            am?.isStreamMute(AudioManager.STREAM_MUSIC) ?: (curVol == 0)
        } else {
            curVol == 0
        }

        val eq = equalizer
        val bands = mutableListOf<Map<String, Any>>()
        var minLevel = -1500
        var maxLevel = 1500
        if (eq != null && equalizerAvailable) {
            try {
                val range = eq.bandLevelRange
                if (range.size >= 2) {
                    minLevel = range[0].toInt()
                    maxLevel = range[1].toInt()
                }
                for (i in 0 until eq.numberOfBands) {
                    val idx = i.toShort()
                    bands.add(
                        mapOf(
                            "index" to i,
                            "centerFreqHz" to (eq.getCenterFreq(idx) / 1000),
                            "levelMillibels" to eq.getBandLevel(idx).toInt(),
                        )
                    )
                }
            } catch (_: Exception) {
                equalizerAvailable = false
            }
        }

        val leAudioBroadcastSupported = isLeAudioBroadcastSupported()

        return mapOf(
            "platform" to "android",
            "volume" to normalized.coerceIn(0.0, 1.0),
            "volumeWritable" to (am != null),
            "isMuted" to isMuted,
            "equalizerSupported" to equalizerAvailable,
            "equalizerEnabled" to (eq?.enabled ?: false),
            "minBandLevel" to minLevel,
            "maxBandLevel" to maxLevel,
            "bands" to bands,
            "bassBoostSupported" to (bassBoost?.strengthSupported ?: false),
            "bassBoostStrength" to (bassBoost?.roundedStrength?.toInt() ?: 0),
            "mediaControlsSupported" to (am != null),
            "multiStreamAudioSupported" to leAudioBroadcastSupported,
            "multiStreamTechnology" to if (leAudioBroadcastSupported) {
                "Android LE Audio Auracast Broadcast"
            } else {
                "Standard A2DP (Single active audio sink)"
            },
            "activeOutputs" to getActiveOutputDescriptions(),
        )
    }

    private fun isLeAudioBroadcastSupported(): Boolean {
        val adapter = bluetoothAdapter ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            try {
                adapter.isLeAudioBroadcastSourceSupported == BluetoothStatusCodes.FEATURE_SUPPORTED
            } catch (_: Exception) {
                false
            }
        } else {
            false
        }
    }

    private fun setSystemVolume(normalized: Double): Boolean {
        val am = audioManager ?: return false
        val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        if (maxVol <= 0) return false
        val target = (normalized.coerceIn(0.0, 1.0) * maxVol).roundToInt()
        am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
        return true
    }

    private fun setSystemMute(muted: Boolean): Boolean {
        val am = audioManager ?: return false
        am.adjustStreamVolume(
            AudioManager.STREAM_MUSIC,
            if (muted) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE,
            0
        )
        return true
    }

    private fun setEqEnabled(enabled: Boolean): Boolean {
        val eq = equalizer ?: return false
        return try {
            eq.enabled = enabled
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun applyEqualizerBands(levels: List<Int>): Boolean {
        val eq = equalizer ?: return false
        if (!equalizerAvailable) return false
        return try {
            eq.enabled = true
            val range = eq.bandLevelRange
            val min = range[0].toInt()
            val max = range[1].toInt()
            val count = minOf(eq.numberOfBands.toInt(), levels.size)
            for (i in 0 until count) {
                val clamped = levels[i].coerceIn(min, max).toShort()
                eq.setBandLevel(i.toShort(), clamped)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun applyBassBoost(strength: Int): Boolean {
        val bb = bassBoost ?: return false
        return try {
            val clamped = strength.coerceIn(0, 1000).toShort()
            bb.enabled = clamped > 0
            bb.setStrength(clamped)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun dispatchMediaKey(action: String): Boolean {
        val am = audioManager ?: return false
        val keyCode = when (action) {
            "play_pause" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "stop" -> KeyEvent.KEYCODE_MEDIA_STOP
            else -> return false
        }
        val eventTime = SystemClock.uptimeMillis()
        am.dispatchMediaKeyEvent(KeyEvent(eventTime, eventTime, KeyEvent.ACTION_DOWN, keyCode, 0))
        am.dispatchMediaKeyEvent(KeyEvent(eventTime, eventTime, KeyEvent.ACTION_UP, keyCode, 0))
        return true
    }

    private fun registerSystemListeners() {
        if (receiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(BluetoothDevice.ACTION_FOUND)
            addAction(BluetoothDevice.ACTION_BOND_STATE_CHANGED)
            addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED)
            addAction(BluetoothAdapter.ACTION_STATE_CHANGED)
            addAction(BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED)
            addAction(BluetoothHeadset.ACTION_CONNECTION_STATE_CHANGED)
            addAction("android.media.VOLUME_CHANGED_ACTION")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(systemReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(systemReceiver, filter)
        }
        receiverRegistered = true

        val am = audioManager
        if (am != null) {
            val callback = object : AudioDeviceCallback() {
                override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) {
                    emitAudioEvent("audio_devices_added")
                }

                override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) {
                    emitAudioEvent("audio_devices_removed")
                }
            }
            audioDeviceCallback = callback
            am.registerAudioDeviceCallback(callback, mainHandler)
        }
    }

    private fun unregisterSystemListeners() {
        if (receiverRegistered) {
            try {
                unregisterReceiver(systemReceiver)
            } catch (_: Exception) {
            }
            receiverRegistered = false
        }
        val callback = audioDeviceCallback
        if (callback != null) {
            audioManager?.unregisterAudioDeviceCallback(callback)
            audioDeviceCallback = null
        }
    }

    private fun emitAudioEvent(reason: String) {
        mainHandler.post {
            eventSink?.success(
                mapOf(
                    "reason" to reason,
                    "audioState" to buildAudioStateMap(),
                )
            )
        }
    }
}
