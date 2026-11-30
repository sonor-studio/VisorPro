import Foundation
import SwiftUI

extension MediaKeyManager {
    // MARK: - Overlay Style & Appearance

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

    // MARK: - Last Viewed & Notification State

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

    func updateCanShowLastOverlay() {
        let applyUpdate = { [weak self] in
            guard let self = self else { return }
            let hasActive = VisorProWindowManager.shared.isAnyOverlayVisible
            let hasHistory = !self.overlayTriggerTimes.isEmpty
            let newValue = !hasActive && hasHistory
            if OverlayStateRelay.shared.canShowLastOverlay != newValue {
                OverlayStateRelay.shared.canShowLastOverlay = newValue
            }
        }

        if Thread.isMainThread {
            applyUpdate()
        } else {
            DispatchQueue.main.async(execute: applyUpdate)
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

    // MARK: - Show / Hide & Keep-Alive Lifecycle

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
            clearOverlayVisibilityState(for: overlayId, includeSurvey: true)
        }
        notifyOverlayStateChanged()
    }

    /// Hides the overlay without any animation — used after the SwiftUI dismiss
    /// animation has already completed inside UniversalOverlayView, so the
    /// window manager can remove the panel instantly without a conflicting exit animation.
    func silentHide(overlayId: String) {
        clearOverlayVisibilityState(for: overlayId, includeSurvey: false)
        notifyOverlayStateChanged()
    }

    private func clearOverlayVisibilityState(for overlayId: String, includeSurvey: Bool) {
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
        else if includeSurvey && overlayId == "survey" {
            // Note: surveyShowThankYou is intentionally NOT reset here —
            // resetting it causes a flash of the full question view during
            // the panel exit animation. It gets cleared in showSurvey() instead.
            OverlayStateRelay.shared.showSurveyIndicator = false
        }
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

    // MARK: - Mic / Camera Indicator Finalizers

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
}
