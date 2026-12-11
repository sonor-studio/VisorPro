import Foundation
import AppKit
import SwiftUI
import Combine
import TelemetryClient

@MainActor
class VisorProWindowManager: ObservableObject {
    static let shared = VisorProWindowManager()
    static let panelPadding: CGFloat = 36.0
    static let systemSidePadding: CGFloat = 28.0
    static let systemTopPadding: CGFloat = 10.0
    static let systemBottomPadding: CGFloat = 28.0

    var windows: [String: NSWindow] = [:]
    private var targetOrigins: [String: NSPoint] = [:]
    private var logicalTargetOrigins: [String: NSPoint] = [:]
    private(set) var cachedScreens: [NSScreen] = NSScreen.screens
    private var shownPanels: Set<String> = []
    private var exitingPanels: Set<String> = []
    private var cancellables = Set<AnyCancellable>()
    private var overlayTimestamps: [String: Date] = [:]
    private var animatingEntryPanels: Set<String> = []
    private var reportedTelemetryTimestamps: [String: Date] = [:]
    private var lastCaseOpenSoundEventId: UUID?
    private var heartbeatTimer: AnyCancellable?
    private var pendingCollapseWorkItems: [String: DispatchWorkItem] = [:]
    private var expandedOverlayWidths: [String: CGFloat] = [:]
    private var expandedOverlayHeights: [String: CGFloat] = [:]

    struct ActiveOverlay: Identifiable, Equatable {
        let id: String
        let type: OverlayType
        let position: String
        let notification: DeviceNotification?

        static func == (lhs: ActiveOverlay, rhs: ActiveOverlay) -> Bool {
            lhs.id == rhs.id && lhs.type == rhs.type && lhs.notification == rhs.notification
        }
    }

    private init() {
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.cachedScreens = NSScreen.screens
                self.updateWindows()
            }
        }

        // Listen for overlay state changes (show/hide) via targeted notification.
        // This replaces the overly-broad objectWillChange.sink which fired on EVERY
        // MediaKeyManager property change (including settings edits in the dashboard).
        NotificationCenter.default.publisher(for: .visorProOverlayStateChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateWindows()
                self?.ensureHeartbeatRunning()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .compactMap { _ in UserDefaults.standard.string(forKey: "overlayStyle") }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateWindows()
            }
            .store(in: &cancellables)

        // Only observe swipe-related properties (the only high-frequency state
        // that VisorProWindowManager needs beyond show/hide notifications).
        SwipeStateRelay.shared.$swipeOffsets
            .throttle(for: .milliseconds(16), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] _ in
                self?.updateWindows()
            }
            .store(in: &cancellables)

        SwipeStateRelay.shared.$activeSwipeIds
            .throttle(for: .milliseconds(16), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] _ in
                self?.updateWindows()
            }
            .store(in: &cancellables)

        // Migrate legacy unconfigurable default ("default" / nil) to "fluid_bounce" for all users
        if UserDefaults.standard.object(forKey: "hasMigratedOverlayAnimationToFluid") == nil {
            if UserDefaults.standard.string(forKey: "overlayAnimationType") == nil || UserDefaults.standard.string(forKey: "overlayAnimationType") == "default" {
                UserDefaults.standard.set("fluid_bounce", forKey: "overlayAnimationType")
            }
            UserDefaults.standard.set(true, forKey: "hasMigratedOverlayAnimationToFluid")
        }

        if UserDefaults.standard.string(forKey: "overlayAnimationType") == "slide" {
            UserDefaults.standard.set("fade", forKey: "overlayAnimationType")
        }

        // Start initial heartbeat — it will auto-stop when no panels are active
        ensureHeartbeatRunning()
    }

    /// Starts the 0.25s heartbeat timer if it's not already running.
    /// The timer auto-stops when there are no active overlay panels.
    private func ensureHeartbeatRunning() {
        guard heartbeatTimer == nil else { return }
        heartbeatTimer = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.windows.isEmpty {
                    // No active panels — stop the heartbeat to save CPU
                    self.heartbeatTimer?.cancel()
                    self.heartbeatTimer = nil
                } else if self.animatingEntryPanels.isEmpty && self.exitingPanels.isEmpty {
                    self.updateWindows()
                }
            }
    }

    private func closePanel(id: String, window: NSWindow) {
        (window as? VisorProOverlayPanel)?.isBeingClosed = true
        window.orderOut(nil)
        window.contentView = nil
        window.close()

        self.windows.removeValue(forKey: id)
        self.targetOrigins.removeValue(forKey: id)
        self.expandedOverlayWidths.removeValue(forKey: id)
        self.expandedOverlayHeights.removeValue(forKey: id)
        self.shownPanels.remove(id)
        self.exitingPanels.remove(id)

        MediaKeyManager.shared.updateCanShowLastOverlay()
    }

    var isAnyOverlayVisible: Bool {
        !windows.isEmpty || !allActiveOverlays.isEmpty || !OverlayStateRelay.shared.closingPanels.isEmpty
    }

    var allActiveOverlays: [ActiveOverlay] {
        let relay = OverlayStateRelay.shared
        var active: [ActiveOverlay] = []

        let volumeOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "volumeOverlayPosition")
        let batteryOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "batteryOverlayPosition")
        let brightnessOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "brightnessOverlayPosition")
        let keyboardBrightnessOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "keyboardBrightnessOverlayPosition")
        let copyOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "copyOverlayPosition")
        let capsLockOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "capsLockOverlayPosition")

        let showBattery = relay.showChargingStatus || relay.showLowBatteryWarning || relay.showUnpluggedStatus

        if relay.showVolumeIndicator { active.append(ActiveOverlay(id: "volume", type: .volume, position: volumeOverlayPosition, notification: nil)) }
        if relay.showBrightnessIndicator { active.append(ActiveOverlay(id: "brightness", type: .brightness, position: brightnessOverlayPosition, notification: nil)) }
        if relay.showKeyboardBrightnessIndicator { active.append(ActiveOverlay(id: "keyboardBrightness", type: .keyboardBrightness, position: keyboardBrightnessOverlayPosition, notification: nil)) }
        if showBattery {
            let batId: String = {
                switch relay.batteryOverlayMode {
                case .warning: return "battery_warning"
                case .unplugged: return "battery_unplugged"
                case .charging: return "battery_charging"
                }
            }()
            active.append(ActiveOverlay(id: batId, type: .battery, position: batteryOverlayPosition, notification: nil))
        }
        if relay.showCopyIndicator { active.append(ActiveOverlay(id: "copy", type: .copy, position: copyOverlayPosition, notification: nil)) }
        if relay.showCapsLockIndicator { active.append(ActiveOverlay(id: "capsLock", type: .capsLock, position: capsLockOverlayPosition, notification: nil)) }
        let surveyOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "surveyOverlayPosition")
        if relay.showSurveyIndicator { active.append(ActiveOverlay(id: "survey", type: .survey, position: surveyOverlayPosition, notification: nil)) }

        let btPos = MediaKeyManager.shared.getOverlayPosition(for: "bluetoothOverlayPosition")
        for notif in relay.activeBluetoothNotifications {
            active.append(ActiveOverlay(id: "bluetooth_\(notif.id)", type: .bluetooth, position: btPos, notification: notif))
        }

        if relay.showSmartRoutingIndicator {
            active.append(ActiveOverlay(id: "smartRouting", type: .smartRouting, position: btPos, notification: nil))
        }

        let langPos = MediaKeyManager.shared.getOverlayPosition(for: "languageOverlayPosition")
        if relay.showLanguageIndicator { active.append(ActiveOverlay(id: "language", type: .language, position: langPos, notification: nil)) }

        let mediaPos = MediaKeyManager.shared.getOverlayPosition(for: "mediaOverlayPosition")
        if relay.showMediaIndicator { active.append(ActiveOverlay(id: "media", type: .media, position: mediaPos, notification: nil)) }

        let themePos = MediaKeyManager.shared.getOverlayPosition(for: "themeOverlayPosition")
        if relay.showThemeIndicator { active.append(ActiveOverlay(id: "theme", type: .theme, position: themePos, notification: nil)) }

        let focusPos = MediaKeyManager.shared.getOverlayPosition(for: "focusOverlayPosition")
        if relay.showFocusIndicator { active.append(ActiveOverlay(id: "focus", type: .focus, position: focusPos, notification: nil)) }

        let micPos = MediaKeyManager.shared.getOverlayPosition(for: "micOverlayPosition")
        if relay.showMicIndicator { active.append(ActiveOverlay(id: "mic", type: .mic, position: micPos, notification: nil)) }

        let camPos = MediaKeyManager.shared.getOverlayPosition(for: "cameraOverlayPosition")
        if relay.showCameraIndicator { active.append(ActiveOverlay(id: "camera", type: .camera, position: camPos, notification: nil)) }

        let locPos = MediaKeyManager.shared.getOverlayPosition(for: "locationOverlayPosition")
        if relay.showLocationIndicator { active.append(ActiveOverlay(id: "location", type: .location, position: locPos, notification: nil)) }

        let wifiPos = MediaKeyManager.shared.getOverlayPosition(for: "wifiOverlayPosition")
        if relay.showWiFiIndicator { active.append(ActiveOverlay(id: "wifi", type: .wifi, position: wifiPos, notification: nil)) }

        let datePos = MediaKeyManager.shared.getOverlayPosition(for: "dateOverlayPosition")
        if relay.showDateIndicator { active.append(ActiveOverlay(id: "date", type: .date, position: datePos, notification: nil)) }

        let periPos = MediaKeyManager.shared.getOverlayPosition(for: "peripheralOverlayPosition")
        for notif in relay.activePeripheralNotifications {
            active.append(ActiveOverlay(id: "peripheral_\(notif.id)", type: .peripheral, position: periPos, notification: notif))
        }

        let displayPos = MediaKeyManager.shared.getOverlayPosition(for: "displayOverlayPosition")
        for notif in relay.activeDisplayNotifications {
            active.append(ActiveOverlay(id: "display_\(notif.id)", type: .display, position: displayPos, notification: notif))
        }

        let ramPos = MediaKeyManager.shared.getOverlayPosition(for: "ramOverlayPosition")
        if relay.showRamIndicator { active.append(ActiveOverlay(id: "ram", type: .ram, position: ramPos, notification: nil)) }
        let cpuPos = MediaKeyManager.shared.getOverlayPosition(for: "cpuOverlayPosition")
        if relay.showCpuIndicator { active.append(ActiveOverlay(id: "cpu", type: .cpu, position: cpuPos, notification: nil)) }
        let trashPos = MediaKeyManager.shared.getOverlayPosition(for: "trashOverlayPosition")
        if relay.showTrashIndicator { active.append(ActiveOverlay(id: "trash", type: .trash, position: trashPos, notification: nil)) }

        let fileDeletedPos = MediaKeyManager.shared.getOverlayPosition(for: "fileDeletedOverlayPosition")
        if relay.showFileDeletedIndicator { active.append(ActiveOverlay(id: "fileDeleted", type: .fileDeleted, position: fileDeletedPos, notification: nil)) }

        let accBatPos = MediaKeyManager.shared.getOverlayPosition(for: "batteryOverlayPosition")
        if relay.showAccessoryBatteryIndicator {
            active.append(ActiveOverlay(id: "accessoryBattery", type: .accessoryBattery, position: accBatPos, notification: nil))
        }
        if relay.showAirpodsGroupBatteryIndicator {
            let isAirPodsIOSCard: Bool = {
                let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
                guard isSysOrClassic else { return false }
                let settings = MediaKeyManager.shared.airPodsSettings()
                return settings.caseOpenStyle == "iosCard"
            }()
            let pos = isAirPodsIOSCard ? "bottom_center" : accBatPos
            active.append(ActiveOverlay(id: "airpodsGroupBattery", type: .airpodsGroupBattery, position: pos, notification: nil))
        }

        if relay.showAirPodsModeIndicator {
            let pos = MediaKeyManager.shared.getOverlayPosition(for: "bluetoothOverlayPosition")
            active.append(ActiveOverlay(id: "airpodsMode", type: .airpodsMode, position: pos, notification: nil))
        }

        let currentStyle = MediaKeyManager.shared.effectiveOverlayStyle
        let isSingleOverlayStyle = (currentStyle == "system" || currentStyle == "classic")
        let limit = isSingleOverlayStyle ? 1 : max(1, MediaKeyManager.shared.maxSimultaneousNotifications)

        let now = Date()
        for overlay in active {
            if let triggerTime = MediaKeyManager.shared.overlayTriggerTimes[overlay.id] {
                self.overlayTimestamps[overlay.id] = triggerTime
            } else if self.overlayTimestamps[overlay.id] == nil {
                self.overlayTimestamps[overlay.id] = now
            }
        }
        let activeIds = Set(active.map { $0.id })
        for id in self.overlayTimestamps.keys {
            if !activeIds.contains(id) {
                self.overlayTimestamps.removeValue(forKey: id)
            }
        }

        // In Classic style, ALL overlays occupy the exact same fixed screen center-bottom position,
        // so globally only 1 overlay can ever be shown at a time. The newest one replaces the older ones.
        if currentStyle == "classic" {
            let sortedOverlays = active.sorted { (self.overlayTimestamps[$0.id] ?? now) > (self.overlayTimestamps[$1.id] ?? now) }
            if let newest = sortedOverlays.first {
                for older in sortedOverlays.dropFirst() {
                    Task { @MainActor in
                        MediaKeyManager.shared.forceHide(overlayId: older.id)
                    }
                }
                return [newest]
            }
            return []
        }

        let topCandidates = active.filter { $0.position.hasPrefix("top") }
        let topToKeep = Set(topCandidates.sorted { (self.overlayTimestamps[$0.id] ?? now) > (self.overlayTimestamps[$1.id] ?? now) }.prefix(limit).map { $0.id })

        let bottomCandidates = active.filter { $0.position.hasPrefix("bottom") }
        let bottomToKeep = Set(bottomCandidates.sorted { (self.overlayTimestamps[$0.id] ?? now) > (self.overlayTimestamps[$1.id] ?? now) }.prefix(limit).map { $0.id })

        let centerCandidates = active.filter { !$0.position.hasPrefix("top") && !$0.position.hasPrefix("bottom") }
        let centerToKeep = Set(centerCandidates.sorted { (self.overlayTimestamps[$0.id] ?? now) > (self.overlayTimestamps[$1.id] ?? now) }.prefix(limit).map { $0.id })

        var finalActive: [ActiveOverlay] = []
        for overlay in active {
            if topToKeep.contains(overlay.id) || bottomToKeep.contains(overlay.id) || centerToKeep.contains(overlay.id) {
                finalActive.append(overlay)
            } else {
                Task { @MainActor in
                    MediaKeyManager.shared.forceHide(overlayId: overlay.id)
                }
            }
        }

        return finalActive
    }

    private func getCategoryForTelemetry(type: OverlayType) -> String? {
        switch type {
        case .volume: return "Volume"
        case .brightness: return "Brightness"
        case .keyboardBrightness: return "Keyboard Brightness"
        case .battery, .accessoryBattery, .airpodsGroupBattery: return "Battery"
        case .copy: return "Clipboard"
        case .date: return "Date"
        case .media: return "Media"
        case .wifi: return "Wi-Fi"
        case .bluetooth, .airpodsMode: return "Bluetooth"
        case .mic, .camera, .location: return "Privacy"
        case .theme: return "Theme"
        case .focus: return "Focus Mode"
        case .peripheral: return "Peripherals"
        case .display: return "Displays"
        case .ram, .cpu: return "System"
        case .trash: return "Trash"
        default: return nil // Dropping survey, capsLock, fileDeleted, smartRouting, etc.
        }
    }

    private func syncMenuBarIcon(for active: [ActiveOverlay]) {
        guard MediaKeyManager.shared.effectiveOverlayStyle == "system" else { return }
        let activeSymbol: String? = {
            guard let topOverlay = active.first else { return nil }
            switch topOverlay.type {
            case .volume:
                return MediaKeyManager.shared.isMuted ? "speaker.slash.fill" : "speaker.wave.3.fill"
            case .brightness:
                return "sun.max.fill"
            case .keyboardBrightness:
                return "keyboard"
            case .battery:
                return "battery.100"
            case .copy:
                let action = OverlayStateRelay.shared.clipboardAction
                switch action {
                case "cut": return "scissors"
                case "paste": return "list.clipboard.fill"
                case "cyclePaste": return "arrow.triangle.swap"
                default: return "doc.on.clipboard.fill"
                }
            case .capsLock:
                return "capslock.fill"
            case .bluetooth:
                if let notif = topOverlay.notification {
                    let name = notif.deviceName.lowercased()
                    if name.contains("airpod") || notif.id.hasPrefix("AIRPODS_CONNECTION") {
                        return "airpodspro"
                    } else if name.contains("headphone") || name.contains("headset") {
                        return "headphones"
                    } else if name.contains("mouse") || name.contains("mysz") {
                        return "magicmouse"
                    } else if name.contains("keyboard") || name.contains("klawiatura") {
                        return "keyboard"
                    } else if name.contains("trackpad") {
                        return "magicpad"
                    }
                }
                return "headphones"
            case .wifi:
                return OverlayStateRelay.shared.wiFiIsHotspot ? "personalhotspot" : "wifi"
            case .focus:
                return "moon.fill"
            case .airpodsMode, .airpodsGroupBattery, .accessoryBattery, .smartRouting:
                return "airpodspro"
            case .theme:
                return "circle.lefthalf.filled"
            case .trash, .fileDeleted:
                return "trash.fill"
            case .display:
                return "display"
            case .mic:
                return "mic.fill"
            case .camera:
                return "camera.fill"
            case .location:
                return "location.fill"
            case .media:
                return "music.note"
            case .language:
                return "character.bubble.fill"
            case .peripheral:
                return "computermouse.fill"
            case .date:
                return "calendar"
            case .cpu, .ram:
                return "cpu"
            default:
                return "bell.fill"
            }
        }()
        MenuBarManager.shared.morphIcon(to: activeSymbol)
    }

    private func reportOverlayTelemetry(for active: [ActiveOverlay]) {
        guard !TelemetryHelper.isDevelopmentEnvironment else { return }
        for overlay in active {
            guard let triggerTime = self.overlayTimestamps[overlay.id] else { continue }
            if self.reportedTelemetryTimestamps[overlay.id] != triggerTime {
                self.reportedTelemetryTimestamps[overlay.id] = triggerTime
                if let cleanCategoryName = getCategoryForTelemetry(type: overlay.type) {
                    let currentStyle = MediaKeyManager.shared.overlayStyle
                    let effectiveStyle = MediaKeyManager.shared.effectiveOverlayStyle
                    let animType = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"
                    let sizeMode = (effectiveStyle == "default" || effectiveStyle == "capsule") ? OverlaySizeMode.current.rawValue : "not_applicable"

                    var params: [String: String] = [
                        "overlay_type": cleanCategoryName,
                        "design_studio_style": currentStyle,
                        "design_studio_effective_style": effectiveStyle,
                        "design_studio_animation": animType,
                        "design_studio_size_mode": sizeMode
                    ]
                    if overlay.type == .focus {
                        let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode")
                        params["focus_detailed_mode"] = isDetailed ? "true" : "false"
                        params["focus_mode_style"] = isDetailed ? "detailed" : "standard"
                    }
                    if overlay.type == .airpodsGroupBattery {
                        let settings = MediaKeyManager.shared.airPodsSettings()
                        params["airpods_case_overlay_style"] = settings.caseOpenStyle
                        params["airpods_case_overlay_duration"] = settings.caseOpenBehavior
                    }
                    TelemetryHelper.signal("OverlayDisplayed", parameters: params)
                }
            }
        }
    }

    private func resolveTargetScreens() -> [NSScreen] {
        var uniqueScreens: [NSScreen] = []
        var seenOrigins = Set<String>()
        for screen in cachedScreens {
            let originKey = "\(Int(screen.frame.origin.x)),\(Int(screen.frame.origin.y))"
            if !seenOrigins.contains(originKey) {
                seenOrigins.insert(originKey)
                uniqueScreens.append(screen)
            }
        }

        if OverlayStateRelay.shared.forceSingleScreenForDisplayTransition && !uniqueScreens.isEmpty {
            uniqueScreens = [uniqueScreens[0]]
        }

        let displayTarget = UserDefaults.standard.string(forKey: "overlayDisplayTarget") ?? "all"
        var finalScreens: [NSScreen] = []
        if displayTarget == "all" {
            finalScreens = uniqueScreens
        } else if displayTarget == "main" {
            if let mainScreen = uniqueScreens.first {
                finalScreens.append(mainScreen)
            }
        } else if displayTarget.starts(with: "screen_") {
            let targetIdStr = displayTarget.replacingOccurrences(of: "screen_", with: "")
            if let targetId = UInt32(targetIdStr),
               let screen = uniqueScreens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey(rawValue: "NSScreenNumber")] as? CGDirectDisplayID) == targetId }) {
                finalScreens.append(screen)
            } else if let mainScreen = uniqueScreens.first { // fallback
                finalScreens.append(mainScreen)
            }
        } else {
            let mouseLoc = NSEvent.mouseLocation
            if let activeScreen = uniqueScreens.first(where: { NSMouseInRect(mouseLoc, $0.frame, false) }) {
                finalScreens = [activeScreen]
            } else if let mainScreen = uniqueScreens.first {
                finalScreens = [mainScreen]
            }
        }
        return finalScreens
    }

    func updateWindows() {
        let active = allActiveOverlays

        syncMenuBarIcon(for: active)
        reportOverlayTelemetry(for: active)

        let finalScreens = resolveTargetScreens()

        var targetWindowIds: Set<String> = []
        for overlay in active {
            for (screenIndex, _) in finalScreens.enumerated() {
                targetWindowIds.insert("\(overlay.id)_screen_\(screenIndex)")
            }
        }

        var rescuedPanels: Set<String> = []
        for (id, window) in windows {
            if !targetWindowIds.contains(id) {
                if exitingPanels.contains(id) { continue }

                let overlayId = String(id.split(separator: "_screen_").first ?? "")
                let isOverlayStillActive = active.contains { $0.id == overlayId }

                if isOverlayStillActive {
                    // Screen vanished. Hide immediately so macOS doesn't snap the orphaned window to the main display.
                    closePanel(id: id, window: window)
                } else {
                    exitingPanels.insert(id)
                    let currentSwipeOffset = SwipeStateRelay.shared.swipeOffsets[overlayId] ?? 0.0

                    let isAirPodsIOSCard: Bool = {
                        guard overlayId == "airpodsGroupBattery" else { return false }
                        let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
                        guard isSysOrClassic else { return false }
                        let settings = MediaKeyManager.shared.airPodsSettings()
                        return settings.caseOpenStyle == "iosCard"
                    }()

                    if isAirPodsIOSCard {
                        let endOrigin = NSPoint(x: window.frame.origin.x, y: (window.screen?.frame.origin.y ?? 0) - window.frame.height)
                        NSAnimationContext.runAnimationGroup({ ctx in
                            ctx.duration = 0.25
                            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                            window.animator().setFrame(NSRect(origin: endOrigin, size: window.frame.size), display: false)
                            window.animator().alphaValue = 0.0
                        }, completionHandler: {
                            Task { @MainActor in
                                self.closePanel(id: id, window: window)
                            }
                        })
                    } else if abs(currentSwipeOffset) > 30 {
                        NSAnimationContext.runAnimationGroup({ ctx in
                            ctx.duration = 0.1
                            window.animator().alphaValue = 0.0
                        }, completionHandler: {
                            Task { @MainActor in
                                MediaKeyManager.shared.swipeOffsets[overlayId] = 0
                                self.closePanel(id: id, window: window)
                            }
                        })
                    } else {
                        let animType = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"

                        // Notify SwiftUI IMMEDIATELY (synchronously) so the view's exit animation begins on frame 0
                        OverlayStateRelay.shared.closingPanels.insert(overlayId)

                        let exitDuration: Double
                        switch animType {
                        case "system":
                            exitDuration = 0.16
                        case "fade", "slide":
                            exitDuration = 0.18
                        case "ripple", "flip":
                            exitDuration = 0.22
                        case "unfold", "pop", "scale":
                            exitDuration = 0.20
                        case "fluid_drop":
                            exitDuration = 0.24
                        default:
                            exitDuration = 0.18
                        }

                        // Unified spatial & exit animation handled inside SingleOverlayContainer in SwiftUI
                        DispatchQueue.main.asyncAfter(deadline: .now() + exitDuration + 0.03) {
                            Task { @MainActor in
                                OverlayStateRelay.shared.closingPanels.remove(overlayId)
                                if self.exitingPanels.contains(id) {
                                    self.closePanel(id: id, window: window)
                                }
                            }
                        }
                    }
                }
            } else {
                if exitingPanels.contains(id) {
                    exitingPanels.remove(id)
                    rescuedPanels.insert(id)
                    let overlayId = String(id.split(separator: "_screen_").first ?? "")
                    DispatchQueue.main.async {
                        OverlayStateRelay.shared.closingPanels.remove(overlayId)
                    }
                }
            }
        }

        let currentStyle = MediaKeyManager.shared.effectiveOverlayStyle
        let isSingleOverlayStyle = (currentStyle == "system" || currentStyle == "classic")
        let limit = isSingleOverlayStyle ? 1 : max(1, MediaKeyManager.shared.maxSimultaneousNotifications)
        let topOverlays = active.filter { $0.position.hasPrefix("top") }
        let bottomOverlays = active.filter { $0.position.hasPrefix("bottom") }
        let centerOverlays = active.filter { !$0.position.hasPrefix("top") && !$0.position.hasPrefix("bottom") }

        for (screenIndex, screen) in finalScreens.enumerated() {
            let screenSize = screen.visibleFrame.size
            let screenOrigin = screen.visibleFrame.origin
            let isCurrentFullScreen = isFullScreen(on: screen)

            let topPositions = computeLayerPositions(overlays: topOverlays, limit: limit, size: screenSize)
            let bottomPositions = computeLayerPositions(overlays: bottomOverlays, limit: limit, size: screenSize)
            let centerPositions = computeLayerPositions(overlays: centerOverlays, limit: limit, size: screenSize)

            var allPositions = topPositions.merging(bottomPositions) { (current, _) in current }
            allPositions = allPositions.merging(centerPositions) { (current, _) in current }

            for overlay in active {
                let windowId = "\(overlay.id)_screen_\(screenIndex)"

                let isSlider = (overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness)
                let overlayStyle = OverlayStyle.effectiveStyle(for: currentStyle, overlayType: overlay.type)
                let isSystemStyle = overlayStyle == "system"
                let isClassicStyle = overlayStyle == "classic"
                let isAirPodsIOSCard: Bool = {
                    guard overlay.type == .airpodsGroupBattery else { return false }
                    let isSysOrClassic = (isSystemStyle || isClassicStyle)
                    guard isSysOrClassic else { return false }
                    let settings = MediaKeyManager.shared.airPodsSettings()
                    return settings.caseOpenStyle == "iosCard"
                }()
                let currentStyleKey = "\(overlayStyle)_\(isAirPodsIOSCard)"

                let panel: NSWindow
                if let existing = windows[windowId] {
                    if let overlayPanel = existing as? VisorProOverlayPanel, overlayPanel.createdStyleKey != currentStyleKey {
                        closePanel(id: windowId, window: existing)
                        panel = createPanel(for: overlay)
                        windows[windowId] = panel
                    } else {
                        panel = existing
                    }
                } else {
                    panel = createPanel(for: overlay)
                    windows[windowId] = panel
                }

                let theme = MediaKeyManager.shared.overlayTheme
                if isSystemStyle && isSlider {
                    panel.appearance = NSAppearance(named: .vibrantDark)
                } else if theme == "light" {
                    panel.appearance = NSAppearance(named: .vibrantLight)
                } else if theme == "dark" {
                    panel.appearance = NSAppearance(named: .vibrantDark)
                } else {
                    panel.appearance = nil
                }

                let pillWidth = effectiveOverlayWidth(for: overlay)
                let pad = VisorProWindowManager.panelPadding
                let isSystemPill = isSystemStyle && !isAirPodsIOSCard
                let targetPanelWidth = isSystemPill ? (pillWidth + VisorProWindowManager.systemSidePadding * 2) : (pillWidth + (pad * 2))
                let targetHeight: CGFloat = {
                    if isAirPodsIOSCard { return 282.0 }
                    if isSystemStyle {
                        let isSlider = (overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness)
                        return isSlider ? 64.0 : (overlay.type == .survey ? 180.0 : 52.0)
                    } else if isClassicStyle {
                        if overlay.type == .survey {
                            return 180.0
                        } else if overlay.type == .airpodsGroupBattery {
                            return 140.0
                        }
                        return 200.0
                    } else {
                        let bigBonus: CGFloat = (OverlaySizeMode.effectiveMode(for: currentStyle) == .big && overlay.type != .survey) ? OverlaySizeMode.bigHeightBonus : 0
                        if overlay.type == .battery {
                            let manager = MediaKeyManager.shared
                            let isFullyCharged = manager.currentBatteryPercentage == 100 || manager.isEffectivelyFullyCharged
                            return (isFullyCharged ? 56.0 : 72.0) + bigBonus
                        } else if overlay.type == .airpodsGroupBattery {
                            return 134.0 + bigBonus
                        } else if overlay.type == .media {
                            return 72.0 + bigBonus
                        } else if overlay.type == .survey {
                            return 180.0
                        } else {
                            return 56.0 + bigBonus
                        }
                    }
                }()

                if let overlayPanel = panel as? VisorProOverlayPanel {
                    if isSystemStyle || overlay.position.hasPrefix("top") {
                        overlayPanel.anchorMode = .top
                    } else if isClassicStyle || overlay.position.hasPrefix("bottom") {
                        overlayPanel.anchorMode = .bottom
                    } else {
                        overlayPanel.anchorMode = .center
                    }
                }

                let x: CGFloat
                if isAirPodsIOSCard {
                    x = screen.frame.origin.x + (screen.frame.width / 2)
                } else if isSystemStyle {
                    let centerOnFullScreen = UserDefaults.standard.object(forKey: "centerSystemOverlayOnFullScreen") as? Bool ?? MediaKeyManager.shared.centerSystemOverlayOnFullScreen
                    if isCurrentFullScreen && centerOnFullScreen {
                        x = screen.frame.origin.x + (screen.frame.width / 2)
                    } else {
                        x = MenuBarIconTracker.shared.getIconCenter(for: overlay.type.rawValue, in: screen, pillWidth: pillWidth)
                    }
                } else if isClassicStyle {
                    x = screen.frame.origin.x + (screen.frame.width / 2)
                } else {
                    x = (allPositions[overlay.id] ?? (screenSize.width / 2)) + screenOrigin.x
                }

                let yCenter = yPos(for: overlay.position, in: screenSize, targetHeight: targetHeight) + screenOrigin.y

                let currentWidth = expandedOverlayWidths[windowId] ?? targetPanelWidth
                let currentHeight = expandedOverlayHeights[windowId] ?? panel.frame.height

                let rawOriginX = x - (currentWidth / 2)
                let originX: CGFloat
                if expandedOverlayWidths[windowId] != nil {
                    let sidePad = isSystemPill ? VisorProWindowManager.systemSidePadding : 0.0
                    let minX = screen.visibleFrame.minX + 6.0 - sidePad
                    let maxX = screen.visibleFrame.maxX - currentWidth - 6.0 + sidePad
                    originX = round(max(minX, min(rawOriginX, maxX)))
                } else {
                    originX = rawOriginX
                }

                let originY: CGFloat
                if isAirPodsIOSCard {
                    originY = screen.visibleFrame.origin.y + 20.0 - pad
                } else if isSystemStyle {
                    let menuBarH = max(24.0, screen.frame.maxY - screen.visibleFrame.maxY)
                    let pillTop = screen.frame.maxY - menuBarH - 11.0
                    originY = pillTop - currentHeight + VisorProWindowManager.systemTopPadding
                } else if isClassicStyle {
                    // Apple OS X classic HUD is rigidly positioned: centered horizontally, bottom edge 140 pt from display bottom
                    originY = screen.frame.origin.y + 140.0 - pad
                } else if overlay.position.hasPrefix("top") {
                    let calculatedY = (yCenter + (targetHeight / 2) + pad) - currentHeight
                    // In full-screen mode on macOS, leave at least 12pt buffer below screen top so mouse hits macOS menu bar trigger
                    if isCurrentFullScreen {
                        let maxAllowedOriginY = screen.frame.maxY - currentHeight - 12.0
                        originY = min(calculatedY, maxAllowedOriginY)
                    } else {
                        originY = calculatedY
                    }
                } else if overlay.position.hasPrefix("bottom") {
                    originY = yCenter - (targetHeight / 2) - pad
                } else {
                    originY = yCenter - (currentHeight / 2)
                }

                let swipeOffset = SwipeStateRelay.shared.swipeOffsets[overlay.id] ?? 0.0
                let originY_withOffset = originY - swipeOffset

                let targetOrigin = NSPoint(x: originX, y: originY_withOffset)

                if let last = targetOrigins[windowId], abs(last.y - originY) > 2000 {
                    if let stalePanel = windows[windowId] {
                        closePanel(id: windowId, window: stalePanel)
                        DispatchQueue.main.async { self.updateWindows() }
                        continue
                    }
                }

                let isFirstShow = !shownPanels.contains(windowId)
                let logicalTarget = NSPoint(x: x, y: (isClassicStyle ? (originY + currentHeight / 2) : yCenter) - swipeOffset)

                if isFirstShow {
                    shownPanels.insert(windowId)
                    targetOrigins[windowId] = targetOrigin
                    logicalTargetOrigins[windowId] = logicalTarget
                    animatingEntryPanels.insert(windowId)

                    if overlay.type == .airpodsGroupBattery {
                        let eventId = MediaKeyManager.shared.airpodsGroupBatteryEventId
                        if self.lastCaseOpenSoundEventId != eventId {
                            self.lastCaseOpenSoundEventId = eventId
                            let settings = MediaKeyManager.shared.airPodsSettings()
                            if settings.notifyOnCaseOpen && !settings.soundOnCaseOpen.isEmpty {
                                MediaKeyManager.shared.playNotificationSound(named: settings.soundOnCaseOpen)
                            }
                        }
                    }

                    let animType = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"
                    let entryDuration: Double = (animType == "fluid_drop" ? 0.28 : (animType == "flip" ? 0.35 : (animType == "system" ? 0.22 : 0.20)))

                    if isAirPodsIOSCard {
                        let startOrigin = NSPoint(x: originX, y: screen.frame.origin.y - currentHeight)
                        panel.alphaValue = 0.0
                        panel.setFrame(NSRect(origin: startOrigin, size: CGSize(width: currentWidth, height: currentHeight)), display: true)
                        panel.orderFrontRegardless()
                        let isSys = (MediaKeyManager.shared.effectiveOverlayStyle == "system")
                        if isSys {
                            panel.makeKey()
                        }

                        DispatchQueue.main.async {
                            NSAnimationContext.runAnimationGroup({ ctx in
                                ctx.duration = 0.35
                                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                                panel.animator().setFrame(NSRect(origin: targetOrigin, size: CGSize(width: currentWidth, height: currentHeight)), display: false)
                                panel.animator().alphaValue = 1.0 - (abs(swipeOffset) / 60.0)
                            }, completionHandler: {
                                Task { @MainActor in
                                    self.animatingEntryPanels.remove(windowId)
                                }
                            })
                        }
                    } else {
                        panel.alphaValue = 1.0 - (abs(swipeOffset) / 60.0)
                        panel.setFrame(NSRect(origin: targetOrigin, size: CGSize(width: currentWidth, height: currentHeight)), display: true)
                        panel.orderFrontRegardless()
                        let isSys = (MediaKeyManager.shared.effectiveOverlayStyle == "system")
                        if isSys {
                            panel.makeKey()
                        }

                        DispatchQueue.main.asyncAfter(deadline: .now() + entryDuration) {
                            Task { @MainActor in
                                self.animatingEntryPanels.remove(windowId)
                            }
                        }
                    }
                } else if !MediaKeyManager.shared.isDisplayTransitioning && !animatingEntryPanels.contains(windowId) {
                    let isRescued = rescuedPanels.contains(windowId)

                    let lastLogicalTarget = logicalTargetOrigins[windowId] ?? logicalTarget
                    let logicalDist = hypot(lastLogicalTarget.x - logicalTarget.x, lastLogicalTarget.y - logicalTarget.y)
                    logicalTargetOrigins[windowId] = logicalTarget

                    let swipeActive = abs(swipeOffset) > 0.1
                    let sizeChanged = abs(panel.frame.width - currentWidth) > 1.0 || abs(panel.frame.height - currentHeight) > 1.0

                    if logicalDist > 1.0 || swipeActive || isRescued || sizeChanged {
                        targetOrigins[windowId] = targetOrigin
                        let isDragging = SwipeStateRelay.shared.activeSwipeIds.contains(overlay.id)

                        if isDragging {
                            panel.setFrame(NSRect(origin: targetOrigin, size: CGSize(width: currentWidth, height: currentHeight)), display: false)
                            panel.alphaValue = 1.0 - (abs(swipeOffset) / 60.0)
                        } else {
                            NSAnimationContext.runAnimationGroup { ctx in
                                ctx.duration = 0.25
                                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                                panel.animator().setFrame(NSRect(origin: targetOrigin, size: CGSize(width: currentWidth, height: currentHeight)), display: false)
                                panel.animator().alphaValue = 1.0 - (abs(swipeOffset) / 60.0)
                            }
                        }
                    }

                    panel.orderFrontRegardless()

                    if let overlayPanel = panel as? VisorProOverlayPanel {
                        let isSys = overlayPanel.isSystemStyle
                        if isSys {
                            if NSApp.keyWindow !== overlayPanel {
                                overlayPanel.makeKey()
                            }
                        }
                    }
                }
            }
        }
    }

    private func createPanel(for overlay: ActiveOverlay) -> NSWindow {
        let w: CGFloat = effectiveOverlayWidth(for: overlay)
        let h: CGFloat

        let style = OverlayStyle.effectiveStyle(for: MediaKeyManager.shared.effectiveOverlayStyle, overlayType: overlay.type)
        if style == "system" {
            if overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness {
                h = 64
            } else if overlay.type == .survey {
                let relay = OverlayStateRelay.shared
                let questionId = relay.activeSurveyQuestionId
                let question = SurveyLibrary.shared.questions.first(where: { $0.id == questionId }) ?? SurveyLibrary.shared.questions.first
                h = question?.height ?? 180
            } else if overlay.type == .airpodsGroupBattery {
                let isSysOrClassic = (style == "system" || style == "classic")
                let settings = MediaKeyManager.shared.airPodsSettings()
                h = (isSysOrClassic && settings.caseOpenStyle == "iosCard") ? 282 : (style == "system" ? 52 : 140)
            } else {
                h = 52
            }
        } else if style == "classic" {
            if overlay.type == .survey {
                let relay = OverlayStateRelay.shared
                let questionId = relay.activeSurveyQuestionId
                let question = SurveyLibrary.shared.questions.first(where: { $0.id == questionId }) ?? SurveyLibrary.shared.questions.first
                h = question?.height ?? 180
            } else if overlay.type == .airpodsGroupBattery {
                h = 140
            } else {
                h = 200
            }
        } else {
            let bigBonus: CGFloat = (OverlaySizeMode.effectiveMode(for: style) == .big && overlay.type != .survey) ? OverlaySizeMode.bigHeightBonus : 0
            if overlay.type == .battery {
                let manager = MediaKeyManager.shared
                let isFullyCharged = manager.currentBatteryPercentage == 100 || manager.isEffectivelyFullyCharged
                h = (isFullyCharged ? 56 : 72) + bigBonus
            } else if overlay.type == .airpodsGroupBattery {
                h = 134 + bigBonus
            } else if overlay.type == .media {
                h = 72 + bigBonus
            } else if overlay.type == .survey {
                let relay = OverlayStateRelay.shared
                let questionId = relay.activeSurveyQuestionId
                let question = SurveyLibrary.shared.questions.first(where: { $0.id == questionId }) ?? SurveyLibrary.shared.questions.first
                h = question?.height ?? 180
            } else {
                h = 56 + bigBonus
            }
        }

        let isSystemPill = (style == "system") && !(overlay.type == .airpodsGroupBattery && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
        let pad = VisorProWindowManager.panelPadding
        let panelW: CGFloat = isSystemPill ? (w + VisorProWindowManager.systemSidePadding * 2) : (w + (pad * 2))
        let panelH: CGFloat = isSystemPill ? (h + VisorProWindowManager.systemTopPadding + VisorProWindowManager.systemBottomPadding) : (h + (pad * 2))
        let panel = VisorProOverlayPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelW, height: panelH),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        let isAirPodsIOSCard = (overlay.type == .airpodsGroupBattery && (style == "system" || style == "classic") && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
        panel.createdStyleKey = "\(style)_\(isAirPodsIOSCard)"
        panel.overlayId = overlay.id
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false

        if overlay.position.hasPrefix("top") {
            panel.anchorMode = .top
        } else if overlay.position.hasPrefix("bottom") {
            panel.anchorMode = .bottom
        } else {
            panel.anchorMode = .center
        }

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false

        let isSlider = (overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness)
        let isSystemStyle = (MediaKeyManager.shared.effectiveOverlayStyle == "system")
        let theme = MediaKeyManager.shared.overlayTheme
        if (isSystemStyle && isSlider) || theme == "dark" {
            panel.appearance = NSAppearance(named: .darkAqua)
        } else if theme == "light" {
            panel.appearance = NSAppearance(named: .aqua)
        } else {
            let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            panel.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        }
        panel.allowsConcurrentViewDrawing = true
        panel.displaysWhenScreenProfileChanges = true

        let view = SingleOverlayContainer(overlay: overlay)
            .environmentObject(MediaKeyManager.shared)
            .environmentObject(OverlayStateRelay.shared)
            .environment(\.controlActiveState, .key)
            .activeMaterialAppearanceIfAvailable()
        let hostingView = TrackingHostingView(rootView: view)
        if #available(macOS 13.0, *) {
            hostingView.sizingOptions = []
        }
        hostingView.overlayId = overlay.id
        panel.contentView = hostingView

        panel.level = .screenSaver
        var behavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        if #available(macOS 13.0, *) {
            behavior.insert(.canJoinAllApplications)
        }
        panel.collectionBehavior = behavior
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = false

        return panel
    }

    static func positionKey(for overlayId: String) -> String {
        if overlayId.hasPrefix("bluetooth_") { return "bluetoothOverlayPosition" }
        if overlayId.hasPrefix("peripheral_") { return "peripheralOverlayPosition" }
        if overlayId.hasPrefix("display_") { return "displayOverlayPosition" }
        if overlayId.hasPrefix("battery_") { return "batteryOverlayPosition" }
        return "\(overlayId)OverlayPosition"
    }

    /// Dynamically resizes the overlay window panel when its SwiftUI content expands or collapses.
    /// Resizes the transparent window canvas instantly on expansion so SwiftUI handles 100% of the
    /// visual animation smoothly via BouncyHeightModifier without any window-frame animation conflicts or jitter.
    func setOverlayExpandedHeight(overlayId: String, pillHeight: CGFloat, pillWidth: CGFloat? = nil, isExpanded: Bool? = nil, animated: Bool = true) {
        let pad = VisorProWindowManager.panelPadding

        let posKey = VisorProWindowManager.positionKey(for: overlayId)
        let overlayPos = MediaKeyManager.shared.getOverlayPosition(for: posKey)
        let effectiveStyle = MediaKeyManager.shared.effectiveOverlayStyle
        let isTop = overlayPos.hasPrefix("top") || (effectiveStyle == "system")
        let isBottom = overlayPos.hasPrefix("bottom") || (effectiveStyle == "classic")

        for (key, panel) in windows {
            guard key.hasPrefix(overlayId) else { continue }

            // Cancel any pending collapse for this window immediately
            pendingCollapseWorkItems[key]?.cancel()
            pendingCollapseWorkItems.removeValue(forKey: key)

            if let overlayPanel = panel as? VisorProOverlayPanel {
                if isTop {
                    overlayPanel.anchorMode = .top
                } else if isBottom {
                    overlayPanel.anchorMode = .bottom
                } else {
                    overlayPanel.anchorMode = .center
                }
            }

            let currentHeight = panel.frame.height
            let currentWidth = panel.frame.width
            let isSystemPill = (MediaKeyManager.shared.effectiveOverlayStyle == "system") && !overlayId.contains("airpodsGroupBattery")
            let baseWindowHeight = isSystemPill ? (pillHeight + VisorProWindowManager.systemTopPadding + VisorProWindowManager.systemBottomPadding) : (pillHeight + (pad * 2))
            let targetWindowWidth = pillWidth.map { isSystemPill ? ($0 + VisorProWindowManager.systemSidePadding * 2) : ($0 + (pad * 2)) } ?? currentWidth
            let isExpanding = isExpanded ?? (baseWindowHeight > currentHeight || targetWindowWidth > currentWidth)
            let shouldUpdateWidthNow = (pillWidth != nil) && (isExpanded == true || targetWindowWidth > currentWidth || (expandedOverlayWidths[key] != nil && targetWindowWidth >= (expandedOverlayWidths[key] ?? 0)))
            let shouldClearWidthOnResize = (pillWidth != nil) && !shouldUpdateWidthNow && (isExpanded == false || targetWindowWidth < currentWidth)
            if shouldUpdateWidthNow {
                expandedOverlayWidths[key] = targetWindowWidth
            }
            // Provide 60pt transparent headroom buffer during expansion so the bouncy spring
            // can freely overshoot without exceeding the window canvas and shifting the anchored edge.
            let overshootBuffer: CGFloat = isExpanding ? 60.0 : 0.0
            let targetWindowHeight = baseWindowHeight + overshootBuffer

            if isExpanded == true || isExpanding {
                expandedOverlayHeights[key] = targetWindowHeight
            }
            let shouldClearHeightOnResize = (isExpanded == false) || (!isExpanding && isExpanded == nil)

            if abs(currentHeight - targetWindowHeight) < 1.0 && abs(currentWidth - targetWindowWidth) < 1.0 { continue }

            let applyResize = { [weak self, weak panel] in
                guard let self = self, let panel = panel else { return }

                if shouldClearWidthOnResize {
                    self.expandedOverlayWidths.removeValue(forKey: key)
                }
                if shouldClearHeightOnResize {
                    self.expandedOverlayHeights.removeValue(forKey: key)
                }

                var targetX = panel.frame.origin.x
                if abs(currentWidth - targetWindowWidth) >= 1.0 {
                    let centeredX = panel.frame.midX - (targetWindowWidth / 2.0)
                    if let screen = panel.screen ?? self.cachedScreens.first {
                        let sidePad = isSystemPill ? VisorProWindowManager.systemSidePadding : 0.0
                        let minX = screen.visibleFrame.minX + 6.0 - sidePad
                        let maxX = screen.visibleFrame.maxX - targetWindowWidth - 6.0 + sidePad
                        targetX = round(max(minX, min(centeredX, maxX)))
                    } else {
                        targetX = round(centeredX)
                    }
                }

                let targetOrigin: NSPoint
                if let overlayPanel = panel as? VisorProOverlayPanel {
                    if isTop {
                        let topY: CGFloat
                        if isSystemPill, let screen = panel.screen ?? self.cachedScreens.first {
                            let menuBarH = max(24.0, screen.frame.maxY - screen.visibleFrame.maxY)
                            let pillTop = screen.frame.maxY - menuBarH - 11.0
                            topY = pillTop + VisorProWindowManager.systemTopPadding
                        } else {
                            topY = overlayPanel.stableMaxY ?? panel.frame.maxY
                        }
                        targetOrigin = NSPoint(x: targetX, y: round(topY - targetWindowHeight))
                        overlayPanel.stableMaxY = topY
                    } else if isBottom {
                        let bottomY = overlayPanel.stableMinY ?? panel.frame.origin.y
                        targetOrigin = NSPoint(x: targetX, y: round(bottomY))
                        overlayPanel.stableMinY = bottomY
                    } else {
                        let midY = overlayPanel.stableMidY ?? panel.frame.midY
                        targetOrigin = NSPoint(x: targetX, y: round(midY - (targetWindowHeight / 2)))
                        overlayPanel.stableMidY = midY
                    }
                } else {
                    targetOrigin = NSPoint(x: targetX, y: panel.frame.origin.y)
                }

                self.targetOrigins[key] = targetOrigin
                let newFrame = NSRect(origin: targetOrigin, size: CGSize(width: targetWindowWidth, height: targetWindowHeight))
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                panel.setFrame(newFrame, display: true)
                CATransaction.commit()
            }

            if isExpanding || !animated {
                // Expanding: resize the window immediately so SwiftUI can smoothly animate into the canvas
                applyResize()
            } else {
                // Collapsing: let SwiftUI finish its collapse animation (0.2s) before shrinking window frame
                let workItem = DispatchWorkItem { [weak self] in
                    applyResize()
                    self?.pendingCollapseWorkItems.removeValue(forKey: key)
                }
                pendingCollapseWorkItems[key] = workItem
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: workItem)
            }
        }
    }
}
