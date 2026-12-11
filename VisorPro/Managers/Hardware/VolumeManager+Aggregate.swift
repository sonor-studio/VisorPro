import Foundation
import CoreAudio
import AudioToolbox

extension VolumeManager {
    /// Returns true if the CoreAudio device is an aggregate or multi-output device.
    func isAggregateDevice(_ deviceID: AudioDeviceID) -> Bool {
        guard deviceID != 0, deviceID != kAudioObjectUnknown else { return false }
        var transportAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var transportType: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(deviceID, &transportAddress, 0, nil, &size, &transportType) == noErr else {
            return false
        }
        return transportType == kAudioDeviceTransportTypeAggregate
    }

    /// Returns the active sub-device IDs for an aggregate/multi-output device.
    func getActiveSubDeviceIDs(for aggregateDeviceID: AudioDeviceID) -> [AudioDeviceID] {
        guard aggregateDeviceID != 0, aggregateDeviceID != kAudioObjectUnknown else { return [] }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioAggregateDevicePropertyActiveSubDeviceList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(aggregateDeviceID, &address) else { return [] }

        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(aggregateDeviceID, &address, 0, nil, &dataSize) == noErr, dataSize > 0 else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var subDeviceIDs = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(aggregateDeviceID, &address, 0, nil, &dataSize, &subDeviceIDs) == noErr else {
            return []
        }

        return subDeviceIDs.filter { $0 != 0 && $0 != kAudioObjectUnknown && $0 != aggregateDeviceID }
    }

    /// Resolves the CoreAudio device IDs that should be listened to for volume/mute changes.
    func resolveListenerTargetDeviceIDs(for deviceID: AudioDeviceID) -> [AudioDeviceID] {
        guard deviceID != 0, deviceID != kAudioObjectUnknown else { return [] }
        if isAggregateDevice(deviceID) {
            let subDevices = getActiveSubDeviceIDs(for: deviceID)
            return [deviceID] + subDevices
        }
        return [deviceID]
    }

    /// Reads the effective system volume and mute state for either a regular or aggregate output device.
    func getEffectiveSystemVolume(for deviceID: AudioDeviceID) -> (Float, Bool) {
        guard deviceID != 0, deviceID != kAudioObjectUnknown else { return (0.5, false) }

        if !isAggregateDevice(deviceID) {
            let result = readSingleDeviceVolumeAndMute(deviceID)
            return result.valid ? (result.volume, result.muted) : (0.5, false)
        }

        let subDevices = getActiveSubDeviceIDs(for: deviceID)
        var settableResults: [(volume: Float, muted: Bool)] = []
        var fallbackResults: [(volume: Float, muted: Bool)] = []

        for subID in subDevices {
            let result = readSingleDeviceVolumeAndMute(subID)
            guard result.valid else { continue }
            if hasSettableVolume(for: subID) {
                settableResults.append((result.volume, result.muted))
            } else {
                fallbackResults.append((result.volume, result.muted))
            }
        }

        let activeResults = settableResults.isEmpty ? fallbackResults : settableResults
        if !activeResults.isEmpty {
            let averageVolume = activeResults.reduce(Float(0)) { $0 + $1.volume } / Float(activeResults.count)
            let allMuted = activeResults.allSatisfy { $0.muted }
            return (averageVolume, allMuted)
        }

        let directResult = readSingleDeviceVolumeAndMute(deviceID)
        return directResult.valid ? (directResult.volume, directResult.muted) : (0.5, false)
    }

    /// Applies volume and mute state to either a regular device or all controllable sub-devices of an aggregate device.
    func setEffectiveSystemVolume(for deviceID: AudioDeviceID, volume: Float, mute: Bool) {
        guard deviceID != 0, deviceID != kAudioObjectUnknown else { return }

        if isAggregateDevice(deviceID) {
            let subDevices = getActiveSubDeviceIDs(for: deviceID)
            if subDevices.isEmpty {
                applyVolumeAndMuteToSingleDevice(deviceID, volume: volume, mute: mute)
            } else {
                for subID in subDevices {
                    applyVolumeAndMuteToSingleDevice(subID, volume: volume, mute: mute)
                }
            }
        } else {
            applyVolumeAndMuteToSingleDevice(deviceID, volume: volume, mute: mute)
        }
    }

    /// Attaches volume and mute property listeners to the given CoreAudio device.
    func addVolumeAndMuteListeners(
        to deviceID: AudioDeviceID,
        volBlock: @escaping AudioObjectPropertyListenerBlock,
        muteBlock: @escaping AudioObjectPropertyListenerBlock
    ) {
        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            _ = AudioObjectAddPropertyListenerBlock(deviceID, &virtualAddress, DispatchQueue.main, volBlock)
        }

        let channels = outputChannelCount(for: deviceID)
        for element in [kAudioObjectPropertyElementMain] + Array(1...channels) {
            var volAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &volAddress) {
                _ = AudioObjectAddPropertyListenerBlock(deviceID, &volAddress, DispatchQueue.main, volBlock)
            }

            var muteAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &muteAddress) {
                _ = AudioObjectAddPropertyListenerBlock(deviceID, &muteAddress, DispatchQueue.main, muteBlock)
            }
        }
    }

    /// Removes volume and mute property listeners from the given CoreAudio device.
    func removeVolumeAndMuteListeners(
        from deviceID: AudioDeviceID,
        volBlock: @escaping AudioObjectPropertyListenerBlock,
        muteBlock: @escaping AudioObjectPropertyListenerBlock
    ) {
        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(deviceID, &virtualAddress, DispatchQueue.main, volBlock)

        let channels = outputChannelCount(for: deviceID)
        for element in [kAudioObjectPropertyElementMain] + Array(1...channels) {
            var volAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            AudioObjectRemovePropertyListenerBlock(deviceID, &volAddress, DispatchQueue.main, volBlock)

            var muteAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            AudioObjectRemovePropertyListenerBlock(deviceID, &muteAddress, DispatchQueue.main, muteBlock)
        }
    }

    // MARK: - Private Single-Device CoreAudio Helpers

    private func outputChannelCount(for deviceID: AudioDeviceID) -> UInt32 {
        var streamConfigAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &streamConfigAddress, 0, nil, &size) == noErr, size > 0 else {
            return 2
        }

        let bufferList = AudioBufferList.allocate(maximumBuffers: Int(size))
        defer { free(bufferList.unsafeMutablePointer) }

        guard AudioObjectGetPropertyData(deviceID, &streamConfigAddress, 0, nil, &size, bufferList.unsafeMutablePointer) == noErr else {
            return 2
        }

        var totalChannels: UInt32 = 0
        for buffer in bufferList {
            totalChannels += buffer.mNumberChannels
        }
        return max(2, min(totalChannels, 64))
    }

    private func isPropertySettable(_ deviceID: AudioDeviceID, address: inout AudioObjectPropertyAddress) -> Bool {
        guard AudioObjectHasProperty(deviceID, &address) else { return false }
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(deviceID, &address, &settable) == noErr else { return false }
        return settable.boolValue
    }

    private func hasSettableVolume(for deviceID: AudioDeviceID) -> Bool {
        var virtualVolAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if isPropertySettable(deviceID, address: &virtualVolAddress) {
            return true
        }

        let channels = outputChannelCount(for: deviceID)
        for element in [kAudioObjectPropertyElementMain] + Array(1...channels) {
            var volAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if isPropertySettable(deviceID, address: &volAddress) {
                return true
            }
        }
        return false
    }

    private func readSingleDeviceVolumeAndMute(_ deviceID: AudioDeviceID) -> (volume: Float, muted: Bool, valid: Bool) {
        var volume: Float = 0.5
        var hasValidVolume = false
        var volSize = UInt32(MemoryLayout<Float>.size)

        var virtualVolAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        var tempVolume: Float = 0.0
        if AudioObjectGetPropertyData(deviceID, &virtualVolAddress, 0, nil, &volSize, &tempVolume) == noErr {
            volume = tempVolume
            hasValidVolume = true
        } else {
            var volAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )

            if AudioObjectHasProperty(deviceID, &volAddress),
               AudioObjectGetPropertyData(deviceID, &volAddress, 0, nil, &volSize, &tempVolume) == noErr {
                volume = tempVolume
                hasValidVolume = true
            } else {
                let channels = outputChannelCount(for: deviceID)
                var channelVolumes: [Float] = []
                for channel in 1...channels {
                    volAddress.mElement = channel
                    if AudioObjectHasProperty(deviceID, &volAddress),
                       AudioObjectGetPropertyData(deviceID, &volAddress, 0, nil, &volSize, &tempVolume) == noErr {
                        channelVolumes.append(tempVolume)
                    }
                }
                if let maxChannelVolume = channelVolumes.max() {
                    volume = maxChannelVolume
                    hasValidVolume = true
                }
            }
        }

        var isMuted: UInt32 = 0
        var muteSize = UInt32(MemoryLayout<UInt32>.size)
        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if AudioObjectHasProperty(deviceID, &muteAddress) {
            AudioObjectGetPropertyData(deviceID, &muteAddress, 0, nil, &muteSize, &isMuted)
        } else {
            let channels = outputChannelCount(for: deviceID)
            for channel in 1...channels {
                muteAddress.mElement = channel
                if AudioObjectHasProperty(deviceID, &muteAddress),
                   AudioObjectGetPropertyData(deviceID, &muteAddress, 0, nil, &muteSize, &isMuted) == noErr {
                    break
                }
            }
        }

        return (volume, isMuted != 0, hasValidVolume)
    }

    private func applyVolumeAndMuteToSingleDevice(_ deviceID: AudioDeviceID, volume: Float, mute: Bool) {
        var vol = max(0.0, min(1.0, volume))
        let floatSize = UInt32(MemoryLayout<Float>.size)

        var volAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        var volumeApplied = false
        if isPropertySettable(deviceID, address: &volAddress),
           AudioObjectSetPropertyData(deviceID, &volAddress, 0, nil, floatSize, &vol) == noErr {
            volumeApplied = true
        }

        if !volumeApplied {
            var virtualVolAddress = AudioObjectPropertyAddress(
                mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            if isPropertySettable(deviceID, address: &virtualVolAddress),
               AudioObjectSetPropertyData(deviceID, &virtualVolAddress, 0, nil, floatSize, &vol) == noErr {
                volumeApplied = true
            }
        }

        if !volumeApplied {
            let channels = outputChannelCount(for: deviceID)
            for channel in 1...channels {
                volAddress.mElement = channel
                if isPropertySettable(deviceID, address: &volAddress) {
                    _ = AudioObjectSetPropertyData(deviceID, &volAddress, 0, nil, floatSize, &vol)
                }
            }
        }

        var muteVal: UInt32 = mute ? 1 : 0
        let uintSize = UInt32(MemoryLayout<UInt32>.size)
        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if isPropertySettable(deviceID, address: &muteAddress),
           AudioObjectSetPropertyData(deviceID, &muteAddress, 0, nil, uintSize, &muteVal) == noErr {
            return
        }

        let channels = outputChannelCount(for: deviceID)
        for channel in 1...channels {
            muteAddress.mElement = channel
            if isPropertySettable(deviceID, address: &muteAddress) {
                _ = AudioObjectSetPropertyData(deviceID, &muteAddress, 0, nil, uintSize, &muteVal)
            }
        }
    }
}
