import Foundation
import AppKit

extension VisorProWindowManager {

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
}
