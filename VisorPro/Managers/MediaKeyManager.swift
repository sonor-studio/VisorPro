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











extension Notification.Name {
    /// Posted when overlay visibility changes (show/hide). Used by VisorProWindowManager
    /// instead of subscribing to MediaKeyManager.objectWillChange (which fires too broadly).
    static let visorProOverlayStateChanged = Notification.Name("VisorProOverlayStateChanged")
}

struct BatteryThreshold: Codable, Equatable, Identifiable, Hashable {
    var id = UUID()
    var percentage: Int
    var sound: String
    var isEnabled: Bool
    var color: String = "Default"
    var triggerDirection: String = "both" // "up", "down", "both"
    var applyToLeft: Bool = true
    var applyToRight: Bool = true
    var applyToCase: Bool = true
    var applyToMain: Bool = true
    
    static func nextAvailablePercentage(existing: [Int]) -> Int {
        let taken = Set(existing)
        for p in 50...99 {
            if !taken.contains(p) { return p }
        }
        for p in (1...49).reversed() {
            if !taken.contains(p) { return p }
        }
        return 50 // fallback
    }
    
    static func nextIncrement(current: Int, existing: [Int]) -> Int {
        let taken = Set(existing)
        var next = current + 1
        while next <= 99 {
            if !taken.contains(next) { return next }
            next += 1
        }
        return current
    }
    
    static func nextDecrement(current: Int, existing: [Int]) -> Int {
        let taken = Set(existing)
        var prev = current - 1
        while prev >= 1 {
            if !taken.contains(prev) { return prev }
            prev -= 1
        }
        return current
    }
    
    init(percentage: Int, sound: String, isEnabled: Bool, color: String = "Default", triggerDirection: String = "both", applyToLeft: Bool = true, applyToRight: Bool = true, applyToCase: Bool = true, applyToMain: Bool = true) {
        self.percentage = percentage
        self.sound = sound
        self.isEnabled = isEnabled
        self.color = color
        self.triggerDirection = triggerDirection
        self.applyToLeft = applyToLeft
        self.applyToRight = applyToRight
        self.applyToCase = applyToCase
        self.applyToMain = applyToMain
    }
    
    enum CodingKeys: String, CodingKey {
        case id, percentage, sound, isEnabled, color, triggerDirection, applyToLeft, applyToRight, applyToCase, applyToMain
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        percentage = try container.decode(Int.self, forKey: .percentage)
        sound = try container.decodeIfPresent(String.self, forKey: .sound) ?? "None"
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        color = try container.decodeIfPresent(String.self, forKey: .color) ?? "Default"
        triggerDirection = try container.decodeIfPresent(String.self, forKey: .triggerDirection) ?? "both"
        applyToLeft = try container.decodeIfPresent(Bool.self, forKey: .applyToLeft) ?? true
        applyToRight = try container.decodeIfPresent(Bool.self, forKey: .applyToRight) ?? true
        applyToCase = try container.decodeIfPresent(Bool.self, forKey: .applyToCase) ?? true
        applyToMain = try container.decodeIfPresent(Bool.self, forKey: .applyToMain) ?? true
    }
}

struct AccessoryDeviceSettings: Codable, Equatable {
    var enableOverlay: Bool = true
    var notifyOnConnect: Bool = true
    var notifyOnDisconnect: Bool = true
    var notifyOnSmartRouting: Bool = true
    var soundOnConnect: String = "None"
    var soundOnDisconnect: String = "None"
    
    var notifyOn100Percent: Bool = true
    var soundOn100Percent: String = "None"
    var triggerDirection100Percent: String = "both"
    var apply100PercentToLeft: Bool = true
    var apply100PercentToRight: Bool = true
    var apply100PercentToCase: Bool = true
    var apply100PercentToMain: Bool = true
    
    var notifyOnAirPodsANC: Bool = true
    var soundOnAirPodsANC: String = "None"
    var notifyOnAirPodsTransparency: Bool = true
    var soundOnAirPodsTransparency: String = "None"
    var notifyOnAirPodsAdaptive: Bool = true
    var soundOnAirPodsAdaptive: String = "None"
    var notifyOnAirPodsOff: Bool = true
    var soundOnAirPodsOff: String = "None"
    var notifyOnCaseOpen: Bool = true
    var soundOnCaseOpen: String = "None"
    var caseOpenBehavior: String = "autoHide" // "autoHide" or "persistent"
    var caseOpenStyle: String = "iosCard"     // "glass" or "iosCard" (default to native iOS Card)
    
    var colorOnConnect: String = "Default"
    var colorOnDisconnect: String = "Default"
    var colorOnSmartRouting: String = "Default"
    var colorOnCaseOpen: String = "Default"
    var colorOn100Percent: String = "Default"
    var colorOnAirPodsANC: String = "Default"
    var colorOnAirPodsTransparency: String = "Default"
    var colorOnAirPodsAdaptive: String = "Default"
    var colorOnAirPodsOff: String = "Default"
    
    var allowExpansion: Bool = true
    var showBattery: Bool = true
    var showDetails: Bool = true
    
    // Legacy properties kept for Codable compatibility
    var notifyOn20Percent: Bool = true
    var soundOn20Percent: String = "None"
    var notifyOn10Percent: Bool = true
    var soundOn10Percent: String = "None"
    
    var customThresholds: [BatteryThreshold] = [
        BatteryThreshold(percentage: 10, sound: "None", isEnabled: true),
        BatteryThreshold(percentage: 20, sound: "None", isEnabled: true)
    ]
    
    init() {}
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enableOverlay = try container.decodeIfPresent(Bool.self, forKey: .enableOverlay) ?? true
        notifyOnConnect = try container.decodeIfPresent(Bool.self, forKey: .notifyOnConnect) ?? true
        notifyOnDisconnect = try container.decodeIfPresent(Bool.self, forKey: .notifyOnDisconnect) ?? true
        soundOnConnect = try container.decodeIfPresent(String.self, forKey: .soundOnConnect) ?? "None"
        soundOnDisconnect = try container.decodeIfPresent(String.self, forKey: .soundOnDisconnect) ?? "None"
        
        notifyOn100Percent = try container.decodeIfPresent(Bool.self, forKey: .notifyOn100Percent) ?? true
        soundOn100Percent = try container.decodeIfPresent(String.self, forKey: .soundOn100Percent) ?? "None"
        triggerDirection100Percent = try container.decodeIfPresent(String.self, forKey: .triggerDirection100Percent) ?? "both"
        apply100PercentToLeft = try container.decodeIfPresent(Bool.self, forKey: .apply100PercentToLeft) ?? true
        apply100PercentToRight = try container.decodeIfPresent(Bool.self, forKey: .apply100PercentToRight) ?? true
        apply100PercentToCase = try container.decodeIfPresent(Bool.self, forKey: .apply100PercentToCase) ?? true
        apply100PercentToMain = try container.decodeIfPresent(Bool.self, forKey: .apply100PercentToMain) ?? true
        
        colorOnConnect = try container.decodeIfPresent(String.self, forKey: .colorOnConnect) ?? "Default"
        colorOnDisconnect = try container.decodeIfPresent(String.self, forKey: .colorOnDisconnect) ?? "Default"
        notifyOnSmartRouting = try container.decodeIfPresent(Bool.self, forKey: .notifyOnSmartRouting) ?? true
        colorOnSmartRouting = try container.decodeIfPresent(String.self, forKey: .colorOnSmartRouting) ?? "Default"
        notifyOnCaseOpen = try container.decodeIfPresent(Bool.self, forKey: .notifyOnCaseOpen) ?? true
        soundOnCaseOpen = try container.decodeIfPresent(String.self, forKey: .soundOnCaseOpen) ?? "None"
        caseOpenBehavior = try container.decodeIfPresent(String.self, forKey: .caseOpenBehavior) ?? "autoHide"
        caseOpenStyle = try container.decodeIfPresent(String.self, forKey: .caseOpenStyle) ?? "iosCard"
        colorOnCaseOpen = try container.decodeIfPresent(String.self, forKey: .colorOnCaseOpen) ?? "Default"
        colorOn100Percent = try container.decodeIfPresent(String.self, forKey: .colorOn100Percent) ?? "Default"
        colorOnAirPodsANC = try container.decodeIfPresent(String.self, forKey: .colorOnAirPodsANC) ?? "Default"
        colorOnAirPodsTransparency = try container.decodeIfPresent(String.self, forKey: .colorOnAirPodsTransparency) ?? "Default"
        colorOnAirPodsAdaptive = try container.decodeIfPresent(String.self, forKey: .colorOnAirPodsAdaptive) ?? "Default"
        colorOnAirPodsOff = try container.decodeIfPresent(String.self, forKey: .colorOnAirPodsOff) ?? "Default"
        
        soundOnAirPodsANC = try container.decodeIfPresent(String.self, forKey: .soundOnAirPodsANC) ?? "None"
        soundOnAirPodsTransparency = try container.decodeIfPresent(String.self, forKey: .soundOnAirPodsTransparency) ?? "None"
        soundOnAirPodsAdaptive = try container.decodeIfPresent(String.self, forKey: .soundOnAirPodsAdaptive) ?? "None"
        soundOnAirPodsOff = try container.decodeIfPresent(String.self, forKey: .soundOnAirPodsOff) ?? "None"
        
        allowExpansion = try container.decodeIfPresent(Bool.self, forKey: .allowExpansion) ?? true
        showBattery = try container.decodeIfPresent(Bool.self, forKey: .showBattery) ?? true
        showDetails = try container.decodeIfPresent(Bool.self, forKey: .showDetails) ?? true
        
        notifyOn20Percent = try container.decodeIfPresent(Bool.self, forKey: .notifyOn20Percent) ?? true
        soundOn20Percent = try container.decodeIfPresent(String.self, forKey: .soundOn20Percent) ?? "None"
        notifyOn10Percent = try container.decodeIfPresent(Bool.self, forKey: .notifyOn10Percent) ?? true
        soundOn10Percent = try container.decodeIfPresent(String.self, forKey: .soundOn10Percent) ?? "None"
        
        if let decodedThresholds = try container.decodeIfPresent([BatteryThreshold].self, forKey: .customThresholds) {
            customThresholds = decodedThresholds
        } else {
            // Migrate legacy alerts to the new custom thresholds array
            var migrated: [BatteryThreshold] = []
            if notifyOn10Percent { migrated.append(BatteryThreshold(percentage: 10, sound: soundOn10Percent, isEnabled: true)) }
            if notifyOn20Percent { migrated.append(BatteryThreshold(percentage: 20, sound: soundOn20Percent, isEnabled: true)) }
            customThresholds = migrated
        }
    }
}


let standardEventTapCallbackSafeObj: @convention(c) (CGEventTapProxy, CGEventType, CGEvent?, UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? = { proxy, type, event, refcon in
    let manager = MediaKeyManager.shared
    
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap = manager.getStandardKeyTap() {
            if manager.isTrusted {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
        return event != nil ? Unmanaged.passRetained(event!) : nil
    }
    
    guard let event = event else { return nil }
    
    guard type == .keyDown || type == .flagsChanged else {
        return Unmanaged.passRetained(event)
    }
    
    guard let nsEvent = NSEvent(cgEvent: event) else {
        return Unmanaged.passRetained(event)
    }
    
    let passthrough = manager.handleStandardKeyEvent(nsEvent, cgEvent: event)
    if !passthrough {
        return nil
    }
    
    return Unmanaged.passRetained(event)
}

class MediaKeyManager: ObservableObject {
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
    
    func resetColorsToDefault() {
        overlayColorMode = "preset_default"
        globalOverlayColor = "Default"
        colorOnVolume = "Default"
        colorOnBrightness = "Default"
        colorOnKeyboardBrightness = "Default"
        colorOnCopy = "Default"
        colorOnCut = "Default"
        colorOnPaste = "Default"
        colorOnCapsLock = "Default"
        colorOnLanguageChange = "Default"
        colorOnThemeDark = "Default"
        colorOnThemeLight = "Default"
        colorMediaStart = "Default"
        colorMediaPause = "Default"
        colorMediaResume = "Default"
        colorMediaEnd = "Default"
        colorOnHighRam = "Default"
        colorOnTrashFull = "Default"
        colorOnDateChange = "Default"
        colorOnWiFiConnect = "Default"
        colorOnBluetoothConnect = "Default"
        colorOnPeripheralConnect = "Default"
        colorOnMicOn = "Default"
        colorOnCameraOn = "Default"
        colorOnLocationOn = "Default"
        colorOnDisplayConnect = "Default"
        colorOnDisplayModeChange = "Default"
    }
    func getOverlayPosition(for key: String) -> String {
        if effectiveOverlayStyle == "system" {
            return "top"
        }
        if effectiveOverlayStyle == "classic" {
            return "center"
        }
        let mode = UserDefaults.standard.string(forKey: "overlayPositionMode") ?? "custom"
        if mode == "fixed" {
            return UserDefaults.standard.string(forKey: "globalOverlayPosition") ?? "top"
        }
        return UserDefaults.standard.string(forKey: key) ?? "top"
    }

    static let shared = MediaKeyManager()
    static var notificationDuration: TimeInterval {
        if UserDefaults.standard.bool(forKey: "recordingModePermanentOverlays") {
            return 86400.0
        }
        let val = UserDefaults.standard.double(forKey: "notificationDuration")
        return val == 0 ? 3.0 : val
    }
    var lastConnectionEventTime: Date = Date.distantPast
    @Published var latestTipiDeviceName: String = "iPhone"
    
    var lastAction: String {
        get { OverlayStateRelay.shared.lastAction }
        set { OverlayStateRelay.shared.lastAction = newValue }
    }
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
    var activeBluetoothNotifications: [DeviceNotification] {
        get { OverlayStateRelay.shared.activeBluetoothNotifications }
        set { OverlayStateRelay.shared.activeBluetoothNotifications = newValue }
    }
    var activePeripheralNotifications: [DeviceNotification] {
        get { OverlayStateRelay.shared.activePeripheralNotifications }
        set { OverlayStateRelay.shared.activePeripheralNotifications = newValue }
    }
    var activeDisplayNotifications: [DeviceNotification] {
        get { OverlayStateRelay.shared.activeDisplayNotifications }
        set { OverlayStateRelay.shared.activeDisplayNotifications = newValue }
    }    // MARK: - Bridge properties → OverlayStateRelay (no longer @Published here)
    // These delegate to OverlayStateRelay so changes don't fire MediaKeyManager.objectWillChange,
    // preventing dashboard re-renders on every swipe/hover event.
    var swipeOffsets: [String: CGFloat] {
        get { SwipeStateRelay.shared.swipeOffsets }
        set { SwipeStateRelay.shared.swipeOffsets = newValue }
    }
    var isHoveringScrollView: Bool {
        get { OverlayStateRelay.shared.isHoveringScrollView }
        set { OverlayStateRelay.shared.isHoveringScrollView = newValue }
    }
    var activeSwipeIds: Set<String> {
        get { SwipeStateRelay.shared.activeSwipeIds }
        set { SwipeStateRelay.shared.activeSwipeIds = newValue }
    }
    var notificationTimers: [String: Timer] = [:]
    var overlayHideTimers: [String: Timer] = [:]
    
    var overlayTriggerTimes: [String: Date] = [:]
    
    var lastDisplayConnectionTime: Date? = nil
    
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
    @AppStorage("overlayTheme") var overlayTheme: String = "system"
    @AppStorage("enableGlowEffect") var enableGlowEffect: Bool = false
    @AppStorage("glowEffectTheme") var glowEffectTheme: String = "both"
    @AppStorage("glowOnExpanded") var glowOnExpanded: Bool = false
    @AppStorage("glowIntensity") var glowIntensity: Double = 1.0
    @AppStorage("cornerRoundingMultiplier") var cornerRoundingMultiplier: Double = 0.85
    @AppStorage("overlayStyle") var overlayStyle: String = "default"
    @AppStorage("centerSystemOverlayOnFullScreen") var centerSystemOverlayOnFullScreen: Bool = true
    @AppStorage("systemMenuBarIconTransform") var systemMenuBarIconTransform: Bool = true
    
    /// Returns the effective runtime style accounting for macOS version capabilities.
    /// On macOS < 26.0, "system" resolves to "classic" since .glassEffect() requires macOS 26+.
    var effectiveOverlayStyle: String {
        OverlayStyle.effectiveStyle(for: overlayStyle)
    }
    
    var supportsOverlayPosition: Bool {
        effectiveOverlayStyle != "system" && effectiveOverlayStyle != "classic"
    }
    
    var supportsOverlayColor: Bool {
        effectiveOverlayStyle != "system" && effectiveOverlayStyle != "classic"
    }
    var globalHoveredTypes: Set<String> {
        get { OverlayStateRelay.shared.globalHoveredTypes }
        set { OverlayStateRelay.shared.globalHoveredTypes = newValue }
    }
    var actualHoveredTypes: Set<String> {
        get { OverlayStateRelay.shared.actualHoveredTypes }
        set { OverlayStateRelay.shared.actualHoveredTypes = newValue }
    }    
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
    
    @Published var targetBatteryPercentage: String = UserDefaults.standard.string(forKey: "targetBatteryPercentage") ?? "80" {
        didSet {
            UserDefaults.standard.set(targetBatteryPercentage, forKey: "targetBatteryPercentage")
        }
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
    
    var lastSystemBatteryTriggeredTimes: [Int: Date] = [:]

    var currentBatteryPercentage: Int {
        get { OverlayStateRelay.shared.currentBatteryPercentage }
        set { 
            let oldValue = OverlayStateRelay.shared.currentBatteryPercentage
            OverlayStateRelay.shared.currentBatteryPercentage = newValue
            
            if !isBatteryInitialized { return }
            if oldValue != currentBatteryPercentage {
                let allThresholds = batteryCustomThresholds
                
                for threshold in allThresholds where threshold.isEnabled {
                    let hitDown = (currentBatteryPercentage == threshold.percentage) && (oldValue > currentBatteryPercentage)
                    let hitUp = (currentBatteryPercentage == threshold.percentage) && (oldValue < currentBatteryPercentage)
                    let crossedDown = oldValue > threshold.percentage && currentBatteryPercentage < threshold.percentage && (oldValue - currentBatteryPercentage) <= 10
                    let crossedUp = oldValue < threshold.percentage && currentBatteryPercentage > threshold.percentage && (currentBatteryPercentage - oldValue) <= 10
                    
                    var valid = false
                    if threshold.triggerDirection == "down" {
                        if hitDown || crossedDown { valid = true }
                    } else if threshold.triggerDirection == "up" {
                        if hitUp || crossedUp { valid = true }
                    } else { // "both"
                        if hitDown || hitUp || crossedDown || crossedUp { valid = true }
                    }
                    
                    if valid {
                        let now = Date()
                        if let lastTime = lastSystemBatteryTriggeredTimes[threshold.percentage], now.timeIntervalSince(lastTime) < 600 {
                            // Skip if triggered within the last 10 minutes
                        } else {
                            lastSystemBatteryTriggeredTimes[threshold.percentage] = now
                            triggerBatteryThresholdWarning(percentage: threshold.percentage, sound: threshold.sound)
                        }
                    }
                }
            }
            
            if oldValue != currentBatteryPercentage && notifyOn100Percent {
                let targetFull = (chargeLimit < 100) ? chargeLimit : 100
                let crossedUp = (oldValue < targetFull && currentBatteryPercentage >= targetFull)
                let crossedDown = (oldValue > targetFull && currentBatteryPercentage <= targetFull)
                let justReached = (oldValue != targetFull && currentBatteryPercentage == targetFull)
                
                var directionMatches = false
                if triggerDirection100Percent == "both" && justReached { directionMatches = true }
                else if triggerDirection100Percent == "up" && crossedUp { directionMatches = true }
                else if triggerDirection100Percent == "down" && crossedDown { directionMatches = true }
                
                if directionMatches {
                    triggerChargingStatus()
                }
            }
        
        }
    }
    
    var isPluggedIn: Bool {
        get { OverlayStateRelay.shared.isPluggedIn }
        set { 
            let oldValue = OverlayStateRelay.shared.isPluggedIn
            OverlayStateRelay.shared.isPluggedIn = newValue
            
            if !isBatteryInitialized { return }
            if isPluggedIn {
                if oldValue != isPluggedIn && notifyOnPlug {
                    triggerChargingStatus()
                } else {
                    hideBatteryOverlay()
                }
            } else {
                if oldValue != isPluggedIn {
                    if notifyOnUnplug {
                        triggerUnplugStatus()
                    } else {
                        hideBatteryOverlay()
                        let allThresholds = batteryCustomThresholds
                        
                        for threshold in allThresholds where threshold.isEnabled {
                            if currentBatteryPercentage == threshold.percentage {
                                if threshold.triggerDirection == "up" { continue }
                                let now = Date()
                                if let lastTime = lastSystemBatteryTriggeredTimes[threshold.percentage], now.timeIntervalSince(lastTime) < 600 {
                                    // Skip
                                } else {
                                    lastSystemBatteryTriggeredTimes[threshold.percentage] = now
                                    triggerBatteryThresholdWarning(percentage: threshold.percentage, sound: threshold.sound)
                                }
                            }
                        }
                    }
                } else {
                    hideBatteryOverlay()
                }
            }
        
        }
    }
    
    var isBatteryInitialized: Bool {
        get { OverlayStateRelay.shared.isBatteryInitialized }
        set { OverlayStateRelay.shared.isBatteryInitialized = newValue }
    }    
    var isSimulated: Bool {
        get { OverlayStateRelay.shared.isSimulated }
        set { OverlayStateRelay.shared.isSimulated = newValue }
    }
    var showLowBatteryWarning: Bool {
        get { OverlayStateRelay.shared.showLowBatteryWarning }
        set { OverlayStateRelay.shared.showLowBatteryWarning = newValue }
    }
    var showChargingStatus: Bool {
        get { OverlayStateRelay.shared.showChargingStatus }
        set { OverlayStateRelay.shared.showChargingStatus = newValue }
    }
    var showUnpluggedStatus: Bool {
        get { OverlayStateRelay.shared.showUnpluggedStatus }
        set { OverlayStateRelay.shared.showUnpluggedStatus = newValue }
    }
    var batteryOverlayMode: BatteryOverlayMode {
        get { OverlayStateRelay.shared.batteryOverlayMode }
        set { OverlayStateRelay.shared.batteryOverlayMode = newValue }
    }
    var batteryTimeRemaining: String {
        get { OverlayStateRelay.shared.batteryTimeRemaining }
        set { OverlayStateRelay.shared.batteryTimeRemaining = newValue }
    }
    var batteryCycleCount: Int {
        get { OverlayStateRelay.shared.batteryCycleCount }
        set { OverlayStateRelay.shared.batteryCycleCount = newValue }
    }
    var batteryHealthPercentage: Int {
        get { OverlayStateRelay.shared.batteryHealthPercentage }
        set { OverlayStateRelay.shared.batteryHealthPercentage = newValue }
    }
    var batteryCondition: String {
        get { OverlayStateRelay.shared.batteryCondition }
        set { OverlayStateRelay.shared.batteryCondition = newValue }
    }
    var batteryPowerDraw: String {
        get { OverlayStateRelay.shared.batteryPowerDraw }
        set { OverlayStateRelay.shared.batteryPowerDraw = newValue }
    }
    var chargeLimit: Int {
        get { OverlayStateRelay.shared.chargeLimit }
        set { OverlayStateRelay.shared.chargeLimit = newValue }
    }
    var topBatteryConsumers: [(name: String, power: String, icon: NSImage?)] {
        get { OverlayStateRelay.shared.topBatteryConsumers }
        set { OverlayStateRelay.shared.topBatteryConsumers = newValue }
    }
    var isEffectivelyFullyCharged: Bool {
        get { OverlayStateRelay.shared.isEffectivelyFullyCharged }
        set { 
            let oldValue = OverlayStateRelay.shared.isEffectivelyFullyCharged
            OverlayStateRelay.shared.isEffectivelyFullyCharged = newValue
            
            if !isBatteryInitialized { return }
            let crossedUp = (newValue && !oldValue)
            let crossedDown = (!newValue && oldValue)
            let changed = (newValue != oldValue)
            
            var directionMatches = false
            if triggerDirection100Percent == "both" && changed { directionMatches = true }
            else if triggerDirection100Percent == "up" && crossedUp { directionMatches = true }
            else if triggerDirection100Percent == "down" && crossedDown { directionMatches = true }
            
            if directionMatches && notifyOn100Percent {
                triggerChargingStatus()
            }
        
        }
    }
    
    var currentVolume: Int {
        get { OverlayStateRelay.shared.currentVolume }
        set { OverlayStateRelay.shared.currentVolume = newValue }
    }
    var isMuted: Bool {
        get { OverlayStateRelay.shared.isMuted }
        set { OverlayStateRelay.shared.isMuted = newValue }
    }
    var showVolumeIndicator: Bool {
        get { OverlayStateRelay.shared.showVolumeIndicator }
        set { OverlayStateRelay.shared.showVolumeIndicator = newValue }
    }
    var currentAudioDeviceName: String {
        get { OverlayStateRelay.shared.currentAudioDeviceName }
        set { OverlayStateRelay.shared.currentAudioDeviceName = newValue }
    }
    var audioDevicesChanged: UUID {
        get { OverlayStateRelay.shared.audioDevicesChanged }
        set { OverlayStateRelay.shared.audioDevicesChanged = newValue }
    }
    var forceSingleScreenForDisplayTransition: Bool {
        get { OverlayStateRelay.shared.forceSingleScreenForDisplayTransition }
        set { OverlayStateRelay.shared.forceSingleScreenForDisplayTransition = newValue }
    }
    var isDisplayTransitioning: Bool {
        get { OverlayStateRelay.shared.isDisplayTransitioning }
        set { OverlayStateRelay.shared.isDisplayTransitioning = newValue }
    }
    var volumeTimer: Timer?
    
    var currentBrightness: Int {
        get { OverlayStateRelay.shared.currentBrightness }
        set { OverlayStateRelay.shared.currentBrightness = newValue }
    }
    var showBrightnessIndicator: Bool {
        get { OverlayStateRelay.shared.showBrightnessIndicator }
        set { OverlayStateRelay.shared.showBrightnessIndicator = newValue }
    }
    var brightnessTimer: Timer?
    var brightnessPollingStopWorkItem: DispatchWorkItem?
    
    var currentKeyboardBrightness: Int {
        get { OverlayStateRelay.shared.currentKeyboardBrightness }
        set { OverlayStateRelay.shared.currentKeyboardBrightness = newValue }
    }
    var showKeyboardBrightnessIndicator: Bool {
        get { OverlayStateRelay.shared.showKeyboardBrightnessIndicator }
        set { OverlayStateRelay.shared.showKeyboardBrightnessIndicator = newValue }
    }
    var keyboardBrightnessTimer: Timer?
    var chargingTimer: Timer?
    
    var hardwareKeyPollingTimer: Timer?
    var detectedHardwareAction: String?
    var detectedHardwareActionTimestamp: Date?
    var lastPasteTrigger: Date?
    
    public var lastChangeCount: Int = 0
    var showCopyIndicator: Bool {
        get { OverlayStateRelay.shared.showCopyIndicator }
        set { OverlayStateRelay.shared.showCopyIndicator = newValue }
    }
    
    var fanEventId: UUID {
        get { OverlayStateRelay.shared.fanEventId }
        set { OverlayStateRelay.shared.fanEventId = newValue }
    }
    // System Module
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
    // CPU Monitoring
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
    var cpuTemperature: Double {
        get { SystemMetricsRelay.shared.cpuTemperature }
        set { SystemMetricsRelay.shared.cpuTemperature = newValue }
    }
    var cpuTempHistory: [Double] {
        get { SystemMetricsRelay.shared.cpuTempHistory }
        set { SystemMetricsRelay.shared.cpuTempHistory = newValue }
    }
    var cpuTopProcesses: [(name: String, cpuPercent: Double, icon: NSImage?)] {
        get { SystemMetricsRelay.shared.cpuTopProcesses }
        set { SystemMetricsRelay.shared.cpuTopProcesses = newValue }
    }
    var showCpuIndicator: Bool {
        get { OverlayStateRelay.shared.showCpuIndicator }
        set { OverlayStateRelay.shared.showCpuIndicator = newValue }
    }
    var cpuEventId: UUID {
        get { OverlayStateRelay.shared.cpuEventId }
        set { OverlayStateRelay.shared.cpuEventId = newValue }
    }
    var hideCpuIndicatorTask: DispatchWorkItem?
    var cpuAlertTriggered: Bool = false
    
    // RAM Monitoring
    


    var showRamIndicator: Bool {
        get { OverlayStateRelay.shared.showRamIndicator }
        set { OverlayStateRelay.shared.showRamIndicator = newValue }
    }
    var ramEventId: UUID {
        get { OverlayStateRelay.shared.ramEventId }
        set { OverlayStateRelay.shared.ramEventId = newValue }
    }
    var hideRamIndicatorTask: DispatchWorkItem?
    var ramUsagePercent: Double {
        get { SystemMetricsRelay.shared.ramUsagePercent }
        set { SystemMetricsRelay.shared.ramUsagePercent = newValue }
    }
    var totalRamGB: Double {
        get { SystemMetricsRelay.shared.totalRamGB }
        set { SystemMetricsRelay.shared.totalRamGB = newValue }
    }
    var usedRamGB: Double {
        get { SystemMetricsRelay.shared.usedRamGB }
        set { SystemMetricsRelay.shared.usedRamGB = newValue }
    }
    var ramUsageHistory: [Double] {
        get { SystemMetricsRelay.shared.ramUsageHistory }
        set { SystemMetricsRelay.shared.ramUsageHistory = newValue }
    }
    var ramTopProcesses: [(name: String, ramGB: Double, icon: NSImage?)] {
        get { SystemMetricsRelay.shared.ramTopProcesses }
        set { SystemMetricsRelay.shared.ramTopProcesses = newValue }
    }
    
    // Trash Monitoring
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
    

    var showFileDeletedIndicator: Bool {
        get { OverlayStateRelay.shared.showFileDeletedIndicator }
        set { OverlayStateRelay.shared.showFileDeletedIndicator = newValue }
    }

    var showTrashIndicator: Bool {
        get { OverlayStateRelay.shared.showTrashIndicator }
        set { OverlayStateRelay.shared.showTrashIndicator = newValue }
    }
    var trashSizeGB: Double {
        get { OverlayStateRelay.shared.trashSizeGB }
        set { OverlayStateRelay.shared.trashSizeGB = newValue }
    }
    var trashFileCount: Int {
        get { OverlayStateRelay.shared.trashFileCount }
        set { OverlayStateRelay.shared.trashFileCount = newValue }
    }
    var trashFolderCount: Int {
        get { OverlayStateRelay.shared.trashFolderCount }
        set { OverlayStateRelay.shared.trashFolderCount = newValue }
    }
    var trashLargestItemMB: Double {
        get { OverlayStateRelay.shared.trashLargestItemMB }
        set { OverlayStateRelay.shared.trashLargestItemMB = newValue }
    }
    var trashAutoEmptied: Bool {
        get { OverlayStateRelay.shared.trashAutoEmptied }
        set { OverlayStateRelay.shared.trashAutoEmptied = newValue }
    }

    var lastDeletedFileName: String {
        get { OverlayStateRelay.shared.lastDeletedFileName }
        set { OverlayStateRelay.shared.lastDeletedFileName = newValue }
    }
    var lastDeletedFileSizeMB: Double {
        get { OverlayStateRelay.shared.lastDeletedFileSizeMB }
        set { OverlayStateRelay.shared.lastDeletedFileSizeMB = newValue }
    }
    var lastDeletedFileIcon: NSImage? {
        get { OverlayStateRelay.shared.lastDeletedFileIcon }
        set { OverlayStateRelay.shared.lastDeletedFileIcon = newValue }
    }
    var lastDeletedFileURL: URL? {
        get { OverlayStateRelay.shared.lastDeletedFileURL }
        set { OverlayStateRelay.shared.lastDeletedFileURL = newValue }
    }
    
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
    
    var trashFreedSizeGB: Double {
        get { OverlayStateRelay.shared.trashFreedSizeGB }
        set { OverlayStateRelay.shared.trashFreedSizeGB = newValue }
    }
    var trashEventId: UUID {
        get { OverlayStateRelay.shared.trashEventId }
        set { OverlayStateRelay.shared.trashEventId = newValue }
    }
    var hideTrashIndicatorTask: DispatchWorkItem?
    var trashAlertTriggered: Bool = false
    
    func openTrash(selecting fileURL: URL? = nil) {
        let targetURL = fileURL ?? lastDeletedFileURL
        if let url = targetURL, FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
            return
        }
        
        let trashURL = FileManager.default.urls(for: .trashDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: ("~/.Trash" as NSString).expandingTildeInPath)
        NSWorkspace.shared.open(trashURL)
    }

    var copiedText: String {
        get { OverlayStateRelay.shared.copiedText }
        set { OverlayStateRelay.shared.copiedText = newValue }
    }
    var clipboardAction: String {
        get { OverlayStateRelay.shared.clipboardAction }
        set { OverlayStateRelay.shared.clipboardAction = newValue }
    }
    var clipboardEventId: UUID {
        get { OverlayStateRelay.shared.clipboardEventId }
        set { OverlayStateRelay.shared.clipboardEventId = newValue }
    }
    var clipboardSourceApp: String {
        get { OverlayStateRelay.shared.clipboardSourceApp }
        set { OverlayStateRelay.shared.clipboardSourceApp = newValue }
    }
    var clipboardSourceFolder: String? {
        get { OverlayStateRelay.shared.clipboardSourceFolder }
        set { OverlayStateRelay.shared.clipboardSourceFolder = newValue }
    }
    var clipboardMetadataSize: String {
        get { OverlayStateRelay.shared.clipboardMetadataSize }
        set { OverlayStateRelay.shared.clipboardMetadataSize = newValue }
    }
    var isClipboardMasked: Bool {
        get { OverlayStateRelay.shared.isClipboardMasked }
        set { OverlayStateRelay.shared.isClipboardMasked = newValue }
    }    
    var isClipboardCycling: Bool {
        get { OverlayStateRelay.shared.isClipboardCycling }
        set { OverlayStateRelay.shared.isClipboardCycling = newValue }
    }
    var clipboardCycleIndex: Int {
        get { OverlayStateRelay.shared.clipboardCycleIndex }
        set { OverlayStateRelay.shared.clipboardCycleIndex = newValue }
    }
    var clipboardCycleTotal: Int {
        get { OverlayStateRelay.shared.clipboardCycleTotal }
        set { OverlayStateRelay.shared.clipboardCycleTotal = newValue }
    }
    var clipboardCyclePressCount: Int {
        get { OverlayStateRelay.shared.clipboardCyclePressCount }
        set { OverlayStateRelay.shared.clipboardCyclePressCount = newValue }
    }    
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
    
    var showCapsLockIndicator: Bool {
        get { OverlayStateRelay.shared.showCapsLockIndicator }
        set { OverlayStateRelay.shared.showCapsLockIndicator = newValue }
    }
    var isCapsLockOn: Bool {
        get { OverlayStateRelay.shared.isCapsLockOn }
        set { OverlayStateRelay.shared.isCapsLockOn = newValue }
    }
    var capsLockEventId: UUID {
        get { OverlayStateRelay.shared.capsLockEventId }
        set { OverlayStateRelay.shared.capsLockEventId = newValue }
    }
    var capsLockTimer: Timer?
    
    @Published var notifyOnLanguageChange: Bool = UserDefaults.standard.object(forKey: "notifyOnLanguageChange") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifyOnLanguageChange, forKey: "notifyOnLanguageChange") }
    }

    @Published var soundOnLanguageChange: String = UserDefaults.standard.string(forKey: "soundOnLanguageChange") ?? "None" {
        didSet { UserDefaults.standard.set(soundOnLanguageChange, forKey: "soundOnLanguageChange") }
    }
    var showLanguageIndicator: Bool {
        get { OverlayStateRelay.shared.showLanguageIndicator }
        set { OverlayStateRelay.shared.showLanguageIndicator = newValue }
    }
    var currentKeyboardLanguage: String {
        get { OverlayStateRelay.shared.currentKeyboardLanguage }
        set { OverlayStateRelay.shared.currentKeyboardLanguage = newValue }
    }
    var languageEventId: UUID {
        get { OverlayStateRelay.shared.languageEventId }
        set { OverlayStateRelay.shared.languageEventId = newValue }
    }
    var languageTimer: Timer?
    private var languageChangeWorkItem: DispatchWorkItem?
    public var isSwitchingLanguageInternally: Bool = false
    
    // Bluetooth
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
    var showBluetoothIndicator: Bool {
        get { OverlayStateRelay.shared.showBluetoothIndicator }
        set { OverlayStateRelay.shared.showBluetoothIndicator = newValue }
    }
    var bluetoothIsConnected: Bool {
        get { OverlayStateRelay.shared.bluetoothIsConnected }
        set { OverlayStateRelay.shared.bluetoothIsConnected = newValue }
    }
    var bluetoothDeviceName: String {
        get { OverlayStateRelay.shared.bluetoothDeviceName }
        set { OverlayStateRelay.shared.bluetoothDeviceName = newValue }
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
    var showWiFiIndicator: Bool {
        get { OverlayStateRelay.shared.showWiFiIndicator }
        set { OverlayStateRelay.shared.showWiFiIndicator = newValue }
    }
    
    var showDateIndicator: Bool {
        get { OverlayStateRelay.shared.showDateIndicator }
        set { OverlayStateRelay.shared.showDateIndicator = newValue }
    }
    var wiFiSSID: String {
        get { OverlayStateRelay.shared.wiFiSSID }
        set { OverlayStateRelay.shared.wiFiSSID = newValue }
    }
    var wiFiIsConnected: Bool {
        get { OverlayStateRelay.shared.wiFiIsConnected }
        set { OverlayStateRelay.shared.wiFiIsConnected = newValue }
    }
    var wiFiIsHotspot: Bool {
        get { OverlayStateRelay.shared.wiFiIsHotspot }
        set { OverlayStateRelay.shared.wiFiIsHotspot = newValue }
    }    
    var wiFiIPAddress: String? {
        get { OverlayStateRelay.shared.wiFiIPAddress }
        set { OverlayStateRelay.shared.wiFiIPAddress = newValue }
    }
    var wiFiRouterIP: String? {
        get { OverlayStateRelay.shared.wiFiRouterIP }
        set { OverlayStateRelay.shared.wiFiRouterIP = newValue }
    }
    var wiFiTxRate: Double? {
        get { OverlayStateRelay.shared.wiFiTxRate }
        set { OverlayStateRelay.shared.wiFiTxRate = newValue }
    }
    var wiFiChannel: String? {
        get { OverlayStateRelay.shared.wiFiChannel }
        set { OverlayStateRelay.shared.wiFiChannel = newValue }
    }
    var wiFiRSSI: Int? {
        get { OverlayStateRelay.shared.wiFiRSSI }
        set { OverlayStateRelay.shared.wiFiRSSI = newValue }
    }
    var wiFiDetailsFetched: Bool {
        get { OverlayStateRelay.shared.wiFiDetailsFetched }
        set { OverlayStateRelay.shared.wiFiDetailsFetched = newValue }
    }
    var bluetoothEventId: UUID {
        get { OverlayStateRelay.shared.bluetoothEventId }
        set { OverlayStateRelay.shared.bluetoothEventId = newValue }
    }
    var bluetoothTimer: Timer?
    private var bluetoothObserver: BluetoothObserver?
    private var lastBluetoothEventTime: Date = Date.distantPast
    
    // Multimedia
    @Published var enableMediaNotification: Bool = UserDefaults.standard.object(forKey: "enableMediaNotification") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enableMediaNotification, forKey: "enableMediaNotification")
            if !enableMediaNotification {
                withAnimation { self.showMediaIndicator = false }
                self.notifyOverlayStateChanged()
            }
        }
    }
    var showMediaIndicator: Bool {
        get { OverlayStateRelay.shared.showMediaIndicator }
        set { OverlayStateRelay.shared.showMediaIndicator = newValue }
    }
    var mediaTitle: String {
        get { OverlayStateRelay.shared.mediaTitle }
        set { OverlayStateRelay.shared.mediaTitle = newValue }
    }
    var mediaArtist: String {
        get { OverlayStateRelay.shared.mediaArtist }
        set { OverlayStateRelay.shared.mediaArtist = newValue }
    }
    var mediaDuration: Double {
        get { OverlayStateRelay.shared.mediaDuration }
        set { OverlayStateRelay.shared.mediaDuration = newValue }
    }
    var mediaElapsedTime: Double {
        get { OverlayStateRelay.shared.mediaElapsedTime }
        set { OverlayStateRelay.shared.mediaElapsedTime = newValue }
    }
    var mediaIsPlaying: Bool {
        get { OverlayStateRelay.shared.mediaIsPlaying }
        set { OverlayStateRelay.shared.mediaIsPlaying = newValue }
    }
    var mediaAction: String {
        get { OverlayStateRelay.shared.mediaAction }
        set { OverlayStateRelay.shared.mediaAction = newValue }
    }
    var mediaBundleId: String {
        get { OverlayStateRelay.shared.mediaBundleId }
        set { OverlayStateRelay.shared.mediaBundleId = newValue }
    }
    var mediaAlbum: String {
        get { OverlayStateRelay.shared.mediaAlbum }
        set { OverlayStateRelay.shared.mediaAlbum = newValue }
    }    
    @AppStorage("notifyMediaStart") var notifyMediaStart: Bool = true

    @AppStorage("soundMediaStart") var soundMediaStart: String = "None"
    @AppStorage("notifyMediaPause") var notifyMediaPause: Bool = true

    @AppStorage("soundMediaPause") var soundMediaPause: String = "None"
    @AppStorage("notifyMediaResume") var notifyMediaResume: Bool = true

    @AppStorage("soundMediaResume") var soundMediaResume: String = "None"
    @AppStorage("notifyMediaEnd") var notifyMediaEnd: Bool = true

    @AppStorage("soundMediaEnd") var soundMediaEnd: String = "None"
    
    var mediaEventId: UUID {
        get { OverlayStateRelay.shared.mediaEventId }
        set { OverlayStateRelay.shared.mediaEventId = newValue }
    }
    private var mediaTimer: Timer?
    private var mediaHideTimer: Timer?
    var mediaObserver: MediaObserver?
    
    // Theme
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
    var showThemeIndicator: Bool {
        get { OverlayStateRelay.shared.showThemeIndicator }
        set { OverlayStateRelay.shared.showThemeIndicator = newValue }
    }
    var isDarkMode: Bool {
        get { OverlayStateRelay.shared.isDarkMode }
        set { OverlayStateRelay.shared.isDarkMode = newValue }
    }
    var themeEventId: UUID {
        get { OverlayStateRelay.shared.themeEventId }
        set { OverlayStateRelay.shared.themeEventId = newValue }
    }
    var themeTimer: Timer?
    private var themeObserver: ThemeObserver?
    
    // Focus Mode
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
    var showFocusIndicator: Bool {
        get { OverlayStateRelay.shared.showFocusIndicator }
        set { OverlayStateRelay.shared.showFocusIndicator = newValue }
    }
    var isFocusModeActive: Bool {
        get { OverlayStateRelay.shared.isFocusModeActive }
        set { OverlayStateRelay.shared.isFocusModeActive = newValue }
    }
    var focusModeName: String {
        get { OverlayStateRelay.shared.focusModeName }
        set { OverlayStateRelay.shared.focusModeName = newValue }
    }
    var focusColorName: String {
        get { OverlayStateRelay.shared.focusColorName }
        set { OverlayStateRelay.shared.focusColorName = newValue }
    }
    var focusSymbol: String {
        get { OverlayStateRelay.shared.focusSymbol }
        set { OverlayStateRelay.shared.focusSymbol = newValue }
    }
    var isFocusReminder: Bool {
        get { OverlayStateRelay.shared.isFocusReminder }
        set { OverlayStateRelay.shared.isFocusReminder = newValue }
    }
    var isFocusSwitched: Bool {
        get { OverlayStateRelay.shared.isFocusSwitched }
        set { OverlayStateRelay.shared.isFocusSwitched = newValue }
    }
    var focusActiveDate: Date? {
        get { OverlayStateRelay.shared.focusActiveDate }
        set { OverlayStateRelay.shared.focusActiveDate = newValue }
    }
    struct ActiveFocusDetails: Equatable {
        var startDate: Date?
        var endDate: Date?
        var source: String?
        var device: String?
        var untilLocationLeft: Bool = false
        var endedAt: Date?
        var endedReason: String?
    }
    var focusEventId: UUID {
        get { OverlayStateRelay.shared.focusEventId }
        set { OverlayStateRelay.shared.focusEventId = newValue }
    }
    var activeFocusDetails: MediaKeyManager.ActiveFocusDetails? {
        get { OverlayStateRelay.shared.activeFocusDetails }
        set { OverlayStateRelay.shared.activeFocusDetails = newValue }
    }
    var lastEndedFocusDetails: MediaKeyManager.ActiveFocusDetails? {
        get { OverlayStateRelay.shared.lastEndedFocusDetails }
        set { OverlayStateRelay.shared.lastEndedFocusDetails = newValue }
    }
    var focusTimer: Timer?
    var focusObserver: FocusObserver?
    var micMuteObserver: MicMuteObserver?
    
    // Privacy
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
    var isMicMuteReminder: Bool {
        get { OverlayStateRelay.shared.isMicMuteReminder }
        set { OverlayStateRelay.shared.isMicMuteReminder = newValue }
    }
    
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
    
    var showMicIndicator: Bool {
        get { OverlayStateRelay.shared.showMicIndicator }
        set { OverlayStateRelay.shared.showMicIndicator = newValue }
    }
    var isMicExpanded: Bool {
        get { OverlayStateRelay.shared.isMicExpanded }
        set { OverlayStateRelay.shared.isMicExpanded = newValue }
    }
    var isMicActive: Bool {
        get { OverlayStateRelay.shared.isMicActive }
        set { OverlayStateRelay.shared.isMicActive = newValue }
    }
    var micMutedDate: Date? {
        get { OverlayStateRelay.shared.micMutedDate }
        set { OverlayStateRelay.shared.micMutedDate = newValue }
    }
    var activeMicName: String {
        get { OverlayStateRelay.shared.activeMicName }
        set { OverlayStateRelay.shared.activeMicName = newValue }
    }    
    var showLocationIndicator: Bool {
        get { OverlayStateRelay.shared.showLocationIndicator }
        set { OverlayStateRelay.shared.showLocationIndicator = newValue }
    }
    var isLocationExpanded: Bool {
        get { OverlayStateRelay.shared.isLocationExpanded }
        set { OverlayStateRelay.shared.isLocationExpanded = newValue }
    }
    var isLocationActive: Bool {
        get { OverlayStateRelay.shared.isLocationActive }
        set { OverlayStateRelay.shared.isLocationActive = newValue }
    }
    var locationEventId: UUID {
        get { OverlayStateRelay.shared.locationEventId }
        set { OverlayStateRelay.shared.locationEventId = newValue }
    }
    var activeLocationAppName: String {
        get { OverlayStateRelay.shared.activeLocationAppName }
        set { OverlayStateRelay.shared.activeLocationAppName = newValue }
    }
    
    var showAirPodsModeIndicator: Bool {
        get { OverlayStateRelay.shared.showAirPodsModeIndicator }
        set { OverlayStateRelay.shared.showAirPodsModeIndicator = newValue }
    }
    
    var airPodsModeValue: Int {
        get { OverlayStateRelay.shared.airPodsModeValue }
        set { OverlayStateRelay.shared.airPodsModeValue = newValue }
    }
    
    var airPodsModeEventId: UUID {
        get { OverlayStateRelay.shared.airPodsModeEventId }
        set { OverlayStateRelay.shared.airPodsModeEventId = newValue }
    }
    var locationTimer: Timer?
    var currentMicDeviceName: String {
        get { OverlayStateRelay.shared.currentMicDeviceName }
        set { OverlayStateRelay.shared.currentMicDeviceName = newValue }
    }
    var micEventId: UUID {
        get { OverlayStateRelay.shared.micEventId }
        set { OverlayStateRelay.shared.micEventId = newValue }
    }
    var isSwitchingMic: Bool {
        get { OverlayStateRelay.shared.isSwitchingMic }
        set { OverlayStateRelay.shared.isSwitchingMic = newValue }
    }
    var micTimer: Timer?
    var isMicTimerScheduledInstantly = false
    var lastMediaKeyTapTime: Date = Date.distantPast
    var lastSmartRoutingActionTime: Date = Date.distantPast
    private var eventMonitor: Any?
    var lastMicEventTime: Date = Date.distantPast
    var lastFocusTriggerTime: Date = Date.distantPast
    
    var showCameraIndicator: Bool {
        get { OverlayStateRelay.shared.showCameraIndicator }
        set { OverlayStateRelay.shared.showCameraIndicator = newValue }
    }
    var isCameraExpanded: Bool {
        get { OverlayStateRelay.shared.isCameraExpanded }
        set { OverlayStateRelay.shared.isCameraExpanded = newValue }
    }
    var isCameraActive: Bool {
        get { OverlayStateRelay.shared.isCameraActive }
        set { OverlayStateRelay.shared.isCameraActive = newValue }
    }
    var activeCameraName: String {
        get { OverlayStateRelay.shared.activeCameraName }
        set { OverlayStateRelay.shared.activeCameraName = newValue }
    }
    var activeCameraClientName: String {
        get { OverlayStateRelay.shared.activeCameraClientName }
        set { OverlayStateRelay.shared.activeCameraClientName = newValue }
    }
    var activeCameraClientBundleID: String {
        get { OverlayStateRelay.shared.activeCameraClientBundleID }
        set { OverlayStateRelay.shared.activeCameraClientBundleID = newValue }
    }
    var activeCameraClientPID: Int32? {
        get { OverlayStateRelay.shared.activeCameraClientPID }
        set { OverlayStateRelay.shared.activeCameraClientPID = newValue }
    }
    var cameraEventId: UUID {
        get { OverlayStateRelay.shared.cameraEventId }
        set { OverlayStateRelay.shared.cameraEventId = newValue }
    }
    var cameraTimer: Timer?
    var isCameraTimerScheduledInstantly = false
    
    var activeMicClientName: String {
        get { OverlayStateRelay.shared.activeMicClientName }
        set { OverlayStateRelay.shared.activeMicClientName = newValue }
    }
    var activeMicClientBundleID: String {
        get { OverlayStateRelay.shared.activeMicClientBundleID }
        set { OverlayStateRelay.shared.activeMicClientBundleID = newValue }
    }
    var activeMicClientPID: Int? {
        get { OverlayStateRelay.shared.activeMicClientPID }
        set { OverlayStateRelay.shared.activeMicClientPID = newValue }
    }
    private var avObserver: AVObserver?
    private var locationObserver: LocationObserver?
    var cameraClientObserver: CameraClientObserver?
    
    // Peripherals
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
    
    // Displays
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
    
    // Accessory Battery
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
    func forgetAccessory(name: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.accessoryBatteryHistory.removeAll { $0 == name || $0.hasPrefix("\(name) (") }
            self.bluetoothHistory.removeAll { $0 == name || $0.hasPrefix("\(name) (") }
            self.peripheralIcons.removeValue(forKey: name)
            self.accessorySettings.removeValue(forKey: name)
            self.accessoryBatteryBlocklist.removeAll { $0 == name }
            var details = self.bluetoothDetails
            details.removeValue(forKey: name)
            self.bluetoothDetails = details
        }
    }

    func airPodsSettings(for deviceName: String? = nil) -> AccessoryDeviceSettings {
        let name = deviceName ?? OverlayStateRelay.shared.airpodsDeviceName
        if !name.isEmpty, let exact = accessorySettings[name] {
            return exact
        }
        if !name.isEmpty, let match = accessorySettings.first(where: { $0.key.compare(name, options: .caseInsensitive) == .orderedSame }) {
            return match.value
        }
        if !name.isEmpty, let match = accessorySettings.first(where: { 
            let k = $0.key.lowercased()
            let n = name.lowercased()
            return (k.contains(n) || n.contains(k)) && (k.contains("airpod") || k.contains("beats") || n.contains("airpod") || n.contains("beats"))
        }) {
            return match.value
        }
        if let match = accessorySettings.first(where: { $0.key.lowercased().contains("airpod") }) {
            return match.value
        }
        return AccessoryDeviceSettings()
    }

    

    
    var showAirpodsGroupBatteryIndicator: Bool {
        get { OverlayStateRelay.shared.showAirpodsGroupBatteryIndicator }
        set { OverlayStateRelay.shared.showAirpodsGroupBatteryIndicator = newValue }
    }
    var airpodsGroupBatteryEventId: UUID {
        get { OverlayStateRelay.shared.airpodsGroupBatteryEventId }
        set { OverlayStateRelay.shared.airpodsGroupBatteryEventId = newValue }
    }

    var showAccessoryBatteryIndicator: Bool {
        get { OverlayStateRelay.shared.showAccessoryBatteryIndicator }
        set { OverlayStateRelay.shared.showAccessoryBatteryIndicator = newValue }
    }
    var accessoryBatteryDeviceName: String {
        get { OverlayStateRelay.shared.accessoryBatteryDeviceName }
        set { OverlayStateRelay.shared.accessoryBatteryDeviceName = newValue }
    }
    var accessoryBatteryPercentage: Int {
        get { OverlayStateRelay.shared.accessoryBatteryPercentage }
        set { OverlayStateRelay.shared.accessoryBatteryPercentage = newValue }
    }
    var accessoryBatteryIsPluggedIn: Bool {
        get { OverlayStateRelay.shared.accessoryBatteryIsPluggedIn }
        set { OverlayStateRelay.shared.accessoryBatteryIsPluggedIn = newValue }
    }
    var accessoryBatteryIsWarning: Bool {
        get { OverlayStateRelay.shared.accessoryBatteryIsWarning }
        set { OverlayStateRelay.shared.accessoryBatteryIsWarning = newValue }
    }
    var accessoryBatteryEventId: UUID {
        get { OverlayStateRelay.shared.accessoryBatteryEventId }
        set { OverlayStateRelay.shared.accessoryBatteryEventId = newValue }
    }
    var accessoryBatteryLevels: [String: Int] {
        get { OverlayStateRelay.shared.accessoryBatteryLevels }
        set { OverlayStateRelay.shared.accessoryBatteryLevels = newValue }
    }
    var accessoryBatteryCharging: [String: Bool] {
        get { OverlayStateRelay.shared.accessoryBatteryCharging }
        set { OverlayStateRelay.shared.accessoryBatteryCharging = newValue }
    }
    var accessoryConnectionIsConnected: Bool {
        get { OverlayStateRelay.shared.accessoryConnectionIsConnected }
        set { OverlayStateRelay.shared.accessoryConnectionIsConnected = newValue }
    }
    var accessoryIsConnectionEvent: Bool {
        get { OverlayStateRelay.shared.accessoryIsConnectionEvent }
        set { OverlayStateRelay.shared.accessoryIsConnectionEvent = newValue }
    }
    var bluetoothDetails: [String: [String: String]] {
        get { OverlayStateRelay.shared.bluetoothDetails }
        set { OverlayStateRelay.shared.bluetoothDetails = newValue }
    }
    var accessoryBatteryTimer: Timer?
    var btPoller: BluetoothBatteryPoller?
    
    var showPeripheralIndicator: Bool {
        get { OverlayStateRelay.shared.showPeripheralIndicator }
        set { OverlayStateRelay.shared.showPeripheralIndicator = newValue }
    }
    var peripheralDeviceName: String {
        get { OverlayStateRelay.shared.peripheralDeviceName }
        set { OverlayStateRelay.shared.peripheralDeviceName = newValue }
    }
    var peripheralDeviceType: String {
        get { OverlayStateRelay.shared.peripheralDeviceType }
        set { OverlayStateRelay.shared.peripheralDeviceType = newValue }
    }
    var peripheralDeviceIcon: String {
        get { OverlayStateRelay.shared.peripheralDeviceIcon }
        set { OverlayStateRelay.shared.peripheralDeviceIcon = newValue }
    }
    var peripheralIsConnected: Bool {
        get { OverlayStateRelay.shared.peripheralIsConnected }
        set { OverlayStateRelay.shared.peripheralIsConnected = newValue }
    }
    var peripheralEventId: UUID {
        get { OverlayStateRelay.shared.peripheralEventId }
        set { OverlayStateRelay.shared.peripheralEventId = newValue }
    }    
    var lastBluetoothEventTimeByDevice: [String: Date] = [:]
    var bluetoothConnectionStateByDevice: [String: Bool] = [:]
    
    var peripheralTimer: Timer?
    private var peripheralObserver: PeripheralObserver?
    private var displayObserver: DisplayObserver?
    var airPodsModeObserver: AirPodsModeObserver?
    var currentPlayingSound: NSSound?
    private var soundCache: [String: NSSound] = [:]
    
    func playNotificationSound(named soundName: String) {
        if soundName == "None" || soundName.isEmpty { return }
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            var sound: NSSound?
            
            DispatchQueue.main.sync {
                sound = self.soundCache[soundName]
            }
            
            if sound == nil {
                if soundName == "Default" {
                    let soundFile = "/System/Library/LoginPlugins/BezelServices.loginPlugin/Contents/Resources/volume.aiff"
                    if FileManager.default.fileExists(atPath: soundFile) {
                        sound = NSSound(contentsOfFile: soundFile, byReference: true)
                    } else {
                        sound = NSSound(named: "Pop")
                    }
                } else if soundName == "Power Chime" {
                    let soundFile = "/System/Library/CoreServices/PowerChime.app/Contents/Resources/connect_power.aif"
                    if FileManager.default.fileExists(atPath: soundFile) {
                        sound = NSSound(contentsOfFile: soundFile, byReference: true)
                    } else {
                        sound = NSSound(named: "Pop")
                    }
                } else {
                    sound = NSSound(named: soundName)
                }
                
                if let newSound = sound {
                    DispatchQueue.main.async {
                        self.soundCache[soundName] = newSound
                    }
                }
            }
            
            if let sound = sound {
                if sound.isPlaying {
                    sound.stop()
                    sound.currentTime = 0
                }
                DispatchQueue.main.async {
                    self.currentPlayingSound = sound
                }
                
                // We use AudioServicesPlaySystemSound instead of NSSound.play()
                // because NSSound steals the "Now Playing" media key focus on macOS,
                // which completely breaks the user's ability to pause Spotify/Music from AirPods!
                if let url = sound.value(forKey: "url") as? URL {
                    var soundID: SystemSoundID = 0
                    let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
                    if status == kAudioServicesNoError {
                        AudioServicesPlaySystemSoundWithCompletion(soundID) {
                            AudioServicesDisposeSystemSoundID(soundID)
                        }
                    } else {
                        sound.play()
                    }
                } else {
                    sound.play()
                }
            }
        }
    }

    func dismissCollidingIndicators(newPosition: String, source: String) {
    }


    
    
    


    func startMicSwitchingBuffer() {
        isSwitchingMic = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            self.isSwitchingMic = false
        }
    }

        
    func finalizeMicIndicator(appName: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if !self.enablePrivacy || !self.isMicActive { return }
            if !self.notifyOnMicOn { return }
            
            if !appName.isEmpty {
                if !self.micHistory.contains(appName) {
                    self.micHistory.append(appName)
                }
                if self.micBlocklist.contains(appName) {
                    self.cancelOverlayHide(for: "mic")
                    self.showMicIndicator = false
                    return
                }
            }
            
            self.cancelOverlayHide(for: "mic")
            self.micEventId = UUID()
            self.showMicIndicator = true
            self.overlayTriggerTimes["mic"] = Date()
            self.notifyOverlayStateChanged()
            let micAllow = UserDefaults.standard.object(forKey: "micAllowExpansion") as? Bool ?? true
            if !micAllow { self.isMicExpanded = false }
            self.playNotificationSound(named: self.soundOnMicOn)
            
            if !self.isOverlayHoveredOrExpanded("mic") {
                self.scheduleOverlayHide(for: "mic")
            }
            self.isMicTimerScheduledInstantly = false
        }
    }
    

    
        
    func finalizeCameraIndicator(appName: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if !self.enablePrivacy || !self.isCameraActive { return }
            if !self.notifyOnCameraOn { return }
            
            if !appName.isEmpty {
                if !self.cameraHistory.contains(appName) {
                    self.cameraHistory.append(appName)
                }
                if self.cameraBlocklist.contains(appName) {
                    self.cancelOverlayHide(for: "camera")
                    self.showCameraIndicator = false
                    return
                }
            }
            
            self.cancelOverlayHide(for: "camera")
            self.cameraEventId = UUID()
            self.showCameraIndicator = true
            self.overlayTriggerTimes["camera"] = Date()
            self.notifyOverlayStateChanged()
            let camAllow = UserDefaults.standard.object(forKey: "cameraAllowExpansion") as? Bool ?? true
            if !camAllow { self.isCameraExpanded = false }
            self.playNotificationSound(named: self.soundOnCameraOn)
            
            if !self.isOverlayHoveredOrExpanded("camera") {
                self.scheduleOverlayHide(for: "camera")
            }
            self.isCameraTimerScheduledInstantly = false
        }
    }
    

    

    
    var batteryTimer: Timer?
    var batteryTransitionWorkItem: DispatchWorkItem?
    var focusTransitionWorkItem: DispatchWorkItem?
    var isTestingBattery = false
    private var testOriginalPercentage = 0
    private var testOriginalPluggedIn = false
    
    var canShowLastOverlay: Bool {
        get {
            if Thread.isMainThread {
                let hasActive = VisorProWindowManager.shared.isAnyOverlayVisible
                let hasHistory = !self.overlayTriggerTimes.isEmpty
                return !hasActive && hasHistory
            } else {
                return OverlayStateRelay.shared.canShowLastOverlay
            }
        }
        set {
            OverlayStateRelay.shared.canShowLastOverlay = newValue
        }
    }
    @Published var lastOverlayShortcutString: String = UserDefaults.standard.string(forKey: "lastOverlayShortcut") ?? "" { didSet { UserDefaults.standard.set(lastOverlayShortcutString, forKey: "lastOverlayShortcut") } }
    @Published var isRecordingLastOverlayShortcut: Bool = false

    
    
    func updateCanShowLastOverlay() {
        if Thread.isMainThread {
            let hasActive = VisorProWindowManager.shared.isAnyOverlayVisible
            let hasHistory = !self.overlayTriggerTimes.isEmpty
            let newValue = !hasActive && hasHistory
            if OverlayStateRelay.shared.canShowLastOverlay != newValue {
                OverlayStateRelay.shared.canShowLastOverlay = newValue
            }
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                let hasActive = VisorProWindowManager.shared.isAnyOverlayVisible
                let hasHistory = !self.overlayTriggerTimes.isEmpty
                let newValue = !hasActive && hasHistory
                if OverlayStateRelay.shared.canShowLastOverlay != newValue {
                    OverlayStateRelay.shared.canShowLastOverlay = newValue
                }
            }
        }
    }

    /// Posts a targeted notification that only VisorProWindowManager listens to.
    /// This replaces the overly-broad objectWillChange.sink pattern.
    func notifyOverlayStateChanged() {
        NotificationCenter.default.post(name: .visorProOverlayStateChanged, object: nil)
        if Thread.isMainThread {
            self.updateCanShowLastOverlay()
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.updateCanShowLastOverlay()
            }
        }
    }
    
    
    @MainActor
    func forceHide(overlayId: String) {
        if overlayId.hasPrefix("copy") && OverlayStateRelay.shared.isClipboardCycling {
            return
        }
        OverlayStateRelay.shared.actualHoveredTypes.remove(overlayId)
        OverlayStateRelay.shared.globalHoveredTypes.remove(overlayId)
        for type in OverlayStateRelay.shared.actualHoveredTypes where overlayId.hasPrefix(type) {
            OverlayStateRelay.shared.actualHoveredTypes.remove(type)
        }
        for type in OverlayStateRelay.shared.globalHoveredTypes where overlayId.hasPrefix(type) {
            OverlayStateRelay.shared.globalHoveredTypes.remove(type)
        }
        withAnimation(.easeInOut(duration: 0.25)) {
            if overlayId == "volume" { showVolumeIndicator = false }
            else if overlayId == "brightness" { showBrightnessIndicator = false }
            else if overlayId == "keyboardBrightness" { showKeyboardBrightnessIndicator = false }
            else if overlayId.hasPrefix("battery") { showChargingStatus = false; showLowBatteryWarning = false; showUnpluggedStatus = false }
            else if overlayId.hasPrefix("copy") { showCopyIndicator = false }
            else if overlayId.hasPrefix("capsLock") { showCapsLockIndicator = false }
            else if overlayId.hasPrefix("bluetooth") { activeBluetoothNotifications.removeAll(where: { "bluetooth_\($0.id)" == overlayId }) }
            else if overlayId == "airpodsMode" { showAirPodsModeIndicator = false }
            else if overlayId == "language" { showLanguageIndicator = false }
            else if overlayId == "media" { showMediaIndicator = false }
            else if overlayId == "theme" { showThemeIndicator = false }
            else if overlayId == "focus" {
                showFocusIndicator = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                    guard let self = self, !self.showFocusIndicator else { return }
                    self.isFocusReminder = false
                    self.isFocusSwitched = false
                }
            }
            else if overlayId == "mic" { showMicIndicator = false; isMicMuteReminder = false; isMicExpanded = false }
            else if overlayId == "camera" { showCameraIndicator = false; isCameraExpanded = false }
            else if overlayId == "location" { showLocationIndicator = false; isLocationActive = false; isLocationExpanded = false }
            else if overlayId == "wifi" { showWiFiIndicator = false }
            else if overlayId == "date" { showDateIndicator = false }
            else if overlayId.hasPrefix("peripheral") { activePeripheralNotifications.removeAll(where: { "peripheral_\($0.id)" == overlayId }) }
            else if overlayId.hasPrefix("display") { activeDisplayNotifications.removeAll(where: { "display_\($0.id)" == overlayId }) }
            else if overlayId.hasPrefix("ram") { showRamIndicator = false }
            else if overlayId.hasPrefix("cpu") { showCpuIndicator = false }
            else if overlayId.hasPrefix("trash") { showTrashIndicator = false }
            else if overlayId == "fileDeleted" { showFileDeletedIndicator = false }

            else if overlayId.hasPrefix("accessoryBattery") { showAccessoryBatteryIndicator = false }
            else if overlayId.hasPrefix("airpodsGroupBattery") { 
                showAirpodsGroupBatteryIndicator = false
                AirPodsBatteryManager.shared.handleOverlayDismissed()
            }
            else if overlayId == "smartRouting" { OverlayStateRelay.shared.showSmartRoutingIndicator = false }
            else if overlayId == "survey" {
                OverlayStateRelay.shared.showSurveyIndicator = false
                // Note: surveyShowThankYou is intentionally NOT reset here —
                // resetting it causes a flash of the full question view during
                // the panel exit animation. It gets cleared in showSurvey() instead.
            }
        }
        notifyOverlayStateChanged()
    }
    
    /// Hides the overlay without any animation — used after the SwiftUI dismiss
    /// animation has already completed inside UniversalOverlayView, so the
    /// window manager can remove the panel instantly without a conflicting exit animation.
    func silentHide(overlayId: String) {
        if overlayId == "volume" { showVolumeIndicator = false }
        else if overlayId == "brightness" { showBrightnessIndicator = false }
        else if overlayId == "keyboardBrightness" { showKeyboardBrightnessIndicator = false }
        else if overlayId.hasPrefix("battery") { showChargingStatus = false; showLowBatteryWarning = false; showUnpluggedStatus = false }
        else if overlayId.hasPrefix("copy") { showCopyIndicator = false }
        else if overlayId.hasPrefix("capsLock") { showCapsLockIndicator = false }
        else if overlayId.hasPrefix("bluetooth") { activeBluetoothNotifications.removeAll(where: { "bluetooth_\($0.id)" == overlayId }) }
        else if overlayId == "airpodsMode" { showAirPodsModeIndicator = false }
        else if overlayId == "language" { showLanguageIndicator = false }
        else if overlayId == "media" { showMediaIndicator = false }
        else if overlayId == "theme" { showThemeIndicator = false }
        else if overlayId == "focus" {
            showFocusIndicator = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                guard let self = self, !self.showFocusIndicator else { return }
                self.isFocusReminder = false
                self.isFocusSwitched = false
            }
        }
        else if overlayId == "mic" { showMicIndicator = false; isMicMuteReminder = false; isMicExpanded = false }
        else if overlayId == "camera" { showCameraIndicator = false; isCameraExpanded = false }
        else if overlayId == "location" { showLocationIndicator = false; isLocationActive = false; isLocationExpanded = false }
        else if overlayId == "wifi" { showWiFiIndicator = false }
        else if overlayId == "date" { showDateIndicator = false }
        else if overlayId.hasPrefix("peripheral") { activePeripheralNotifications.removeAll(where: { "peripheral_\($0.id)" == overlayId }) }
        else if overlayId.hasPrefix("display") { activeDisplayNotifications.removeAll(where: { "display_\($0.id)" == overlayId }) }
        else if overlayId.hasPrefix("ram") { showRamIndicator = false }
        else if overlayId.hasPrefix("cpu") { showCpuIndicator = false }
        else if overlayId.hasPrefix("trash") { showTrashIndicator = false }
        else if overlayId == "fileDeleted" { showFileDeletedIndicator = false }
        else if overlayId.hasPrefix("accessoryBattery") { showAccessoryBatteryIndicator = false }
        else if overlayId.hasPrefix("airpodsGroupBattery") { 
            showAirpodsGroupBatteryIndicator = false
            AirPodsBatteryManager.shared.handleOverlayDismissed()
        }
        else if overlayId == "smartRouting" { OverlayStateRelay.shared.showSmartRoutingIndicator = false }
        notifyOverlayStateChanged()
    }
    
    func hideBatteryOverlay() {
        DispatchQueue.main.async {
            self.batteryTransitionWorkItem?.cancel()
            self.batteryTransitionWorkItem = nil
            self.forceHide(overlayId: "battery")
            if self.isTestingBattery {
                // Delay testing state reset until after the exit animation finishes
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    self.isBatteryInitialized = false
                    self.currentBatteryPercentage = self.testOriginalPercentage
                    self.isPluggedIn = self.testOriginalPluggedIn
                    self.isBatteryInitialized = true
                    self.isTestingBattery = false
                }
            }
        }
    }

    
    func showPeripheralOverlay(id: String? = nil, deviceName: String, type: String, typeIcon: String, isConnected: Bool, details: [String: String]? = nil) {
        let notifId = id ?? deviceName
        
        let isAccessory = self.isBluetoothAccessory(deviceName) || deviceName.lowercased().contains("airpods")
        if isAccessory {
            self.peripheralHistory.removeAll { $0 == deviceName }
        } else if !self.peripheralHistory.contains(deviceName) {
            self.peripheralHistory.append(deviceName)
        }
        
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }
        if !self.enablePeripheral { return }
        
        if isConnected && !self.notifyOnPeripheralConnect { return }
        if !isConnected && !self.notifyOnPeripheralDisconnect { return }
        if self.peripheralIcons[deviceName] != typeIcon {
            self.peripheralIcons[deviceName] = typeIcon
        }
        if self.peripheralBlocklist.contains(deviceName) { return }
        self.playNotificationSound(named: isConnected ? self.soundOnPeripheralConnect : self.soundOnPeripheralDisconnect)
        
        let pos = self.getOverlayPosition(for: "peripheralOverlayPosition")
        self.dismissCollidingIndicators(newPosition: pos, source: "peripheral")
        
        let newNotif = DeviceNotification(id: notifId, deviceName: deviceName, type: type, icon: typeIcon, isConnected: isConnected, timestamp: Date(), details: details)
        
        withAnimation(.easeInOut(duration: 0.15)) {
            if let idx = self.activePeripheralNotifications.firstIndex(where: { $0.id == notifId }) {
                self.activePeripheralNotifications[idx] = newNotif
            } else {
                self.activePeripheralNotifications.append(newNotif); OverlayStateRelay.shared.notificationHistory["peripheral_\(newNotif.id)"] = newNotif
                self.notifyOverlayStateChanged()
            }
            self.enforceNotificationLimit()
        }
        
        let timerKey = "peripheral_\(notifId)"
        self.overlayTriggerTimes[timerKey] = Date()
        self.scheduleOverlayHide(for: timerKey)
    }
    
    func triggerDisplayIndicator(id: String, deviceName: String, type: String, typeIcon: String, isConnected: Bool, isModeChange: Bool = false, details: [String: String]? = nil) {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if !self.enableDisplay { return }
            if isModeChange {
                if !self.notifyOnDisplayModeChange { return }
            } else {
                if isConnected && !self.notifyOnDisplayConnect { return }
                if !isConnected && !self.notifyOnDisplayDisconnect { return }
            }
            
            let sound = isModeChange ? self.soundOnDisplayModeChange : (isConnected ? self.soundOnDisplayConnect : self.soundOnDisplayDisconnect)
            if sound != "None" {
                self.playNotificationSound(named: sound)
                self.playNotificationSound(named: sound)
            }
            
            let pos = self.getOverlayPosition(for: "displayOverlayPosition")
            self.dismissCollidingIndicators(newPosition: pos, source: "display")
            
            let newNotif = DeviceNotification(
                id: id,
                deviceName: deviceName,
                type: type,
                icon: typeIcon,
                isConnected: isConnected,
                timestamp: Date(),
                isModeChange: isModeChange,
                details: details
            )
            
            withAnimation(.easeInOut(duration: 0.2)) {
                if let idx = self.activeDisplayNotifications.firstIndex(where: { $0.id == id }) {
                    self.activeDisplayNotifications[idx] = newNotif
                } else if !self.activeDisplayNotifications.isEmpty {
                    let oldId = self.activeDisplayNotifications[0].id
                    self.notificationTimers["display_\(oldId)"]?.invalidate()
                    self.activeDisplayNotifications[0] = newNotif
                } else {
                    self.activeDisplayNotifications.append(newNotif); OverlayStateRelay.shared.notificationHistory["display_\(newNotif.id)"] = newNotif
                    self.notifyOverlayStateChanged()
                }
            }
            
            let timerKey = "display_\(id)"
            self.overlayTriggerTimes[timerKey] = Date()
            self.scheduleOverlayHide(for: timerKey)
        }
    }
    
    func getMountPoint(for notification: DeviceNotification) -> URL? {
        let keys: [URLResourceKey] = [.volumeIsInternalKey, .volumeTotalCapacityKey]
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: []) ?? []
        let bsdName = notification.details?["BSD Name"]
        let productName = notification.details?["Product"]?.lowercased() ?? ""
        let deviceName = notification.deviceName.lowercased()
        
        var matchingUrls: [URL] = []
        
        for url in urls {
            guard url.path.hasPrefix("/Volumes/") else { continue }
            if let session = DASessionCreate(kCFAllocatorDefault),
               let disk = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, url as CFURL) {
                
                var matched = false
                
                // 1. Try strict BSD match if available and valid
                if let bsdCStr = DADiskGetBSDName(disk) {
                    let volBsd = String(cString: bsdCStr)
                    if let b = bsdName, b.hasPrefix("disk"), (volBsd == b || volBsd.hasPrefix(b + "s")) {
                        matched = true
                    }
                }
                
                // 2. Try matching the hardware product name via DiskArbitration
                if !matched, let desc = DADiskCopyDescription(disk) as? [String: Any] {
                    let model = (desc[kDADiskDescriptionDeviceModelKey as String] as? String ?? "").lowercased()
                    let vendor = (desc[kDADiskDescriptionDeviceVendorKey as String] as? String ?? "").lowercased()
                    let combined = "\(vendor) \(model)"
                    
                    if !productName.isEmpty && (combined.contains(productName) || productName.contains(model)) {
                        matched = true
                    } else if !deviceName.isEmpty && deviceName != "usb device" && deviceName != "mass storage" {
                        if combined.contains(deviceName) || deviceName.contains(model) {
                            matched = true
                        }
                    }
                }
                
                // 3. Try matching the volume name itself as a fallback
                if !matched {
                    let pathLower = url.lastPathComponent.lowercased()
                    if !productName.isEmpty && (pathLower.contains(productName) || productName.contains(pathLower)) {
                        matched = true
                    } else if !deviceName.isEmpty && deviceName != "usb device" && deviceName != "mass storage" {
                        if pathLower.contains(deviceName) || deviceName.contains(pathLower) {
                            matched = true
                        }
                    }
                }
                
                if matched {
                    matchingUrls.append(url)
                }
            }
        }
        
        // If multiple partitions matched (e.g. HDD with System Reserved + Data), pick the largest one!
        if matchingUrls.count > 1 {
            return matchingUrls.max { u1, u2 in
                let c1 = (try? u1.resourceValues(forKeys: [.volumeTotalCapacityKey]))?.volumeTotalCapacity ?? 0
                let c2 = (try? u2.resourceValues(forKeys: [.volumeTotalCapacityKey]))?.volumeTotalCapacity ?? 0
                return c1 < c2
            }
        }
        
        return matchingUrls.first
    }
    

    
    func getDeviceNode(for volume: String) -> String? {
        let task = Process()
        task.launchPath = "/usr/sbin/diskutil"
        task.arguments = ["info", "-plist", volume]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
           let deviceNode = plist["DeviceNode"] as? String {
            return deviceNode
        }
        return nil
    }
    
    
    

    
    func updateAccessoryState(deviceName: String, percentage: Int?, isPluggedIn: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let pct = percentage {
                self.accessoryBatteryLevels[deviceName] = pct
            }
            self.accessoryBatteryCharging[deviceName] = isPluggedIn
            if !self.accessoryBatteryHistory.contains(deviceName) {
                self.accessoryBatteryHistory.append(deviceName)
            }
        }
    }
    
    func updateBluetoothDetails(deviceName: String, details: [String: String]) {
        DispatchQueue.main.async { [weak self] in
            self?.bluetoothDetails[deviceName] = details
        }
    }
    
    static func fallbackIcon(for name: String) -> String {
        let lower = name.lowercased()
        if lower.hasSuffix("(left)") { return "airpodpro.left" }
        if lower.hasSuffix("(right)") { return "airpodpro.right" }
        if lower.hasSuffix("(case)") { return "airpodspro.chargingcase.wireless.fill" }
        if lower.contains("mouse") || lower.contains("mysz") { return "magicmouse.fill" }
        if lower.contains("keyboard") || lower.contains("klawiatura") { return "keyboard.fill" }
        if lower.contains("trackpad") { return "magicmouse.fill" }
        if lower.contains("airpod") { return "airpods" }
        if lower.contains("iphone") { return "iphone" }
        if lower.contains("ipad") { return "ipad" }
        if lower.contains("mac") { return "macbook" }
        if lower.contains("watch") { return "applewatch" }
        if lower.contains("headphone") || lower.contains("headset") || lower.contains("buds") || lower.contains("ear") { return "headphones" }
        if lower.contains("speaker") { return "speaker.wave.2" }
        if lower.contains("controller") || lower.contains("pad") || lower.contains("xbox") || lower.contains("dualsense") || lower.contains("dualshock") { return "gamecontroller.fill" }
        if lower.contains("mx master") || lower.contains("logi ") || lower.contains("razer ") || lower.contains("mouse") || lower.contains("mysz") { return "magicmouse.fill" }
        return "headphones"
    }
    
    func isBluetoothAccessory(_ name: String) -> Bool {
        if self.accessoryBatteryHistory.contains(where: { $0 == name || $0.hasPrefix("\(name) (") || name.hasPrefix("\($0) (") }) {
            return true
        }
        // Fallback heuristics for devices that might be disconnected
        let lower = name.lowercased()
        if lower.contains("airpod") || lower.contains("headphone") || lower.contains("ear") { return true }
        if lower.contains("iphone") || lower.contains("ipad") || lower.contains("ipod") || lower.contains("mac") || lower.contains("apple mobile device") { return false }
        
        // Default to bluetooth if unsure (most accessories are BT)
        return true
    }

    
    func disconnectBluetoothDevice(macAddress: String, deviceName: String? = nil) {
        DispatchQueue.global(qos: .userInitiated).async {
            let macWithDashes = macAddress.replacingOccurrences(of: ":", with: "-").uppercased()
            let macWithColons = macAddress.replacingOccurrences(of: "-", with: ":").uppercased()
            
            if let device = IOBluetoothDevice(addressString: macWithDashes), device.isConnected() {
                _ = device.closeConnection()
                return
            }
            
            guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return }
            for device in devices {
                if device.isConnected() {
                    let devAddrDashes = device.addressString.uppercased()
                    let devAddrColons = devAddrDashes.replacingOccurrences(of: "-", with: ":")
                    
                    if devAddrDashes == macWithDashes || devAddrColons == macWithColons || device.name == macAddress || device.nameOrAddress == macAddress {
                        _ = device.closeConnection()
                        return
                    }
                    if let providedName = deviceName, device.name == providedName || device.nameOrAddress == providedName {
                        _ = device.closeConnection()
                        return
                    }
                    if macAddress == "AIRPODS_CONNECTION" && (device.name?.lowercased().contains("airpods") == true || device.nameOrAddress.lowercased().contains("airpods")) {
                        _ = device.closeConnection()
                        return
                    }
                }
            }
        }
    }

    

    func keyCode(for character: String) -> CGKeyCode {
        switch character.lowercased() {
        case "a": return 0; case "s": return 1; case "d": return 2; case "f": return 3
        case "h": return 4; case "g": return 5; case "z": return 6; case "x": return 7
        case "c": return 8; case "v": return 9; case "b": return 11; case "q": return 12
        case "w": return 13; case "e": return 14; case "r": return 15; case "y": return 16
        case "t": return 17; case "1": return 18; case "2": return 19; case "3": return 20
        case "4": return 21; case "6": return 22; case "5": return 23; case "=": return 24
        case "9": return 25; case "7": return 26; case "-": return 27; case "8": return 28
        case "0": return 29; case "]": return 30; case "o": return 31; case "u": return 32
        case "[": return 33; case "i": return 34; case "p": return 35; case "l": return 37
        case "j": return 38; case "'": return 39; case "k": return 40; case ";": return 41
        case "\\": return 42; case ",": return 43; case "/": return 44; case "n": return 45
        case "m": return 46; case ".": return 47
        default: return 9
        }
    }
    
    func cgFlags(from modifiers: NSEvent.ModifierFlags) -> CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        return flags
    }


    
    var wiFiTimer: Timer?
    var dateEventId: UUID {
        get { OverlayStateRelay.shared.dateEventId }
        set { OverlayStateRelay.shared.dateEventId = newValue }
    }
    var wiFiEventId: UUID {
        get { OverlayStateRelay.shared.wiFiEventId }
        set { OverlayStateRelay.shared.wiFiEventId = newValue }
    }    
    func disconnectWiFi() {
        DispatchQueue.global(qos: .userInitiated).async {
            if let interface = CWWiFiClient.shared().interface() {
                interface.disassociate()
            }
        }
    }
    
    func openNetworkSettings() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Network.prefPane"))
    }
    
    func openBluetoothSettings() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Bluetooth.prefPane"))
    }
    
    func updateMediaInfo(title: String, artist: String, album: String, duration: Double, elapsedTime: Double, isPlaying: Bool, mediaAction: String, bundleId: String, triggerNotification: Bool) {

        let isVisible = activePeripheralNotifications.contains { $0.id == "media" }
        if isVisible && !self.mediaBundleId.isEmpty && bundleId != "" && self.mediaBundleId != bundleId {
            return
        }

        if !triggerNotification && mediaTitle == title && mediaArtist == artist && mediaDuration == duration && mediaElapsedTime == elapsedTime && mediaIsPlaying == isPlaying && mediaAction == self.mediaAction {
            return
        }
        
        self.mediaTitle = title
        self.mediaArtist = artist
        self.mediaAlbum = album
        self.mediaDuration = duration
        self.mediaElapsedTime = elapsedTime
        self.mediaIsPlaying = isPlaying
        self.mediaBundleId = bundleId
        
        var finalTrigger = triggerNotification
        if !enableMediaNotification {
            finalTrigger = false
        } else if finalTrigger {
            if mediaAction == "start" && !notifyMediaStart { finalTrigger = false }
            if mediaAction == "pause" && !notifyMediaPause { finalTrigger = false }
            if mediaAction == "resume" && !notifyMediaResume { finalTrigger = false }
            if mediaAction == "end" && !notifyMediaEnd { finalTrigger = false }
        }
        
        if finalTrigger && enableMediaNotification {
            if mediaAction == "start" { playNotificationSound(named: soundMediaStart) }
            else if mediaAction == "pause" { playNotificationSound(named: soundMediaPause) }
            else if mediaAction == "resume" { playNotificationSound(named: soundMediaResume) }
            else if mediaAction == "end" { playNotificationSound(named: soundMediaEnd) }
        }
        
        let lastTrigger = self.overlayTriggerTimes["media"] ?? Date.distantPast
        let overlayIsActive = self.showMediaIndicator && Date().timeIntervalSince(lastTrigger) <= MediaKeyManager.notificationDuration

        let actionChanged = (self.mediaAction != mediaAction)
        if finalTrigger || !overlayIsActive || actionChanged {
            self.mediaAction = mediaAction
        }
        
        // Show overlay or reset hide timer when media notification is enabled
        // If the overlay is already active and the action changes (e.g. video resumed then paused quickly),
        // we update the action and reset the hide timer so the user has the full duration to see the new state.
        if (finalTrigger || (overlayIsActive && actionChanged)) && enableMediaNotification {
            withAnimation {
                self.showMediaIndicator = true
                self.overlayTriggerTimes["media"] = Date()
                self.mediaEventId = UUID()
                self.notifyOverlayStateChanged()
            }
            self.cancelOverlayHide(for: "media")
            if !self.globalHoveredTypes.contains("media") {
                self.scheduleOverlayHide(for: "media")
            }
        }
    }
    
    func isOverlayHoveredOrExpanded(_ overlayId: String) -> Bool {
        if OverlayStateRelay.shared.globalHoveredTypes.contains(overlayId) || OverlayStateRelay.shared.actualHoveredTypes.contains(overlayId) {
            return true
        }
        if overlayId.hasPrefix("copy") && OverlayStateRelay.shared.isClipboardCycling {
            return true
        }
        for type in OverlayStateRelay.shared.globalHoveredTypes where overlayId.hasPrefix(type) {
            return true
        }
        for type in OverlayStateRelay.shared.actualHoveredTypes where overlayId.hasPrefix(type) {
            return true
        }
        switch overlayId {
        case "mic": return isMicExpanded
        case "camera": return isCameraExpanded
        case "location": return isLocationExpanded
        case "copy": return OverlayStateRelay.shared.isClipboardCycling
        default: return false
        }
    }
    
    func scheduleOverlayHide(for overlayId: String, delay: TimeInterval = MediaKeyManager.notificationDuration) {
        cancelOverlayHide(for: overlayId)
        
        if overlayId.hasPrefix("copy") && OverlayStateRelay.shared.isClipboardCycling {
            return
        }
        
        let timer = Timer.scheduledTimerInCommonModes(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            guard !self.isOverlayHoveredOrExpanded(overlayId) else { return }
            self.forceHide(overlayId: overlayId)
        }
        overlayHideTimers[overlayId] = timer
    }
    
    func cancelOverlayHide(for overlayId: String) {
        overlayHideTimers[overlayId]?.invalidate()
        overlayHideTimers.removeValue(forKey: overlayId)
        
        notificationTimers[overlayId]?.invalidate()
        notificationTimers.removeValue(forKey: overlayId)
        
        // Also cancel legacy individual timers if applicable for backwards-compatibility
        switch overlayId {
        case "volume": volumeTimer?.invalidate(); volumeTimer = nil
        case "brightness": brightnessTimer?.invalidate(); brightnessTimer = nil
        case "keyboardBrightness": keyboardBrightnessTimer?.invalidate(); keyboardBrightnessTimer = nil
        case "battery", "battery_charging", "battery_warning", "battery_unplugged":
            chargingTimer?.invalidate(); chargingTimer = nil
            batteryTimer?.invalidate(); batteryTimer = nil
            batteryTransitionWorkItem?.cancel(); batteryTransitionWorkItem = nil
        case "copy": copyTimer?.invalidate(); copyTimer = nil
        case "capsLock": capsLockTimer?.invalidate(); capsLockTimer = nil
        case "language": languageTimer?.invalidate(); languageTimer = nil
        case "mic":
            micTimer?.invalidate(); micTimer = nil
            notificationTimers["mic"]?.invalidate(); notificationTimers.removeValue(forKey: "mic")
        case "camera":
            cameraTimer?.invalidate(); cameraTimer = nil
            notificationTimers["camera"]?.invalidate(); notificationTimers.removeValue(forKey: "camera")
        case "location":
            locationTimer?.invalidate(); locationTimer = nil
            notificationTimers["location"]?.invalidate(); notificationTimers.removeValue(forKey: "location")
        case "bluetooth": bluetoothTimer?.invalidate(); bluetoothTimer = nil
        case "wifi": wiFiTimer?.invalidate(); wiFiTimer = nil
        case "media":
            mediaHideTimer?.invalidate(); mediaHideTimer = nil
            mediaTimer?.invalidate(); mediaTimer = nil
        case "ram": hideRamIndicatorTask?.cancel(); hideRamIndicatorTask = nil
        case "cpu": hideCpuIndicatorTask?.cancel(); hideCpuIndicatorTask = nil
        case "trash": hideTrashIndicatorTask?.cancel(); hideTrashIndicatorTask = nil
        case "theme": themeTimer?.invalidate(); themeTimer = nil
        case "focus":
            focusTimer?.invalidate(); focusTimer = nil
            focusTransitionWorkItem?.cancel(); focusTransitionWorkItem = nil
        case "accessoryBattery": notificationTimers["accessoryBattery"]?.invalidate(); notificationTimers.removeValue(forKey: "accessoryBattery")
        case "airpodsGroupBattery": notificationTimers["airpodsGroupBattery"]?.invalidate(); notificationTimers.removeValue(forKey: "airpodsGroupBattery")
        default: break
        }
    }
    
    func keepAlive(for type: String, isHovering: Bool) {
        if isHovering {
            if !globalHoveredTypes.contains(type) {
                globalHoveredTypes.insert(type)
            }
        } else {
            if globalHoveredTypes.contains(type) {
                globalHoveredTypes.remove(type)
            }
        }
        
        var defaultDelay: TimeInterval = MediaKeyManager.notificationDuration
        if type == "airpodsGroupBattery" {
            let settings = airPodsSettings(for: OverlayStateRelay.shared.airpodsDeviceName)
            if settings.caseOpenBehavior == "persistent" {
                // In persistent mode, keep open while case lid is open; do not auto-hide on hover exit
                return
            }
            defaultDelay = MediaKeyManager.notificationDuration
        } else if type == "survey" {
            defaultDelay = 15.0
        }
        
        // 1. Invalidate any active hide timer/task
        cancelOverlayHide(for: type)
        
        // 2. If finished hovering, schedule auto-hide after defaultDelay
        if !isHovering && type != "survey" {
            if type == "copy" && OverlayStateRelay.shared.isClipboardCycling {
                return
            }
            scheduleOverlayHide(for: type, delay: defaultDelay)
        } else if !isHovering && type == "survey" {
            // Use 3s in thank-you mode, 15s for the full question overlay
            let surveyDelay: TimeInterval = OverlayStateRelay.shared.surveyShowThankYou ? 3.0 : 15.0
            scheduleOverlayHide(for: type, delay: surveyDelay)
        }
    }
    
    func setActualHover(for type: String, isHovering: Bool) {
        if isHovering {
            if !actualHoveredTypes.contains(type) {
                actualHoveredTypes.insert(type)
            }
        } else {
            if actualHoveredTypes.contains(type) {
                actualHoveredTypes.remove(type)
            }
        }
    }
    

    var initialPercentageWhenPluggedIn: Int? = nil
    var hasChargedSincePluggedIn: Bool = false
    
    
    
    
    var topBatteryConsumersTimer: Timer?
    

    

    
    
    private var mediaKeyTap: CFMachPort?
    private var mediaKeyRunLoopSource: CFRunLoopSource?
    private var standardKeyTap: CFMachPort?
    private var standardKeyRunLoopSource: CFRunLoopSource?
    private var standardKeyRunLoop: CFRunLoop?
    private var standardKeyThread: Thread?
    private var hasStarted = false
    var rawHIDManager: IOHIDManager?
    private var audioRouteObserver: AudioRouteObserver?
    private var batteryObserver: BatteryObserver?
    private var wifiObserver: WiFiObserver?
    
    var copyShortcut: Shortcut = Shortcut(character: "c", modifiers: .command)
    var pasteShortcut: Shortcut = Shortcut(character: "v", modifiers: .command)
    var cutShortcut: Shortcut = Shortcut(character: "x", modifiers: .command)
    
    func sanitizeModifierKeys() {
        let forbidden = keyboardBrightnessModifier.lowercased()
        if volumeModifierKey.lowercased() == forbidden {
            volumeModifierKey = "none"
        }
        if brightnessModifierKey.lowercased() == forbidden {
            brightnessModifierKey = "none"
        }
        if keyboardBrightnessFastModifier.lowercased() == forbidden {
            keyboardBrightnessFastModifier = "none"
        }
    }

    func isModifierPressed(_ modifier: String, flags: CGEventFlags) -> Bool {
        switch modifier.lowercased() {
        case "option":
            return flags.contains(.maskAlternate)
        case "control":
            return flags.contains(.maskControl)
        case "command":
            return flags.contains(.maskCommand)
        default:
            return false
        }
    }
    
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
                // The user only wants to see the overlay when they manually change the mode, NOT when triggered automatically by ear insertion/removal.
                let isTriggeredByInEarOrCase = timeSinceInEar < 3.0 || timeSinceLidOpen < 5.0
                let show = !OverlayStateRelay.shared.isChangingAirPodsMode && !isTriggeredByInEarOrCase
                self?.triggerAirPodsModeOverlay(mode: mode, showOverlay: show)
            }
        })
        self.airPodsModeObserver?.start()
        self.btPoller = BluetoothBatteryPoller(manager: self)
        
        self.lastAction = "Gotowe!"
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
    
    @objc private func handleLanguageChange(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if self.isSwitchingLanguageInternally { return }
            if let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() {
                var newId: String? = nil
                if let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID),
                   let idStr = Unmanaged<AnyObject>.fromOpaque(idPtr).takeUnretainedValue() as? String {
                    newId = idStr
                }
                if let newId = newId, newId != OverlayStateRelay.shared.currentKeyboardLayoutId {
                    OverlayStateRelay.shared.previousKeyboardLayoutId = OverlayStateRelay.shared.currentKeyboardLayoutId
                    OverlayStateRelay.shared.currentKeyboardLayoutId = newId
                }
                
                if let ptr = TISGetInputSourceProperty(source, kTISPropertyLocalizedName),
                   let name = Unmanaged<AnyObject>.fromOpaque(ptr).takeUnretainedValue() as? String {
                    self.triggerLanguageIndicator(language: name)
                }
            }
        }
    }
    
    private func loadShortcuts() {
        let global = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)
        let keys = global?["NSUserKeyEquivalents"] as? [String: String] ?? [:]
        
        self.copyShortcut = parseShortcut(keys["Copy"] ?? "@c")
        self.pasteShortcut = parseShortcut(keys["Paste"] ?? "@v")
        self.cutShortcut = parseShortcut(keys["Cut"] ?? "@x")
    }
    
    private func parseShortcut(_ string: String) -> Shortcut {
        var modifiers: NSEvent.ModifierFlags = []
        var character = ""
        
        for char in string {
            switch char {
            case "@": modifiers.insert(.command)
            case "^": modifiers.insert(.control)
            case "~": modifiers.insert(.option)
            case "$": modifiers.insert(.shift)
            default: character = String(char).lowercased()
            }
        }
        return Shortcut(character: character, modifiers: modifiers)
    }
    
    
    
    func start() {
        if !self.isTrusted {
            checkAccessibility()

            if !self.isTrusted {
                return
            }
        }
        
        startHardwareKeyPolling()
        startSurveyTriggerEngine()
        
        hasStarted = true
        setupRawCapsLockDetection()
        setupMediaKeyTap()
        setupStandardKeyTap()
    }
    
    func getStandardKeyTap() -> CFMachPort? {
        return self.standardKeyTap
    }
    
    func handleStandardKeyEvent(_ event: NSEvent, cgEvent: CGEvent) -> Bool {
        return DispatchQueue.main.sync {
            // Bypass synthetic paste events posted by VisorPro
            if self.isSimulatingPaste || cgEvent.getIntegerValueField(.eventSourceUserData) == 0x56505354 {
                return true
            }

            if event.type == .flagsChanged {
                // Check if user was cycling clipboard history and released the modifier key
                if self.isClipboardCycling {
                    let currentModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                    if !currentModifiers.contains(self.activeCycleModifier) {
                        self.finishClipboardCycling()
                    }
                }
                
                // DIAGNOSTICS: Logging all flag changes (even Shift, Cmd) to catch the "invisible" Caps Lock
                
                if event.keyCode == 57 { // 57 is kVK_CapsLock
                    if cgEvent.getIntegerValueField(.eventSourceUserData) != 12345 {
                        let isOn = event.modifierFlags.contains(.capsLock)
                        DispatchQueue.main.async {
                            if self.enableKeyboard {
                                self.isCapsLockOn = isOn
                                if !self.useSystemOSD {
                                    self.lastAction = "Caps Lock: \(isOn ? "On" : "Off")"
                                }
                                self.triggerCapsLockIndicator(isOn: isOn)
                            }
                        }
                    }
                    return true
                }
            } else if event.type == .keyDown {
                // Intercept standard function keys for media (F8 Play/Pause, F7 Prev, F9 Next)
                if event.keyCode == 100 { // F8 Play/Pause
                    if self.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                            self?.mediaObserver?.toggleOrFetchCurrentState(triggerNotification: true)
                        }
                    }
                } else if event.keyCode == 98 || event.keyCode == 101 { // F7 Prev, F9 Next
                    if self.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                            self?.mediaObserver?.fetchCurrentState(triggerNotification: true)
                        }
                    }
                }
                
                // Handle active clipboard cycling
                if self.isClipboardCycling {
                    if event.keyCode == 53 { // Escape cancels cycling
                        self.cancelClipboardCycling()
                        return false
                    }
                    
                    let eventModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                    let char = event.charactersIgnoringModifiers?.lowercased() ?? ""
                    
                    if char == self.activeCycleChar {
                        if !event.isARepeat {
                            let backwards = eventModifiers.contains(.shift)
                            self.cycleToNextClipboardItem(backwards: backwards)
                        }
                        return false
                    }
                    
                    if event.keyCode == 125 { // Down arrow
                        self.cycleToNextClipboardItem(backwards: false)
                        return false
                    }
                    if event.keyCode == 126 { // Up arrow
                        self.cycleToNextClipboardItem(backwards: true)
                        return false
                    }
                    
                    // Any other key while cycling cancels cycle mode and passes event through
                    self.cancelClipboardCycling()
                    return true
                }

                let eventModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                let char = event.charactersIgnoringModifiers?.lowercased() ?? ""
                
                if self.isRecordingLastOverlayShortcut {
                    var str = ""
                    if eventModifiers.contains(.command) { str += "@" }
                    if eventModifiers.contains(.control) { str += "^" }
                    if eventModifiers.contains(.option) { str += "~" }
                    if eventModifiers.contains(.shift) { str += "$" }
                    if char != "" { str += char }
                    self.lastOverlayShortcutString = str
                    self.isRecordingLastOverlayShortcut = false
                    return false // block event
                }
                
                if !self.lastOverlayShortcutString.isEmpty {
                    let shortcut = self.parseShortcut(self.lastOverlayShortcutString)
                    if eventModifiers == shortcut.modifiers && char == shortcut.character.lowercased() {
                        if self.canShowLastOverlay {
                            self.showLastViewedOverlay()
                        }
                        return false // block event
                    }
                }
                
                if self.enableClipboard || self.enableKeyboard {
                    let isCustomCopy = (eventModifiers == self.copyShortcut.modifiers && char == self.copyShortcut.character.lowercased())
                    let isNativeCopy = (eventModifiers == .command && char == "c")
                    
                    let isCustomPaste = (eventModifiers == self.pasteShortcut.modifiers && char == self.pasteShortcut.character.lowercased())
                    let isNativePaste = (eventModifiers == .command && char == "v")
                    
                    let isCustomCut = (eventModifiers == self.cutShortcut.modifiers && char == self.cutShortcut.character.lowercased())
                    let isNativeCut = (eventModifiers == .command && char == "x")
                    
                    if isCustomCopy || isNativeCopy {
                        self.isProgrammaticPasteboardChange = false
                        self.pendingClipboardAction = "copy"
                        self.pendingClipboardActionTimestamp = Date()
                    } else if isCustomPaste || isNativePaste {
                        guard self.enableClipboard else { return true }
                        let types = NSPasteboard.general.types ?? []
                        let isFile = types.contains(.fileURL) || 
                                     types.contains(NSPasteboard.PasteboardType("public.file-url")) || 
                                     types.contains(NSPasteboard.PasteboardType("NSFilenamesPboardType"))
                        
                        let hasCustomPaste = !(self.pasteShortcut.character == "v" && self.pasteShortcut.modifiers == .command)
                        
                        if isFile {
                            if !isNativePaste { return true }
                        } else {
                            if hasCustomPaste {
                                if !isCustomPaste { return true }
                            }
                        }
                        
                        if !self.canPasteInFrontmostApp() {
                            return true
                        }
                        
                        if self.clipboardCyclePasteEnabled {
                            let modifier = isCustomPaste ? self.pasteShortcut.modifiers : .command
                            let charToCycle = isCustomPaste ? self.pasteShortcut.character.lowercased() : "v"
                            if self.startClipboardCycling(shortcutModifiers: modifier, cycleChar: charToCycle) {
                                return false // Intercept so target app does not paste immediately!
                            }
                        }
                        
                        self.pendingClipboardAction = "paste"
                        self.pendingClipboardActionTimestamp = Date()
                        self.lastPasteTrigger = Date()
                        let data = self.processClipboardData(for: "paste")
                        self.triggerClipboardIndicator(text: data.text, action: "paste", app: data.app, folder: data.folder, size: data.size, isMasked: data.isMasked, rtfData: data.rtfData, htmlData: data.htmlData, imageData: data.imageData, pasteboardData: data.pasteboardData, pasteboardTypes: data.pasteboardTypes)
                    } else if isCustomCut || isNativeCut {
                        self.isProgrammaticPasteboardChange = false
                        self.pendingClipboardAction = "cut"
                        self.pendingClipboardActionTimestamp = Date()
                    }
                }
            }
            
            return true
        }
    }
    
    
    
    func setupStandardKeyTap() {
        guard hasStarted else { return }
        
        if let tap = standardKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        
        let runLoopToStop = self.standardKeyRunLoop
        let sourceToRemove = self.standardKeyRunLoopSource
        
        self.standardKeyTap = nil
        self.standardKeyRunLoopSource = nil
        self.standardKeyRunLoop = nil
        
        if let runLoop = runLoopToStop {
            if let source = sourceToRemove {
                CFRunLoopRemoveSource(runLoop, source, .defaultMode)
            }
            CFRunLoopStop(runLoop)
        }
        
        guard self.isTrusted else { return }
        
        let eventMask = CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue))
        
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let callback = unsafeBitCast(standardEventTapCallbackSafeObj, to: CGEventTapCallBack.self)
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: callback,
            userInfo: selfPtr
        ) else {
            return
        }
        
        self.standardKeyTap = tap
        
        self.standardKeyThread = Thread { [weak self] in
            let currentRunLoop = CFRunLoopGetCurrent()
            let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            
            DispatchQueue.main.async {
                guard let self = self else { return }
                if self.standardKeyTap == tap {
                    self.standardKeyRunLoop = currentRunLoop
                    self.standardKeyRunLoopSource = source
                }
            }
            
            if let source = source {
                CFRunLoopAddSource(currentRunLoop, source, .defaultMode)
                CGEvent.tapEnable(tap: tap, enable: true)
                CFRunLoopRun()
            }
        }
        self.standardKeyThread?.name = "VisorProStandardKeyTapThread"
        self.standardKeyThread?.start()
    }


    
    func enforceNotificationLimit() {
        let allNotifs = activeBluetoothNotifications + activePeripheralNotifications + activeDisplayNotifications
        let isSingleStyle = (effectiveOverlayStyle == "system" || effectiveOverlayStyle == "classic")
        let limit = isSingleStyle ? 1 : max(1, maxSimultaneousNotifications)
        if allNotifs.count <= limit { return }
        
        let allowed = Array(allNotifs.sorted { $0.timestamp > $1.timestamp }.prefix(limit))
        
        for notif in activeBluetoothNotifications where !allowed.contains(notif) {
            notificationTimers["bluetooth_\(notif.id)"]?.invalidate()
            notificationTimers.removeValue(forKey: "bluetooth_\(notif.id)")
        }
        for notif in activePeripheralNotifications where !allowed.contains(notif) {
            notificationTimers["peripheral_\(notif.id)"]?.invalidate()
            notificationTimers.removeValue(forKey: "peripheral_\(notif.id)")
        }
        for notif in activeDisplayNotifications where !allowed.contains(notif) {
            notificationTimers["display_\(notif.id)"]?.invalidate()
            notificationTimers.removeValue(forKey: "display_\(notif.id)")
        }
        
        activeBluetoothNotifications = activeBluetoothNotifications.filter { allowed.contains($0) }
        activePeripheralNotifications = activePeripheralNotifications.filter { allowed.contains($0) }
        activeDisplayNotifications = activeDisplayNotifications.filter { allowed.contains($0) }
    }
    
    func setupMediaKeyTap() {
        guard hasStarted else { return }
        
        if let tap = mediaKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = mediaKeyRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        mediaKeyTap = nil
        mediaKeyRunLoopSource = nil
        
        // and we do not use system OSD
        guard (enableVolume || enableBrightness || enableKeyboardBrightness || enableMediaNotification) && !useSystemOSD && self.isTrusted else {
            return
        }
        
        
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let mediaEventMask = 1 << CGEventType(rawValue: UInt32(NX_SYSDEFINED))!.rawValue
        
        let mediaCallbackSafeObj: @convention(c) (CGEventTapProxy, CGEventType, CGEvent?, UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? = { proxy, type, event, refcon in
            let manager = Unmanaged<MediaKeyManager>.fromOpaque(refcon!).takeUnretainedValue()
            
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = manager.mediaKeyTap {
                    if checkAXIsProcessTrustedReliably() {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    } else {
                        DispatchQueue.main.async {
                            manager.isTrusted = false
                        }
                    }
                }
                return event != nil ? Unmanaged.passRetained(event!) : nil
            }
            
            guard let event = event else { return nil }
            
            guard type == CGEventType(rawValue: UInt32(NX_SYSDEFINED))! else { return Unmanaged.passRetained(event) }
            guard let nsEvent = NSEvent(cgEvent: event), nsEvent.type == .systemDefined else { return Unmanaged.passRetained(event) }
            
            if nsEvent.subtype.rawValue == 8 { // NX_SUBTYPE_AUX_CONTROL_BUTTONS
                let data1 = nsEvent.data1
                let keyCode = (data1 & 0xFFFF0000) >> 16
                let keyFlags = data1 & 0x0000FFFF
                let keyState = (keyFlags & 0xFF00) >> 8
                let isKeyDown = (keyState == 0x0A)
                
                let flags = event.flags
                
                let NX_KEYTYPE_SOUND_UP = 0
                let NX_KEYTYPE_SOUND_DOWN = 1
                let NX_KEYTYPE_BRIGHTNESS_UP = 2
                let NX_KEYTYPE_BRIGHTNESS_DOWN = 3
                let NX_KEYTYPE_MUTE = 7
                let NX_KEYTYPE_PLAY = 16
                let NX_KEYTYPE_NEXT = 17
                let NX_KEYTYPE_PREVIOUS = 18
                let NX_KEYTYPE_ILLUMINATION_UP = 21
                let NX_KEYTYPE_ILLUMINATION_DOWN = 22
                
                let isVolumeKey = (keyCode == NX_KEYTYPE_SOUND_UP || keyCode == NX_KEYTYPE_SOUND_DOWN || keyCode == NX_KEYTYPE_MUTE)
                let isBrightnessKey = (keyCode == NX_KEYTYPE_BRIGHTNESS_UP || keyCode == NX_KEYTYPE_BRIGHTNESS_DOWN)
                let isKeyboardIlluminationKey = (keyCode == NX_KEYTYPE_ILLUMINATION_UP || keyCode == NX_KEYTYPE_ILLUMINATION_DOWN)
                
                // --- Passthrough: Volume disabled ---
                if isVolumeKey && !manager.enableVolume {
                    return Unmanaged.passRetained(event)
                }
                
                // --- Passthrough: Brightness disabled ---
                if isBrightnessKey && !manager.enableBrightness {
                    // If keyboard brightness is enabled and activation modifier is pressed,
                    // we do not passthrough — let main handler handle keyboard brightness
                    let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)
                    
                    if !(manager.enableKeyboardBrightness && hasKbdActivation) {
                        return Unmanaged.passRetained(event)
                    }
                }
                
                // --- Passthrough: Keyboard illumination disabled ---
                if isKeyboardIlluminationKey && !manager.enableKeyboardBrightness {
                    return Unmanaged.passRetained(event)
                }
                
                // --- Passthrough: Media keys (Play, Next, Previous, Fast, Rewind) ---
                // Allow macOS to natively dispatch media keys to Google Chrome, Safari, VLC, QuickTime, Spotify, Music
                let NX_KEYTYPE_FAST = 19
                let NX_KEYTYPE_REWIND = 20
                if keyCode == NX_KEYTYPE_PLAY || keyCode == NX_KEYTYPE_NEXT || keyCode == NX_KEYTYPE_PREVIOUS || keyCode == NX_KEYTYPE_FAST || keyCode == NX_KEYTYPE_REWIND {
                    if isKeyDown && manager.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak manager] in
                            if keyCode == NX_KEYTYPE_PLAY {
                                manager?.mediaObserver?.toggleOrFetchCurrentState(triggerNotification: true)
                            } else {
                                manager?.mediaObserver?.fetchCurrentState(triggerNotification: true)
                            }
                        }
                    }
                    return Unmanaged.passRetained(event)
                }
                
                if isVolumeKey || isBrightnessKey || isKeyboardIlluminationKey {
                    if isKeyDown {
                        DispatchQueue.main.async {
                            if keyCode == NX_KEYTYPE_SOUND_UP {
                                manager.lastAction = "Volume up"
                                let isFast = manager.isModifierPressed(manager.volumeModifierKey, flags: flags)
                                let customStep = isFast ? manager.volumeModifierStep : nil
                                VolumeManager.shared.increaseVolume(step: customStep) { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_SOUND_DOWN {
                                manager.lastAction = "Volume down"
                                let isFast = manager.isModifierPressed(manager.volumeModifierKey, flags: flags)
                                let customStep = isFast ? manager.volumeModifierStep : nil
                                VolumeManager.shared.decreaseVolume(step: customStep) { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_MUTE {
                                VolumeManager.shared.toggleMute { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.lastAction = muted ? "Muted" : "Unmuted"
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_BRIGHTNESS_UP {
                                let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)
                                                  
                                if manager.enableKeyboardBrightness && hasKbdActivation {
                                    manager.lastAction = "Keyboard brightness up"
                                    let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                    let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                    KeyboardBrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                        manager.currentKeyboardBrightness = newBright
                                        manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                    }
                                } else {
                                    manager.lastAction = "Brightness up"
                                    let isFast = manager.isModifierPressed(manager.brightnessModifierKey, flags: flags)
                                    let customStep = isFast ? manager.brightnessModifierStep : nil
                                    BrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                        manager.currentBrightness = newBright
                                        manager.triggerBrightnessIndicator(playSound: true)
                                    }
                                }
                            } else if keyCode == NX_KEYTYPE_BRIGHTNESS_DOWN {
                                let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)
                                                  
                                if manager.enableKeyboardBrightness && hasKbdActivation {
                                    manager.lastAction = "Keyboard brightness down"
                                    let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                    let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                    KeyboardBrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                        manager.currentKeyboardBrightness = newBright
                                        manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                    }
                                } else {
                                    manager.lastAction = "Brightness down"
                                    let isFast = manager.isModifierPressed(manager.brightnessModifierKey, flags: flags)
                                    let customStep = isFast ? manager.brightnessModifierStep : nil
                                    BrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                        manager.currentBrightness = newBright
                                        manager.triggerBrightnessIndicator(playSound: true)
                                    }
                                }
                            } else if keyCode == NX_KEYTYPE_ILLUMINATION_UP {
                                manager.lastAction = "Keyboard brightness up"
                                let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                KeyboardBrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                    manager.currentKeyboardBrightness = newBright
                                    manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_ILLUMINATION_DOWN {
                                manager.lastAction = "Keyboard brightness down"
                                let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                KeyboardBrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                    manager.currentKeyboardBrightness = newBright
                                    manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                }
                            }
                        }
                    }
                    // Return nil for both key down AND key up!
                    // macOS Sequoia handles HUD triggers differently, and passing key-up triggers the native HUD.
                    return nil
                }
            }
            return Unmanaged.passRetained(event)
        }
        
        let callback = unsafeBitCast(mediaCallbackSafeObj, to: CGEventTapCallBack.self)
        mediaKeyTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mediaEventMask),
            callback: callback,
            userInfo: selfPtr
        )
        
        if let tap = mediaKeyTap {
            mediaKeyRunLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            if let source = mediaKeyRunLoopSource {
                CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
    }


    func stopEventTaps() {
        if let tap = mediaKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = mediaKeyRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        mediaKeyTap = nil
        mediaKeyRunLoopSource = nil
        
        if let tap = standardKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        let runLoopToStop = self.standardKeyRunLoop
        let sourceToRemove = self.standardKeyRunLoopSource
        
        self.standardKeyTap = nil
        self.standardKeyRunLoopSource = nil
        self.standardKeyRunLoop = nil
        
        if let runLoop = runLoopToStop {
            if let source = sourceToRemove {
                CFRunLoopRemoveSource(runLoop, source, .defaultMode)
            }
            CFRunLoopStop(runLoop)
        }
        
        if let rawManager = rawHIDManager {
            IOHIDManagerClose(rawManager, IOOptionBits(kIOHIDOptionsTypeNone))
            self.rawHIDManager = nil
        }
    }
    
    func sendMediaRemoteCommand(_ commandId: Int32) {
        let bundle = CFBundleCreate(kCFAllocatorDefault, NSURL(fileURLWithPath: "/System/Library/PrivateFrameworks/MediaRemote.framework"))
        if let pointer = CFBundleGetFunctionPointerForName(bundle, "MRMediaRemoteSendCommand" as CFString) {
            typealias MRMediaRemoteSendCommandFunc = @convention(c) (Int32, Any?) -> Void
            let command = unsafeBitCast(pointer, to: MRMediaRemoteSendCommandFunc.self)
            command(commandId, nil)
        }
    }
    
    
    
    
    
    
    

    
}
import Foundation

extension Timer {
    @discardableResult
    static func scheduledTimerInCommonModes(withTimeInterval interval: TimeInterval, repeats: Bool, block: @escaping (Timer) -> Void) -> Timer {
        let timer = Timer(timeInterval: interval, repeats: repeats, block: block)
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }
}
