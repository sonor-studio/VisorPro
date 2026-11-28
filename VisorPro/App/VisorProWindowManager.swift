import Foundation
import AppKit
import SwiftUI
import Combine
import TelemetryClient

@MainActor
class VisorProWindowManager: ObservableObject {
    static let shared = VisorProWindowManager()
    static let panelPadding: CGFloat = 36.0
    
    private var windows: [String: NSWindow] = [:]
    private var targetOrigins: [String: NSPoint] = [:]
    private var logicalTargetOrigins: [String: NSPoint] = [:]
    private(set) var cachedScreens: [NSScreen] = NSScreen.screens
    private var shownPanels: Set<String> = []
    private var exitingPanels: Set<String> = []
    private var cancellables = Set<AnyCancellable>()
    private var overlayTimestamps: [String: Date] = [:]
    private var animatingEntryPanels: Set<String> = []
    private var reportedTelemetryTimestamps: [String: Date] = [:]
    
    private func closePanel(id: String, window: NSWindow) {
        (window as? VisorProOverlayWindow)?.isBeingClosed = true
        window.orderOut(nil)
        window.contentView = nil
        window.close()
        
        self.windows.removeValue(forKey: id)
        self.targetOrigins.removeValue(forKey: id)
        self.shownPanels.remove(id)
        self.exitingPanels.remove(id)
        
        MediaKeyManager.shared.updateCanShowLastOverlay()
    }
    
    private func assignSlots(overlays: [ActiveOverlay], limit: Int) -> [String: Int] {
        var slotMap: [String: Int] = [:]
        var filledSlots = Set<Int>()
        
        let lefts = overlays.filter { $0.position.hasSuffix("_left") }
        let rights = overlays.filter { $0.position.hasSuffix("_right") }
        let centers = overlays.filter { !$0.position.hasSuffix("_left") && !$0.position.hasSuffix("_right") }
        
        for overlay in lefts {
            for i in 0..<limit {
                if !filledSlots.contains(i) {
                    slotMap[overlay.id] = i
                    filledSlots.insert(i)
                    break
                }
            }
        }
        
        for overlay in rights {
            for i in (0..<limit).reversed() {
                if !filledSlots.contains(i) {
                    slotMap[overlay.id] = i
                    filledSlots.insert(i)
                    break
                }
            }
        }
        
        let middle = limit / 2
        for overlay in centers {
            var bestSlot = -1
            var minDistance = Int.max
            for i in 0..<limit {
                if !filledSlots.contains(i) {
                    let dist = abs(i - middle)
                    if dist < minDistance {
                        minDistance = dist
                        bestSlot = i
                    } else if dist == minDistance && i < bestSlot {
                        bestSlot = i
                    }
                }
            }
            if bestSlot != -1 {
                slotMap[overlay.id] = bestSlot
                filledSlots.insert(bestSlot)
            }
        }
        
        return slotMap
    }

    func isOverlayHovered(id: String) -> Bool {
        let baseId = id.components(separatedBy: "_screen_").first ?? id
        let actual = OverlayStateRelay.shared.actualHoveredTypes
        let global = OverlayStateRelay.shared.globalHoveredTypes
        if actual.contains(baseId) || global.contains(baseId) { return true }
        for type in actual.union(global) {
            if baseId.hasPrefix(type) || type.hasPrefix(baseId) {
                return true
            }
        }
        for prefix in ["ram", "bluetooth", "peripheral", "display", "battery", "focus"] {
            if baseId.hasPrefix(prefix) && (actual.contains(prefix) || global.contains(prefix)) {
                return true
            }
        }
        return false
    }
    
    private func stylesShowcaseScale(for style: String) -> CGFloat {
        guard OverlayStateRelay.shared.isStylesShowcaseMode else { return 1.0 }
        return style == "classic" ? 1.20 : 1.55
    }

    private func effectiveOverlayWidth(for overlay: ActiveOverlay) -> CGFloat {
        let style = MediaKeyManager.shared.effectiveOverlayStyle
        if style == "system" {
            if overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness {
                return 308
            } else if overlay.type == .survey {
                return 260
            } else if overlay.type == .date {
                return DateOverlayView.effectiveWidth(style: style)
            } else if overlay.type == .airpodsGroupBattery {
                let isSysOrClassic = (style == "system" || style == "classic")
                let settings = MediaKeyManager.shared.airPodsSettings()
                return (isSysOrClassic && settings.caseOpenStyle == "iosCard") ? 318 : 260
            } else if overlay.type == .trash {
                return 180
            } else if overlay.type == .theme {
                return 188
            } else if overlay.type == .capsLock {
                return 200
            } else if overlay.type == .focus {
                return 220
            } else if overlay.type == .battery {
                return 200
            } else if overlay.type == .wifi || overlay.type == .peripheral || overlay.type == .mic || overlay.type == .camera || overlay.type == .location {
                return 208
            } else if overlay.type == .language {
                return 210
            } else if overlay.type == .display {
                return 212
            } else if overlay.type == .fileDeleted {
                return 216
            } else if overlay.type == .bluetooth {
                return 218
            } else if overlay.type == .copy {
                return 220
            } else if overlay.type == .media || overlay.type == .smartRouting {
                return 260
            } else if overlay.type == .accessoryBattery || overlay.type == .airpodsMode || overlay.type == .cpu || overlay.type == .ram {
                return 216
            } else {
                return 208
            }
        } else if style == "classic" {
            if overlay.type == .survey {
                return 260
            } else if overlay.type == .airpodsGroupBattery {
                return 260
            }
            return 200
        }
        
        // Non-system styles (Default, Capsule, Liquid Glass)
        if overlay.type == .capsLock {
            return 200
        } else if overlay.type == .focus {
            return 260
        } else if overlay.type == .date {
            return DateOverlayView.effectiveWidth(style: style)
        } else {
            return 260
        }
    }

    private func getSlotX(index: Int, totalSlots: Int, in size: CGSize) -> CGFloat {
        if totalSlots <= 1 {
            return size.width / 2
        }
        let margin: CGFloat = 40
        let enableMinimal = UserDefaults.standard.bool(forKey: "enableMinimalMode")
        let averageWidth: CGFloat = enableMinimal ? 140 : 260
        let availableWidth = size.width - 2 * margin
        let spacing = (availableWidth - CGFloat(totalSlots) * averageWidth) / CGFloat(totalSlots - 1)
        
        return margin + (averageWidth / 2) + CGFloat(index) * (averageWidth + spacing)
    }

    private func computeLayerPositions(overlays: [ActiveOverlay], limit: Int, size: CGSize) -> [String: CGFloat] {
        let lefts = overlays.filter { $0.position.hasSuffix("_left") }
        let rights = overlays.filter { $0.position.hasSuffix("_right") }
        let centers = overlays.filter { !$0.position.hasSuffix("_left") && !$0.position.hasSuffix("_right") }
        
        let s: CGFloat = 20
        let marginVal = UserDefaults.standard.object(forKey: "overlayMargin")
        let m: CGFloat = marginVal != nil ? CGFloat((marginVal as? NSNumber)?.doubleValue ?? 30.0) : 30.0
        
        let countLeft = lefts.count
        let countCenter = centers.count
        let countRight = rights.count
        
        var currentX = m
        var leftPositions: [String: CGFloat] = [:]
        for overlay in lefts {
            let w = effectiveOverlayWidth(for: overlay)
            leftPositions[overlay.id] = currentX + (w / 2)
            currentX += w + s
        }
        let leftEnd = countLeft > 0 ? (currentX - s) : 0
        
        var currentRightX = size.width - m
        var rightPositions: [String: CGFloat] = [:]
        for overlay in rights {
            let w = effectiveOverlayWidth(for: overlay)
            rightPositions[overlay.id] = currentRightX - (w / 2)
            currentRightX -= (w + s)
        }
        let rightStart = countRight > 0 ? (currentRightX + s) : size.width
        
        let totalCenterWidth = centers.reduce(CGFloat(0)) { $0 + effectiveOverlayWidth(for: $1) } + CGFloat(max(0, countCenter - 1)) * s
        let centerStart = (size.width - totalCenterWidth) / 2
        let centerEnd = centerStart + totalCenterWidth
        
        var hasCollision = false
        if countLeft > 0 && countRight > 0 && countCenter == 0 {
            if leftEnd + s > rightStart { hasCollision = true }
        }
        if countCenter > 0 {
            if countLeft > 0 && (leftEnd + s > centerStart) { hasCollision = true }
            if countRight > 0 && (centerEnd + s > rightStart) { hasCollision = true }
        }
        
        var result: [String: CGFloat] = [:]
        
        if !hasCollision {
            result.merge(leftPositions) { (current, _) in current }
            result.merge(rightPositions) { (current, _) in current }
            
            var currentCenterX = centerStart
            for overlay in centers {
                let w = effectiveOverlayWidth(for: overlay)
                result[overlay.id] = currentCenterX + (w / 2)
                currentCenterX += w + s
            }
        } else {
            let slotMap = assignSlots(overlays: overlays, limit: limit)
            for (id, slotIndex) in slotMap {
                result[id] = getSlotX(index: slotIndex, totalSlots: limit, in: size)
            }
        }
        
        return result
    }

    private var heartbeatTimer: AnyCancellable?
    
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
        // Previously this was objectWillChange.sink which fired on ALL 177
        // @Published properties — causing massive UI thrashing.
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
    
    /// Starts the 0.1s heartbeat timer if it's not already running.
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
    
    struct ActiveOverlay: Identifiable, Equatable {
        let id: String
        let type: ContentView.OverlayType
        let position: String
        let notification: DeviceNotification?
        
        static func == (lhs: ActiveOverlay, rhs: ActiveOverlay) -> Bool {
            lhs.id == rhs.id && lhs.type == rhs.type && lhs.notification == rhs.notification
        }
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
    
    private func getCategoryForTelemetry(type: ContentView.OverlayType) -> String? {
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
    
    /// Detects whether the specified screen is currently running in a full-screen space or displaying full-screen media/apps.
    func isFullScreen(on screen: NSScreen) -> Bool {
        // 1. System presentation options (e.g. apps that explicitly set system presentation flags)
        let opts = NSApp.currentSystemPresentationOptions
        if opts.contains(.fullScreen) || opts.contains(.hideMenuBar) || opts.contains(.autoHideMenuBar) {
            return true
        }
        
        // 2. Fast Accessibility API check on the frontmost application
        if let frontApp = NSWorkspace.shared.frontmostApplication,
           frontApp.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            let pid = frontApp.processIdentifier
            let appEl = AXUIElementCreateApplication(pid)
            
            func isAXFullScreen(_ element: AXUIElement) -> Bool {
                var isFSRef: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, "AXFullScreen" as CFString, &isFSRef) == .success,
                   let isFS = isFSRef as? Bool, isFS {
                    return true
                }
                var subroleRef: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subroleRef) == .success,
                   let subrole = subroleRef as? String, subrole == "AXFullScreenWindow" {
                    return true
                }
                return false
            }
            
            var focusedRef: CFTypeRef?
            if AXUIElementCopyAttributeValue(appEl, kAXFocusedWindowAttribute as CFString, &focusedRef) == .success,
               let focusedWin = focusedRef {
                if isAXFullScreen(focusedWin as! AXUIElement) {
                    return true
                }
            }
            
            var mainRef: CFTypeRef?
            if AXUIElementCopyAttributeValue(appEl, kAXMainWindowAttribute as CFString, &mainRef) == .success,
               let mainWin = mainRef {
                if isAXFullScreen(mainWin as! AXUIElement) {
                    return true
                }
            }
        }
        
        // 3. CoreGraphics window list inspection
        // Robust fallback that works for all apps (video players, games, browsers, QuickTime, YouTube full screen)
        // by checking if any on-screen normal/floating window covers this display.
        if let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
            let screenBounds = screen.frame
            let minWidth = screenBounds.width - 10.0
            let minHeight = screenBounds.height - 44.0 // Accounts for MacBook camera notch black bar
            
            for win in windowList {
                guard let layer = win[kCGWindowLayer as String] as? Int, (layer >= 0 && layer <= 3) else { continue }
                guard let ownerPid = win[kCGWindowOwnerPID as String] as? pid_t else { continue }
                guard ownerPid != ProcessInfo.processInfo.processIdentifier else { continue }
                
                if let boundsDict = win[kCGWindowBounds as String] as? [String: Any],
                   let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) {
                    let xDiff = abs(bounds.origin.x - screenBounds.origin.x)
                    if xDiff < 10.0 && bounds.width >= minWidth && bounds.height >= minHeight {
                        return true
                    }
                }
            }
        }
        
        // 4. Menu bar height fallback (for auto-hidden menu bar mode)
        let menuBarHeight = screen.frame.maxY - screen.visibleFrame.maxY
        if menuBarHeight < 4.0 {
            return true
        }
        
        return false
    }
    
    func updateWindows() {
        let active = allActiveOverlays
        
        // Sync Menu Bar Icon transformation for System Style overlays
        if MediaKeyManager.shared.effectiveOverlayStyle == "system" && !OverlayStateRelay.shared.isStylesShowcaseMode {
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
                    return "wifi"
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
        
        for overlay in active {
            if !TelemetryHelper.isDevelopmentEnvironment, let triggerTime = self.overlayTimestamps[overlay.id] {
                if self.reportedTelemetryTimestamps[overlay.id] != triggerTime {
                    self.reportedTelemetryTimestamps[overlay.id] = triggerTime
                    if let cleanCategoryName = getCategoryForTelemetry(type: overlay.type) {
                        let currentStyle = MediaKeyManager.shared.overlayStyle
                        let effectiveStyle = MediaKeyManager.shared.effectiveOverlayStyle
                        let animType = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"
                        let enableMinimal = UserDefaults.standard.bool(forKey: "enableMinimalMode")
                        let sizeMode = (currentStyle == "default" || currentStyle == "capsule") ? (enableMinimal ? "mini" : "full") : "not_applicable"
                        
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
        if displayTarget == "main" {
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
                let isSystemStyle = currentStyle == "system"
                let isClassicStyle = currentStyle == "classic"
                let isAirPodsIOSCard: Bool = {
                    guard overlay.type == .airpodsGroupBattery else { return false }
                    let isSysOrClassic = (isSystemStyle || isClassicStyle)
                    guard isSysOrClassic else { return false }
                    let settings = MediaKeyManager.shared.airPodsSettings()
                    return settings.caseOpenStyle == "iosCard"
                }()
                let currentStyleKey = "\(currentStyle)_\(isAirPodsIOSCard)_\(OverlayStateRelay.shared.isStylesShowcaseMode)"
                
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
                let isShowcase = OverlayStateRelay.shared.isStylesShowcaseMode
                let showcaseScale = stylesShowcaseScale(for: currentStyle)
                let showcasePad: CGFloat = 64.0
                let isSystemPill = !isShowcase && isSystemStyle && !isAirPodsIOSCard
                let targetPanelWidth = isShowcase ? ceil(pillWidth * showcaseScale + showcasePad * 2) : (isSystemPill ? (pillWidth + 10.0) : (pillWidth + (pad * 2)))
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
                        if overlay.type == .battery {
                            let manager = MediaKeyManager.shared
                            let isFullyCharged = manager.currentBatteryPercentage == 100 || manager.isEffectivelyFullyCharged
                            return isFullyCharged ? 56.0 : 72.0
                        } else if overlay.type == .airpodsGroupBattery {
                            return 134.0
                        } else if overlay.type == .media {
                            return 72.0
                        } else if overlay.type == .survey {
                            return 180.0
                        } else {
                            return 56.0
                        }
                    }
                }()
                
                if let overlayPanel = panel as? VisorProOverlayPanel {
                    if isShowcase {
                        overlayPanel.anchorMode = .center
                    } else if isSystemStyle || overlay.position.hasPrefix("top") {
                        overlayPanel.anchorMode = .top
                    } else if overlay.position.hasPrefix("bottom") {
                        overlayPanel.anchorMode = .bottom
                    } else {
                        overlayPanel.anchorMode = .center
                    }
                }
                
                let x: CGFloat
                if isShowcase || isAirPodsIOSCard {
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
                
                let currentWidth = targetPanelWidth
                let currentHeight = isShowcase ? ceil(targetHeight * showcaseScale + showcasePad * 2) : panel.frame.height
                
                let originX = x - (currentWidth / 2)
                
                let originY: CGFloat
                if isShowcase {
                    originY = screen.frame.origin.y + (screen.frame.height / 2) - (currentHeight / 2)
                } else if isAirPodsIOSCard {
                    originY = screen.visibleFrame.origin.y + 20.0 - pad
                } else if isSystemStyle {
                    let menuBarH = max(24.0, screen.frame.maxY - screen.visibleFrame.maxY)
                    let pillTop = screen.frame.maxY - menuBarH - 11.0
                    originY = pillTop - currentHeight + 4.0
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
                    }
                }
                
                let isFirstShow = !shownPanels.contains(windowId)
                let logicalY = isShowcase ? (screen.frame.origin.y + screen.frame.height / 2) : (isClassicStyle ? (originY + currentHeight / 2) : yCenter)
                let logicalTarget = NSPoint(x: x, y: logicalY - swipeOffset)
                
                if isFirstShow {
                    shownPanels.insert(windowId)
                    targetOrigins[windowId] = targetOrigin
                    logicalTargetOrigins[windowId] = logicalTarget
                    animatingEntryPanels.insert(windowId)
                    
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
        
        let style = MediaKeyManager.shared.effectiveOverlayStyle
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
            if overlay.type == .battery {
                let manager = MediaKeyManager.shared
                let isFullyCharged = manager.currentBatteryPercentage == 100 || manager.isEffectivelyFullyCharged
                h = isFullyCharged ? 56 : 72
            } else if overlay.type == .airpodsGroupBattery {
                h = 134
            } else if overlay.type == .media {
                h = 72
            } else if overlay.type == .survey {
                let relay = OverlayStateRelay.shared
                let questionId = relay.activeSurveyQuestionId
                let question = SurveyLibrary.shared.questions.first(where: { $0.id == questionId }) ?? SurveyLibrary.shared.questions.first
                h = question?.height ?? 180
            } else {
                h = 56
            }
        }
        
        let isShowcase = OverlayStateRelay.shared.isStylesShowcaseMode
        let showcaseScale = stylesShowcaseScale(for: style)
        let showcasePad: CGFloat = 64.0
        let isSystemPill = !isShowcase && (style == "system") && !(overlay.type == .airpodsGroupBattery && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
        let pad = VisorProWindowManager.panelPadding
        let panelW: CGFloat = isShowcase ? ceil(w * showcaseScale + showcasePad * 2) : (isSystemPill ? (w + 10.0) : (w + (pad * 2)))
        let panelH: CGFloat = isShowcase ? ceil(h * showcaseScale + showcasePad * 2) : (isSystemPill ? (h + 10.0) : (h + (pad * 2)))
        let panel = VisorProOverlayPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelW, height: panelH),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        let isAirPodsIOSCard = (overlay.type == .airpodsGroupBattery && (style == "system" || style == "classic") && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
        panel.createdStyleKey = "\(style)_\(isAirPodsIOSCard)_\(isShowcase)"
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
    
    private func yPos(for position: String, in size: CGSize, targetHeight: CGFloat) -> CGFloat {
        let marginVal = UserDefaults.standard.object(forKey: "overlayMargin")
        let margin = marginVal != nil ? CGFloat((marginVal as? NSNumber)?.doubleValue ?? 30.0) : 30.0
        let bottomPadding: CGFloat = margin
        let topPadding: CGFloat = margin
        if position.hasPrefix("top") {
            return size.height - topPadding - (targetHeight / 2)
        } 
        if position == "center" {
            return size.height / 2
        }
        return bottomPadding + (targetHeight / 2)
    }

    func pillBounds(for panel: NSWindow, overlayKey: String) -> NSRect {
        let style = UserDefaults.standard.string(forKey: "overlayStyle") ?? "default"
        let isDefault = style == "default" || style == "capsule"
        let enableMinimal = isDefault && UserDefaults.standard.bool(forKey: "enableMinimalMode")
        let isMinimal = enableMinimal && !isOverlayHovered(id: overlayKey)
        let pad = VisorProWindowManager.panelPadding
        let margin = pad * 2
        
        let isAirPodsIOSCard = overlayKey.contains("airpodsGroupBattery") && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard"
        let isSystemPill = (style == "system") && !isAirPodsIOSCard
        
        let pillWidth: CGFloat
        let pillHeight: CGFloat
        if isMinimal {
            pillWidth = 140
            pillHeight = 38
        } else if style == "classic" {
            pillWidth = 200
            pillHeight = 200
        } else if isSystemPill {
            pillWidth = max(0, panel.frame.width - 10.0)
            pillHeight = max(0, panel.frame.height - 10.0)
        } else {
            pillWidth = max(0, panel.frame.width - margin)
            pillHeight = max(0, panel.frame.height - margin)
        }
        
        let localX: CGFloat = isSystemPill ? 5.0 : ((panel.frame.width - pillWidth) / 2)
        let localY: CGFloat
        if isSystemPill {
            localY = 6.0
        } else if let overlayPanel = panel as? VisorProOverlayWindow {
            switch overlayPanel.anchorMode {
            case .top:
                localY = panel.frame.height - pad - pillHeight
            case .bottom:
                localY = pad
            case .center:
                localY = (panel.frame.height - pillHeight) / 2
            }
        } else {
            localY = (panel.frame.height - pillHeight) / 2
        }
        
        var rect = NSRect(x: localX, y: localY, width: pillWidth, height: pillHeight)
        if UserDefaults.standard.bool(forKey: "enableCloseButton") {
            rect = rect.insetBy(dx: -4, dy: -4)
        }
        return rect
    }

    func pillScreenFrame(for panel: NSWindow, overlayKey: String) -> NSRect {
        let local = pillBounds(for: panel, overlayKey: overlayKey)
        return NSRect(
            x: panel.frame.origin.x + local.origin.x,
            y: panel.frame.origin.y + local.origin.y,
            width: local.width,
            height: local.height
        )
    }

    func isWindowUnderMouse(for overlayId: String) -> Bool {
        let mouseLoc = NSEvent.mouseLocation
        
        for (key, panel) in windows {
            guard key.hasPrefix(overlayId) else { continue }
            guard panel.isVisible else { continue }
            let visibleFrame = pillScreenFrame(for: panel, overlayKey: key)
            if visibleFrame.contains(mouseLoc) {
                return true
            }
        }
        
        return false
    }

    func isOverlayHit(by event: NSEvent, overlayId: String) -> Bool {
        if let eventWindow = event.window {
            if let match = windows.first(where: { $0.value === eventWindow }), match.key.hasPrefix(overlayId) {
                let localPoint = event.locationInWindow
                let pillRect = pillBounds(for: eventWindow, overlayKey: match.key)
                if pillRect.contains(localPoint) {
                    return true
                }
                return false
            }
        }
        
        return isOverlayHovered(id: overlayId)
    }

    private var pendingCollapseWorkItems: [String: DispatchWorkItem] = [:]

    /// Dynamically resizes the overlay window panel when its SwiftUI content expands or collapses.
    /// Resizes the transparent window canvas instantly on expansion so SwiftUI handles 100% of the
    /// visual animation smoothly via BouncyHeightModifier without any window-frame animation conflicts or jitter.
    func setOverlayExpandedHeight(overlayId: String, pillHeight: CGFloat, animated: Bool = true) {
        let pad = VisorProWindowManager.panelPadding
        
        let posKey = "\(overlayId)OverlayPosition"
        let overlayPos = MediaKeyManager.shared.getOverlayPosition(for: posKey)
        let isTop = overlayPos.hasPrefix("top") || (MediaKeyManager.shared.effectiveOverlayStyle == "system")
        let isBottom = overlayPos.hasPrefix("bottom")
        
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
            let isSystemPill = (MediaKeyManager.shared.effectiveOverlayStyle == "system") && !overlayId.contains("airpodsGroupBattery")
            let baseWindowHeight = isSystemPill ? (pillHeight + 10.0) : (pillHeight + (pad * 2))
            let isExpanding = baseWindowHeight > currentHeight
            // Provide 60pt transparent headroom buffer during expansion so the bouncy spring
            // can freely overshoot without exceeding the window canvas and shifting the anchored edge.
            let overshootBuffer: CGFloat = isSystemPill ? 0.0 : (isExpanding ? 60.0 : 0.0)
            let targetWindowHeight = baseWindowHeight + overshootBuffer
            
            if abs(currentHeight - targetWindowHeight) < 1.0 { continue }
            
            let applyResize = { [weak self, weak panel] in
                guard let self = self, let panel = panel else { return }
                
                let targetOrigin: NSPoint
                if let overlayPanel = panel as? VisorProOverlayPanel {
                    if isTop {
                        let topY = overlayPanel.stableMaxY ?? panel.frame.maxY
                        targetOrigin = NSPoint(x: panel.frame.origin.x, y: round(topY - targetWindowHeight))
                        overlayPanel.stableMaxY = topY
                    } else if isBottom {
                        let bottomY = overlayPanel.stableMinY ?? panel.frame.origin.y
                        targetOrigin = NSPoint(x: panel.frame.origin.x, y: round(bottomY))
                        overlayPanel.stableMinY = bottomY
                    } else {
                        let midY = overlayPanel.stableMidY ?? panel.frame.midY
                        targetOrigin = NSPoint(x: panel.frame.origin.x, y: round(midY - (targetWindowHeight / 2)))
                        overlayPanel.stableMidY = midY
                    }
                } else {
                    targetOrigin = panel.frame.origin
                }
                
                self.targetOrigins[key] = targetOrigin
                let newFrame = NSRect(origin: targetOrigin, size: CGSize(width: panel.frame.width, height: targetWindowHeight))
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22, execute: workItem)
            }
        }
    }
}

enum WindowAnchorMode {
    case top
    case bottom
    case center
}

class VisorProOverlayPanel: NSPanel {
    var anchorMode: WindowAnchorMode = .center
    var overlayId: String?
    var isBeingClosed: Bool = false
    var createdStyleKey: String = ""
    
    var stableMaxY: CGFloat?
    var stableMinY: CGFloat?
    var stableMidY: CGFloat?
    
    private var isExecutingMakeKey: Bool = false
    
    private var isUpdatingConstraintsSafely: Bool = false
    private var isPerformingLayout: Bool = false
    
    override func layoutIfNeeded() {
        guard !isPerformingLayout else { return }
        isPerformingLayout = true
        defer { isPerformingLayout = false }
        super.layoutIfNeeded()
    }
    
    override func updateConstraintsIfNeeded() {
        guard !isUpdatingConstraintsSafely else { return }
        isUpdatingConstraintsSafely = true
        defer { isUpdatingConstraintsSafely = false }
        super.updateConstraintsIfNeeded()
    }
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
        
        self.appearance = NSAppearance(named: .darkAqua)
        self.allowsConcurrentViewDrawing = true
        self.displaysWhenScreenProfileChanges = true
    }
    
    var isSystemStyle: Bool {
        return (MediaKeyManager.shared.effectiveOverlayStyle == "system")
    }
    
    override var canBecomeKey: Bool { return isSystemStyle }
    override var canBecomeMain: Bool { return false }
    
    override var isKeyWindow: Bool {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            return super.isKeyWindow
        }
        return true
    }
    
    override var isMainWindow: Bool {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            return super.isMainWindow
        }
        return true
    }
    
    override func resignKey() {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            super.resignKey()
            return
        }
        // Seamlessly maintain active key HUD appearance without stealing focus from clicked apps (system style only)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isSystemStyle, !self.isBeingClosed, self.isVisible, self.contentView != nil else { return }
            self.makeKey()
        }
    }
    
    override func resignMain() {
        super.resignMain()
        guard isSystemStyle, !isBeingClosed, isVisible else { return }
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: self)
    }
    
    override func keyDown(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.keyDown(with: event)
    }
    
    override func keyUp(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.keyUp(with: event)
    }
    
    override func flagsChanged(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.flagsChanged(with: event)
    }
    
    @discardableResult
    private func forwardKeyEvent(_ event: NSEvent) -> Bool {
        guard let cgEvent = event.cgEvent else { return false }
        
        let currentPid = ProcessInfo.processInfo.processIdentifier
        if let frontApp = NSWorkspace.shared.frontmostApplication, frontApp.processIdentifier != currentPid {
            cgEvent.postToPid(frontApp.processIdentifier)
            return true
        }
        
        cgEvent.post(tap: .cgAnnotatedSessionEventTap)
        return true
    }
    
    override var effectiveAppearance: NSAppearance {
        return self.appearance ?? NSAppearance(named: .darkAqua) ?? super.effectiveAppearance
    }
    

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        return frameRect
    }
    
    private var isAdjustingFrame: Bool = false
    
    private func adjustFrame(_ frameRect: NSRect) -> NSRect {
        guard !isAdjustingFrame else { return frameRect }
        isAdjustingFrame = true
        defer { isAdjustingFrame = false }
        
        var newFrame = frameRect
        let oldFrame = self.frame
        
        let isResize = oldFrame.size.height > 0 && oldFrame.size.height != newFrame.size.height
        
        if isResize {
            switch anchorMode {
            case .bottom:
                let minY = stableMinY ?? oldFrame.minY
                newFrame.origin.y = round(minY)
                stableMinY = minY
            case .top:
                let maxY = stableMaxY ?? oldFrame.maxY
                newFrame.origin.y = round(maxY - newFrame.height)
                stableMaxY = maxY
            case .center:
                let midY = stableMidY ?? oldFrame.midY
                newFrame.origin.y = round(midY - (newFrame.height / 2))
                stableMidY = midY
            }
        } else {
            stableMinY = newFrame.minY
            stableMaxY = newFrame.maxY
            stableMidY = newFrame.midY
        }
        
        return newFrame
    }
    
    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        let newFrame = adjustFrame(frameRect)
        super.setFrame(newFrame, display: flag)
    }
    
    override func setFrame(_ frameRect: NSRect, display flag: Bool, animate: Bool) {
        let newFrame = adjustFrame(frameRect)
        super.setFrame(newFrame, display: flag, animate: animate)
    }
}

typealias VisorProOverlayWindow = VisorProOverlayPanel

class TrackingHostingView<Content: View>: NSHostingView<Content> {
    var overlayId: String?
    private var isUpdatingConstraints = false
    
    override class var requiresConstraintBasedLayout: Bool {
        return false
    }
    
    @objc func windowDidLayout() {
        // Suppress NSHostingView from resizing VisorPro overlay panels via updateAnimatedWindowSize.
        // VisorPro overlay windows are exclusively sized and positioned by VisorProWindowManager.
    }
    
    override var needsUpdateConstraints: Bool {
        get { super.needsUpdateConstraints }
        set {
            // Prevent re-entrant constraint updates while updateConstraints is executing.
            // When NSHostingView evaluates ViewGraph transforms during spring/hover animations,
            // it calls setNeedsUpdateConstraints, which triggers an infinite updateConstraints
            // loop on the NSWindow (NSGenericException).
            guard !isUpdatingConstraints || !newValue else { return }
            super.needsUpdateConstraints = newValue
        }
    }
    
    override func updateConstraints() {
        isUpdatingConstraints = true
        super.updateConstraints()
        isUpdatingConstraints = false
    }
    
    required init(rootView: Content) {
        super.init(rootView: rootView)
        if #available(macOS 13.0, *) {
            self.sizingOptions = []
        }
    }
    
    @MainActor required dynamic init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        if #available(macOS 13.0, *) {
            self.sizingOptions = []
        }
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        if let window = self.window, let overlayId = overlayId {
            let pillRect = VisorProWindowManager.shared.pillBounds(for: window, overlayKey: overlayId)
            if !pillRect.contains(point) {
                return nil
            }
        }
        return super.hitTest(point)
    }
    
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }
    
    override func mouseDown(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            self.window?.makeKey()
        }
        super.mouseDown(with: event)
    }
    
    override func keyDown(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.keyDown(with: event)
            return
        }
        super.keyDown(with: event)
    }
    
    override func keyUp(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.keyUp(with: event)
            return
        }
        super.keyUp(with: event)
    }
    
    override func flagsChanged(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.flagsChanged(with: event)
            return
        }
        super.flagsChanged(with: event)
    }
    
    override func rightMouseDown(with event: NSEvent) {
        if handleSecondaryClick(event: event) {
            return
        }
        super.rightMouseDown(with: event)
    }
    
    override func otherMouseDown(with event: NSEvent) {
        if handleSecondaryClick(event: event) {
            return
        }
        super.otherMouseDown(with: event)
    }
    
    private func handleSecondaryClick(event: NSEvent) -> Bool {
        let enable = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") as? Bool ?? (UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool ?? true)
        guard enable, let overlayId = overlayId else { return false }
        
        if let window = self.window {
            let pillRect = VisorProWindowManager.shared.pillBounds(for: window, overlayKey: overlayId)
            if pillRect.contains(event.locationInWindow) {
                MediaKeyManager.shared.forceHide(overlayId: overlayId)
                return true
            }
        } else if VisorProWindowManager.shared.isWindowUnderMouse(for: overlayId) {
            MediaKeyManager.shared.forceHide(overlayId: overlayId)
            return true
        }
        return false
    }
}

struct SingleOverlayContainer: View {
    let overlay: VisorProWindowManager.ActiveOverlay
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var stateRelay: OverlayStateRelay
    @State private var appearScaleX: CGFloat
    @State private var appearScaleY: CGFloat
    @State private var appearBlur: CGFloat
    @State private var appearOffset: CGFloat
    @State private var appearAngle: Double
    @State private var appearOpacity: Double
    @State private var appearCornerRadius: CGFloat
    @AppStorage("overlayAnimationType") private var animType: String = "fluid_bounce"
    
    private var targetCornerRadius: CGFloat {
        if mediaKeyManager.effectiveOverlayStyle == "system" {
            return 32.0
        } else if mediaKeyManager.effectiveOverlayStyle == "classic" {
            return 18.0
        }
        let baseRadius: CGFloat = mediaKeyManager.effectiveOverlayStyle == "capsule" ? (56.0 / 2.0) : (52.0 / 2.0)
        return baseRadius * CGFloat(mediaKeyManager.cornerRoundingMultiplier)
    }
    
    init(overlay: VisorProWindowManager.ActiveOverlay) {
        self.overlay = overlay
        
        let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
        let settings = MediaKeyManager.shared.airPodsSettings()
        let isCard = (overlay.type == .airpodsGroupBattery && isSysOrClassic && settings.caseOpenStyle == "iosCard")
        
        if isCard {
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 1.0)
            _appearCornerRadius = State(initialValue: 38.0)
            return
        }
        
        let anim = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"
        let currentPos = MediaKeyManager.shared.getOverlayPosition(for: "\(overlay.id)OverlayPosition")
        let isTop = currentPos.hasPrefix("top") || (MediaKeyManager.shared.effectiveOverlayStyle == "system")
        
        switch anim {
        case "system":
            _appearScaleX = State(initialValue: 0.90)
            _appearScaleY = State(initialValue: 0.90)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "fluid_drop":
            _appearScaleX = State(initialValue: 0.0846)
            _appearScaleY = State(initialValue: 0.4231)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? -24.0 : 24.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "scale":
            _appearScaleX = State(initialValue: 0.6)
            _appearScaleY = State(initialValue: 0.6)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "fluid_bounce":
            _appearScaleX = State(initialValue: 0.3)
            _appearScaleY = State(initialValue: 0.3)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? -20.0 : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "ripple":
            _appearScaleX = State(initialValue: 0.08)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "flip":
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: -50.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "unfold":
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 0.03)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "pop":
            _appearScaleX = State(initialValue: 0.75)
            _appearScaleY = State(initialValue: 0.35)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? -20.0 : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        default:
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? -20.0 : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        }
    }
    
    var body: some View {
        let currentPos = MediaKeyManager.shared.getOverlayPosition(for: "\(overlay.id)OverlayPosition")
        let isAirPodsIOSCard: Bool = {
            guard overlay.type == .airpodsGroupBattery else { return false }
            let isSysOrClassic = (mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.effectiveOverlayStyle == "classic")
            guard isSysOrClassic else { return false }
            let settings = MediaKeyManager.shared.airPodsSettings()
            return settings.caseOpenStyle == "iosCard"
        }()
        let isShowcase = stateRelay.isStylesShowcaseMode
        let showcaseScale: CGFloat = isShowcase ? (mediaKeyManager.effectiveOverlayStyle == "classic" ? 1.20 : 1.55) : 1.0
        let isSystemPill = !isShowcase && (mediaKeyManager.effectiveOverlayStyle == "system") && !isAirPodsIOSCard
        let isTop = !isShowcase && (isSystemPill || currentPos.hasPrefix("top"))
        let isBottom = !isShowcase && currentPos.hasPrefix("bottom")
        let positionAnchor: UnitPoint = isTop ? .top : (isBottom ? .bottom : .center)
        let rotationAnchor: UnitPoint = (animType == "flip") ? .top : positionAnchor
        let scaleAnchor: UnitPoint = (animType == "unfold") ? .top : positionAnchor
        
        let isSlider = (overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness)
        let isSystemStyle = (mediaKeyManager.effectiveOverlayStyle == "system")
        
        ZStack(alignment: isTop ? .top : (isBottom ? .bottom : .center)) {
            overlayView(for: overlay)
                .applyTheme((isSystemStyle && isSlider) ? "dark" : mediaKeyManager.overlayTheme)
                .swipeToDismiss(overlayId: overlay.id, isTopPosition: isTop)
                .threeFingerClickToDismiss(overlayId: overlay.id)
                .activeMaterialAppearanceIfAvailable()
                .environment(\.controlActiveState, .key)
                .rotation3DEffect(
                    .degrees(appearAngle),
                    axis: (x: 1, y: 0, z: 0),
                    anchor: rotationAnchor,
                    perspective: 0.08
                )
                .scaleEffect(x: appearScaleX, y: appearScaleY, anchor: scaleAnchor)
                .modifier(OptionalBlurModifier(radius: appearBlur))
                .offset(y: appearOffset)
                .opacity(appearOpacity)
        }
        .scaleEffect(showcaseScale, anchor: .center)
        .padding(
            isShowcase
            ? EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
            : (isSystemPill
                ? EdgeInsets(top: 4, leading: 5, bottom: 6, trailing: 5)
                : EdgeInsets(top: VisorProWindowManager.panelPadding, leading: VisorProWindowManager.panelPadding, bottom: VisorProWindowManager.panelPadding, trailing: VisorProWindowManager.panelPadding))
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isShowcase ? .center : (isTop ? .top : (isBottom ? .bottom : .center)))
        .onAppear {
            let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
            let settings = MediaKeyManager.shared.airPodsSettings()
            if overlay.type == .airpodsGroupBattery && isSysOrClassic && settings.caseOpenStyle == "iosCard" {
                return
            }
            
            DispatchQueue.main.async {
                switch animType {
                case "system":
                    withAnimation(.easeOut(duration: 0.22)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOpacity = 1.0
                        appearBlur = 0.0
                        appearOffset = 0.0
                    }
                case "scale":
                    withAnimation(.easeOut(duration: 0.15)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.interpolatingSpring(stiffness: 300, damping: 20)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearBlur = 0.0
                    }
                case "fluid_bounce":
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOffset = 0.0
                        appearOpacity = 1.0
                    }
                case "fluid_drop":
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                        appearOffset = 0.0
                        appearOpacity = 1.0
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearBlur = 0.0
                        appearCornerRadius = targetCornerRadius
                    }
                case "ripple":
                    withAnimation(.easeOut(duration: 0.12)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.60)) {
                        appearScaleX = 1.0
                        appearBlur = 0.0
                    }
                case "flip":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                        appearAngle = 0.0
                        appearBlur = 0.0
                    }
                case "unfold":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) {
                        appearScaleY = 1.0
                        appearBlur = 0.0
                    }
                case "pop":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.40, dampingFraction: 0.55)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOffset = 0.0
                        appearBlur = 0.0
                    }
                default:
                    withAnimation(.easeOut(duration: 0.20)) {
                        appearOffset = 0.0
                        appearOpacity = 1.0
                    }
                }
            }
        }
        .onChange(of: stateRelay.closingPanels.contains(overlay.id)) { oldValue, isClosing in
            let currentPos = MediaKeyManager.shared.getOverlayPosition(for: "\(overlay.id)OverlayPosition")
            let isTop = currentPos.hasPrefix("top") || (mediaKeyManager.effectiveOverlayStyle == "system")
            if isClosing {
                if animType == "system" {
                    withAnimation(.easeIn(duration: 0.16)) {
                        appearScaleX = 0.92
                        appearScaleY = 0.92
                        appearBlur = 0.0
                        appearOffset = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "scale" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.6
                        appearScaleY = 0.6
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "fluid_bounce" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.3
                        appearScaleY = 0.3
                        appearOffset = isTop ? -24.0 : 24.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "fluid_drop" {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.75)) {
                        appearScaleX = 0.0846
                        appearScaleY = 0.4231
                        appearBlur = 0.0
                        appearCornerRadius = 26.0
                        appearOffset = isTop ? -24.0 : 24.0
                        appearOpacity = 0.0
                    }
                } else if animType == "ripple" {
                    withAnimation(.easeIn(duration: 0.22)) {
                        appearScaleX = 0.08
                        appearScaleY = 1.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "flip" {
                    withAnimation(.easeIn(duration: 0.22)) {
                        appearAngle = -50.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "unfold" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 1.0
                        appearScaleY = 0.03
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "pop" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.75
                        appearScaleY = 0.35
                        appearOffset = isTop ? -20.0 : 20.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else {
                    // Default Fade (Slide out to top with fade)
                    withAnimation(.easeIn(duration: 0.18)) {
                        appearOffset = isTop ? -20.0 : 20.0
                        appearOpacity = 0.0
                    }
                }
            } else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    appearScaleX = 1.0
                    appearScaleY = 1.0
                    appearBlur = 0.0
                    appearAngle = 0.0
                    appearOffset = 0.0
                    appearOpacity = 1.0
                    appearCornerRadius = targetCornerRadius
                }
            }
        }
    }
    
    @ViewBuilder
    private func overlayView(for overlay: VisorProWindowManager.ActiveOverlay) -> some View {
        switch overlay.type {
        case .volume: VolumeOverlayView()
        case .brightness: BrightnessOverlayView()
        case .keyboardBrightness: KeyboardBrightnessOverlayView()
        case .battery: BatteryOverlayView(isWarningMode: OverlayStateRelay.shared.batteryOverlayMode == .warning)
        case .copy: CopyOverlayView()
        case .capsLock: CapsLockOverlayView()
        case .bluetooth: BluetoothOverlayView(notification: overlay.notification)
        case .airpodsMode: AirPodsModeOverlayView()
        case .language: LanguageOverlayView()
        case .media: MediaOverlayView()
        case .theme: ThemeOverlayView()
        case .focus: FocusOverlayView()
        case .mic: MicOverlayView()
        case .camera: CameraOverlayView()
        case .location: LocationOverlayView()
        case .wifi: WiFiOverlayView()
        case .date: DateOverlayView()
        case .peripheral: PeripheralOverlayView(notification: overlay.notification)
        case .display: DisplayOverlayView(notification: overlay.notification)
        case .ram: RamOverlayView()
        case .accessoryBattery: AccessoryBatteryOverlayView()
        case .airpodsGroupBattery: AirPodsGroupBatteryOverlayView()
        case .cpu: CpuTemperatureOverlayView(isPreview: false)
        case .trash: TrashOverlayView()
        case .fileDeleted: FileDeletedOverlayView()
        case .smartRouting: SmartRoutingOverlayView()
        case .survey: SurveyOverlayView()
        }
    }
}

struct ScrollSwipeModifier: ViewModifier {
    let overlayId: String
    let isTopPosition: Bool
    
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("enableSwipeToDismiss") private var enableSwipeToDismiss = true
    @AppStorage("reverseSwipeDirection") private var reverseSwipeDirection = false
    
    @State private var totalScrollDelta: CGFloat = 0
    @State private var dragOffset: CGFloat = 0
    @State private var isDismissing = false
    
    @State private var globalMonitor: Any?
    @State private var localMonitor: Any?
    @State private var debounceTimer: Timer?

    func body(content: Content) -> some View {
        content
            .onAppear {
                isDismissing = false
                dragOffset = 0
                totalScrollDelta = 0
                SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
                setupMonitors()
            }
            .onDisappear {
                removeMonitors()
                SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
            }
    }
    
    private func handleScroll(event: NSEvent) {
        let enableSwipe = UserDefaults.standard.object(forKey: "enableSwipeToDismiss") as? Bool ?? true
        guard enableSwipe else { return }
        guard !isDismissing else { return }
        
        let isHovered = VisorProWindowManager.shared.isOverlayHovered(id: overlayId) || VisorProWindowManager.shared.isWindowUnderMouse(for: overlayId)
        
        // We rely entirely on the precise onHoverExact system from UniversalOverlayView,
        // which perfectly tracks the interface edges (globalHoveredTypes), ignoring the hidden NSWindow area.
        var isCurrentlySwiping = SwipeStateRelay.shared.activeSwipeIds.contains(overlayId)
        
        let phase = event.phase
        let momentum = event.momentumPhase
        
        if phase == .began && !isHovered {
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
            isCurrentlySwiping = false
        }
        

        guard isHovered || isCurrentlySwiping else { return }
        if !isCurrentlySwiping && OverlayStateRelay.shared.isHoveringScrollView { return }
        
        let rawDelta = event.scrollingDeltaY
        var deltaY = event.isDirectionInvertedFromDevice ? rawDelta : -rawDelta
        
        let reverseSwipe = UserDefaults.standard.bool(forKey: "reverseSwipeDirection")
        if reverseSwipe {
            deltaY = -deltaY
        }
        
        let isEnding = phase == .ended || phase == .cancelled || momentum == .ended || momentum == .cancelled
        if isEnding {
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
            debounceTimer?.invalidate()
            guard !isDismissing else { return }
            dragOffset = 0
            totalScrollDelta = 0
            SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
            mediaKeyManager.keepAlive(for: overlayId, isHovering: isHovered)
            return
        }
        
        guard abs(deltaY) > 0.5 else { return }
        
        totalScrollDelta += deltaY
        
        if abs(totalScrollDelta) > 10 {
            SwipeStateRelay.shared.activeSwipeIds.insert(overlayId)
            mediaKeyManager.keepAlive(for: overlayId, isHovering: true)
        }
        
        var offset = totalScrollDelta
        
        if isTopPosition {
            if offset > 0 {
                if totalScrollDelta > 0 { totalScrollDelta = 0 }
                offset = 0
            } else if offset < -12 {
                offset += 12
            } else {
                offset = 0
            }
        } else {
            if offset > 12 {
                offset -= 12
            } else {
                if totalScrollDelta < 0 { totalScrollDelta = 0 }
                offset = 0
            }
        }
        
        dragOffset = offset
        
        let isOverThreshold = isTopPosition ? (dragOffset < -60) : (dragOffset > 60)
        
        if isOverThreshold && !isDismissing {
            isDismissing = true
            mediaKeyManager.forceHide(overlayId: overlayId)
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
        }
        
        // Always and consistently assign the current delta (which grows from the finger or from inertial momentum).
        SwipeStateRelay.shared.swipeOffsets[overlayId] = dragOffset
        
        if !isDismissing {
            if phase.rawValue == 0 && momentum.rawValue == 0 {
                debounceTimer?.invalidate()
                debounceTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                    Task { @MainActor in
                        guard !isDismissing else { return }
                        SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
                        dragOffset = 0
                        totalScrollDelta = 0
                        SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
                    }
                }
            }
        }
    }
    
    private func setupMonitors() {
        removeMonitors()
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { event in
            handleScroll(event: event)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            handleScroll(event: event)
            return event
        }
    }
    
    private func removeMonitors() {
        if let g = globalMonitor { NSEvent.removeMonitor(g); globalMonitor = nil }
        if let l = localMonitor { NSEvent.removeMonitor(l); localMonitor = nil }
    }
}

extension View {
    func swipeToDismiss(overlayId: String, isTopPosition: Bool) -> some View {
        self.modifier(ScrollSwipeModifier(overlayId: overlayId, isTopPosition: isTopPosition))
    }
    
    func threeFingerClickToDismiss(overlayId: String) -> some View {
        self.modifier(ThreeFingerClickDismissModifier(overlayId: overlayId))
    }
    
    // Alias for backward compatibility
    func twoFingerClickToDismiss(overlayId: String) -> some View {
        self.threeFingerClickToDismiss(overlayId: overlayId)
    }
}

typealias TwoFingerClickDismissModifier = ThreeFingerClickDismissModifier

struct ThreeFingerClickDismissModifier: ViewModifier {
    let overlayId: String
    
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("enableThreeFingerClickToDismiss") private var enableThreeFingerClickToDismiss = true
    
    @State private var globalMonitor: Any?
    @State private var localMonitor: Any?
    @State private var isDismissing = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                isDismissing = false
                setupMonitors()
            }
            .onDisappear {
                removeMonitors()
            }
    }
    
    private func setupMonitors() {
        removeMonitors()
        
        let handleDismiss: (NSEvent) -> Bool = { event in
            let enable = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") as? Bool ?? (UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool ?? true)
            guard enable else { return false }
            
            let isHit = VisorProWindowManager.shared.isOverlayHit(by: event, overlayId: overlayId)
            if isHit && !isDismissing {
                isDismissing = true
                Task { @MainActor in
                    mediaKeyManager.forceHide(overlayId: overlayId)
                }
                return true
            }
            return false
        }
        
        // Catches secondary / three-finger clicks when VisorPro is in background
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown]) { event in
            _ = handleDismiss(event)
        }
        
        // Catches secondary / three-finger clicks when VisorPro is active and consumes them
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown, .rightMouseUp, .otherMouseUp]) { event in
            if event.type == .rightMouseDown || event.type == .otherMouseDown {
                if handleDismiss(event) {
                    return nil
                }
            } else if event.type == .rightMouseUp || event.type == .otherMouseUp {
                if isDismissing {
                    isDismissing = false
                    return nil
                }
            }
            return event
        }
    }
    
    private func removeMonitors() {
        if let g = globalMonitor {
            NSEvent.removeMonitor(g)
            globalMonitor = nil
        }
        if let l = localMonitor {
            NSEvent.removeMonitor(l)
            localMonitor = nil
        }
    }
}
import SwiftUI
import AppKit

class PassThroughHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        let view = super.hitTest(point)
        // If the view returned is exactly the hosting view (empty space), pass the click through.
        return view === self ? nil : view
    }
}

private struct OptionalBlurModifier: ViewModifier {
    let radius: CGFloat
    func body(content: Content) -> some View {
        if radius > 0.05 {
            content.blur(radius: radius)
        } else {
            content
        }
    }
}
