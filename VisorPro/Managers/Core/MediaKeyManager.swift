import Cocoa
import AudioToolbox
import ApplicationServices
import SwiftUI
import Combine
import IOBluetooth
import Carbon
import IOKit
import Foundation
import AVFoundation
import CoreGraphics
import IOKit.pwr_mgt
import IOKit.hid
import IOKit.hidsystem
import Carbon.HIToolbox
import CoreWLAN
import SystemConfiguration
import CoreBluetooth
import CoreLocation
import CoreServices

class MediaKeyManager: ObservableObject {
    static let shared = MediaKeyManager()

    static var notificationDuration: TimeInterval {
        if UserDefaults.standard.bool(forKey: "recordingModePermanentOverlays") {
            return 86400.0
        }
        let val = UserDefaults.standard.double(forKey: "notificationDuration")
        return val == 0 ? 3.0 : val
    }

    // MARK: - Appearance & Color Settings

    @AppStorage("overlayColorMode") var overlayColorMode: String = "preset_default"
    @AppStorage("globalOverlayColor") var globalOverlayColor: String = "Default"
    @AppStorage("colorOnVolume") var colorOnVolume: String = "Default"
    @AppStorage("colorOnBrightness") var colorOnBrightness: String = "Default"
    @AppStorage("colorOnKeyboardBrightness") var colorOnKeyboardBrightness: String = "Default"
    @AppStorage("colorOnCopy") var colorOnCopy: String = "Default"
    @AppStorage("colorOnCut") var colorOnCut: String = "Default"
    @AppStorage("colorOnPaste") var colorOnPaste: String = "Default"
    @AppStorage("colorOnCapsLock") var colorOnCapsLock: String = "Default"
    @AppStorage("colorOnLanguageChange") var colorOnLanguageChange: String = "Default"
    @AppStorage("colorOnThemeDark") var colorOnThemeDark: String = "Default"
    @AppStorage("colorOnThemeLight") var colorOnThemeLight: String = "Default"
    @AppStorage("colorMediaStart") var colorMediaStart: String = "Default"
    @AppStorage("colorMediaPause") var colorMediaPause: String = "Default"
    @AppStorage("colorMediaResume") var colorMediaResume: String = "Default"
    @AppStorage("colorMediaEnd") var colorMediaEnd: String = "Default"
    @AppStorage("colorOnHighRam") var colorOnHighRam: String = "Default"
    @AppStorage("colorOnTrashFull") var colorOnTrashFull: String = "Default"
    @AppStorage("colorOnDateChange") var colorOnDateChange: String = "Default"
    @AppStorage("colorOnWiFiConnect") var colorOnWiFiConnect: String = "Default"
    @AppStorage("colorOnBluetoothConnect") var colorOnBluetoothConnect: String = "Default"
    @AppStorage("colorOnPeripheralConnect") var colorOnPeripheralConnect: String = "Default"
    @AppStorage("colorOnMicOn") var colorOnMicOn: String = "Default"
    @AppStorage("colorOnCameraOn") var colorOnCameraOn: String = "Default"
    @AppStorage("colorOnLocationOn") var colorOnLocationOn: String = "Default"
    @AppStorage("colorOnDisplayConnect") var colorOnDisplayConnect: String = "Default"
    @AppStorage("colorOnDisplayModeChange") var colorOnDisplayModeChange: String = "Default"

    @AppStorage("overlayTheme") var overlayTheme: String = "system"
    @AppStorage("enableGlowEffect") var enableGlowEffect: Bool = false
    @AppStorage("glowEffectTheme") var glowEffectTheme: String = "both"
    @AppStorage("glowOnExpanded") var glowOnExpanded: Bool = false
    @AppStorage("glowIntensity") var glowIntensity: Double = 1.0
    @AppStorage("cornerRoundingMultiplier") var cornerRoundingMultiplier: Double = 0.85
    @AppStorage("overlayStyle") var overlayStyle: String = "default"
    @AppStorage("centerSystemOverlayOnFullScreen") var centerSystemOverlayOnFullScreen: Bool = true
    @AppStorage("systemMenuBarIconTransform") var systemMenuBarIconTransform: Bool = true
    @AppStorage("enableSystemExpansion") var enableSystemExpansion: Bool = true
    @AppStorage("enableClassicExpansion") var enableClassicExpansion: Bool = true

    var isExpansionEnabledForCurrentStyle: Bool {
        let effective = effectiveOverlayStyle
        if effective == "system" {
            return enableSystemExpansion
        } else if effective == "classic" {
            return enableClassicExpansion
        }
        return true
    }

    @AppStorage("maxSimultaneousNotifications") var maxSimultaneousNotifications: Int = 5
    @AppStorage("clipboardEnableHistory") var clipboardEnableHistory: Bool = true
    @AppStorage("clipboardKeepExpandedOnPaste") var clipboardKeepExpandedOnPaste: Bool = false

    @Published var mediaSkipDuration: Double = {
        let val = UserDefaults.standard.object(forKey: "mediaSkipDuration")
        return (val as? NSNumber)?.doubleValue ?? 10.0
    }() {
        didSet {
            UserDefaults.standard.set(mediaSkipDuration, forKey: "mediaSkipDuration")
        }
    }

    // MARK: - Core State & Timers

    var lastConnectionEventTime: Date = Date.distantPast
    @Published var latestTipiDeviceName: String = "iPhone"

    @Published var isTrusted: Bool = false {
        didSet {
            if oldValue != isTrusted {
                DispatchQueue.main.async {
                    self.setupMediaKeyTap()
                    self.setupStandardKeyTap()
                    self.setupRawCapsLockDetection()
                }
            }
        }
    }

    var notificationTimers: [String: Timer] = [:]
    var overlayHideTimers: [String: Timer] = [:]
    var overlayTriggerTimes: [String: Date] = [:]
    var lastDisplayConnectionTime: Date? = nil

    // MARK: - Volume, Brightness & Keyboard Settings

    @Published var useSystemOSD: Bool = false {
        didSet { setupMediaKeyTap() }
    }
    @AppStorage("soundOnVolume") var soundOnVolume: String = "None"
    @AppStorage("volumeModifierKey") var volumeModifierKey: String = "option"
    @AppStorage("volumeModifierStep") var volumeModifierStep: Double = 20.0
    @Published var enableVolume: Bool = UserDefaults.standard.object(forKey: "enableVolume") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableVolume, forKey: "enableVolume")
            setupMediaKeyTap()
            if !enableVolume {
                withAnimation { self.showVolumeIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @AppStorage("soundOnBrightness") var soundOnBrightness: String = "None"
    @AppStorage("brightnessModifierKey") var brightnessModifierKey: String = "option"
    @AppStorage("brightnessModifierStep") var brightnessModifierStep: Double = 20.0
    @Published var enableBrightness: Bool = UserDefaults.standard.object(forKey: "enableBrightness") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableBrightness, forKey: "enableBrightness")
            setupMediaKeyTap()
            if !enableBrightness {
                withAnimation { self.showBrightnessIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @AppStorage("soundOnKeyboardBrightness") var soundOnKeyboardBrightness: String = "None"
    @AppStorage("keyboardBrightnessModifier") var keyboardBrightnessModifier: String = "command" {
        didSet {
            sanitizeModifierKeys()
        }
    }
    @AppStorage("keyboardBrightnessFastModifier") var keyboardBrightnessFastModifier: String = "option"
    @AppStorage("keyboardBrightnessModifierStep") var keyboardBrightnessModifierStep: Double = 30.0
    @Published var enableKeyboardBrightness: Bool = UserDefaults.standard.object(forKey: "enableKeyboardBrightness") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableKeyboardBrightness, forKey: "enableKeyboardBrightness")
            setupMediaKeyTap()
            if !enableKeyboardBrightness {
                withAnimation { self.showKeyboardBrightnessIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @Published var enableBattery: Bool = UserDefaults.standard.object(forKey: "enableBattery") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableBattery, forKey: "enableBattery")
            if !enableBattery {
                withAnimation {
                    self.showLowBatteryWarning = false
                    self.showChargingStatus = false
                    self.showUnpluggedStatus = false
                }
                self.notifyOverlayStateChanged()
                PowerChimeManager.enableChargingSound()
            } else {
                PowerChimeManager.disableChargingSound()
            }
        }
    }

    @Published var enableKeyboard: Bool = UserDefaults.standard.object(forKey: "enableKeyboard") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableKeyboard, forKey: "enableKeyboard")
            if !enableKeyboard {
                withAnimation {
                    self.showCapsLockIndicator = false
                    self.showLanguageIndicator = false
                }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @Published var enableClipboard: Bool = UserDefaults.standard.object(forKey: "enableClipboard") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableClipboard, forKey: "enableClipboard")
            if !enableClipboard {
                withAnimation { self.showCopyIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @Published var enableBluetooth: Bool = UserDefaults.standard.object(forKey: "enableBluetooth") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableBluetooth, forKey: "enableBluetooth")
            if !enableBluetooth {
                withAnimation {
                    self.activeBluetoothNotifications.removeAll()
                    self.showAccessoryBatteryIndicator = false
                    self.showAirpodsGroupBatteryIndicator = false
                    OverlayStateRelay.shared.showSmartRoutingIndicator = false
                    OverlayStateRelay.shared.showAirPodsModeIndicator = false
                }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @Published var notifyOnAirPodsOff: Bool = UserDefaults.standard.object(forKey: "notifyOnAirPodsOff") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnAirPodsOff, forKey: "notifyOnAirPodsOff") }
    }
    @Published var notifyOnAirPodsANC: Bool = UserDefaults.standard.object(forKey: "notifyOnAirPodsANC") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnAirPodsANC, forKey: "notifyOnAirPodsANC") }
    }
    @Published var notifyOnAirPodsTransparency: Bool = UserDefaults.standard.object(forKey: "notifyOnAirPodsTransparency") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnAirPodsTransparency, forKey: "notifyOnAirPodsTransparency") }
    }
    @Published var notifyOnAirPodsAdaptive: Bool = UserDefaults.standard.object(forKey: "notifyOnAirPodsAdaptive") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnAirPodsAdaptive, forKey: "notifyOnAirPodsAdaptive") }
    }

    @Published var enableWiFi: Bool = UserDefaults.standard.object(forKey: "enableWiFi") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableWiFi, forKey: "enableWiFi")
            if !enableWiFi {
                withAnimation { self.showWiFiIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    @Published var enableDate: Bool = UserDefaults.standard.object(forKey: "enableDate") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableDate, forKey: "enableDate")
            if !enableDate {
                withAnimation { self.showDateIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }

    // MARK: - Battery Settings

    @Published var targetBatteryPercentage: String = UserDefaults.standard.string(forKey: "targetBatteryPercentage") ?? "80" {
        didSet { UserDefaults.standard.set(targetBatteryPercentage, forKey: "targetBatteryPercentage") }
    }
    @Published var notifyOnPlug: Bool = UserDefaults.standard.object(forKey: "notifyOnPlug") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnPlug, forKey: "notifyOnPlug") }
    }
    @Published var soundOnPlug: String = UserDefaults.standard.string(forKey: "soundOnPlug") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnPlug, forKey: "soundOnPlug") }
    }
    @Published var notifyOnUnplug: Bool = UserDefaults.standard.object(forKey: "notifyOnUnplug") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnUnplug, forKey: "notifyOnUnplug") }
    }
    @Published var soundOnUnplug: String = UserDefaults.standard.string(forKey: "soundOnUnplug") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnUnplug, forKey: "soundOnUnplug") }
    }

    @Published var batteryCustomThresholds: [BatteryThreshold] = {
        var thresholds: [BatteryThreshold] = []
        if let data = UserDefaults.standard.data(forKey: "batteryCustomThresholds"),
           let decoded = try? JSONDecoder().decode([BatteryThreshold].self, from: data) {
            thresholds = decoded
        }

        if !UserDefaults.standard.bool(forKey: "batteryCustomThresholdsMigratedV2") {
            UserDefaults.standard.set(true, forKey: "batteryCustomThresholdsMigratedV2")

            let n10 = UserDefaults.standard.object(forKey: "notifyOn10Percent") as? Bool ?? true
            let s10 = UserDefaults.standard.string(forKey: "soundOn10Percent") ?? "None"
            if n10 && !thresholds.contains(where: { $0.percentage == 10 }) {
                thresholds.append(BatteryThreshold(percentage: 10, sound: s10, isEnabled: true))
            }

            let n20 = UserDefaults.standard.object(forKey: "notifyOn20Percent") as? Bool ?? true
            let s20 = UserDefaults.standard.string(forKey: "soundOn20Percent") ?? "None"
            if n20 && !thresholds.contains(where: { $0.percentage == 20 }) {
                thresholds.append(BatteryThreshold(percentage: 20, sound: s20, isEnabled: true))
            }

            thresholds.sort { $0.percentage > $1.percentage }

            if let encoded = try? JSONEncoder().encode(thresholds) {
                UserDefaults.standard.set(encoded, forKey: "batteryCustomThresholds")
            }
        }

        return thresholds
    }() {
        didSet {
            if let encoded = try? JSONEncoder().encode(batteryCustomThresholds) {
                UserDefaults.standard.set(encoded, forKey: "batteryCustomThresholds")
            }
        }
    }

    @Published var notifyOn100Percent: Bool = UserDefaults.standard.object(forKey: "notifyOn100Percent") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOn100Percent, forKey: "notifyOn100Percent") }
    }
    @Published var soundOn100Percent: String = UserDefaults.standard.string(forKey: "soundOn100Percent") ?? "None" {
        didSet { UserDefaults.standard.set(soundOn100Percent, forKey: "soundOn100Percent") }
    }
    @Published var triggerDirection100Percent: String = UserDefaults.standard.string(forKey: "triggerDirection100Percent") ?? "both" {
        didSet { UserDefaults.standard.set(triggerDirection100Percent, forKey: "triggerDirection100Percent") }
    }

    var lastSystemBatteryTriggeredTimes: [Int: Date] = [:]

    // MARK: - RAM, Clipboard & Caps Lock Settings

    @Published var notifyOnHighRam: Bool = UserDefaults.standard.object(forKey: "notifyOnHighRam") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnHighRam, forKey: "notifyOnHighRam") }
    }
    @Published var highRamThreshold: Double = {
        let val = UserDefaults.standard.object(forKey: "highRamThreshold") as? Double ?? 90.0
        return max(70.0, min(95.0, (round(val / 5.0) * 5.0)))
    }() {
        didSet {
            UserDefaults.standard.set(highRamThreshold, forKey: "highRamThreshold")
            RamObserver.shared.resetAlertFlag()
        }
    }
    @Published var soundOnHighRam: String = UserDefaults.standard.string(forKey: "soundOnHighRam") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnHighRam, forKey: "soundOnHighRam") }
    }

    @Published var notifyOnCopy: Bool = UserDefaults.standard.object(forKey: "notifyOnCopy") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnCopy, forKey: "notifyOnCopy") }
    }
    @Published var soundOnCopy: String = UserDefaults.standard.string(forKey: "soundOnCopy") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnCopy, forKey: "soundOnCopy") }
    }
    @Published var notifyOnCut: Bool = UserDefaults.standard.object(forKey: "notifyOnCut") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnCut, forKey: "notifyOnCut") }
    }
    @Published var soundOnCut: String = UserDefaults.standard.string(forKey: "soundOnCut") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnCut, forKey: "soundOnCut") }
    }
    @Published var notifyOnPaste: Bool = UserDefaults.standard.object(forKey: "notifyOnPaste") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnPaste, forKey: "notifyOnPaste") }
    }
    @Published var soundOnPaste: String = UserDefaults.standard.string(forKey: "soundOnPaste") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnPaste, forKey: "soundOnPaste") }
    }

    @Published var notifyOnCapsLock: Bool = UserDefaults.standard.object(forKey: "notifyOnCapsLock") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnCapsLock, forKey: "notifyOnCapsLock") }
    }
    @Published var notifyOnCapsLockOn: Bool = UserDefaults.standard.object(forKey: "notifyOnCapsLockOn") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnCapsLockOn, forKey: "notifyOnCapsLockOn") }
    }
    @Published var notifyOnCapsLockOff: Bool = UserDefaults.standard.object(forKey: "notifyOnCapsLockOff") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnCapsLockOff, forKey: "notifyOnCapsLockOff") }
    }
    @Published var soundOnCapsLockOff: String = UserDefaults.standard.string(forKey: "soundOnCapsLockOff") ?? "Default" {
        didSet { UserDefaults.standard.set(soundOnCapsLockOff, forKey: "soundOnCapsLockOff") }
    }
    @Published var soundOnCapsLock: String = UserDefaults.standard.string(forKey: "soundOnCapsLock") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnCapsLock, forKey: "soundOnCapsLock") }
    }

    // MARK: - Module Timers & Runtime Tracking

    var volumeTimer: Timer?
    var brightnessTimer: Timer?
    var brightnessPollingStopWorkItem: DispatchWorkItem?
    var keyboardBrightnessTimer: Timer?
    var chargingTimer: Timer?

    var hardwareKeyPollingTimer: Timer?
    var detectedHardwareAction: String?
    var detectedHardwareActionTimestamp: Date?
    var lastPasteTrigger: Date?
    public var lastChangeCount: Int = 0

    // MARK: - System Module (CPU & Trash)

    @AppStorage("showSystemModule") var showSystemModule: Bool = true {
        didSet {
            if !showSystemModule {
                withAnimation {
                    self.showRamIndicator = false
                    self.showCpuIndicator = false
                }
                self.cpuAlertTriggered = false
                RamObserver.shared.resetAlertFlag()
            }
        }
    }

    @AppStorage("colorOnHighCpuTemp") var colorOnHighCpuTemp: String = "Red"
    @Published var notifyOnHighCpuTemp: Bool = UserDefaults.standard.object(forKey: "notifyOnHighCpuTemp") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnHighCpuTemp, forKey: "notifyOnHighCpuTemp") }
    }
    @Published var soundOnHighCpuTemp: String = UserDefaults.standard.string(forKey: "soundOnHighCpuTemp") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnHighCpuTemp, forKey: "soundOnHighCpuTemp") }
    }
    @Published var highCpuTempThreshold: Double = UserDefaults.standard.object(forKey: "highCpuTempThreshold") as? Double ?? 80.0 {
        didSet { UserDefaults.standard.set(highCpuTempThreshold, forKey: "highCpuTempThreshold") }
    }
    var hideCpuIndicatorTask: DispatchWorkItem?
    var cpuAlertTriggered: Bool = false
    var hideRamIndicatorTask: DispatchWorkItem?

    @Published var notifyOnTrashFull: Bool = UserDefaults.standard.object(forKey: "notifyOnTrashFull") as? Bool ?? false {
        didSet { UserDefaults.standard.set(notifyOnTrashFull, forKey: "notifyOnTrashFull") }
    }
    @Published var soundOnTrashFull: String = UserDefaults.standard.string(forKey: "soundOnTrashFull") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnTrashFull, forKey: "soundOnTrashFull") }
    }
    @Published var trashSizeThresholdGB: Double = UserDefaults.standard.object(forKey: "trashSizeThresholdGB") as? Double ?? 10.0 {
        didSet { UserDefaults.standard.set(trashSizeThresholdGB, forKey: "trashSizeThresholdGB") }
    }
    @Published var trashAutoEmpty: Bool = UserDefaults.standard.object(forKey: "trashAutoEmpty") as? Bool ?? false {
        didSet { UserDefaults.standard.set(trashAutoEmpty, forKey: "trashAutoEmpty") }
    }
    @AppStorage("trashOverlayPosition") var trashOverlayPosition: String = "top"

    @Published var showTrashModule: Bool = UserDefaults.standard.object(forKey: "showTrashModule") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(showTrashModule, forKey: "showTrashModule")
            if !showTrashModule {
                withAnimation {
                    self.showTrashIndicator = false
                    self.showFileDeletedIndicator = false
                }
                self.notifyOverlayStateChanged()
            }
        }
    }
    @AppStorage("notifyOnFileDeleted") var notifyOnFileDeleted: Bool = true
    @AppStorage("soundOnFileDeleted") var soundOnFileDeleted: String = "None"
    @AppStorage("fileDeletedOverlayPosition") var fileDeletedOverlayPosition: String = "bottomRight"
    @AppStorage("colorOnFileDeleted") var colorOnFileDeleted: String = "#ff3b30"

    var hideTrashIndicatorTask: DispatchWorkItem?
    var trashAlertTriggered: Bool = false

    // MARK: - Clipboard History Storage

    private static let clipboardHistoryQueue = DispatchQueue(label: "com.visorpro.clipboardHistoryIO", qos: .utility)

    private static var clipboardHistoryFileURL: URL? {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = appSupport.appendingPathComponent("VisorPro", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        return dir.appendingPathComponent("clipboard_history.json")
    }

    @Published var clipboardHistory: [ClipboardItem] = {
        let fileData = MediaKeyManager.clipboardHistoryFileURL.flatMap { try? Data(contentsOf: $0) }
        let legacyData = (fileData == nil) ? UserDefaults.standard.data(forKey: "clipboardHistoryData") : nil
        if let data = fileData ?? legacyData,
           let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            if legacyData != nil {
                UserDefaults.standard.removeObject(forKey: "clipboardHistoryData")
                if let url = MediaKeyManager.clipboardHistoryFileURL {
                    try? data.write(to: url, options: .atomic)
                }
            }

            let retention = UserDefaults.standard.string(forKey: "clipboardHistoryRetention") ?? "24h"
            if retention == "restart" {
                return []
            }

            var history = decoded
            if retention == "24h" {
                let threshold = Date().addingTimeInterval(-24 * 60 * 60)
                history.removeAll(where: { $0.timestamp < threshold })
            } else if retention == "7d" {
                let threshold = Date().addingTimeInterval(-7 * 24 * 60 * 60)
                history.removeAll(where: { $0.timestamp < threshold })
            }

            let limit = UserDefaults.standard.integer(forKey: "clipboardHistoryLimit")
            let actualLimit = limit > 0 ? limit : 30
            if history.count > actualLimit {
                history.removeLast(history.count - actualLimit)
            }
            return history
        }
        return []
    }() {
        didSet {
            let snapshot = clipboardHistory
            MediaKeyManager.clipboardHistoryQueue.async {
                guard let url = MediaKeyManager.clipboardHistoryFileURL,
                      let encoded = try? JSONEncoder().encode(snapshot) else { return }
                try? encoded.write(to: url, options: .atomic)
            }
        }
    }

    @AppStorage("clipboardHistoryLimit") var clipboardHistoryLimit: Int = 30
    var clipboardCyclePasteEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: "clipboardCyclePasteEnabled") == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: "clipboardCyclePasteEnabled")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "clipboardCyclePasteEnabled")
        }
    }

    var clipboardCycleItems: [ClipboardItem] = []
    var activeCycleModifier: NSEvent.ModifierFlags = .command
    var activeCycleChar: String = "v"
    var isSimulatingPaste: Bool = false

    var pendingClipboardAction: String?
    var isProgrammaticPasteboardChange: Bool = false
    var pendingClipboardActionTimestamp: Date?
    var copyTimer: Timer?
    var pendingClipboardShowTask: DispatchWorkItem?
    private var pasteboardObserver: PasteboardObserver?

    // MARK: - Keyboard Language & Caps Lock

    var capsLockTimer: Timer?
    @Published var notifyOnLanguageChange: Bool = UserDefaults.standard.object(forKey: "notifyOnLanguageChange") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnLanguageChange, forKey: "notifyOnLanguageChange") }
    }
    @Published var soundOnLanguageChange: String = UserDefaults.standard.string(forKey: "soundOnLanguageChange") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnLanguageChange, forKey: "soundOnLanguageChange") }
    }
    var languageTimer: Timer?
    private var languageChangeWorkItem: DispatchWorkItem?
    public var isSwitchingLanguageInternally: Bool = false

    // MARK: - Bluetooth & Wi-Fi Settings

    @Published var notifyOnBluetoothConnect: Bool = UserDefaults.standard.object(forKey: "notifyOnBluetoothConnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnBluetoothConnect, forKey: "notifyOnBluetoothConnect") }
    }
    @Published var soundOnBluetoothConnect: String = UserDefaults.standard.string(forKey: "soundOnBluetoothConnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnBluetoothConnect, forKey: "soundOnBluetoothConnect") }
    }
    @Published var notifyOnBluetoothDisconnect: Bool = UserDefaults.standard.object(forKey: "notifyOnBluetoothDisconnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnBluetoothDisconnect, forKey: "notifyOnBluetoothDisconnect") }
    }
    @Published var soundOnBluetoothDisconnect: String = UserDefaults.standard.string(forKey: "soundOnBluetoothDisconnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnBluetoothDisconnect, forKey: "soundOnBluetoothDisconnect") }
    }
    @Published var bluetoothHistory: [String] = {
        let raw = (UserDefaults.standard.array(forKey: "bluetoothHistory") as? [String]) ?? []
        var cleaned: [String] = []
        for entry in raw {
            let normalized = entry.replacingOccurrences(of: "’", with: "'").trimmingCharacters(in: .whitespacesAndNewlines)
            guard MediaKeyManager.isValidBluetoothDeviceName(normalized) else { continue }
            if !cleaned.contains(normalized) {
                cleaned.append(normalized)
            }
        }
        if cleaned != raw {
            UserDefaults.standard.set(cleaned, forKey: "bluetoothHistory")
        }
        return cleaned
    }() {
        didSet { UserDefaults.standard.set(bluetoothHistory, forKey: "bluetoothHistory") }
    }
    @Published var bluetoothBlocklist: [String] = (UserDefaults.standard.array(forKey: "bluetoothBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(bluetoothBlocklist, forKey: "bluetoothBlocklist") }
    }

    @Published var notifyOnWiFiConnect: Bool = UserDefaults.standard.object(forKey: "notifyOnWiFiConnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnWiFiConnect, forKey: "notifyOnWiFiConnect") }
    }
    @Published var notifyOnWiFiDisconnect: Bool = UserDefaults.standard.object(forKey: "notifyOnWiFiDisconnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnWiFiDisconnect, forKey: "notifyOnWiFiDisconnect") }
    }
    @Published var wifiShowSpeedTest: Bool = UserDefaults.standard.object(forKey: "wifiShowSpeedTest") as? Bool ?? true {
        didSet { UserDefaults.standard.set(wifiShowSpeedTest, forKey: "wifiShowSpeedTest") }
    }
    @Published var wifiShowDetails: Bool = UserDefaults.standard.object(forKey: "wifiShowDetails") as? Bool ?? true {
        didSet { UserDefaults.standard.set(wifiShowDetails, forKey: "wifiShowDetails") }
    }
    @Published var soundOnWiFiConnect: String = UserDefaults.standard.string(forKey: "soundOnWiFiConnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnWiFiConnect, forKey: "soundOnWiFiConnect") }
    }
    @Published var soundOnDateChange: String = UserDefaults.standard.string(forKey: "soundOnDateChange") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnDateChange, forKey: "soundOnDateChange") }
    }
    @Published var soundOnWiFiDisconnect: String = UserDefaults.standard.string(forKey: "soundOnWiFiDisconnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnWiFiDisconnect, forKey: "soundOnWiFiDisconnect") }
    }
    @Published var wifiHistory: [String] = (UserDefaults.standard.array(forKey: "wifiHistory") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(wifiHistory, forKey: "wifiHistory") }
    }
    @Published var wifiBlocklist: [String] = (UserDefaults.standard.array(forKey: "wifiBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(wifiBlocklist, forKey: "wifiBlocklist") }
    }

    @Published var cameraHistory: [String] = (UserDefaults.standard.array(forKey: "cameraHistory") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(cameraHistory, forKey: "cameraHistory") }
    }
    @Published var cameraBlocklist: [String] = (UserDefaults.standard.array(forKey: "cameraBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(cameraBlocklist, forKey: "cameraBlocklist") }
    }
    @Published var micHistory: [String] = (UserDefaults.standard.array(forKey: "micHistory") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(micHistory, forKey: "micHistory") }
    }
    @Published var micBlocklist: [String] = (UserDefaults.standard.array(forKey: "micBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(micBlocklist, forKey: "micBlocklist") }
    }

    var bluetoothTimer: Timer?
    private var bluetoothObserver: BluetoothObserver?
    private var lastBluetoothEventTime: Date = Date.distantPast
    var wiFiTimer: Timer?

    // MARK: - Media Settings

    @Published var enableMediaNotification: Bool = UserDefaults.standard.object(forKey: "enableMediaNotification") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableMediaNotification, forKey: "enableMediaNotification")
            if !enableMediaNotification {
                withAnimation { self.showMediaIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }
    @AppStorage("notifyMediaStart") var notifyMediaStart: Bool = true
    @AppStorage("soundMediaStart") var soundMediaStart: String = "None"
    @AppStorage("notifyMediaPause") var notifyMediaPause: Bool = true
    @AppStorage("soundMediaPause") var soundMediaPause: String = "None"
    @AppStorage("notifyMediaResume") var notifyMediaResume: Bool = true
    @AppStorage("soundMediaResume") var soundMediaResume: String = "None"
    @AppStorage("notifyMediaEnd") var notifyMediaEnd: Bool = true
    @AppStorage("soundMediaEnd") var soundMediaEnd: String = "None"

    var mediaTimer: Timer?
    var mediaHideTimer: Timer?
    var mediaObserver: MediaObserver?

    // MARK: - Theme Settings

    @Published var enableTheme: Bool = UserDefaults.standard.object(forKey: "enableTheme") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableTheme, forKey: "enableTheme")
            if !enableTheme {
                withAnimation { self.showThemeIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }
    @Published var notifyOnThemeDark: Bool = UserDefaults.standard.object(forKey: "notifyOnThemeDark") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnThemeDark, forKey: "notifyOnThemeDark") }
    }
    @Published var soundOnThemeDark: String = UserDefaults.standard.string(forKey: "soundOnThemeDark") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnThemeDark, forKey: "soundOnThemeDark") }
    }
    @Published var notifyOnThemeLight: Bool = UserDefaults.standard.object(forKey: "notifyOnThemeLight") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnThemeLight, forKey: "notifyOnThemeLight") }
    }
    @Published var soundOnThemeLight: String = UserDefaults.standard.string(forKey: "soundOnThemeLight") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnThemeLight, forKey: "soundOnThemeLight") }
    }
    var themeTimer: Timer?
    private var themeObserver: ThemeObserver?

    // MARK: - Focus Mode Settings

    @Published var enableFocus: Bool = UserDefaults.standard.object(forKey: "enableFocus") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableFocus, forKey: "enableFocus")
            if !enableFocus {
                focusReminderTimer?.invalidate()
                focusReminderTimer = nil
                isFocusReminder = false
                isFocusModeActive = false
                withAnimation { self.showFocusIndicator = false }
                self.notifyOverlayStateChanged()
            } else {
                updateFocusReminderTimer()
            }
        }
    }
    @Published var notifyOnFocusOn: Bool = UserDefaults.standard.object(forKey: "notifyOnFocusOn") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnFocusOn, forKey: "notifyOnFocusOn") }
    }
    @Published var notifyOnFocusOff: Bool = UserDefaults.standard.object(forKey: "notifyOnFocusOff") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnFocusOff, forKey: "notifyOnFocusOff") }
    }
    @Published var soundOnFocusOn: String = UserDefaults.standard.string(forKey: "soundOnFocusOn") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnFocusOn, forKey: "soundOnFocusOn") }
    }
    @Published var soundOnFocusOff: String = UserDefaults.standard.string(forKey: "soundOnFocusOff") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnFocusOff, forKey: "soundOnFocusOff") }
    }
    @Published var enableFocusReminder: Bool = UserDefaults.standard.object(forKey: "enableFocusReminder") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableFocusReminder, forKey: "enableFocusReminder")
            updateFocusReminderTimer()
        }
    }
    @Published var focusReminderInterval: Int = max(5, UserDefaults.standard.integer(forKey: "focusReminderInterval") == 0 ? 15 : UserDefaults.standard.integer(forKey: "focusReminderInterval")) {
        didSet {
            UserDefaults.standard.set(focusReminderInterval, forKey: "focusReminderInterval")
            updateFocusReminderTimer()
        }
    }

    var focusReminderTimer: Timer?
    var focusTimer: Timer?
    var focusObserver: FocusObserver?
    var micMuteObserver: MicMuteObserver?

    // MARK: - Privacy Settings

    @Published var enablePrivacy: Bool = UserDefaults.standard.object(forKey: "enablePrivacy") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enablePrivacy, forKey: "enablePrivacy")
            if !enablePrivacy {
                withAnimation { self.showMicIndicator = false; self.showCameraIndicator = false; self.showLocationIndicator = false }
                self.notifyOverlayStateChanged()
            }
            updateMicMuteReminderState()
        }
    }
    @Published var notifyOnMicOn: Bool = UserDefaults.standard.object(forKey: "notifyOnMicOn") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnMicOn, forKey: "notifyOnMicOn") }
    }
    @Published var soundOnMicOn: String = UserDefaults.standard.string(forKey: "soundOnMicOn") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnMicOn, forKey: "soundOnMicOn") }
    }
    @Published var notifyOnMicOff: Bool = UserDefaults.standard.object(forKey: "notifyOnMicOff") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnMicOff, forKey: "notifyOnMicOff") }
    }
    @Published var soundOnMicOff: String = UserDefaults.standard.string(forKey: "soundOnMicOff") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnMicOff, forKey: "soundOnMicOff") }
    }
    @Published var enableMicMuteReminder: Bool = UserDefaults.standard.object(forKey: "enableMicMuteReminder") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableMicMuteReminder, forKey: "enableMicMuteReminder")
            updateMicMuteReminderState()
        }
    }
    @Published var micMuteReminderInterval: Int = UserDefaults.standard.integer(forKey: "micMuteReminderInterval") < 5 ? 15 : UserDefaults.standard.integer(forKey: "micMuteReminderInterval") {
        didSet {
            UserDefaults.standard.set(micMuteReminderInterval, forKey: "micMuteReminderInterval")
            updateMicMuteReminderTimer()
        }
    }

    var micMuteReminderTimer: Timer?
    @Published var notifyOnCameraOn: Bool = UserDefaults.standard.object(forKey: "notifyOnCameraOn") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnCameraOn, forKey: "notifyOnCameraOn") }
    }
    @Published var soundOnCameraOn: String = UserDefaults.standard.string(forKey: "soundOnCameraOn") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnCameraOn, forKey: "soundOnCameraOn") }
    }
    @Published var notifyOnCameraOff: Bool = UserDefaults.standard.object(forKey: "notifyOnCameraOff") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnCameraOff, forKey: "notifyOnCameraOff") }
    }
    @Published var soundOnCameraOff: String = UserDefaults.standard.string(forKey: "soundOnCameraOff") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnCameraOff, forKey: "soundOnCameraOff") }
    }
    @Published var notifyOnLocationOn: Bool = UserDefaults.standard.object(forKey: "notifyOnLocationOn") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnLocationOn, forKey: "notifyOnLocationOn") }
    }
    @Published var soundOnLocationOn: String = UserDefaults.standard.string(forKey: "soundOnLocationOn") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnLocationOn, forKey: "soundOnLocationOn") }
    }
    @Published var locationHistory: [String] = (UserDefaults.standard.array(forKey: "locationHistory") as? [String]) ?? ["System Services"] {
        didSet { UserDefaults.standard.set(locationHistory, forKey: "locationHistory") }
    }
    @Published var locationBlocklist: [String] = (UserDefaults.standard.array(forKey: "locationBlocklist") as? [String]) ?? ["System Services"] {
        didSet { UserDefaults.standard.set(locationBlocklist, forKey: "locationBlocklist") }
    }

    var locationTimer: Timer?
    var micTimer: Timer?
    var isMicTimerScheduledInstantly = false
    var lastMediaKeyTapTime: Date = Date.distantPast
    var lastSmartRoutingActionTime: Date = Date.distantPast
    private var eventMonitor: Any?
    var lastMicEventTime: Date = Date.distantPast
    var lastFocusTriggerTime: Date = Date.distantPast
    var cameraTimer: Timer?
    var isCameraTimerScheduledInstantly = false

    private var avObserver: AVObserver?
    private var locationObserver: LocationObserver?
    var cameraClientObserver: CameraClientObserver?

    // MARK: - Peripherals, Displays & Accessory Battery Settings

    @Published var enablePeripheral: Bool = UserDefaults.standard.object(forKey: "enablePeripheral") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enablePeripheral, forKey: "enablePeripheral")
            if !enablePeripheral {
                withAnimation { self.activePeripheralNotifications.removeAll() }
                self.notifyOverlayStateChanged()
            }
        }
    }
    @Published var notifyOnPeripheralConnect: Bool = UserDefaults.standard.object(forKey: "notifyOnPeripheralConnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnPeripheralConnect, forKey: "notifyOnPeripheralConnect") }
    }
    @Published var soundOnPeripheralConnect: String = UserDefaults.standard.string(forKey: "soundOnPeripheralConnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnPeripheralConnect, forKey: "soundOnPeripheralConnect") }
    }
    @Published var notifyOnPeripheralDisconnect: Bool = UserDefaults.standard.object(forKey: "notifyOnPeripheralDisconnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnPeripheralDisconnect, forKey: "notifyOnPeripheralDisconnect") }
    }
    @Published var soundOnPeripheralDisconnect: String = UserDefaults.standard.string(forKey: "soundOnPeripheralDisconnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnPeripheralDisconnect, forKey: "soundOnPeripheralDisconnect") }
    }
    @Published var peripheralHistory: [String] = (UserDefaults.standard.array(forKey: "peripheralHistory") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(peripheralHistory, forKey: "peripheralHistory") }
    }
    @Published var peripheralBlocklist: [String] = (UserDefaults.standard.array(forKey: "peripheralBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(peripheralBlocklist, forKey: "peripheralBlocklist") }
    }
    @Published var peripheralIcons: [String: String] = (UserDefaults.standard.dictionary(forKey: "peripheralIcons") as? [String: String]) ?? [:] {
        didSet { UserDefaults.standard.set(peripheralIcons, forKey: "peripheralIcons") }
    }

    @Published var enableDisplay: Bool = UserDefaults.standard.object(forKey: "enableDisplay") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(enableDisplay, forKey: "enableDisplay")
            if !enableDisplay {
                withAnimation { self.activeDisplayNotifications.removeAll() }
                self.notifyOverlayStateChanged()
            }
        }
    }
    @Published var notifyOnDisplayConnect: Bool = UserDefaults.standard.object(forKey: "notifyOnDisplayConnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnDisplayConnect, forKey: "notifyOnDisplayConnect") }
    }
    @Published var notifyOnDisplayModeChange: Bool = UserDefaults.standard.object(forKey: "notifyOnDisplayModeChange") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnDisplayModeChange, forKey: "notifyOnDisplayModeChange") }
    }
    @Published var soundOnDisplayModeChange: String = UserDefaults.standard.string(forKey: "soundOnDisplayModeChange") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnDisplayModeChange, forKey: "soundOnDisplayModeChange") }
    }
    @Published var soundOnDisplayConnect: String = UserDefaults.standard.string(forKey: "soundOnDisplayConnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnDisplayConnect, forKey: "soundOnDisplayConnect") }
    }
    @Published var notifyOnDisplayDisconnect: Bool = UserDefaults.standard.object(forKey: "notifyOnDisplayDisconnect") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnDisplayDisconnect, forKey: "notifyOnDisplayDisconnect") }
    }
    @Published var soundOnDisplayDisconnect: String = UserDefaults.standard.string(forKey: "soundOnDisplayDisconnect") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnDisplayDisconnect, forKey: "soundOnDisplayDisconnect") }
    }

    @Published var accessorySettings: [String: AccessoryDeviceSettings] = {
        if let data = UserDefaults.standard.data(forKey: "accessorySettings"),
           let decoded = try? JSONDecoder().decode([String: AccessoryDeviceSettings].self, from: data) {
            return decoded
        }
        return [:]
    }() {
        didSet {
            if let encoded = try? JSONEncoder().encode(accessorySettings) {
                UserDefaults.standard.set(encoded, forKey: "accessorySettings")
            }
            var didDismiss = false
            for (name, settings) in accessorySettings where !settings.enableOverlay {
                let lowerName = name.lowercased()
                withAnimation {
                    self.activeBluetoothNotifications.removeAll { $0.deviceName.lowercased() == lowerName || $0.deviceName.lowercased().contains(lowerName) }
                    if self.accessoryBatteryDeviceName.lowercased().contains(lowerName) {
                        self.showAccessoryBatteryIndicator = false
                    }
                    if lowerName.contains("airpod") {
                        self.showAirpodsGroupBatteryIndicator = false
                        OverlayStateRelay.shared.showAirPodsModeIndicator = false
                        OverlayStateRelay.shared.showSmartRoutingIndicator = false
                    }
                }
                didDismiss = true
            }
            if didDismiss {
                self.notifyOverlayStateChanged()
            }
        }
    }
    @Published var accessoryBatteryHistory: [String] = (UserDefaults.standard.array(forKey: "accessoryBatteryHistory") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(accessoryBatteryHistory, forKey: "accessoryBatteryHistory") }
    }
    @Published var accessoryBatteryBlocklist: [String] = (UserDefaults.standard.array(forKey: "accessoryBatteryBlocklist") as? [String]) ?? [] {
        didSet { UserDefaults.standard.set(accessoryBatteryBlocklist, forKey: "accessoryBatteryBlocklist") }
    }

    var accessoryBatteryTimer: Timer?
    var btPoller: BluetoothBatteryPoller?
    var lastBluetoothEventTimeByDevice: [String: Date] = [:]
    var bluetoothConnectionStateByDevice: [String: Bool] = [:]
    var peripheralTimer: Timer?
    private var peripheralObserver: PeripheralObserver?
    private var displayObserver: DisplayObserver?
    var airPodsModeObserver: AirPodsModeObserver?
    var currentPlayingSound: NSSound?
    var soundCache: [String: NSSound] = [:]

    var batteryTimer: Timer?
    var batteryTransitionWorkItem: DispatchWorkItem?
    var focusTransitionWorkItem: DispatchWorkItem?
    var isTestingBattery = false
    var testOriginalPercentage = 0
    var testOriginalPluggedIn = false

    @Published var lastOverlayShortcutString: String = UserDefaults.standard.string(forKey: "lastOverlayShortcut") ?? "" {
        didSet { UserDefaults.standard.set(lastOverlayShortcutString, forKey: "lastOverlayShortcut") }
    }
    @Published var isRecordingLastOverlayShortcut: Bool = false

    var initialPercentageWhenPluggedIn: Int? = nil
    var hasChargedSincePluggedIn: Bool = false
    var topBatteryConsumersTimer: Timer?

    var mediaKeyTap: CFMachPort?
    var mediaKeyRunLoopSource: CFRunLoopSource?
    var standardKeyTap: CFMachPort?
    var standardKeyRunLoopSource: CFRunLoopSource?
    var standardKeyRunLoop: CFRunLoop?
    var standardKeyThread: Thread?
    var hasStarted = false
    var rawHIDManager: IOHIDManager?

    private var audioRouteObserver: AudioRouteObserver?
    private var batteryObserver: BatteryObserver?
    private var wifiObserver: WiFiObserver?

    var copyShortcut: Shortcut = Shortcut(character: "c", modifiers: .command)
    var pasteShortcut: Shortcut = Shortcut(character: "v", modifiers: .command)
    var cutShortcut: Shortcut = Shortcut(character: "x", modifiers: .command)

    // MARK: - Initialization

    init() {
        sanitizeModifierKeys()
        if !accessoryBatteryHistory.isEmpty {
            var filtered = accessoryBatteryHistory.filter { !$0.hasSuffix(" (Lewa)") && !$0.hasSuffix(" (Prawa)") && !$0.hasSuffix(" (Etui)") }
            filtered = filtered.map { $0.replacingOccurrences(of: "’", with: "'") }
            filtered = Array(Set(filtered)).sorted()
            if filtered != accessoryBatteryHistory {
                accessoryBatteryHistory = filtered
            }
        }

        checkAccessibility()

        loadShortcuts()
        self.bluetoothObserver = BluetoothObserver(manager: self)
        self.audioRouteObserver = AudioRouteObserver(manager: self)
        self.setupDateTimer()
        self.chargeLimit = readChargeLimit()
        self.batteryObserver = BatteryObserver(manager: self)
        self.wifiObserver = WiFiObserver(manager: self)
        self.pasteboardObserver = PasteboardObserver(manager: self)
        self.themeObserver = ThemeObserver(manager: self)
        self.focusObserver = FocusObserver(manager: self)
        self.peripheralObserver = PeripheralObserver(manager: self)
        self.displayObserver = DisplayObserver(manager: self)

        self.airPodsModeObserver = AirPodsModeObserver(modeChangeCallback: { [weak self] mode in
            DispatchQueue.main.async {
                let timeSinceInEar = Date().timeIntervalSince(AirPodsBatteryManager.shared.lastInEarEventTime)
                let timeSinceLidOpen = Date().timeIntervalSince(AirPodsBatteryManager.shared.lastLidOpenTime)
                // When an earbud is inserted or removed, or the charging case is opened, macOS automatically adjusts listening mode
                // (e.g. falling back to Transparency when 1 earbud is in, and restoring ANC when the second earbud is put in).
                // Only show the overlay when triggered manually, NOT automatically by ear insertion/removal.
                let isTriggeredByInEarOrCase = timeSinceInEar < 3.0 || timeSinceLidOpen < 5.0
                let show = !OverlayStateRelay.shared.isChangingAirPodsMode && !isTriggeredByInEarOrCase
                self?.triggerAirPodsModeOverlay(mode: mode, showOverlay: show)
            }
        })
        self.airPodsModeObserver?.start()
        self.btPoller = BluetoothBatteryPoller(manager: self)

        self.lastAction = "Ready!"
        VolumeManager.shared.fetchCurrentVolume { [weak self] vol, muted in
            self?.currentVolume = vol
            self?.isMuted = muted
            self?.currentAudioDeviceName = VolumeManager.shared.getCurrentAudioDeviceName()
            self?.currentMicDeviceName = VolumeManager.shared.getCurrentInputDeviceName()
        }

        BrightnessManager.shared.fetchCurrentBrightness { [weak self] brightness in
            self?.currentBrightness = brightness
        }
        KeyboardBrightnessManager.shared.fetchCurrentBrightness { [weak self] brightness in
            self?.currentKeyboardBrightness = brightness
        }

        self.mediaObserver = MediaObserver(manager: self)
        self.mediaObserver?.startObserving()

        self.bluetoothObserver?.startObserving()

        self.avObserver = AVObserver(manager: self)
        self.avObserver?.startObserving()

        self.locationObserver = LocationObserver(manager: self)
        self.locationObserver?.startObserving()

        self.cameraClientObserver = CameraClientObserver(manager: self)
        self.cameraClientObserver?.startObserving()

        self.micMuteObserver = MicMuteObserver(manager: self)
        self.updateMicMuteReminderState()

        if let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() {
            if let ptr = TISGetInputSourceProperty(source, kTISPropertyLocalizedName),
               let name = Unmanaged<AnyObject>.fromOpaque(ptr).takeUnretainedValue() as? String {
                self.currentKeyboardLanguage = name
            }
            if let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID),
               let idStr = Unmanaged<AnyObject>.fromOpaque(idPtr).takeUnretainedValue() as? String {
                OverlayStateRelay.shared.currentKeyboardLayoutId = idStr
            }
        }

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleLanguageChange),
            name: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )

        syncPermissions()
    }
}
