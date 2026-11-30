import Cocoa
import Foundation
import ApplicationServices

extension MediaObserver {

    // MARK: - Active Window Suppression Check

    /// Checks if the user is currently focused on the window/tab that is playing this media.
    /// When true, the overlay is suppressed because the user is already looking directly at the player.
    func isUserFocusedOnPlayingWindow(bundleId: String, title: String) -> Bool {
        guard !bundleId.isEmpty,
              let frontApp = NSWorkspace.shared.frontmostApplication,
              let frontBundleId = frontApp.bundleIdentifier else {
            return false
        }

        let lowerFront = frontBundleId.lowercased()
        let lowerMedia = bundleId.lowercased()

        // If the frontmost application is completely different from the media player, user is not on this player
        guard lowerFront == lowerMedia || lowerFront.contains(lowerMedia) || lowerMedia.contains(lowerFront) else {
            return false
        }

        // Dedicated media players (Spotify, Music, TV, QuickTime, VLC, IINA, Podcasts):
        // Being focused on the dedicated player app means the user is looking directly at its interface.
        let browserBundles = [
            "com.apple.safari",
            "com.google.chrome",
            "com.brave.browser",
            "company.thebrowser.browser",
            "com.microsoft.edgemac",
            "org.mozilla.firefox",
            "com.operasoftware.opera"
        ]

        let isBrowser = browserBundles.contains { lowerFront.contains($0) || $0.contains(lowerFront) }
        if !isBrowser {
            return hasVisibleWindow(pid: frontApp.processIdentifier)
        }

        // Web browsers: check if the frontmost window/tab title matches media keywords or track title
        let winTitles = getActiveWindowTitles(pid: frontApp.processIdentifier)
        let cleanMedia = cleanMediaTitle(title).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        for winTitle in winTitles {
            let cleanWin = winTitle.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if cleanWin.isEmpty { continue }

            if cleanWin.contains("youtube") || cleanWin.contains("tiktok") ||
               cleanWin.contains("instagram") || cleanWin.contains("shorts") ||
               cleanWin.contains("reels") || cleanWin.contains("netflix") ||
               cleanWin.contains("twitch") || cleanWin.contains("spotify") {
                return true
            }

            let strippedWin = cleanMediaTitle(cleanWin)
                .replacingOccurrences(of: " - google chrome", with: "")
                .replacingOccurrences(of: " — safari", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            if !cleanMedia.isEmpty && !strippedWin.isEmpty {
                if strippedWin.contains(cleanMedia) || cleanMedia.contains(strippedWin) {
                    return true
                }
            }
        }

        return false
    }

    private func getActiveWindowTitles(pid: pid_t) -> [String] {
        var titles = [String]()

        // 1. Accessibility API
        let axApp = AXUIElementCreateApplication(pid)
        var focusedWindow: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &focusedWindow) == .success,
           let window = focusedWindow, CFGetTypeID(window) == AXUIElementGetTypeID() {
            var title: CFTypeRef?
            if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title) == .success,
               let t = title as? String, !t.isEmpty {
                titles.append(t)
            }
        }

        var mainWindow: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, kAXMainWindowAttribute as CFString, &mainWindow) == .success,
           let window = mainWindow, CFGetTypeID(window) == AXUIElementGetTypeID() {
            var title: CFTypeRef?
            if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title) == .success,
               let t = title as? String, !t.isEmpty, !titles.contains(t) {
                titles.append(t)
            }
        }

        // 2. CoreGraphics Window List (handles Chrome, Brave, Arc if AX title is unavailable)
        if titles.isEmpty {
            if let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
                for win in windowList {
                    if let winPid = win[kCGWindowOwnerPID as String] as? pid_t, winPid == pid,
                       let layer = win[kCGWindowLayer as String] as? Int, layer == 0,
                       let name = win[kCGWindowName as String] as? String, !name.isEmpty {
                        titles.append(name)
                        break
                    }
                }
            }
        }

        return titles
    }

    private func hasVisibleWindow(pid: pid_t) -> Bool {
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return true
        }
        for win in windowList {
            guard let winPid = win[kCGWindowOwnerPID as String] as? pid_t, winPid == pid,
                  let layer = win[kCGWindowLayer as String] as? Int, layer == 0 else {
                continue
            }
            if let bounds = win[kCGWindowBounds as String] as? [String: Any],
               let width = bounds["Width"] as? Double,
               let height = bounds["Height"] as? Double,
               width > 10, height > 10 {
                return true
            }
        }
        return false
    }
}
