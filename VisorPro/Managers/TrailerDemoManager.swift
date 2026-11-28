import Foundation
import AppKit
import SwiftUI
import Combine

/// Coordinates a deterministic, timeline-accurate desktop demo sequence of VisorPro overlays
/// for clean screen recording without user clicks or dashboard window clutter.
@MainActor
final class TrailerDemoManager: ObservableObject {
    enum DemoModeKind {
        case none
        case timeline
        case stylesShowcase
    }

    static let shared = TrailerDemoManager()

    @Published private(set) var isRunning: Bool = false
    @Published private(set) var activeMode: DemoModeKind = .none

    private var demoTask: Task<Void, Never>?
    private var snapshot: DemoStateSnapshot?

    private init() {}

    func startDemo() {
        startSession(mode: .timeline, position: "top", isShowcase: false) { [weak self] in
            try await self?.runFullTimeline()
        }
    }

    func startStylesShowcase() {
        startSession(mode: .stylesShowcase, position: "center", isShowcase: true) { [weak self] in
            try await self?.runStylesShowcaseTimeline()
        }
    }

    private func startSession(
        mode: DemoModeKind,
        position: String,
        isShowcase: Bool,
        runner: @escaping @MainActor () async throws -> Void
    ) {
        guard !isRunning else { return }

        let manager = MediaKeyManager.shared
        let relay = OverlayStateRelay.shared

        self.snapshot = DemoStateSnapshot.capture(manager: manager, relay: relay)
        self.isRunning = true
        self.activeMode = mode

        relay.isDemoMode = true
        relay.isStylesShowcaseMode = isShowcase
        relay.demoVolumeExpanded = false
        manager.isTestingBattery = true
        BrightnessManager.shared.stopPolling()

        // Enforce canonical trailer appearance regardless of recording account defaults
        manager.overlayColorMode = "preset_default"
        manager.cornerRoundingMultiplier = 0.85
        UserDefaults.standard.set(false, forKey: "enableMinimalMode")
        UserDefaults.standard.set(false, forKey: "enableCloseButton")
        UserDefaults.standard.set(false, forKey: "recordingModePermanentOverlays")
        UserDefaults.standard.set("fixed", forKey: "overlayPositionMode")
        UserDefaults.standard.set(position, forKey: "globalOverlayPosition")

        var demoAirPods = manager.airPodsSettings(for: "AirPods Pro")
        demoAirPods.enableOverlay = true
        demoAirPods.notifyOnCaseOpen = true
        demoAirPods.caseOpenStyle = "iosCard"
        demoAirPods.caseOpenBehavior = "autoHide"
        demoAirPods.soundOnCaseOpen = "None"
        manager.accessorySettings["AirPods Pro"] = demoAirPods

        dismissAllVisibleOverlays(manager: manager)
        hideAppWindowsForRecording()

        demoTask = Task { [weak self] in
            guard let self = self else { return }
            defer {
                if !Task.isCancelled {
                    self.finishAndRestore(reopenDashboard: true)
                }
            }

            do {
                try await runner()
            } catch is CancellationError {
                // Handled by stopDemo()
            } catch {
                // Unexpected sleep error
            }
        }
    }

    func stopDemo(reopenDashboard: Bool = true) {
        guard isRunning || demoTask != nil else { return }
        demoTask?.cancel()
        demoTask = nil
        finishAndRestore(reopenDashboard: reopenDashboard)
    }

    // MARK: - 4 Signature Styles Centered Showcase

    private func runStylesShowcaseTimeline() async throws {
        let manager = MediaKeyManager.shared
        let relay = OverlayStateRelay.shared

        // Clean wallpaper lead-in after dashboard closes
        try await sleepSeconds(1.50)

        let styles = ["default", "capsule", "system", "classic"]
        for (index, style) in styles.enumerated() {
            manager.overlayStyle = style
            relay.currentAudioDeviceName = "MacBook Pro Speakers"
            relay.isMuted = false
            relay.currentVolume = 80
            presentOverlay(id: "volume", position: "center") {
                relay.showVolumeIndicator = true
            }
            try await sleepSeconds(5.00)
            hideOverlay(id: "volume")
            try await sleepSeconds(index < styles.count - 1 ? 0.55 : 0.40)
        }
    }

    // MARK: - Demo Choreography

    private func runFullTimeline() async throws {
        let manager = MediaKeyManager.shared
        let relay = OverlayStateRelay.shared

        // 1. Clean desktop lead-in after dashboard closes
        manager.overlayStyle = "default"
        try await sleepSeconds(1.50)

        // MARK: SEGMENT 1 — VisorPro Default Style (Scene 2)

        // 1A. Volume up (38% -> 88%)
        relay.currentAudioDeviceName = "MacBook Pro Speakers"
        relay.isMuted = false
        relay.currentVolume = 38
        presentOverlay(id: "volume", position: "top") {
            relay.showVolumeIndicator = true
        }
        try await sleepSeconds(0.15)
        try await animateVolume(from: 38, to: 88, duration: 0.55)
        try await sleepSeconds(0.90)
        hideOverlay(id: "volume")
        try await sleepSeconds(0.35)

        // 1B. Brightness up (42% -> 94%)
        relay.currentBrightness = 42
        presentOverlay(id: "brightness", position: "top") {
            relay.showBrightnessIndicator = true
        }
        try await sleepSeconds(0.15)
        try await animateBrightness(from: 42, to: 94, duration: 0.55)
        try await sleepSeconds(0.90)
        hideOverlay(id: "brightness")
        try await sleepSeconds(0.35)

        // 1C. Interactive Expandable Volume (auto-expands & switches device without mouse click)
        relay.currentAudioDeviceName = "MacBook Pro Speakers"
        relay.isMuted = false
        relay.currentVolume = 68
        relay.demoVolumeExpanded = false
        presentOverlay(id: "volume", position: "top") {
            relay.showVolumeIndicator = true
        }
        try await sleepSeconds(0.95)

        relay.demoVolumeExpanded = true
        try await sleepSeconds(1.15)

        withAnimation(.easeInOut(duration: 0.2)) {
            relay.currentAudioDeviceName = "AirPods Pro"
        }
        try await sleepSeconds(0.75)

        relay.demoVolumeExpanded = false
        try await sleepSeconds(0.85)
        hideOverlay(id: "volume")
        try await sleepSeconds(0.35)

        // 1D. Now Playing Media
        relay.mediaTitle = "Starboy"
        relay.mediaArtist = "The Weeknd • Daft Punk"
        relay.mediaAlbum = "Starboy"
        relay.mediaDuration = 230.0
        relay.mediaElapsedTime = 112.0
        relay.mediaIsPlaying = true
        relay.mediaAction = "resume"
        relay.mediaBundleId = "com.apple.Music"
        relay.mediaEventId = UUID()
        presentOverlay(id: "media", position: "top") {
            relay.showMediaIndicator = true
        }
        try await sleepSeconds(2.05)
        hideOverlay(id: "media")
        try await sleepSeconds(0.35)

        // 1E. Focus / Do Not Disturb (border stays full via TimeoutProgressBar demo guard)
        relay.activeFocusDetails = nil
        relay.lastEndedFocusDetails = nil
        relay.lastActiveFocusModeName = "Do Not Disturb"
        relay.lastActiveFocusSymbol = "moon.fill"
        relay.isFocusReminder = false
        relay.isFocusSwitched = false
        relay.displayedFocusModeActive = true
        relay.displayedFocusModeName = "Do Not Disturb"
        relay.displayedFocusColorName = "systemIndigoColor"
        relay.displayedFocusSymbol = "moon.fill"
        relay.focusActiveDate = Date()
        relay.focusEventId = UUID()
        presentOverlay(id: "focus", position: "top") {
            relay.showFocusIndicator = true
        }
        try await sleepSeconds(2.00)
        hideOverlay(id: "focus")

        // MARK: PAUSE BETWEEN PART 1 AND PART 2 (clean desktop for easy video split)
        try await sleepSeconds(0.45)
        manager.overlayStyle = "system"
        try await sleepSeconds(1.80)

        // MARK: SEGMENT 2 — System Style Missing Indicators (Scene 3)

        // 2A. AirPods Pro iOS Card
        relay.airpodsDeviceName = "AirPods Pro"
        relay.airpodsLeftBattery = 98
        relay.airpodsLeftCharging = false
        relay.airpodsRightBattery = 96
        relay.airpodsRightCharging = false
        relay.airpodsCaseBattery = 84
        relay.airpodsCaseCharging = true
        relay.airpodsGroupBatteryEventId = UUID()
        relay.airpodsGroupBatteryTimerId = UUID()
        presentOverlay(id: "airpodsGroupBattery", position: "bottom_center") {
            relay.showAirpodsGroupBatteryIndicator = true
        }
        try await sleepSeconds(2.60)
        hideOverlay(id: "airpodsGroupBattery")
        try await sleepSeconds(0.45)

        // 2B. Clipboard Copy Notification (everyday text copy, NOT paste history cycle)
        relay.copiedText = "Dinner at 8?"
        relay.clipboardAction = "copy"
        relay.clipboardSourceApp = "Messages"
        relay.clipboardSourceFolder = nil
        relay.clipboardMetadataSize = "12 bytes"
        relay.isClipboardMasked = false
        relay.isClipboardCycling = false
        relay.clipboardCycleIndex = 0
        relay.clipboardCycleTotal = 0
        relay.clipboardEventId = UUID()
        presentOverlay(id: "copy", position: "top") {
            relay.showCopyIndicator = true
        }
        try await sleepSeconds(2.15)
        hideOverlay(id: "copy")
        try await sleepSeconds(0.40)

        // 2C. Live Microphone Privacy Indicator
        relay.isMicActive = true
        relay.isMicMuteReminder = false
        relay.isSwitchingMic = false
        relay.activeMicName = "MacBook Pro Microphone"
        relay.currentMicDeviceName = "MacBook Pro Microphone"
        relay.activeMicClientName = "Voice Memos"
        relay.activeMicClientBundleID = "/System/Applications/VoiceMemos.app"
        relay.activeMicClientPID = nil
        relay.micEventId = UUID()
        presentOverlay(id: "mic", position: "top") {
            relay.showMicIndicator = true
        }
        try await sleepSeconds(2.10)
        hideOverlay(id: "mic")
        try await sleepSeconds(0.40)

        // 2D. Battery Warning ("Low Battery") -> deliberate pause -> Battery Charging ("Charging")
        relay.isBatteryInitialized = true
        relay.currentBatteryPercentage = 10
        relay.isPluggedIn = false
        relay.isEffectivelyFullyCharged = false
        relay.batteryTimeRemaining = "About 25m remaining"
        relay.batteryOverlayMode = .warning
        presentOverlay(id: "battery", position: "top", triggerKey: "battery_warning") {
            relay.showLowBatteryWarning = true
        }
        try await sleepSeconds(2.25)
        hideOverlay(id: "battery")
        try await sleepSeconds(0.50)

        relay.currentBatteryPercentage = 34
        relay.isPluggedIn = true
        relay.isEffectivelyFullyCharged = false
        relay.batteryTimeRemaining = "1h 12m until full"
        relay.batteryOverlayMode = .charging
        presentOverlay(id: "battery", position: "top", triggerKey: "battery_charging") {
            relay.showChargingStatus = true
        }
        try await sleepSeconds(1.10)
        relay.currentBatteryPercentage = 35
        try await sleepSeconds(1.15)
        hideOverlay(id: "battery")

        // Tail clean desktop
        try await sleepSeconds(0.80)
    }

    // MARK: - Helpers

    private func presentOverlay(
        id: String,
        position: String,
        triggerKey: String? = nil,
        activate: () -> Void
    ) {
        let manager = MediaKeyManager.shared
        manager.cancelOverlayHide(for: id)
        manager.dismissCollidingIndicators(newPosition: position, source: id)
        withAnimation(.easeInOut(duration: 0.2)) {
            activate()
            manager.overlayTriggerTimes[triggerKey ?? id] = Date()
            manager.notifyOverlayStateChanged()
        }
    }

    private func hideOverlay(id: String) {
        let manager = MediaKeyManager.shared
        manager.cancelOverlayHide(for: id)
        manager.forceHide(overlayId: id)
    }

    private func animateVolume(from start: Int, to end: Int, duration: Double) async throws {
        let steps = 12
        let interval = duration / Double(steps)
        for i in 1...steps {
            try await sleepSeconds(interval)
            let progress = Double(i) / Double(steps)
            OverlayStateRelay.shared.currentVolume = Int(Double(start) + Double(end - start) * progress)
        }
    }

    private func animateBrightness(from start: Int, to end: Int, duration: Double) async throws {
        let steps = 12
        let interval = duration / Double(steps)
        for i in 1...steps {
            try await sleepSeconds(interval)
            let progress = Double(i) / Double(steps)
            OverlayStateRelay.shared.currentBrightness = Int(Double(start) + Double(end - start) * progress)
        }
    }

    private func sleepSeconds(_ seconds: Double) async throws {
        let ns = UInt64(max(0.01, seconds) * 1_000_000_000)
        try await Task.sleep(nanoseconds: ns)
        try Task.checkCancellation()
    }

    private func hideAppWindowsForRecording() {
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.customDashboardWindow?.close()
        }
        for window in NSApp.windows where !(window is VisorProOverlayWindow) && window.isVisible {
            let className = NSStringFromClass(type(of: window))
            if !className.contains("NSStatusBarWindow") {
                window.orderOut(nil)
            }
        }
        if NSApp.activationPolicy() != .accessory {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private func dismissAllVisibleOverlays(manager: MediaKeyManager) {
        let allIds = [
            "volume", "brightness", "keyboardBrightness", "battery",
            "copy", "capsLock", "language", "media", "theme",
            "focus", "mic", "camera", "location", "wifi", "date",
            "ram", "cpu", "trash", "fileDeleted", "accessoryBattery",
            "airpodsGroupBattery", "airpodsMode", "smartRouting"
        ]
        for id in allIds {
            manager.cancelOverlayHide(for: id)
            manager.silentHide(overlayId: id)
        }
    }

    private func finishAndRestore(reopenDashboard: Bool) {
        let manager = MediaKeyManager.shared
        let relay = OverlayStateRelay.shared

        dismissAllVisibleOverlays(manager: manager)
        relay.demoVolumeExpanded = false
        relay.isStylesShowcaseMode = false
        relay.isDemoMode = false
        manager.isTestingBattery = false

        snapshot?.restore(manager: manager, relay: relay)
        snapshot = nil

        demoTask = nil
        activeMode = .none
        isRunning = false

        if reopenDashboard {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                MenuBarManager.shared.openDashboardAction?()
            }
        }
    }
}

// MARK: - User Settings & Runtime Snapshot

@MainActor
private struct DemoStateSnapshot {
    let overlayStyle: String
    let overlayColorMode: String
    let cornerRoundingMultiplier: Double
    let enableMinimalMode: Bool
    let enableCloseButton: Bool
    let recordingModePermanentOverlays: Bool
    let overlayPositionMode: String
    let globalOverlayPosition: String
    let accessorySettings: [String: AccessoryDeviceSettings]

    let currentVolume: Int
    let isMuted: Bool
    let currentBrightness: Int
    let currentAudioDeviceName: String

    let isBatteryInitialized: Bool
    let currentBatteryPercentage: Int
    let isPluggedIn: Bool
    let isEffectivelyFullyCharged: Bool
    let batteryTimeRemaining: String
    let batteryOverlayMode: BatteryOverlayMode

    let mediaTitle: String
    let mediaArtist: String
    let mediaAlbum: String
    let mediaDuration: Double
    let mediaElapsedTime: Double
    let mediaIsPlaying: Bool
    let mediaAction: String
    let mediaBundleId: String

    let copiedText: String
    let clipboardAction: String
    let clipboardSourceApp: String
    let clipboardSourceFolder: String?
    let clipboardMetadataSize: String
    let isClipboardMasked: Bool
    let isClipboardCycling: Bool

    let displayedFocusModeActive: Bool
    let displayedFocusModeName: String
    let displayedFocusColorName: String
    let displayedFocusSymbol: String
    let lastActiveFocusModeName: String
    let lastActiveFocusSymbol: String
    let isFocusReminder: Bool
    let isFocusSwitched: Bool
    let activeFocusDetails: MediaKeyManager.ActiveFocusDetails?
    let lastEndedFocusDetails: MediaKeyManager.ActiveFocusDetails?

    let isMicActive: Bool
    let isMicMuteReminder: Bool
    let isSwitchingMic: Bool
    let activeMicName: String
    let currentMicDeviceName: String
    let activeMicClientName: String
    let activeMicClientBundleID: String

    let airpodsDeviceName: String
    let airpodsLeftBattery: Int
    let airpodsLeftCharging: Bool
    let airpodsRightBattery: Int
    let airpodsRightCharging: Bool
    let airpodsCaseBattery: Int
    let airpodsCaseCharging: Bool

    static func capture(manager: MediaKeyManager, relay: OverlayStateRelay) -> DemoStateSnapshot {
        DemoStateSnapshot(
            overlayStyle: manager.overlayStyle,
            overlayColorMode: manager.overlayColorMode,
            cornerRoundingMultiplier: manager.cornerRoundingMultiplier,
            enableMinimalMode: UserDefaults.standard.bool(forKey: "enableMinimalMode"),
            enableCloseButton: UserDefaults.standard.object(forKey: "enableCloseButton") as? Bool ?? true,
            recordingModePermanentOverlays: UserDefaults.standard.bool(forKey: "recordingModePermanentOverlays"),
            overlayPositionMode: UserDefaults.standard.string(forKey: "overlayPositionMode") ?? "custom",
            globalOverlayPosition: UserDefaults.standard.string(forKey: "globalOverlayPosition") ?? "top",
            accessorySettings: manager.accessorySettings,
            currentVolume: relay.currentVolume,
            isMuted: relay.isMuted,
            currentBrightness: relay.currentBrightness,
            currentAudioDeviceName: relay.currentAudioDeviceName,
            isBatteryInitialized: relay.isBatteryInitialized,
            currentBatteryPercentage: relay.currentBatteryPercentage,
            isPluggedIn: relay.isPluggedIn,
            isEffectivelyFullyCharged: relay.isEffectivelyFullyCharged,
            batteryTimeRemaining: relay.batteryTimeRemaining,
            batteryOverlayMode: relay.batteryOverlayMode,
            mediaTitle: relay.mediaTitle,
            mediaArtist: relay.mediaArtist,
            mediaAlbum: relay.mediaAlbum,
            mediaDuration: relay.mediaDuration,
            mediaElapsedTime: relay.mediaElapsedTime,
            mediaIsPlaying: relay.mediaIsPlaying,
            mediaAction: relay.mediaAction,
            mediaBundleId: relay.mediaBundleId,
            copiedText: relay.copiedText,
            clipboardAction: relay.clipboardAction,
            clipboardSourceApp: relay.clipboardSourceApp,
            clipboardSourceFolder: relay.clipboardSourceFolder,
            clipboardMetadataSize: relay.clipboardMetadataSize,
            isClipboardMasked: relay.isClipboardMasked,
            isClipboardCycling: relay.isClipboardCycling,
            displayedFocusModeActive: relay.displayedFocusModeActive,
            displayedFocusModeName: relay.displayedFocusModeName,
            displayedFocusColorName: relay.displayedFocusColorName,
            displayedFocusSymbol: relay.displayedFocusSymbol,
            lastActiveFocusModeName: relay.lastActiveFocusModeName,
            lastActiveFocusSymbol: relay.lastActiveFocusSymbol,
            isFocusReminder: relay.isFocusReminder,
            isFocusSwitched: relay.isFocusSwitched,
            activeFocusDetails: relay.activeFocusDetails,
            lastEndedFocusDetails: relay.lastEndedFocusDetails,
            isMicActive: relay.isMicActive,
            isMicMuteReminder: relay.isMicMuteReminder,
            isSwitchingMic: relay.isSwitchingMic,
            activeMicName: relay.activeMicName,
            currentMicDeviceName: relay.currentMicDeviceName,
            activeMicClientName: relay.activeMicClientName,
            activeMicClientBundleID: relay.activeMicClientBundleID,
            airpodsDeviceName: relay.airpodsDeviceName,
            airpodsLeftBattery: relay.airpodsLeftBattery,
            airpodsLeftCharging: relay.airpodsLeftCharging,
            airpodsRightBattery: relay.airpodsRightBattery,
            airpodsRightCharging: relay.airpodsRightCharging,
            airpodsCaseBattery: relay.airpodsCaseBattery,
            airpodsCaseCharging: relay.airpodsCaseCharging
        )
    }

    func restore(manager: MediaKeyManager, relay: OverlayStateRelay) {
        manager.overlayStyle = overlayStyle
        manager.overlayColorMode = overlayColorMode
        manager.cornerRoundingMultiplier = cornerRoundingMultiplier
        UserDefaults.standard.set(enableMinimalMode, forKey: "enableMinimalMode")
        UserDefaults.standard.set(enableCloseButton, forKey: "enableCloseButton")
        UserDefaults.standard.set(recordingModePermanentOverlays, forKey: "recordingModePermanentOverlays")
        UserDefaults.standard.set(overlayPositionMode, forKey: "overlayPositionMode")
        UserDefaults.standard.set(globalOverlayPosition, forKey: "globalOverlayPosition")
        manager.accessorySettings = accessorySettings

        relay.currentVolume = currentVolume
        relay.isMuted = isMuted
        relay.currentBrightness = currentBrightness
        relay.currentAudioDeviceName = currentAudioDeviceName

        relay.isBatteryInitialized = isBatteryInitialized
        relay.currentBatteryPercentage = currentBatteryPercentage
        relay.isPluggedIn = isPluggedIn
        relay.isEffectivelyFullyCharged = isEffectivelyFullyCharged
        relay.batteryTimeRemaining = batteryTimeRemaining
        relay.batteryOverlayMode = batteryOverlayMode

        relay.mediaTitle = mediaTitle
        relay.mediaArtist = mediaArtist
        relay.mediaAlbum = mediaAlbum
        relay.mediaDuration = mediaDuration
        relay.mediaElapsedTime = mediaElapsedTime
        relay.mediaIsPlaying = mediaIsPlaying
        relay.mediaAction = mediaAction
        relay.mediaBundleId = mediaBundleId

        relay.copiedText = copiedText
        relay.clipboardAction = clipboardAction
        relay.clipboardSourceApp = clipboardSourceApp
        relay.clipboardSourceFolder = clipboardSourceFolder
        relay.clipboardMetadataSize = clipboardMetadataSize
        relay.isClipboardMasked = isClipboardMasked
        relay.isClipboardCycling = isClipboardCycling

        relay.displayedFocusModeActive = displayedFocusModeActive
        relay.displayedFocusModeName = displayedFocusModeName
        relay.displayedFocusColorName = displayedFocusColorName
        relay.displayedFocusSymbol = displayedFocusSymbol
        relay.lastActiveFocusModeName = lastActiveFocusModeName
        relay.lastActiveFocusSymbol = lastActiveFocusSymbol
        relay.isFocusReminder = isFocusReminder
        relay.isFocusSwitched = isFocusSwitched
        relay.activeFocusDetails = activeFocusDetails
        relay.lastEndedFocusDetails = lastEndedFocusDetails

        relay.isMicActive = isMicActive
        relay.isMicMuteReminder = isMicMuteReminder
        relay.isSwitchingMic = isSwitchingMic
        relay.activeMicName = activeMicName
        relay.currentMicDeviceName = currentMicDeviceName
        relay.activeMicClientName = activeMicClientName
        relay.activeMicClientBundleID = activeMicClientBundleID

        relay.airpodsDeviceName = airpodsDeviceName
        relay.airpodsLeftBattery = airpodsLeftBattery
        relay.airpodsLeftCharging = airpodsLeftCharging
        relay.airpodsRightBattery = airpodsRightBattery
        relay.airpodsRightCharging = airpodsRightCharging
        relay.airpodsCaseBattery = airpodsCaseBattery
        relay.airpodsCaseCharging = airpodsCaseCharging
    }
}

struct TrailerDemoControlRow: View {
    @ObservedObject private var demoManager = TrailerDemoManager.shared

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Trailer Demo Mode")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                Text("Play the timed desktop showcase or display all 4 styles enlarged at screen center for capture.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            Spacer()
            HStack(spacing: 8) {
                Button(demoManager.activeMode == .timeline ? "Stop Demo" : "Start Demo") {
                    if demoManager.activeMode == .timeline {
                        demoManager.stopDemo()
                    } else {
                        demoManager.startDemo()
                    }
                }
                .disabled(demoManager.isRunning && demoManager.activeMode != .timeline)

                Button(demoManager.activeMode == .stylesShowcase ? "Stop Styles" : "4 Styles") {
                    if demoManager.activeMode == .stylesShowcase {
                        demoManager.stopDemo()
                    } else {
                        demoManager.startStylesShowcase()
                    }
                }
                .disabled(demoManager.isRunning && demoManager.activeMode != .stylesShowcase)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
    }
}
