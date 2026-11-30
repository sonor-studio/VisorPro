import SwiftUI
import AppKit

extension MediaKeyManager {
    // MARK: - Microphone Mute Reminder

    func updateMicMuteReminderState() {
        if enablePrivacy && enableMicMuteReminder {
            micMuteObserver?.startObserving()
        } else {
            micMuteObserver?.stopObserving()
            cancelMicMuteReminderTimer()
        }
    }

    func startMicMuteReminderTimer() {
        micMuteReminderTimer?.invalidate()
        micMuteReminderTimer = nil

        guard enablePrivacy && enableMicMuteReminder else { return }
        guard micMuteObserver?.isMicMuted == true else { return }

        let interval = TimeInterval(micMuteReminderInterval * 60)

        micMuteReminderTimer = Timer.scheduledTimerInCommonModes(withTimeInterval: interval, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.triggerMicMuteReminder()
        }
    }

    func updateMicMuteReminderTimer() {
        if micMuteObserver?.isMicMuted == true {
            startMicMuteReminderTimer()
        } else {
            cancelMicMuteReminderTimer()
        }
    }

    func cancelMicMuteReminderTimer() {
        micMuteReminderTimer?.invalidate()
        micMuteReminderTimer = nil
        if isMicMuteReminder {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.isMicMuteReminder = false
                self.micMutedDate = nil
                if self.showMicIndicator && !self.isMicActive {
                    if self.isOverlayHoveredOrExpanded("mic") { return }
                    self.cancelOverlayHide(for: "mic")
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.showMicIndicator = false
                    }
                }
            }
        }
    }

    func triggerMicMuteReminder() {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }
        guard enablePrivacy && enableMicMuteReminder else { return }
        guard micMuteObserver?.isMicMuted == true else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.cancelOverlayHide(for: "mic")
            if self.micMutedDate == nil {
                self.micMutedDate = Date().addingTimeInterval(-Double(self.micMuteReminderInterval * 60))
            }

            self.isMicMuteReminder = true
            self.micEventId = UUID()
            withAnimation(.easeInOut(duration: 0.15)) {
                self.showMicIndicator = true
                self.notifyOverlayStateChanged()
                self.overlayTriggerTimes["mic"] = Date()
            }

            if !self.isOverlayHoveredOrExpanded("mic") {
                self.scheduleOverlayHide(for: "mic")
            }

            // Schedule next reminder instead of using repeats: true
            // This prevents runaway repeating timers from spamming right after Mac wakes up
            self.startMicMuteReminderTimer()
        }
    }

    // MARK: - Mic, Camera & Location Indicators

    func triggerMicIndicator(isActive: Bool, deviceName: String = "") {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.isMicActive = isActive
            self.lastMicEventTime = Date()
            self.isMicMuteReminder = false

            if isActive {
                if !self.enablePrivacy || !self.notifyOnMicOn {
                    self.cancelOverlayHide(for: "mic")
                    if !self.isOverlayHoveredOrExpanded("mic") {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            self.showMicIndicator = false
                        }
                    }
                    return
                }

                self.cancelOverlayHide(for: "mic")
                self.micEventId = UUID()

                if self.showMicIndicator && !self.isOverlayHoveredOrExpanded("mic") {
                    self.scheduleOverlayHide(for: "mic")
                }

                self.activeMicName = deviceName.isEmpty ? "System Microphone" : deviceName
                self.activeMicClientName = ""
                self.activeMicClientBundleID = ""
                self.activeMicClientPID = nil
                self.cameraClientObserver?.fetchActiveMicClient()
                return // finalizeMicIndicator will handle the UI
            }

            // OFF logic
            if self.isSwitchingMic { return }
            if !self.enablePrivacy { return }

            if !self.notifyOnMicOff {
                self.cancelOverlayHide(for: "mic")
                if !self.isOverlayHoveredOrExpanded("mic") {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.showMicIndicator = false
                    }
                }
                return
            }

            if !self.activeMicClientName.isEmpty && self.micBlocklist.contains(self.activeMicClientName) {
                self.activeMicClientName = ""
                self.activeMicClientBundleID = ""
                self.activeMicClientPID = nil
                return
            }

            self.playNotificationSound(named: self.soundOnMicOff)

            self.cancelOverlayHide(for: "mic")
            withAnimation(.easeInOut(duration: 0.15)) {
                self.micEventId = UUID()
                self.showMicIndicator = true
                self.overlayTriggerTimes["mic"] = Date()
                self.notifyOverlayStateChanged()
            }

            if !self.isOverlayHoveredOrExpanded("mic") {
                self.scheduleOverlayHide(for: "mic")
            }
        }
    }

    func triggerCameraIndicator(isActive: Bool, deviceName: String = "") {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.isCameraActive = isActive

            if isActive {
                if !self.enablePrivacy || !self.notifyOnCameraOn {
                    self.cancelOverlayHide(for: "camera")
                    if !self.isOverlayHoveredOrExpanded("camera") {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            self.showCameraIndicator = false
                        }
                    }
                    return
                }

                self.cancelOverlayHide(for: "camera")
                self.cameraEventId = UUID()

                if self.showCameraIndicator && !self.isOverlayHoveredOrExpanded("camera") {
                    self.scheduleOverlayHide(for: "camera")
                }

                self.activeCameraName = deviceName.isEmpty ? "Built-in Camera" : deviceName
                self.activeCameraClientName = ""
                self.activeCameraClientBundleID = ""
                self.activeCameraClientPID = nil
                self.cameraClientObserver?.fetchActiveCameraClient()
                return // finalizeCameraIndicator will handle the UI
            }

            // OFF logic
            if !self.enablePrivacy { return }

            if !self.notifyOnCameraOff {
                self.cancelOverlayHide(for: "camera")
                if !self.isOverlayHoveredOrExpanded("camera") {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.showCameraIndicator = false
                    }
                }
                return
            }

            if !self.activeCameraClientName.isEmpty && self.cameraBlocklist.contains(self.activeCameraClientName) {
                self.activeCameraClientName = ""
                self.activeCameraClientBundleID = ""
                self.activeCameraClientPID = nil
                return
            }

            self.playNotificationSound(named: self.soundOnCameraOff)

            self.cancelOverlayHide(for: "camera")
            withAnimation(.easeInOut(duration: 0.15)) {
                self.cameraEventId = UUID()
                self.showCameraIndicator = true
                self.overlayTriggerTimes["camera"] = Date()
                self.notifyOverlayStateChanged()
            }

            let camAllow = UserDefaults.standard.object(forKey: "cameraAllowExpansion") as? Bool ?? true
            if !camAllow { self.isCameraExpanded = false }

            if !self.isOverlayHoveredOrExpanded("camera") {
                self.scheduleOverlayHide(for: "camera")
            }
        }
    }

    func triggerLocationIndicator(appName: String = "") {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if !self.enablePrivacy { return }
            if !self.notifyOnLocationOn { return }

            self.isLocationActive = true
            if !appName.isEmpty {
                self.activeLocationAppName = appName
            }

            self.playNotificationSound(named: self.soundOnLocationOn)

            self.cancelOverlayHide(for: "location")
            withAnimation(.easeInOut(duration: 0.15)) {
                self.locationEventId = UUID()
                self.showLocationIndicator = true
                self.overlayTriggerTimes["location"] = Date()
                self.notifyOverlayStateChanged()
            }

            if !self.isOverlayHoveredOrExpanded("location") {
                self.scheduleOverlayHide(for: "location")
            }
        }
    }
}
