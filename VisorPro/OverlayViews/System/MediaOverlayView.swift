import SwiftUI
import Combine

struct MediaOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("mediaAllowExpansion") private var mediaAllowExpansion: Bool = true
    @AppStorage("mediaAllowInteractivity") private var mediaAllowInteractivity: Bool = true
    var isPreview: Bool = false
    var previewTitle: String = "How to make a Neapolitan Pizza at home"
    var previewArtist: String = "YouTube • Vito Iacopelli"
    var previewProgress: Double = 0.4
    var previewIsPlaying: Bool = true
    var previewAction: String = "resume"
    
    @State private var internalPreviewAction: String? = nil
    @State private var internalPreviewProgress: Double? = nil
    
    private var effectivePreviewProgress: Double {
        internalPreviewProgress ?? previewProgress
    }
    
    private var actualTitle: String {
        let t = isPreview ? previewTitle : overlayState.mediaTitle
        return t.isEmpty ? "Unknown Media" : t
    }
    
    private var actualArtist: String {
        isPreview ? previewArtist : overlayState.mediaArtist
    }
    
    private var actualDuration: Double {
        isPreview ? 180.0 : overlayState.mediaDuration
    }
    
    private var actualBundleId: String {
        isPreview ? "com.apple.Safari" : overlayState.mediaBundleId
    }
    
    private var actualAction: String {
        if isPreview {
            return internalPreviewAction ?? previewAction
        }
        return overlayState.mediaAction
    }
    
    private var actualIsPlaying: Bool {
        if isPreview {
            return actualAction == "resume" || actualAction == "start"
        }
        return overlayState.mediaIsPlaying
    }
    
    @State private var localElapsed: Double = 0
    let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    
    private var playbackProgress: CGFloat {
        if isPreview {
            if actualAction == "start" && localElapsed == 0 {
                return 0.0
            }
            let duration = actualDuration
            if duration > 0 {
                return CGFloat(min(max(localElapsed / duration, 0), 1))
            }
            return CGFloat(effectivePreviewProgress)
        }
        let duration = actualDuration
        if duration > 0 {
            return CGFloat(min(max(localElapsed / duration, 0), 1))
        }
        return 0.0
    }
    
    private var actionColor: Color {
        switch actualAction {
        case "start": return .blue
        case "resume": return .green
        case "pause": return .red
        case "end": return .offStateGray
        default: return .blue
        }
    }
    
    private var actionStatusText: String {
        switch actualAction {
        case "start": return "Started"
        case "resume": return "Resumed"
        case "pause": return "Paused"
        case "end": return "Stopped"
        default: return actualIsPlaying ? "Resumed" : "Paused"
        }
    }
    
    private var actionTitle: String {
        switch actualAction {
        case "start": return "STARTED"
        case "resume": return "RESUMED"
        case "pause": return "PAUSED"
        case "end": return "STOPPED"
        default: return actualIsPlaying ? "RESUMED" : "PAUSED"
        }
    }
    
    private var actionIcon: String {
        let bundle = actualBundleId.lowercased()
        
        if bundle.contains("spotify") {
            return "music.note"
        } else if bundle.contains("music") {
            return "music.note"
        } else if bundle.contains("podcasts") {
            return "mic.fill"
        } else if bundle.contains("safari") {
            return "safari.fill"
        } else if bundle.contains("chrome") || bundle.contains("arc") || bundle.contains("edge") || bundle.contains("brave") {
            return "network"
        } else if bundle.contains("tv") || bundle.contains("vlc") || bundle.contains("iina") || bundle.contains("quicktime") || bundle.contains("mpv") {
            return "play.tv.fill"
        } else {
            return "play.circle.fill"
        }
    }
    
    @State private var isExpanded: Bool = false
    @AppStorage("mediaSystemRingShowElapsed") private var showElapsedInRing: Bool = true
    @State private var isDragging: Bool = false
    @State private var dragStartElapsed: Double = 0.0
    @State private var dragStartX: CGFloat = 0.0
    @State private var holdTimer: Timer? = nil
    

    var body: some View {
        let width: CGFloat = 260
        let height: CGFloat = 72
        let mediaPos = MediaKeyManager.shared.getOverlayPosition(for: "mediaOverlayPosition")
        let remainingSeconds = max(0, Int(actualDuration - localElapsed))
        let elapsedSeconds = max(0, Int(localElapsed))
        let formatShortTime: (Int) -> String = { total in
            if total >= 3600 {
                return "\(total / 3600)h"
            } else if total >= 60 {
                return "\(total / 60)m"
            } else {
                return "\(total)s"
            }
        }
        let showExpandedRing = isExpanded && actualDuration > 0
        let ringProgressValue = showElapsedInRing
            ? max(0.0, min(1.0, playbackProgress))
            : max(0.0, min(1.0, 1.0 - playbackProgress))
        let ringDisplayText = showElapsedInRing
            ? formatShortTime(elapsedSeconds)
            : formatShortTime(remainingSeconds)
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            progress: playbackProgress,
            barColor: actualAction == "end" ? .offStateGray : OverlayColorManager.shared.getOverlayColor(for: actualAction == "pause" ? "colorMediaPause" : (actualAction == "resume" ? "colorMediaResume" : "colorMediaStart"), defaultColor: actionColor),
            fillCenter: false,
            customWidth: width,
            customHeight: height,
            supportDragGesture: mediaAllowInteractivity,
            onDrag: mediaAllowInteractivity ? { v in
                let newTime = Double(v) * actualDuration
                localElapsed = newTime
                if isPreview {
                    internalPreviewProgress = Double(v)
                } else {
                    mediaKeyManager.simulateSeek(to: newTime)
                }
            } : nil,
            onLeftTap: mediaAllowInteractivity ? {
                if !isPreview {
                    mediaKeyManager.openMediaApp()
                }
            } : nil,
            onSimpleTap: mediaAllowInteractivity ? {
                if isPreview {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        if actualAction == "resume" {
                            internalPreviewAction = "pause"
                        } else {
                            internalPreviewAction = "resume"
                        }
                    }
                } else {
                    mediaKeyManager.simulatePlayPause()
                }
            } : nil,
            isExpandable: mediaAllowExpansion,
            expandUpwards: mediaPos.hasPrefix("bottom"),
            keepAliveId: "media",
            disableTimeoutMode: true,
            minimalText: "\(actionStatusText) • \(actualTitle)",
            minimalIcon: actionIcon,
            systemTitle: actualTitle,
            systemSubtitle: actualArtist,
            systemTertiaryText: actionStatusText,
            systemRightButtonIcon: (isExpanded || !mediaAllowInteractivity) ? nil : (actualIsPlaying ? "pause.fill" : "play.fill"),
            systemRightButtonColor: actualIsPlaying ? Color.blue : Color.green,
            systemOnRightButtonTap: (isExpanded || !mediaAllowInteractivity) ? nil : {
                if isPreview {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        internalPreviewAction = (actualAction == "resume" ? "pause" : "resume")
                    }
                } else {
                    mediaKeyManager.simulatePlayPause()
                }
            },
            systemRightRingProgress: showExpandedRing ? ringProgressValue : nil,
            systemRightRingColor: .primary,
            systemRightRingText: showExpandedRing ? ringDisplayText : nil,
            systemOnRightRingTap: showExpandedRing ? {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showElapsedInRing.toggle()
                }
            } : nil,
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: actionIcon)
                        .font(.system(size: overlaySizeMode == .big ? 22 : 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                    
                    VStack(alignment: .leading, spacing: overlaySizeMode == .big ? 2 : 0) {
                        Group {
                            if actualDuration > 0 {
                                HStack(spacing: 4) {
                                    Text(actionTitle)
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundColor(Color.primary.opacity(0.65))
                                        .textCase(.uppercase)
                                    
                                    Text("•")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundColor(Color.primary.opacity(0.65))
                                        .baselineOffset(1.0)
                                    
                                    MediaTimeText(elapsed: localElapsed, duration: actualDuration)
                                }
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if isPreview {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            if actualAction == "resume" {
                                                internalPreviewAction = "pause"
                                            } else {
                                                internalPreviewAction = "resume"
                                            }
                                        }
                                    }
                                }
                            } else {
                                Text(actionTitle)
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(Color.primary.opacity(0.65))
                                    .textCase(.uppercase)
                            }
                        }
                        .frame(height: 17, alignment: .center)
                        
                        MarqueeText(text: actualTitle, font: .system(size: overlaySizeMode == .big ? 15 : 13, weight: .bold, design: .rounded), foregroundColor: .primary)
                            .frame(height: overlaySizeMode == .big ? 20 : 17, alignment: .center)
                            
                        Group {
                            if !actualArtist.isEmpty {
                                MarqueeText(text: actualArtist, font: .system(size: overlaySizeMode == .big ? 12 : 11, weight: .regular, design: .rounded), foregroundColor: Color.primary.opacity(0.70))
                            } else {
                                Color.clear
                            }
                        }
                        .frame(height: overlaySizeMode == .big ? 19 : 17, alignment: .center)
                    }
                    .frame(height: overlaySizeMode == .big ? 62 : 54)

                    if overlaySizeMode == .big && mediaAllowInteractivity {
                        ZStack {
                            Circle()
                                .fill(Color.primary.opacity(0.1))
                                .frame(width: 34, height: 34)
                            Image(systemName: actualIsPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.primary)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 16 + 4 + 3)
            },
            expandedContent: {
                HStack(spacing: 20) {
                    let skipStr = Int(mediaKeyManager.mediaSkipDuration)
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 0).onEnded { _ in
                                if isPreview { return }
                                mediaKeyManager.simulatePrevious()
                            }
                        )
                        .pointingHandCursor()

                    ZStack {
                        Image(systemName: "gobackward")
                            .font(.system(size: 18, weight: .semibold))
                        Text("\(skipStr)")
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .offset(x: 0.4, y: 1.0)
                    }
                    .foregroundColor(.primary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0).onEnded { _ in
                            if isPreview { return }
                            let skip = mediaKeyManager.mediaSkipDuration
                            let newTime = max(0, localElapsed - skip)
                            localElapsed = newTime
                            mediaKeyManager.simulateSeek(to: newTime)
                        }
                    )
                    .pointingHandCursor()
                    
                    Image(systemName: actualIsPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 0).onEnded { _ in
                                if isPreview {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        if actualAction == "resume" {
                                            internalPreviewAction = "pause"
                                        } else {
                                            internalPreviewAction = "resume"
                                        }
                                    }
                                    return
                                }
                                mediaKeyManager.simulatePlayPause()
                            }
                        )
                        .pointingHandCursor()
                    
                    ZStack {
                        Image(systemName: "goforward")
                            .font(.system(size: 18, weight: .semibold))
                        Text("\(skipStr)")
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .offset(x: 0.1, y: 1.0)
                    }
                    .foregroundColor(.primary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0).onEnded { _ in
                            if isPreview { return }
                            let skip = mediaKeyManager.mediaSkipDuration
                            let newTime = min(actualDuration, localElapsed + skip)
                            localElapsed = newTime
                            mediaKeyManager.simulateSeek(to: newTime)
                        }
                    )
                    .pointingHandCursor()
                    
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 0).onEnded { _ in
                                if isPreview { return }
                                mediaKeyManager.simulateNext()
                            }
                        )
                        .pointingHandCursor()
                }
                .padding(.top, 4)
            }
        )
        
        .onAppear {
            if isPreview {
                let action = actualAction
                if action == "start" {
                    localElapsed = 0.0
                } else {
                    localElapsed = 180.0 * effectivePreviewProgress
                }
            } else {
                localElapsed = overlayState.mediaElapsedTime
            }
        }
        .onChange(of: previewAction) { _, newAction in
            if isPreview {
                internalPreviewAction = newAction
                if newAction == "start" {
                    localElapsed = 0.0
                } else {
                    localElapsed = 180.0 * effectivePreviewProgress
                }
            }
        }
        .onChange(of: overlayState.mediaElapsedTime) { oldValue, newValue in
            if !isPreview {
                localElapsed = newValue
            }
        }
        .onReceive(timer) { _ in
            if !isPreview && actualIsPlaying && actualAction != "end" {
                localElapsed += 0.5
            }
        }
    }
    
}

struct MediaTimeText: View {
    var elapsed: Double
    var duration: Double
    
    var body: some View {
        Text("\(formatTime(elapsed)) / \(formatTime(duration))")
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundColor(.secondary)
    }
    
    private func formatTime(_ time: Double) -> String {
        guard time.isFinite, time >= Double(Int.min), time <= Double(Int.max) else { return "0:00" }
        let totalSeconds = Int(time)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
