import Foundation
import SwiftUI

extension MediaKeyManager {
    func updateMediaInfo(
        title: String,
        artist: String,
        album: String,
        duration: Double,
        elapsedTime: Double,
        isPlaying: Bool,
        mediaAction: String,
        bundleId: String,
        triggerNotification: Bool
    ) {
        let isVisible = activePeripheralNotifications.contains { $0.id == "media" }
        if isVisible && !self.mediaBundleId.isEmpty && bundleId != "" && self.mediaBundleId != bundleId {
            return
        }

        if !triggerNotification && mediaTitle == title && mediaArtist == artist && mediaDuration == duration && mediaElapsedTime == elapsedTime && mediaIsPlaying == isPlaying && mediaAction == self.mediaAction {
            return
        }
        
        self.mediaTitle = title
        self.mediaArtist = artist
        self.mediaAlbum = album
        self.mediaDuration = duration
        self.mediaElapsedTime = elapsedTime
        self.mediaIsPlaying = isPlaying
        self.mediaBundleId = bundleId
        
        var finalTrigger = triggerNotification
        if !enableMediaNotification {
            finalTrigger = false
        } else if finalTrigger {
            if mediaAction == "start" && !notifyMediaStart { finalTrigger = false }
            if mediaAction == "pause" && !notifyMediaPause { finalTrigger = false }
            if mediaAction == "resume" && !notifyMediaResume { finalTrigger = false }
            if mediaAction == "end" && !notifyMediaEnd { finalTrigger = false }
        }
        
        if finalTrigger && enableMediaNotification {
            if mediaAction == "start" { playNotificationSound(named: soundMediaStart) }
            else if mediaAction == "pause" { playNotificationSound(named: soundMediaPause) }
            else if mediaAction == "resume" { playNotificationSound(named: soundMediaResume) }
            else if mediaAction == "end" { playNotificationSound(named: soundMediaEnd) }
        }
        
        let lastTrigger = self.overlayTriggerTimes["media"] ?? Date.distantPast
        let overlayIsActive = self.showMediaIndicator && Date().timeIntervalSince(lastTrigger) <= MediaKeyManager.notificationDuration

        let actionChanged = (self.mediaAction != mediaAction)
        if finalTrigger || !overlayIsActive || actionChanged {
            self.mediaAction = mediaAction
        }
        
        // Show overlay or reset hide timer when media notification is enabled.
        // If the overlay is already active and the action changes (e.g. video resumed then paused quickly),
        // update the action and reset the hide timer so the user has the full duration to see the new state.
        if (finalTrigger || (overlayIsActive && actionChanged)) && enableMediaNotification {
            withAnimation {
                self.showMediaIndicator = true
                self.overlayTriggerTimes["media"] = Date()
                self.mediaEventId = UUID()
                self.notifyOverlayStateChanged()
            }
            self.cancelOverlayHide(for: "media")
            if !self.globalHoveredTypes.contains("media") {
                self.scheduleOverlayHide(for: "media")
            }
        }
    }
    
    func sendMediaRemoteCommand(_ commandId: Int32) {
        let bundle = CFBundleCreate(kCFAllocatorDefault, NSURL(fileURLWithPath: "/System/Library/PrivateFrameworks/MediaRemote.framework"))
        if let pointer = CFBundleGetFunctionPointerForName(bundle, "MRMediaRemoteSendCommand" as CFString) {
            typealias MRMediaRemoteSendCommandFunc = @convention(c) (Int32, Any?) -> Void
            let command = unsafeBitCast(pointer, to: MRMediaRemoteSendCommandFunc.self)
            command(commandId, nil)
        }
    }
}
