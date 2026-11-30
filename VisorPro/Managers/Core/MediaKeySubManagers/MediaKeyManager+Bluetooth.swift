import SwiftUI
import AppKit
import IOBluetooth

extension MediaKeyManager {
    func triggerPeripheralIndicator(id: String? = nil, deviceName: String, type: String, typeIcon: String, isConnected: Bool, details: [String: String]? = nil) {
        self.lastConnectionEventTime = Date()
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            let notifId = id ?? deviceName
            // Fix for USB bus resets: delay disconnects by 3s. If reconnect happens within 3s, ignore both.
            let debounceKey = "peripheral_debounce_\(notifId)"
            if !isConnected {
                self.notificationTimers[debounceKey]?.invalidate()
                self.notificationTimers[debounceKey] = Timer.scheduledTimerInCommonModes(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
                    self?.notificationTimers.removeValue(forKey: debounceKey)
                    self?.showPeripheralOverlay(id: notifId, deviceName: deviceName, type: type, typeIcon: typeIcon, isConnected: false, details: details)
                }
            } else {
                if let timer = self.notificationTimers[debounceKey] {
                    let wasValid = timer.isValid
                    timer.invalidate()
                    self.notificationTimers.removeValue(forKey: debounceKey)
                    
                    if wasValid {
                        // It reconnected before the 1s timer fired. This was a bus reset. Ignore it to prevent spam.
                        return
                    }
                }
                self.showPeripheralOverlay(id: notifId, deviceName: deviceName, type: type, typeIcon: typeIcon, isConnected: true, details: details)
            }
        }
        
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }
    }

    func fetchBluetoothDetails() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.btPoller?.forcePoll()
        }
    }

    static func isValidBluetoothDeviceName(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let lower = trimmed.lowercased()
        let blockedExact: Set<String> = [
            "low battery", "battery", "sound", "do not disturb", "focus",
            "charging", "connected", "disconnected", "unknown device"
        ]
        if blockedExact.contains(lower) { return false }
        if lower.contains("find my") || lower.contains("charging") || lower.contains("%") { return false }
        if lower.hasPrefix("iphone") || lower.hasPrefix("apple watch") || lower.hasPrefix("ipad") { return false }
        return true
    }

    func triggerBluetoothIndicator(deviceName: String, deviceAddress: String, isConnected: Bool, showOverlay: Bool = true) {
        let cleanName = deviceName.replacingOccurrences(of: "’", with: "'").trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidBluetoothDeviceName(cleanName) else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.lastConnectionEventTime = Date()
            
            if showOverlay && !self.bluetoothHistory.contains(cleanName) {
                self.bluetoothHistory.append(cleanName)
            }
            
            let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
            if premiumKey.isEmpty { return }
            if !self.enableBluetooth { return }
            if !showOverlay { return }
            
            if isConnected && !self.notifyOnBluetoothConnect && deviceAddress != "AIRPODS_CONNECTION" { return }
            if !isConnected && !self.notifyOnBluetoothDisconnect && deviceAddress != "AIRPODS_CONNECTION" { return }
            if self.bluetoothBlocklist.contains(cleanName) && deviceAddress != "AIRPODS_CONNECTION" { return }
            
            // Suppress Bluetooth connection overlay for AirPods if Listening Mode overlay is active or was triggered recently
            if deviceAddress == "AIRPODS_CONNECTION" || cleanName.lowercased().contains("airpods") {
                let timeSinceModeChange = Date().timeIntervalSince(self.overlayTriggerTimes["airpodsMode"] ?? .distantPast)
                if OverlayStateRelay.shared.showAirPodsModeIndicator || OverlayStateRelay.shared.isChangingAirPodsMode || timeSinceModeChange < 3.0 {
                    return
                }
            }
            
            let now = Date()
            let eventKey = "\(deviceAddress)_\(isConnected ? "connect" : "disconnect")"
            
            let stateKey = deviceAddress
            self.bluetoothConnectionStateByDevice[stateKey] = isConnected
            
            if let lastTime = self.lastBluetoothEventTimeByDevice[eventKey], now.timeIntervalSince(lastTime) < 2.0 {
                return
            }
            self.lastBluetoothEventTimeByDevice[eventKey] = now
            
            let soundToPlay = isConnected ? self.soundOnBluetoothConnect : self.soundOnBluetoothDisconnect
            self.playNotificationSound(named: soundToPlay)
            
            // Dismiss the native macOS Bluetooth connection overlay
            NativeOverlayDismisser.shared.onSystemEvent(type: .bluetooth)
            
            // By adding the state to the ID, the old window naturally fades out and the new one fades in!
            let uniqueId = "\(deviceAddress)_\(isConnected ? "connect" : "disconnect")"
            let newNotif = DeviceNotification(id: uniqueId, deviceName: cleanName, type: "bluetooth", icon: "bluetooth", isConnected: isConnected, timestamp: Date())
            
            withAnimation(.easeInOut(duration: 0.15)) {
                // Remove the opposite state notification so it triggers the window exit animation
                self.activeBluetoothNotifications.removeAll(where: { $0.id.hasPrefix(deviceAddress) })
                self.activeBluetoothNotifications.append(newNotif); OverlayStateRelay.shared.notificationHistory["bluetooth_\(newNotif.id)"] = newNotif
                
                // If they just connected to AirPods, replace the Smart Routing transfer indicator immediately
                if isConnected && cleanName.lowercased().contains("airpods") {
                    OverlayStateRelay.shared.showSmartRoutingIndicator = false
                    OverlayStateRelay.shared.showAirPodsModeIndicator = false
                }
                self.notifyOverlayStateChanged()
                self.enforceNotificationLimit()
            }
            
            let timerKey = "bluetooth_\(uniqueId)"
            self.scheduleOverlayHide(for: timerKey)
        }
    }
    
    func triggerAccessoryConnection(deviceName: String, deviceAddress: String, isConnected: Bool, playSound: Bool = true) {
        self.lastConnectionEventTime = Date()
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if !self.bluetoothHistory.contains(deviceName) {
                self.bluetoothHistory.append(deviceName)
            }
        }
        
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }
        if !self.enableBluetooth { return }
        
        let settings = accessorySettings[deviceName] ?? AccessoryDeviceSettings()
        if !settings.enableOverlay { return }
        
        // Suppress disconnect notifications if we are actively forcing a Smart Routing undo reconnect
        if !isConnected && Date().timeIntervalSince(lastSmartRoutingActionTime) < 5.0 {
            return
        }
        
        if isConnected && !settings.notifyOnConnect { return }
        if !isConnected && !settings.notifyOnDisconnect { return }
        
        let now = Date()
        let eventKey = "accessory_\(deviceAddress)_\(isConnected ? "connect" : "disconnect")"
        if let lastTime = lastBluetoothEventTimeByDevice[eventKey], now.timeIntervalSince(lastTime) < 2.0 {
            return
        }
        lastBluetoothEventTimeByDevice[eventKey] = now
        
        let sound = isConnected ? settings.soundOnConnect : settings.soundOnDisconnect
        if playSound && !sound.isEmpty {
            playNotificationSound(named: sound)
        }
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            let uniqueId = "\(deviceAddress)_\(isConnected ? "connect" : "disconnect")"
            let newNotif = DeviceNotification(id: uniqueId, deviceName: deviceName, type: "accessory", icon: "bluetooth", isConnected: isConnected, timestamp: Date())
            
            withAnimation(.easeInOut(duration: 0.15)) {
                self.activeBluetoothNotifications.removeAll(where: { $0.id.hasPrefix(deviceAddress) })
                self.activeBluetoothNotifications.append(newNotif); OverlayStateRelay.shared.notificationHistory["bluetooth_\(newNotif.id)"] = newNotif
                
                self.notifyOverlayStateChanged()
                self.enforceNotificationLimit()
            }
            
            let timerKey = "bluetooth_\(uniqueId)"
            self.scheduleOverlayHide(for: timerKey)
        }
    }
    
    func triggerSmartRouting(texts: [String]) {
        let overlayState = OverlayStateRelay.shared
        
        let title = texts.first ?? "AirPods"
        let msg = "Audio Transferred"
        
        let newText = "\(title)|\(msg)"
        
        // Debounce: prevent spam if the same banner is detected repeatedly (e.g. bluetoothd logs it periodically)
        let timerKey = "smartRouting"
        let now = Date()
        if let last = self.overlayTriggerTimes[timerKey], now.timeIntervalSince(last) < 15.0, overlayState.smartRoutingText == newText {
            self.overlayTriggerTimes[timerKey] = now // Continually push back the suppression window
            // Update the timer so it stays on screen if it was already showing, but don't re-trigger the animation if it just faded out
            if overlayState.showSmartRoutingIndicator {
                self.scheduleOverlayHide(for: timerKey)
            }
            return
        }
        
        self.overlayTriggerTimes[timerKey] = now
        overlayState.smartRoutingText = newText
        overlayState.smartRoutingEventId = UUID()
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            overlayState.showSmartRoutingIndicator = true
        }
        self.notifyOverlayStateChanged()
        
        self.scheduleOverlayHide(for: timerKey)
    }
    
    func returnAudioToMac() {
        let overlayState = OverlayStateRelay.shared
        let parts = overlayState.smartRoutingText.components(separatedBy: "|")
        let targetName = parts.first ?? ""
        NativeOverlayDismisser.shared.clickUndoSmartRouting(targetName: targetName)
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

    func openBluetoothSettings() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Bluetooth.prefPane"))
    }
}
