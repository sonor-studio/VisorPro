import Foundation

extension MediaKeyManager {
    struct ActiveFocusDetails: Equatable {
        var startDate: Date?
        var endDate: Date?
        var source: String?
        var device: String?
        var untilLocationLeft: Bool = false
        var endedAt: Date?
        var endedReason: String?
    }
}
