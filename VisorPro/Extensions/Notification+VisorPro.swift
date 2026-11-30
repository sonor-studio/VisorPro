import Foundation

extension Notification.Name {
    /// Posted when overlay visibility changes (show/hide). Used by VisorProWindowManager
    /// instead of subscribing to MediaKeyManager.objectWillChange (which fires too broadly).
    static let visorProOverlayStateChanged = Notification.Name("VisorProOverlayStateChanged")
}
