import Foundation
import SwiftUI

extension MediaKeyManager {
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
        
        let newNotif = DeviceNotification(id: notifId, deviceName: deviceName, type: type, icon: typeIcon, isConnected: isConnected, timestamp: Date(), details: details)
        
        withAnimation(.easeInOut(duration: 0.15)) {
            if let idx = self.activePeripheralNotifications.firstIndex(where: { $0.id == notifId }) {
                self.activePeripheralNotifications[idx] = newNotif
            } else {
                self.activePeripheralNotifications.append(newNotif)
                OverlayStateRelay.shared.notificationHistory["peripheral_\(newNotif.id)"] = newNotif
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
            }
            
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
                    self.activeDisplayNotifications.append(newNotif)
                    OverlayStateRelay.shared.notificationHistory["display_\(newNotif.id)"] = newNotif
                    self.notifyOverlayStateChanged()
                }
            }
            
            let timerKey = "display_\(id)"
            self.overlayTriggerTimes[timerKey] = Date()
            self.scheduleOverlayHide(for: timerKey)
        }
    }
}
