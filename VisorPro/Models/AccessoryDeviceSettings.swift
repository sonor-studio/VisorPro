import Foundation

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
