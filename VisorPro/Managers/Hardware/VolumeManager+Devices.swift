import Foundation
import CoreAudio

extension VolumeManager {
    func getCurrentAudioDeviceName() -> String {
        defaultDeviceName(selector: kAudioHardwarePropertyDefaultOutputDevice, fallback: "Internal speakers")
    }

    func getAvailableOutputDevices() -> [(id: AudioDeviceID, name: String)] {
        availableDevices(scope: kAudioDevicePropertyScopeOutput)
    }

    func getCurrentInputDeviceName() -> String {
        defaultDeviceName(selector: kAudioHardwarePropertyDefaultInputDevice, fallback: "Microphone")
    }

    func getAvailableInputDevices() -> [(id: AudioDeviceID, name: String)] {
        availableDevices(scope: kAudioDevicePropertyScopeInput)
    }

    func setInputDevice(id: AudioDeviceID) {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID = id
        AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &deviceID)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            MediaKeyManager.shared.currentMicDeviceName = self.getCurrentInputDeviceName()
        }
    }

    func setOutputDevice(id: AudioDeviceID) {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID = id
        AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &deviceID)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            MediaKeyManager.shared.currentAudioDeviceName = self.getCurrentAudioDeviceName()
            self.fetchCurrentVolume { vol, muted in
                DispatchQueue.main.async {
                    self.cachedVolume = vol
                    self.cachedMuted = muted
                    MediaKeyManager.shared.currentVolume = vol
                    MediaKeyManager.shared.isMuted = muted
                }
            }
        }
    }

    // MARK: - Shared CoreAudio Device Query Helpers

    private func defaultDeviceName(selector: AudioObjectPropertySelector, fallback: String) -> String {
        var defaultDeviceID = AudioDeviceID(0)
        var deviceIDSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        var deviceAddress = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &deviceAddress,
            0,
            nil,
            &deviceIDSize,
            &defaultDeviceID
        )

        guard status == noErr else { return fallback }

        var deviceName: CFString? = nil
        var deviceNameSize = UInt32(MemoryLayout<CFString?>.size)
        var nameAddress = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let nameStatus = withUnsafeMutablePointer(to: &deviceName) { ptr in
            AudioObjectGetPropertyData(defaultDeviceID, &nameAddress, 0, nil, &deviceNameSize, ptr)
        }

        if nameStatus == noErr, let name = deviceName as String? {
            return name
        }
        return fallback
    }

    private func availableDevices(scope: AudioObjectPropertyScope) -> [(id: AudioDeviceID, name: String)] {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize)

        let deviceCount = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        if deviceCount == 0 { return [] }

        var deviceIDs = [AudioDeviceID](repeating: 0, count: deviceCount)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize, &deviceIDs)

        var devices: [(id: AudioDeviceID, name: String)] = []

        let showVirtualDevices = UserDefaults.standard.bool(forKey: "showVirtualAudioDevices")

        for deviceID in deviceIDs {
            if !showVirtualDevices {
                // Filter out non-user virtual and aggregate devices using CoreAudio transport type
                var transportAddress = AudioObjectPropertyAddress(
                    mSelector: kAudioDevicePropertyTransportType,
                    mScope: kAudioObjectPropertyScopeGlobal,
                    mElement: kAudioObjectPropertyElementMain
                )
                var transportType: UInt32 = 0
                var transportSize = UInt32(MemoryLayout<UInt32>.size)
                if AudioObjectGetPropertyData(deviceID, &transportAddress, 0, nil, &transportSize, &transportType) == noErr {
                    if transportType == kAudioDeviceTransportTypeVirtual || transportType == kAudioDeviceTransportTypeAggregate {
                        continue
                    }
                }
            }

            var streamConfigAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreamConfiguration,
                mScope: scope,
                mElement: kAudioObjectPropertyElementMain
            )

            var streamConfigSize: UInt32 = 0
            if AudioObjectGetPropertyDataSize(deviceID, &streamConfigAddress, 0, nil, &streamConfigSize) != noErr {
                continue
            }

            let audioBufferList = AudioBufferList.allocate(maximumBuffers: Int(streamConfigSize))
            defer { free(audioBufferList.unsafeMutablePointer) }

            if AudioObjectGetPropertyData(deviceID, &streamConfigAddress, 0, nil, &streamConfigSize, audioBufferList.unsafeMutablePointer) != noErr {
                continue
            }

            var hasChannels = false
            for buffer in audioBufferList {
                if buffer.mNumberChannels > 0 {
                    hasChannels = true
                    break
                }
            }

            if hasChannels {
                var nameAddress = AudioObjectPropertyAddress(
                    mSelector: kAudioObjectPropertyName,
                    mScope: kAudioObjectPropertyScopeGlobal,
                    mElement: kAudioObjectPropertyElementMain
                )
                var deviceName: CFString? = nil
                var nameSize = UInt32(MemoryLayout<CFString?>.size)
                let status = withUnsafeMutablePointer(to: &deviceName) { ptr in
                    AudioObjectGetPropertyData(deviceID, &nameAddress, 0, nil, &nameSize, ptr)
                }
                if status == noErr, let name = deviceName as String? {
                    devices.append((id: deviceID, name: name))
                }
            }
        }

        return devices
    }
}
