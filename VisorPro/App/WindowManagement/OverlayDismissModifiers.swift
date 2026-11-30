import SwiftUI
import AppKit

struct ScrollSwipeModifier: ViewModifier {
    let overlayId: String
    let isTopPosition: Bool

    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("enableSwipeToDismiss") private var enableSwipeToDismiss = true
    @AppStorage("reverseSwipeDirection") private var reverseSwipeDirection = false

    @State private var totalScrollDelta: CGFloat = 0
    @State private var dragOffset: CGFloat = 0
    @State private var isDismissing = false

    @State private var globalMonitor: Any?
    @State private var localMonitor: Any?
    @State private var debounceTimer: Timer?

    func body(content: Content) -> some View {
        content
            .onAppear {
                isDismissing = false
                dragOffset = 0
                totalScrollDelta = 0
                SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
                setupMonitors()
            }
            .onDisappear {
                removeMonitors()
                SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
            }
    }

    private func handleScroll(event: NSEvent) {
        let enableSwipe = UserDefaults.standard.object(forKey: "enableSwipeToDismiss") as? Bool ?? true
        guard enableSwipe else { return }
        guard !isDismissing else { return }

        let isHovered = VisorProWindowManager.shared.isOverlayHovered(id: overlayId) || VisorProWindowManager.shared.isWindowUnderMouse(for: overlayId)

        // We rely entirely on the precise onHoverExact system from UniversalOverlayView,
        // which perfectly tracks the interface edges (globalHoveredTypes), ignoring the hidden NSWindow area.
        var isCurrentlySwiping = SwipeStateRelay.shared.activeSwipeIds.contains(overlayId)

        let phase = event.phase
        let momentum = event.momentumPhase

        if phase == .began && !isHovered {
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
            isCurrentlySwiping = false
        }

        guard isHovered || isCurrentlySwiping else { return }
        if !isCurrentlySwiping && OverlayStateRelay.shared.isHoveringScrollView { return }

        let rawDelta = event.scrollingDeltaY
        var deltaY = event.isDirectionInvertedFromDevice ? rawDelta : -rawDelta

        let reverseSwipe = UserDefaults.standard.bool(forKey: "reverseSwipeDirection")
        if reverseSwipe {
            deltaY = -deltaY
        }

        let isEnding = phase == .ended || phase == .cancelled || momentum == .ended || momentum == .cancelled
        if isEnding {
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
            debounceTimer?.invalidate()
            guard !isDismissing else { return }
            dragOffset = 0
            totalScrollDelta = 0
            SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
            mediaKeyManager.keepAlive(for: overlayId, isHovering: isHovered)
            return
        }

        guard abs(deltaY) > 0.5 else { return }

        totalScrollDelta += deltaY

        if abs(totalScrollDelta) > 10 {
            SwipeStateRelay.shared.activeSwipeIds.insert(overlayId)
            mediaKeyManager.keepAlive(for: overlayId, isHovering: true)
        }

        var offset = totalScrollDelta

        if isTopPosition {
            if offset > 0 {
                if totalScrollDelta > 0 { totalScrollDelta = 0 }
                offset = 0
            } else if offset < -12 {
                offset += 12
            } else {
                offset = 0
            }
        } else {
            if offset > 12 {
                offset -= 12
            } else {
                if totalScrollDelta < 0 { totalScrollDelta = 0 }
                offset = 0
            }
        }

        dragOffset = offset

        let isOverThreshold = isTopPosition ? (dragOffset < -60) : (dragOffset > 60)

        if isOverThreshold && !isDismissing {
            isDismissing = true
            mediaKeyManager.forceHide(overlayId: overlayId)
            SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
        }

        // Always and consistently assign the current delta (which grows from the finger or from inertial momentum).
        SwipeStateRelay.shared.swipeOffsets[overlayId] = dragOffset

        if !isDismissing {
            if phase.rawValue == 0 && momentum.rawValue == 0 {
                debounceTimer?.invalidate()
                debounceTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                    Task { @MainActor in
                        guard !isDismissing else { return }
                        SwipeStateRelay.shared.activeSwipeIds.remove(overlayId)
                        dragOffset = 0
                        totalScrollDelta = 0
                        SwipeStateRelay.shared.swipeOffsets[overlayId] = 0
                    }
                }
            }
        }
    }

    private func setupMonitors() {
        removeMonitors()
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { event in
            handleScroll(event: event)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            handleScroll(event: event)
            return event
        }
    }

    private func removeMonitors() {
        if let g = globalMonitor { NSEvent.removeMonitor(g); globalMonitor = nil }
        if let l = localMonitor { NSEvent.removeMonitor(l); localMonitor = nil }
    }
}

extension View {
    func swipeToDismiss(overlayId: String, isTopPosition: Bool) -> some View {
        self.modifier(ScrollSwipeModifier(overlayId: overlayId, isTopPosition: isTopPosition))
    }

    func threeFingerClickToDismiss(overlayId: String) -> some View {
        self.modifier(ThreeFingerClickDismissModifier(overlayId: overlayId))
    }
}

struct ThreeFingerClickDismissModifier: ViewModifier {
    let overlayId: String

    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("enableThreeFingerClickToDismiss") private var enableThreeFingerClickToDismiss = true

    @State private var globalMonitor: Any?
    @State private var localMonitor: Any?
    @State private var isDismissing = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                isDismissing = false
                setupMonitors()
            }
            .onDisappear {
                removeMonitors()
            }
    }

    private func setupMonitors() {
        removeMonitors()

        let handleDismiss: (NSEvent) -> Bool = { event in
            let enable = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") as? Bool ?? (UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool ?? true)
            guard enable else { return false }

            let isHit = VisorProWindowManager.shared.isOverlayHit(by: event, overlayId: overlayId)
            if isHit && !isDismissing {
                isDismissing = true
                Task { @MainActor in
                    mediaKeyManager.forceHide(overlayId: overlayId)
                }
                return true
            }
            return false
        }

        // Catches secondary / three-finger clicks when VisorPro is in background
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown]) { event in
            _ = handleDismiss(event)
        }

        // Catches secondary / three-finger clicks when VisorPro is active and consumes them
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown, .rightMouseUp, .otherMouseUp]) { event in
            if event.type == .rightMouseDown || event.type == .otherMouseDown {
                if handleDismiss(event) {
                    return nil
                }
            } else if event.type == .rightMouseUp || event.type == .otherMouseUp {
                if isDismissing {
                    isDismissing = false
                    return nil
                }
            }
            return event
        }
    }

    private func removeMonitors() {
        if let g = globalMonitor {
            NSEvent.removeMonitor(g)
            globalMonitor = nil
        }
        if let l = localMonitor {
            NSEvent.removeMonitor(l)
            localMonitor = nil
        }
    }
}
