import Foundation

struct BatteryThreshold: Codable, Equatable, Identifiable, Hashable {
    var id = UUID()
    var percentage: Int
    var sound: String
    var isEnabled: Bool
    var color: String = "Default"
    var triggerDirection: String = "both" // "up", "down", "both"
    var applyToLeft: Bool = true
    var applyToRight: Bool = true
    var applyToCase: Bool = true
    var applyToMain: Bool = true
    
    static func nextAvailablePercentage(existing: [Int]) -> Int {
        let taken = Set(existing)
        for p in 50...99 {
            if !taken.contains(p) { return p }
        }
        for p in (1...49).reversed() {
            if !taken.contains(p) { return p }
        }
        return 50
    }
    
    static func nextIncrement(current: Int, existing: [Int]) -> Int {
        let taken = Set(existing)
        var next = current + 1
        while next <= 99 {
            if !taken.contains(next) { return next }
            next += 1
        }
        return current
    }
    
    static func nextDecrement(current: Int, existing: [Int]) -> Int {
        let taken = Set(existing)
        var prev = current - 1
        while prev >= 1 {
            if !taken.contains(prev) { return prev }
            prev -= 1
        }
        return current
    }
    
    init(
        percentage: Int,
        sound: String,
        isEnabled: Bool,
        color: String = "Default",
        triggerDirection: String = "both",
        applyToLeft: Bool = true,
        applyToRight: Bool = true,
        applyToCase: Bool = true,
        applyToMain: Bool = true
    ) {
        self.percentage = percentage
        self.sound = sound
        self.isEnabled = isEnabled
        self.color = color
        self.triggerDirection = triggerDirection
        self.applyToLeft = applyToLeft
        self.applyToRight = applyToRight
        self.applyToCase = applyToCase
        self.applyToMain = applyToMain
    }
    
    enum CodingKeys: String, CodingKey {
        case id, percentage, sound, isEnabled, color, triggerDirection, applyToLeft, applyToRight, applyToCase, applyToMain
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        percentage = try container.decode(Int.self, forKey: .percentage)
        sound = try container.decodeIfPresent(String.self, forKey: .sound) ?? "None"
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        color = try container.decodeIfPresent(String.self, forKey: .color) ?? "Default"
        triggerDirection = try container.decodeIfPresent(String.self, forKey: .triggerDirection) ?? "both"
        applyToLeft = try container.decodeIfPresent(Bool.self, forKey: .applyToLeft) ?? true
        applyToRight = try container.decodeIfPresent(Bool.self, forKey: .applyToRight) ?? true
        applyToCase = try container.decodeIfPresent(Bool.self, forKey: .applyToCase) ?? true
        applyToMain = try container.decodeIfPresent(Bool.self, forKey: .applyToMain) ?? true
    }
}
