import Foundation
import Cocoa
import CoreAudio
import AudioToolbox

class VolumeManager {
    static let shared = VolumeManager()

    private let queue = DispatchQueue(label: "com.visor.volumeQueue")

    var cachedVolume: Int = 50
    var cachedMuted: Bool = false
    private var isInitialized: Bool = false
    private var lastProgrammaticChangeTime: Date = Date.distantPast
    var lastRouteChangeTime: Date = Date.distantPast

    private var listenedOutputDeviceIDs: [AudioDeviceID] = []
    private var volumeListenerBlock: AudioObjectPropertyListenerBlock?
    private var muteListenerBlock: AudioObjectPropertyListenerBlock?

    private var targetMicVolume: Float = 0.5
    var isMicMuted: Bool = false
    private var isEnforcing: Bool = false
    private var pendingTargetVolume: Float? = nil
    private var pendingTargetMute: Bool? = nil

    init() {
        setupAudioDeviceListeners()
        queue.async {
            let current = self.getSystemVolume()
            DispatchQueue.main.async {
                self.cachedVolume = Int(current.0 * 100)
                self.cachedMuted = current.1
                self.isInitialized = true
            }
        }
    }

    private func setupAudioDeviceListeners() {
        var defaultDeviceAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultDeviceAddress,
            DispatchQueue.main
        ) { [weak self] _, _ in
            guard let self = self else { return }
            self.lastRouteChangeTime = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                let newName = self.getCurrentAudioDeviceName()
                MediaKeyManager.shared.currentAudioDeviceName = newName
                MediaKeyManager.shared.audioDevicesChanged = UUID()
                self.setupVolumeListener()
            }
        }

        setupVolumeListener()

        var defaultInputAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultInputAddress,
            DispatchQueue.main
        ) { [weak self] _, _ in
            guard let self = self else { return }
            self.lastRouteChangeTime = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                let newName = self.getCurrentInputDeviceName()
                MediaKeyManager.shared.currentMicDeviceName = newName
                MediaKeyManager.shared.audioDevicesChanged = UUID()
            }
        }

        var devicesAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &devicesAddress,
            DispatchQueue.main
        ) { [weak self] _, _ in
            DispatchQueue.main.async {
                MediaKeyManager.shared.audioDevicesChanged = UUID()
                self?.setupVolumeListener()
            }
        }
    }

    private func getSystemVolume() -> (Float, Bool) {
        var defaultOutputDeviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &defaultOutputDeviceID)

        return getEffectiveSystemVolume(for: defaultOutputDeviceID)
    }

    private func setSystemVolumeCoreAudio(volume: Float, mute: Bool) {
        var defaultOutputDeviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &defaultOutputDeviceID)

        setEffectiveSystemVolume(for: defaultOutputDeviceID, volume: volume, mute: mute)
    }

    func getInputVolumeCoreAudio() -> (Float, Bool)? {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var defaultDeviceID: AudioDeviceID = 0
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize, &defaultDeviceID)
        guard status == noErr, defaultDeviceID != kAudioObjectUnknown, defaultDeviceID != 0 else { return nil }

        var isMuted: UInt32 = 0
        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var muteSize = UInt32(MemoryLayout<UInt32>.size)
        if AudioObjectHasProperty(defaultDeviceID, &muteAddress) {
            AudioObjectGetPropertyData(defaultDeviceID, &muteAddress, 0, nil, &muteSize, &isMuted)
        } else {
            muteAddress.mElement = 1
            if AudioObjectHasProperty(defaultDeviceID, &muteAddress) {
                AudioObjectGetPropertyData(defaultDeviceID, &muteAddress, 0, nil, &muteSize, &isMuted)
            }
        }

        var vol: Float = 0.0
        var volSize = UInt32(MemoryLayout<Float>.size)

        var virtualVolAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(defaultDeviceID, &virtualVolAddress) &&
           AudioObjectGetPropertyData(defaultDeviceID, &virtualVolAddress, 0, nil, &volSize, &vol) == noErr {
            return (vol, isMuted != 0 || vol == 0)
        }

        var volAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(defaultDeviceID, &volAddress) &&
           AudioObjectGetPropertyData(defaultDeviceID, &volAddress, 0, nil, &volSize, &vol) == noErr {
            return (vol, isMuted != 0 || vol == 0)
        }

        volAddress.mElement = 1
        if AudioObjectHasProperty(defaultDeviceID, &volAddress) &&
           AudioObjectGetPropertyData(defaultDeviceID, &volAddress, 0, nil, &volSize, &vol) == noErr {
            return (vol, isMuted != 0 || vol == 0)
        }

        return nil
    }

    func getMicVolume() -> (Float, Bool) {
        if let ca = getInputVolumeCoreAudio() {
            return ca
        }
        let scriptSource = "input volume of (get volume settings)"
        if let script = NSAppleScript(source: scriptSource) {
            var error: NSDictionary?
            let descriptor = script.executeAndReturnError(&error)
            if error == nil {
                let vol = descriptor.int32Value
                if vol >= 0 && vol <= 100 {
                    return (Float(vol) / 100.0, vol == 0)
                }
            }
        }

        return (0.5, false)
    }

    func setMicVolume(volume: Float, mute: Bool) {
        targetMicVolume = volume
        isMicMuted = mute

        applyMicVolumeAndMute(volume: volume, mute: mute)
        MicMuteObserver.shared?.handleVolumeChanged(volume: volume, isMuted: mute)
    }

    func handleExternalVolumeChanged(volume: Float, isMuted: Bool) {
        self.isMicMuted = isMuted
        self.targetMicVolume = volume
    }

    private func applyMicVolumeAndMute(volume: Float, mute: Bool) {
        // 1. Immediately apply to hardware via CoreAudio (synchronous, sub-millisecond, zero lag)
        self.setCurrentInputDeviceVolume(volume: volume, mute: mute)

        // 2. Queue AppleScript serialization so rapid slider dragging is not dropped
        if isEnforcing {
            pendingTargetVolume = volume
            pendingTargetMute = mute
            return
        }
        isEnforcing = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let targetVolume = mute ? 0 : Int(volume * 100)
            let scriptSource = "set volume input volume \(targetVolume)"
            if let script = NSAppleScript(source: scriptSource) {
                var error: NSDictionary?
                script.executeAndReturnError(&error)
            }

            DispatchQueue.main.async {
                self.isEnforcing = false
                if let nextVol = self.pendingTargetVolume, let nextMute = self.pendingTargetMute {
                    self.pendingTargetVolume = nil
                    self.pendingTargetMute = nil
                    self.applyMicVolumeAndMute(volume: nextVol, mute: nextMute)
                }
            }
        }
    }

    private func setCurrentInputDeviceVolume(volume: Float, mute: Bool) {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var defaultDeviceID: AudioDeviceID = 0
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize, &defaultDeviceID)
        guard status == noErr, defaultDeviceID != kAudioObjectUnknown, defaultDeviceID != 0 else { return }

        let device = defaultDeviceID
        var vol = mute ? 0 : volume

        var volAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )

        volAddress.mElement = 0
        var s = AudioObjectSetPropertyData(device, &volAddress, 0, nil, UInt32(MemoryLayout<Float>.size), &vol)
        if s != noErr {
            volAddress.mElement = 1
            s = AudioObjectSetPropertyData(device, &volAddress, 0, nil, UInt32(MemoryLayout<Float>.size), &vol)
            if s != noErr {
                volAddress.mElement = 2
                AudioObjectSetPropertyData(device, &volAddress, 0, nil, UInt32(MemoryLayout<Float>.size), &vol)
            }
        }

        var virtualVolAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectSetPropertyData(device, &virtualVolAddress, 0, nil, UInt32(MemoryLayout<Float>.size), &vol)

        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var muteVal: UInt32 = mute ? 1 : 0
        muteAddress.mElement = 0
        s = AudioObjectSetPropertyData(device, &muteAddress, 0, nil, UInt32(MemoryLayout<UInt32>.size), &muteVal)
        if s != noErr {
            muteAddress.mElement = 1
            s = AudioObjectSetPropertyData(device, &muteAddress, 0, nil, UInt32(MemoryLayout<UInt32>.size), &muteVal)
            if s != noErr {
                muteAddress.mElement = 2
                AudioObjectSetPropertyData(device, &muteAddress, 0, nil, UInt32(MemoryLayout<UInt32>.size), &muteVal)
            }
        }
    }

    func changeVolume(increase: Bool, step: Double? = nil, completion: @escaping (Int, Bool) -> Void) {
        DispatchQueue.main.async {
            if !self.isInitialized {
                self.isInitialized = true
            }

            let defaultVolumeStep = UserDefaults.standard.object(forKey: "volumeStep") != nil ? UserDefaults.standard.double(forKey: "volumeStep") : 6.0
            let effectiveStep = step ?? defaultVolumeStep
            var newVol = Double(self.cachedVolume) + (increase ? effectiveStep : -effectiveStep)
            if newVol < 0 { newVol = 0 }
            if newVol > 100 { newVol = 100 }

            self.cachedVolume = Int(newVol)
            self.cachedMuted = false
            self.lastProgrammaticChangeTime = Date()

            let targetVol = self.cachedVolume
            let targetMuted = self.cachedMuted

            completion(targetVol, targetMuted)

            self.queue.async {
                self.setSystemVolumeCoreAudio(volume: Float(targetVol) / 100.0, mute: targetMuted)
            }
        }
    }

    func fetchCurrentVolume(completion: @escaping (Int, Bool) -> Void) {
        queue.async {
            if Date().timeIntervalSince(self.lastProgrammaticChangeTime) < 0.5 {
                DispatchQueue.main.async {
                    completion(self.cachedVolume, self.cachedMuted)
                }
                return
            }

            let current = self.getSystemVolume()
            let newVol = Int(current.0 * 100)
            let isMuted = current.1

            DispatchQueue.main.async {
                self.cachedVolume = newVol
                self.cachedMuted = isMuted
                self.isInitialized = true
                completion(newVol, isMuted)
            }
        }
    }

    func increaseVolume(step: Double? = nil, completion: @escaping (Int, Bool) -> Void) {
        changeVolume(increase: true, step: step, completion: completion)
    }

    func decreaseVolume(step: Double? = nil, completion: @escaping (Int, Bool) -> Void) {
        changeVolume(increase: false, step: step, completion: completion)
    }

    func setVolume(to level: Int, completion: @escaping (Int, Bool) -> Void) {
        DispatchQueue.main.async {
            if !self.isInitialized {
                self.isInitialized = true
            }

            var newVol = level
            if newVol < 0 { newVol = 0 }
            if newVol > 100 { newVol = 100 }

            self.cachedVolume = newVol
            self.cachedMuted = false
            self.lastProgrammaticChangeTime = Date()

            let targetVol = self.cachedVolume
            let targetMuted = self.cachedMuted

            completion(targetVol, targetMuted)

            self.queue.async {
                self.setSystemVolumeCoreAudio(volume: Float(targetVol) / 100.0, mute: targetMuted)
            }
        }
    }

    func toggleMute(completion: @escaping (Int, Bool) -> Void) {
        DispatchQueue.main.async {
            if !self.isInitialized {
                self.isInitialized = true
            }

            self.cachedMuted.toggle()
            self.lastProgrammaticChangeTime = Date()

            let targetVol = self.cachedVolume
            let targetMuted = self.cachedMuted

            completion(targetVol, targetMuted)

            self.queue.async {
                self.setSystemVolumeCoreAudio(volume: Float(targetVol) / 100.0, mute: targetMuted)
            }
        }
    }

    private func setupVolumeListener() {
        if let volBlock = volumeListenerBlock, let muteBlock = muteListenerBlock {
            for prevDeviceID in listenedOutputDeviceIDs {
                removeVolumeAndMuteListeners(from: prevDeviceID, volBlock: volBlock, muteBlock: muteBlock)
            }
        }
        listenedOutputDeviceIDs.removeAll()

        var defaultOutputDeviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &defaultOutputDeviceID)

        if defaultOutputDeviceID != 0 {
            let volBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                self?.handleExternalVolumeChange()
            }
            volumeListenerBlock = volBlock

            let mBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                self?.handleExternalVolumeChange()
            }
            muteListenerBlock = mBlock

            let targetIDs = resolveListenerTargetDeviceIDs(for: defaultOutputDeviceID)
            for targetID in targetIDs {
                addVolumeAndMuteListeners(to: targetID, volBlock: volBlock, muteBlock: mBlock)
            }
            listenedOutputDeviceIDs = targetIDs
        }
    }

    private func handleExternalVolumeChange() {
        if Date().timeIntervalSince(lastProgrammaticChangeTime) < 0.5 {
            return
        }
        if Date().timeIntervalSince(lastRouteChangeTime) < 3.0 {
            return
        }
        if Date().timeIntervalSince(MediaKeyManager.shared.lastSmartRoutingActionTime) < 4.0 {
            return
        }

        queue.async {
            let (volFloat, isMuted) = self.getSystemVolume()
            let volInt = Int(volFloat * 100)

            DispatchQueue.main.async {
                self.cachedVolume = volInt
                self.cachedMuted = isMuted

                MediaKeyManager.shared.currentVolume = volInt
                MediaKeyManager.shared.isMuted = isMuted

                // Keep internal state updated, but DO NOT show UI overlay for external/programmatic changes.
                // Overlay should only show when the user intentionally changes volume (hardware keys, headphones, Touch Bar).
            }
        }
    }
}
