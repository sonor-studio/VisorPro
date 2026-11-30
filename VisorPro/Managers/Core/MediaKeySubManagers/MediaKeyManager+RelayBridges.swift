import Foundation
import AppKit
import SwiftUI

extension MediaKeyManager {
    // MARK: - Relay Bridge Properties
    // These delegate to OverlayStateRelay / SystemMetricsRelay / SwipeStateRelay
    // so high-frequency state changes do not fire MediaKeyManager.objectWillChange.

    var lastAction: String {
        get { OverlayStateRelay.shared.lastAction }
        set { OverlayStateRelay.shared.lastAction = newValue }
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
    }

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

    var globalHoveredTypes: Set<String> {
        get { OverlayStateRelay.shared.globalHoveredTypes }
        set { OverlayStateRelay.shared.globalHoveredTypes = newValue }
    }

    var actualHoveredTypes: Set<String> {
        get { OverlayStateRelay.shared.actualHoveredTypes }
        set { OverlayStateRelay.shared.actualHoveredTypes = newValue }
    }

    // MARK: - Battery Runtime Bridges

    var currentBatteryPercentage: Int {
        get { OverlayStateRelay.shared.currentBatteryPercentage }
        set {
            let oldValue = OverlayStateRelay.shared.currentBatteryPercentage
            OverlayStateRelay.shared.currentBatteryPercentage = newValue

            if !isBatteryInitialized { return }
            if oldValue != currentBatteryPercentage {
                for threshold in batteryCustomThresholds where threshold.isEnabled {
                    let hitDown = (currentBatteryPercentage == threshold.percentage) && (oldValue > currentBatteryPercentage)
                    let hitUp = (currentBatteryPercentage == threshold.percentage) && (oldValue < currentBatteryPercentage)
                    let crossedDown = oldValue > threshold.percentage && currentBatteryPercentage < threshold.percentage && (oldValue - currentBatteryPercentage) <= 10
                    let crossedUp = oldValue < threshold.percentage && currentBatteryPercentage > threshold.percentage && (currentBatteryPercentage - oldValue) <= 10

                    let valid: Bool
                    if threshold.triggerDirection == "down" {
                        valid = hitDown || crossedDown
                    } else if threshold.triggerDirection == "up" {
                        valid = hitUp || crossedUp
                    } else {
                        valid = hitDown || hitUp || crossedDown || crossedUp
                    }

                    if valid {
                        let now = Date()
                        if let lastTime = lastSystemBatteryTriggeredTimes[threshold.percentage], now.timeIntervalSince(lastTime) < 600 {
                            continue
                        }
                        lastSystemBatteryTriggeredTimes[threshold.percentage] = now
                        triggerBatteryThresholdWarning(percentage: threshold.percentage, sound: threshold.sound)
                    }
                }
            }

            if oldValue != currentBatteryPercentage && notifyOn100Percent {
                let targetFull = (chargeLimit < 100) ? chargeLimit : 100
                let crossedUp = (oldValue < targetFull && currentBatteryPercentage >= targetFull)
                let crossedDown = (oldValue > targetFull && currentBatteryPercentage <= targetFull)
                let justReached = (oldValue != targetFull && currentBatteryPercentage == targetFull)

                let directionMatches: Bool
                if triggerDirection100Percent == "both" { directionMatches = justReached }
                else if triggerDirection100Percent == "up" { directionMatches = crossedUp }
                else if triggerDirection100Percent == "down" { directionMatches = crossedDown }
                else { directionMatches = false }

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
            } else if oldValue != isPluggedIn {
                if notifyOnUnplug {
                    triggerUnplugStatus()
                } else {
                    hideBatteryOverlay()
                    for threshold in batteryCustomThresholds where threshold.isEnabled {
                        if currentBatteryPercentage == threshold.percentage {
                            if threshold.triggerDirection == "up" { continue }
                            let now = Date()
                            if let lastTime = lastSystemBatteryTriggeredTimes[threshold.percentage], now.timeIntervalSince(lastTime) < 600 {
                                continue
                            }
                            lastSystemBatteryTriggeredTimes[threshold.percentage] = now
                            triggerBatteryThresholdWarning(percentage: threshold.percentage, sound: threshold.sound)
                        }
                    }
                }
            } else {
                hideBatteryOverlay()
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

            let directionMatches: Bool
            if triggerDirection100Percent == "both" { directionMatches = changed }
            else if triggerDirection100Percent == "up" { directionMatches = crossedUp }
            else if triggerDirection100Percent == "down" { directionMatches = crossedDown }
            else { directionMatches = false }

            if directionMatches && notifyOn100Percent {
                triggerChargingStatus()
            }
        }
    }

    // MARK: - Audio, Brightness & Display Bridges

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

    var currentBrightness: Int {
        get { OverlayStateRelay.shared.currentBrightness }
        set { OverlayStateRelay.shared.currentBrightness = newValue }
    }

    var showBrightnessIndicator: Bool {
        get { OverlayStateRelay.shared.showBrightnessIndicator }
        set { OverlayStateRelay.shared.showBrightnessIndicator = newValue }
    }

    var currentKeyboardBrightness: Int {
        get { OverlayStateRelay.shared.currentKeyboardBrightness }
        set { OverlayStateRelay.shared.currentKeyboardBrightness = newValue }
    }

    var showKeyboardBrightnessIndicator: Bool {
        get { OverlayStateRelay.shared.showKeyboardBrightnessIndicator }
        set { OverlayStateRelay.shared.showKeyboardBrightnessIndicator = newValue }
    }

    var showCopyIndicator: Bool {
        get { OverlayStateRelay.shared.showCopyIndicator }
        set { OverlayStateRelay.shared.showCopyIndicator = newValue }
    }

    // MARK: - System Metrics Bridges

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

    var showRamIndicator: Bool {
        get { OverlayStateRelay.shared.showRamIndicator }
        set { OverlayStateRelay.shared.showRamIndicator = newValue }
    }

    var ramEventId: UUID {
        get { OverlayStateRelay.shared.ramEventId }
        set { OverlayStateRelay.shared.ramEventId = newValue }
    }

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

    // MARK: - Trash & Clipboard Bridges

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

    var trashFreedSizeGB: Double {
        get { OverlayStateRelay.shared.trashFreedSizeGB }
        set { OverlayStateRelay.shared.trashFreedSizeGB = newValue }
    }

    var trashEventId: UUID {
        get { OverlayStateRelay.shared.trashEventId }
        set { OverlayStateRelay.shared.trashEventId = newValue }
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

    // MARK: - Keyboard, Connectivity & Media Bridges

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

    var showWiFiIndicator: Bool {
        get { OverlayStateRelay.shared.showWiFiIndicator }
        set { OverlayStateRelay.shared.showWiFiIndicator = newValue }
    }

    var showDateIndicator: Bool {
        get { OverlayStateRelay.shared.showDateIndicator }
        set { OverlayStateRelay.shared.showDateIndicator = newValue }
    }

    var dateEventId: UUID {
        get { OverlayStateRelay.shared.dateEventId }
        set { OverlayStateRelay.shared.dateEventId = newValue }
    }

    var wiFiEventId: UUID {
        get { OverlayStateRelay.shared.wiFiEventId }
        set { OverlayStateRelay.shared.wiFiEventId = newValue }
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

    var mediaEventId: UUID {
        get { OverlayStateRelay.shared.mediaEventId }
        set { OverlayStateRelay.shared.mediaEventId = newValue }
    }

    // MARK: - Theme, Focus & Privacy Bridges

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

    var isMicMuteReminder: Bool {
        get { OverlayStateRelay.shared.isMicMuteReminder }
        set { OverlayStateRelay.shared.isMicMuteReminder = newValue }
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

    // MARK: - Accessory & Peripheral Bridges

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
}
