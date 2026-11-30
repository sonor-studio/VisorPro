import SwiftUI
import AppKit

extension MediaKeyManager {
    func updateFocusReminderTimer() {
        focusReminderTimer?.invalidate()
        focusReminderTimer = nil

        let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
        guard enableFocus && enableFocusReminder && isDetailed && isFocusModeActive else {
            if isFocusReminder {
                isFocusReminder = false
            }
            return
        }

        let interval = TimeInterval(focusReminderInterval * 60)

        focusReminderTimer = Timer.scheduledTimerInCommonModes(withTimeInterval: interval, repeats: false) { [weak self] _ in
            guard let self = self else { return }

            // Re-verify conditions when timer fires
            let isDetailedMode = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
            guard self.enableFocus && self.enableFocusReminder && isDetailedMode && self.isFocusModeActive else {
                self.isFocusReminder = false
                return
            }

            // Show reminder visually without playing a sound
            DispatchQueue.main.async {
                self.focusTimer?.invalidate()

                let executeShow = {
                    self.isFocusReminder = true
                    self.isFocusSwitched = false
                    self.focusEventId = UUID()
                    if self.focusActiveDate == nil {
                        self.focusActiveDate = self.activeFocusDetails?.startDate ?? Date().addingTimeInterval(-Double(self.focusReminderInterval * 60))
                    }
                    withAnimation(.easeInOut(duration: 0.15)) {
                        self.showFocusIndicator = true
                        self.notifyOverlayStateChanged()
                        self.overlayTriggerTimes["focus"] = Date()
                    }
                    self.scheduleOverlayHide(for: "focus")
                    // Schedule the next reminder instead of using repeats: true
                    // This prevents runaway repeating timers from spamming right after Mac wakes up
                    self.updateFocusReminderTimer()
                }

                if self.showFocusIndicator {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.showFocusIndicator = false
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        executeShow()
                    }
                } else {
                    executeShow()
                }
            }
        }
    }

    func cancelFocusReminderTimerForSleep() {
        focusReminderTimer?.invalidate()
        focusReminderTimer = nil
        if isFocusReminder {
            isFocusReminder = false
        }
    }

    func scheduleFocusReminderAfterWake() {
        focusReminderTimer?.invalidate()
        focusReminderTimer = nil
        if isFocusReminder {
            isFocusReminder = false
        }

        let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
        guard enableFocus && enableFocusReminder && isDetailed && isFocusModeActive else { return }

        let interval = TimeInterval(focusReminderInterval * 60)
        focusReminderTimer = Timer.scheduledTimerInCommonModes(withTimeInterval: interval, repeats: false) { [weak self] _ in
            self?.updateFocusReminderTimer()
        }
    }

    func silentlyUpdateFocusState(isActive: Bool, modeName: String, colorName: String = "systemIndigoColor", symbol: String = "moon.fill", details: ActiveFocusDetails? = nil) {
        let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
        let finalName = isDetailed ? modeName : "Focus"
        let finalColor = isDetailed ? colorName : "systemIndigoColor"
        let finalSymbol = isDetailed ? symbol : "moon.fill"

        self.isFocusModeActive = isActive
        self.focusModeName = finalName
        self.focusColorName = finalColor
        self.focusSymbol = finalSymbol
        self.isFocusReminder = false
        self.isFocusSwitched = false

        if isActive {
            self.focusActiveDate = isDetailed ? (details?.startDate ?? self.focusActiveDate ?? Date()) : nil
            self.activeFocusDetails = isDetailed ? details : nil
            self.lastEndedFocusDetails = nil
            OverlayStateRelay.shared.lastActiveFocusModeName = finalName
            OverlayStateRelay.shared.lastActiveFocusSymbol = finalSymbol
        } else {
            if isDetailed {
                if var lastDetails = self.activeFocusDetails {
                    lastDetails.endedAt = Date()
                    self.lastEndedFocusDetails = lastDetails
                } else if var d = details {
                    d.endedAt = Date()
                    self.lastEndedFocusDetails = d
                } else if let start = self.focusActiveDate {
                    self.lastEndedFocusDetails = MediaKeyManager.ActiveFocusDetails(startDate: start, endedAt: Date(), endedReason: "turned off")
                }
            } else {
                self.lastEndedFocusDetails = nil
            }
            self.focusActiveDate = nil
            self.activeFocusDetails = nil
        }

        OverlayStateRelay.shared.displayedFocusModeActive = isActive
        OverlayStateRelay.shared.displayedFocusModeName = finalName
        OverlayStateRelay.shared.displayedFocusColorName = finalColor
        OverlayStateRelay.shared.displayedFocusSymbol = finalSymbol

        self.updateFocusReminderTimer()
    }

    func triggerFocusIndicator(isActive: Bool, modeName: String?, colorName: String = "systemIndigoColor", symbol: String = "moon.fill", isSwitched: Bool = false, details: ActiveFocusDetails? = nil) {
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }

        // Notify NativeOverlayDismisser so it can disambiguate native empty banners
        NativeOverlayDismisser.shared.onSystemEvent(type: .focus)

        if !enableFocus {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.isFocusModeActive = false
                self.updateFocusReminderTimer()
            }
            return
        }

        let shouldShowVisual = (isActive && notifyOnFocusOn) || (!isActive && notifyOnFocusOff)

        if shouldShowVisual {
            playNotificationSound(named: isActive ? soundOnFocusOn : soundOnFocusOff)
        }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            let now = Date()
            let timeSinceLastTrigger = now.timeIntervalSince(self.lastFocusTriggerTime)
            self.lastFocusTriggerTime = now

            let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
            let finalName = isDetailed ? (modeName ?? "Focus") : "Focus"
            let finalColor = isDetailed ? colorName : "systemIndigoColor"
            let finalSymbol = isDetailed ? symbol : "moon.fill"

            // Always update internal runtime state so timers and flags stay 100% in sync
            self.isFocusModeActive = isActive
            self.focusModeName = finalName
            self.focusColorName = finalColor
            self.focusSymbol = finalSymbol
            if isActive {
                OverlayStateRelay.shared.lastActiveFocusModeName = finalName
                OverlayStateRelay.shared.lastActiveFocusSymbol = finalSymbol
            }
            self.isFocusReminder = false
            self.isFocusSwitched = isSwitched
            if isActive {
                self.focusActiveDate = isDetailed ? (details?.startDate ?? self.focusActiveDate ?? Date()) : nil
                self.activeFocusDetails = isDetailed ? details : nil
                self.lastEndedFocusDetails = nil
            } else {
                if isDetailed {
                    if var lastDetails = self.activeFocusDetails {
                        lastDetails.endedAt = Date()
                        self.lastEndedFocusDetails = lastDetails
                    } else if var d = details {
                        d.endedAt = Date()
                        self.lastEndedFocusDetails = d
                    } else if let start = self.focusActiveDate {
                        self.lastEndedFocusDetails = MediaKeyManager.ActiveFocusDetails(startDate: start, endedAt: Date(), endedReason: "turned off")
                    }
                } else {
                    self.lastEndedFocusDetails = nil
                }
                self.focusActiveDate = nil
                self.activeFocusDetails = nil
            }

            self.updateFocusReminderTimer()

            guard shouldShowVisual else {
                OverlayStateRelay.shared.displayedFocusModeActive = isActive
                OverlayStateRelay.shared.displayedFocusModeName = finalName
                OverlayStateRelay.shared.displayedFocusColorName = finalColor
                OverlayStateRelay.shared.displayedFocusSymbol = finalSymbol
                return
            }

            self.focusTimer?.invalidate()
            self.focusTransitionWorkItem?.cancel()
            self.focusTransitionWorkItem = nil

            let executeShow = { [weak self] in
                guard let self = self else { return }
                self.focusTransitionWorkItem = nil
                OverlayStateRelay.shared.displayedFocusModeActive = isActive
                OverlayStateRelay.shared.displayedFocusModeName = finalName
                OverlayStateRelay.shared.displayedFocusColorName = finalColor
                OverlayStateRelay.shared.displayedFocusSymbol = finalSymbol
                self.focusEventId = UUID()
                withAnimation(.easeInOut(duration: 0.15)) {
                    self.showFocusIndicator = true
                    self.notifyOverlayStateChanged()
                    self.overlayTriggerTimes["focus"] = Date()
                }
                self.scheduleOverlayHide(for: "focus")
            }

            if self.showFocusIndicator {
                // If it was already visible and triggered recently (e.g. within 1.5s), update seamlessly in-place
                if timeSinceLastTrigger < 1.5 {
                    executeShow()
                } else {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.showFocusIndicator = false
                    }
                    self.notifyOverlayStateChanged()
                    let workItem = DispatchWorkItem {
                        executeShow()
                    }
                    self.focusTransitionWorkItem = workItem
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: workItem)
                }
            } else {
                executeShow()
            }
        }
    }

    func refreshFocusStatus() {
        focusObserver?.forcePollFocusStatus()
    }

    func handleNativeFocusBanner(allText: String, nestedIds: [String]) {
        let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
        let lower = allText.lowercased()

        let isActive: Bool?
        if lower.contains(" | on | ") || lower.contains(" | on") || lower.hasSuffix(" on | ") || lower.hasSuffix(" on") || lower.contains(" | wł. | ") || lower.contains(" | wł.") || lower.contains("włączone") {
            isActive = true
        } else if lower.contains(" | off | ") || lower.contains(" | off") || lower.hasSuffix(" off | ") || lower.hasSuffix(" off") || lower.contains(" | wył. | ") || lower.contains(" | wył.") || lower.contains("wyłączone") {
            isActive = false
        } else {
            isActive = nil
        }

        guard let active = isActive else { return }

        var modeName: String
        let symbol: String
        let colorName: String

        if isDetailed {
            let parts = allText.components(separatedBy: " | ")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            // Find candidate names excluding known status keywords
            let candidateNames = parts.filter { part in
                let pLower = part.lowercased()
                return pLower != "focus" &&
                       pLower != "on" &&
                       pLower != "off" &&
                       pLower != "wł." &&
                       pLower != "wył." &&
                       pLower != "włączone" &&
                       pLower != "wyłączone"
            }

            var rawModeName = self.focusModeName
            if let bestName = candidateNames.first {
                let l = bestName.lowercased()
                if l == "_gm" {
                    rawModeName = "Reduce Interruptions"
                } else if l == "bedtime" {
                    rawModeName = "Sleep"
                } else if l == "running" {
                    rawModeName = "Fitness"
                } else if l == "itunes u" || l == "itunes" {
                    let isPolish = Locale.current.language.languageCode?.identifier == "pl" || Locale.preferredLanguages.first?.hasPrefix("pl") == true
                    rawModeName = isPolish ? "Szkoła" : "School"
                } else {
                    rawModeName = bestName
                }
            }

            let isReduce = lower.contains("reduce interruptions") || lower.contains("redukuj") || lower.contains("zakłócenia") || nestedIds.contains("_gm") || rawModeName.lowercased() == "_gm" || rawModeName.lowercased() == "reduce interruptions"
            let isSleep = candidateNames.contains(where: { $0.lowercased() == "sleep" || $0.lowercased() == "sen" || $0.lowercased() == "bedtime" }) ||
                          lower.contains(" | sleep | ") || lower.contains(" | sen | ") || lower.contains(" | bedtime | ") ||
                          nestedIds.contains(where: { $0.contains("bed.double") })
            let isDND = candidateNames.contains(where: { $0.lowercased() == "do not disturb" || $0.lowercased() == "nie przeszkadzać" }) ||
                        lower.contains("do not disturb") || lower.contains("nie przeszkadzać")

            if isReduce {
                modeName = "Reduce Interruptions"
            } else if isSleep {
                modeName = "Sleep"
            } else if isDND {
                modeName = "Do Not Disturb"
            } else {
                modeName = rawModeName
            }

            // When turning OFF, ALWAYS preserve the previously active focus mode name if candidate name is generic or missing
            if !active {
                if modeName.isEmpty || modeName.lowercased() == "focus" || modeName.lowercased() == "_gm" {
                    let existingName = OverlayStateRelay.shared.lastActiveFocusModeName
                    let currentName = OverlayStateRelay.shared.focusModeName
                    if !existingName.isEmpty && existingName.lowercased() != "focus" && existingName.lowercased() != "_gm" {
                        modeName = existingName
                    } else if !currentName.isEmpty && currentName.lowercased() != "focus" && currentName.lowercased() != "_gm" {
                        modeName = currentName
                    } else {
                        modeName = "Focus"
                    }
                }
            }

            // Fix symbol detection
            if isReduce {
                symbol = "apple.intelligence"
            } else if isSleep {
                symbol = "bed.double.fill"
            } else if let specificSymbol = nestedIds.first(where: { id in
                id.contains(".fill") || id.contains("moon") || id.contains("bed") || id.contains("person") ||
                id.contains("briefcase") || id.contains("book") || id.contains("figure.") || id.contains("graduationcap") || id.contains("apple.intelligence")
            }) {
                symbol = specificSymbol
            } else {
                let existingSymbol = OverlayStateRelay.shared.lastActiveFocusSymbol.isEmpty ? OverlayStateRelay.shared.focusSymbol : OverlayStateRelay.shared.lastActiveFocusSymbol
                if !active && !existingSymbol.isEmpty && existingSymbol != "moon.zzz" && existingSymbol != "moon.fill" && existingSymbol != "_gm" {
                    symbol = existingSymbol
                } else {
                    symbol = focusObserver?.getSymbol(for: modeName) ?? (active ? "moon.fill" : "moon.zzz")
                }
            }

            colorName = isReduce ? "reduceInterruptionsColor" : (focusObserver?.getColorName(for: modeName) ?? "systemIndigoColor")
        } else {
            modeName = "Focus"
            symbol = active ? "moon.fill" : "moon.zzz"
            colorName = "systemIndigoColor"
        }

        if active {
            OverlayStateRelay.shared.lastActiveFocusModeName = modeName
            OverlayStateRelay.shared.lastActiveFocusSymbol = symbol
        }

        focusObserver?.syncStateFromNativeBanner(isActive: active, modeName: modeName, colorName: colorName, symbol: symbol)
        let isSwitched = self.isFocusModeActive && active && modeName != self.focusModeName
        triggerFocusIndicator(isActive: active, modeName: modeName, colorName: colorName, symbol: symbol, isSwitched: isSwitched, details: isDetailed ? self.activeFocusDetails : nil)
    }
}
