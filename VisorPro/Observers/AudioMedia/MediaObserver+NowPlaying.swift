import Cocoa
import Foundation

extension MediaObserver {

    // MARK: - JSON Parser & Overlay Trigger

    func parseJSON(_ jsonString: String, forceTrigger: Bool = false) {
        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

        let isInitial = json["isInitial"] as? Bool ?? false
        let rawTitle  = json["title"] as? String ?? ""
        let artistRaw = json["artist"] as? String ?? ""
        let album     = json["album"] as? String ?? ""
        let duration  = json["duration"] as? Double ?? 0.0
        let elapsed   = json["elapsed"] as? Double ?? 0.0
        let isPlaying = json["isPlaying"] as? Bool ?? false
        let appName   = json["appName"] as? String ?? ""
        let bundleId  = json["bundleId"] as? String ?? ""

        let cleanTitle = cleanMediaTitle(rawTitle)

        // Strict blacklist: prevent VisorPro, Antigravity, QuickLook, Finder from ever appearing
        let lowerBundle = bundleId.lowercased()
        let lowerApp = appName.lowercased()
        let ownBundle = Bundle.main.bundleIdentifier?.lowercased() ?? ""

        if (!ownBundle.isEmpty && lowerBundle == ownBundle) ||
           lowerBundle.contains("visorpro") || lowerApp.contains("visorpro") ||
           lowerBundle.contains("antigravity") || lowerApp.contains("antigravity") ||
           lowerBundle.contains("quicklook") || lowerApp.contains("quick look") ||
           lowerBundle.contains("finder") || lowerApp == "finder" {
            return
        }

        let effectiveAppName = resolveAppName(appName: appName, bundleId: bundleId)
        let effectiveArtist = artistRaw.trimmingCharacters(in: .whitespacesAndNewlines)

        let finalArtist: String
        if !effectiveArtist.isEmpty && !effectiveAppName.isEmpty {
            if effectiveArtist.lowercased() == effectiveAppName.lowercased() {
                finalArtist = effectiveAppName
            } else {
                finalArtist = "\(effectiveArtist) • \(effectiveAppName)"
            }
        } else if !effectiveArtist.isEmpty {
            finalArtist = effectiveArtist
        } else if !effectiveAppName.isEmpty {
            finalArtist = effectiveAppName
        } else {
            finalArtist = "Media"
        }

        if isInitial {
            self.lastTitle       = cleanTitle
            self.lastArtist      = finalArtist
            self.lastAlbum       = album
            self.lastDuration    = duration
            self.lastElapsedTime = elapsed
            self.lastIsPlaying   = isPlaying
            self.lastBundleId    = bundleId
            self.isFirstRun      = false
            return
        }

        guard !cleanTitle.isEmpty else {
            if self.lastIsPlaying {
                self.lastIsPlaying = false
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.manager?.updateMediaInfo(
                        title:               self.lastTitle,
                        artist:              self.lastArtist,
                        album:               self.lastAlbum,
                        duration:            self.lastDuration,
                        elapsedTime:         self.lastElapsedTime,
                        isPlaying:           false,
                        mediaAction:         "end",
                        bundleId:            self.lastBundleId,
                        triggerNotification: true
                    )
                }
            }
            return
        }

        var shouldTrigger = false
        var mediaAction = "pause"

        if self.lastTitle != cleanTitle && !cleanTitle.isEmpty {
            mediaAction = "start"
            shouldTrigger = true
        } else if self.lastIsPlaying != isPlaying {
            mediaAction = isPlaying ? "resume" : "pause"
            shouldTrigger = true
        } else {
            mediaAction = isPlaying ? "resume" : "pause"
            if forceTrigger && !cleanTitle.isEmpty {
                shouldTrigger = true
            }
        }

        if shouldTrigger {
            if mediaAction == "resume" && elapsed <= 0.5 {
                mediaAction = "start"
            } else if mediaAction == "pause" && duration > 0 && elapsed >= (duration - 1.0) {
                mediaAction = "end"
            }

            // Suppress overlay if the user is already focused on the window/tab playing this media
            if isUserFocusedOnPlayingWindow(bundleId: bundleId, title: cleanTitle) {
                shouldTrigger = false
            }
        }

        self.lastIsPlaying   = isPlaying
        self.lastTitle       = cleanTitle
        self.lastArtist      = finalArtist
        self.lastAlbum       = album
        self.lastDuration    = duration
        self.lastElapsedTime = elapsed
        self.lastBundleId    = bundleId

        DispatchQueue.main.async { [weak self] in
            self?.manager?.updateMediaInfo(
                title:               cleanTitle,
                artist:              finalArtist,
                album:               album,
                duration:            duration,
                elapsedTime:         elapsed,
                isPlaying:           isPlaying,
                mediaAction:         mediaAction,
                bundleId:            bundleId,
                triggerNotification: shouldTrigger
            )
        }
    }

    private func resolveAppName(appName: String, bundleId: String) -> String {
        var effectiveAppName = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard effectiveAppName.isEmpty && !bundleId.isEmpty else {
            return effectiveAppName
        }

        if let runningApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == bundleId }) {
            effectiveAppName = runningApp.localizedName ?? ""
        }
        guard effectiveAppName.isEmpty else { return effectiveAppName }

        let lowerB = bundleId.lowercased()
        let fallbackAppNames: [(String, String)] = [
            ("safari", "Safari"),
            ("chrome", "Google Chrome"),
            ("spotify", "Spotify"),
            ("music", "Music"),
            ("quicktime", "QuickTime Player"),
            ("vlc", "VLC"),
            ("arc", "Arc"),
            ("brave", "Brave"),
            ("edge", "Microsoft Edge"),
            ("firefox", "Firefox"),
            ("iina", "IINA")
        ]
        if let match = fallbackAppNames.first(where: { lowerB.contains($0.0) }) {
            return match.1
        }
        if lowerB == "com.apple.tv" || lowerB.contains("apple.tv") {
            return "TV"
        }
        return ""
    }

    func cleanMediaTitle(_ raw: String) -> String {
        let playerSuffixes = [
            " - YouTube Music",
            " - YouTube",
            " | YouTube",
            " — QuickTime Player",
            " - QuickTime Player",
            " - VLC media player",
            " - VLC",
            " - IINA",
            " - mpv",
            " — Safari",
            " - Google Chrome",
            " - Brave",
            " - Microsoft Edge",
            " - Arc",
            " - Opera"
        ]
        var cleaned = raw
        for suffix in playerSuffixes {
            cleaned = cleaned.replacingOccurrences(of: suffix, with: "")
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Distributed Notifications (Spotify & Apple Music)

    @objc func handleSpotifyNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo else { return }
        let state = (userInfo["Player State"] as? String) ?? ""
        let isPlaying = (state.lowercased() == "playing" || state.lowercased() == "kplaybackstateplaying")
        let title  = (userInfo["Name"]   as? String) ?? ""
        let artist = (userInfo["Artist"] as? String) ?? ""
        let album  = (userInfo["Album"]  as? String) ?? ""

        let durationVal = (userInfo["Duration"] as? NSNumber)?.doubleValue ?? 0.0
        let duration = durationVal > 1000 ? durationVal / 1000.0 : durationVal
        let elapsed = (userInfo["Playback Position"] as? NSNumber)?.doubleValue ?? 0.0

        guard !title.isEmpty else { return }

        dispatchMusicPlayerNotification(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            elapsed: elapsed,
            isPlaying: isPlaying,
            defaultArtist: "Spotify",
            bundleId: "com.spotify.client"
        )
    }

    @objc func handleAppleMusicNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo else { return }
        let state = (userInfo["Player State"] as? String) ?? ""
        let isPlaying = (state.lowercased() == "playing")
        let title  = (userInfo["Name"]   as? String) ?? ""
        let artist = (userInfo["Artist"] as? String) ?? ""
        let album  = (userInfo["Album"]  as? String) ?? ""

        let durationVal = (userInfo["Total Time"] as? NSNumber)?.doubleValue ?? 0.0
        let duration = durationVal > 1000 ? durationVal / 1000.0 : durationVal
        let elapsed = (userInfo["Player Position"] as? NSNumber)?.doubleValue ?? 0.0

        guard !title.isEmpty else { return }

        dispatchMusicPlayerNotification(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            elapsed: elapsed,
            isPlaying: isPlaying,
            defaultArtist: "Music",
            bundleId: "com.apple.Music"
        )
    }

    private func dispatchMusicPlayerNotification(
        title: String,
        artist: String,
        album: String,
        duration: Double,
        elapsed: Double,
        isPlaying: Bool,
        defaultArtist: String,
        bundleId: String
    ) {
        let action = isPlaying ? "resume" : "pause"
        self.lastTitle = title
        self.lastArtist = artist.isEmpty ? defaultArtist : "\(artist) • \(defaultArtist)"
        self.lastAlbum = album
        self.lastDuration = duration
        self.lastElapsedTime = elapsed
        self.lastIsPlaying = isPlaying
        self.lastBundleId = bundleId

        let shouldTrigger = !isUserFocusedOnPlayingWindow(bundleId: bundleId, title: title)

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.manager?.updateMediaInfo(
                title:               title,
                artist:              self.lastArtist,
                album:               album,
                duration:            duration,
                elapsedTime:         elapsed,
                isPlaying:           isPlaying,
                mediaAction:         action,
                bundleId:            bundleId,
                triggerNotification: shouldTrigger
            )
        }
    }
}
