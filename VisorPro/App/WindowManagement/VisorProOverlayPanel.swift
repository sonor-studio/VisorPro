import Foundation
import AppKit
import SwiftUI

enum WindowAnchorMode {
    case top
    case bottom
    case center
}

class VisorProOverlayPanel: NSPanel {
    var anchorMode: WindowAnchorMode = .center
    var overlayId: String?
    var isBeingClosed: Bool = false
    var createdStyleKey: String = ""

    var stableMaxY: CGFloat?
    var stableMinY: CGFloat?
    var stableMidY: CGFloat?

    private var isUpdatingConstraintsSafely: Bool = false
    private var isPerformingLayout: Bool = false
    private var isAdjustingFrame: Bool = false

    override func layoutIfNeeded() {
        guard !isPerformingLayout else { return }
        isPerformingLayout = true
        defer { isPerformingLayout = false }
        super.layoutIfNeeded()
    }

    override func updateConstraintsIfNeeded() {
        guard !isUpdatingConstraintsSafely else { return }
        isUpdatingConstraintsSafely = true
        defer { isUpdatingConstraintsSafely = false }
        super.updateConstraintsIfNeeded()
    }

    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)

        self.appearance = NSAppearance(named: .darkAqua)
        self.allowsConcurrentViewDrawing = true
        self.displaysWhenScreenProfileChanges = true
    }

    var isSystemStyle: Bool {
        return (MediaKeyManager.shared.effectiveOverlayStyle == "system")
    }

    override var canBecomeKey: Bool { return isSystemStyle }
    override var canBecomeMain: Bool { return false }

    override var isKeyWindow: Bool {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            return super.isKeyWindow
        }
        return true
    }

    override var isMainWindow: Bool {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            return super.isMainWindow
        }
        return true
    }

    override func resignKey() {
        guard isSystemStyle, !isBeingClosed, isVisible, contentView != nil else {
            super.resignKey()
            return
        }
        // Seamlessly maintain active key HUD appearance without stealing focus from clicked apps (system style only)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isSystemStyle, !self.isBeingClosed, self.isVisible, self.contentView != nil else { return }
            self.makeKey()
        }
    }

    override func resignMain() {
        super.resignMain()
        guard isSystemStyle, !isBeingClosed, isVisible else { return }
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: self)
    }

    override func keyDown(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.keyDown(with: event)
    }

    override func keyUp(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.keyUp(with: event)
    }

    override func flagsChanged(with event: NSEvent) {
        if isSystemStyle && forwardKeyEvent(event) { return }
        super.flagsChanged(with: event)
    }

    @discardableResult
    private func forwardKeyEvent(_ event: NSEvent) -> Bool {
        guard let cgEvent = event.cgEvent else { return false }

        let currentPid = ProcessInfo.processInfo.processIdentifier
        if let frontApp = NSWorkspace.shared.frontmostApplication, frontApp.processIdentifier != currentPid {
            cgEvent.postToPid(frontApp.processIdentifier)
            return true
        }

        cgEvent.post(tap: .cgAnnotatedSessionEventTap)
        return true
    }

    override var effectiveAppearance: NSAppearance {
        return self.appearance ?? NSAppearance(named: .darkAqua) ?? super.effectiveAppearance
    }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        return frameRect
    }

    private func adjustFrame(_ frameRect: NSRect) -> NSRect {
        guard !isAdjustingFrame else { return frameRect }
        isAdjustingFrame = true
        defer { isAdjustingFrame = false }

        var newFrame = frameRect
        let oldFrame = self.frame

        let isResize = oldFrame.size.height > 0 && oldFrame.size.height != newFrame.size.height

        if isResize {
            switch anchorMode {
            case .bottom:
                let minY = stableMinY ?? oldFrame.minY
                newFrame.origin.y = round(minY)
                stableMinY = minY
            case .top:
                let maxY = stableMaxY ?? oldFrame.maxY
                newFrame.origin.y = round(maxY - newFrame.height)
                stableMaxY = maxY
            case .center:
                let midY = stableMidY ?? oldFrame.midY
                newFrame.origin.y = round(midY - (newFrame.height / 2))
                stableMidY = midY
            }
        } else {
            stableMinY = newFrame.minY
            stableMaxY = newFrame.maxY
            stableMidY = newFrame.midY
        }

        return newFrame
    }

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        let newFrame = adjustFrame(frameRect)
        super.setFrame(newFrame, display: flag)
    }

    override func setFrame(_ frameRect: NSRect, display flag: Bool, animate: Bool) {
        let newFrame = adjustFrame(frameRect)
        super.setFrame(newFrame, display: flag, animate: animate)
    }
}

class TrackingHostingView<Content: View>: NSHostingView<Content> {
    var overlayId: String?
    private var isUpdatingConstraints = false

    override class var requiresConstraintBasedLayout: Bool {
        return false
    }

    @objc func windowDidLayout() {
        // Suppress NSHostingView from resizing VisorPro overlay panels via updateAnimatedWindowSize.
        // VisorPro overlay windows are exclusively sized and positioned by VisorProWindowManager.
    }

    override var needsUpdateConstraints: Bool {
        get { super.needsUpdateConstraints }
        set {
            // Prevent re-entrant constraint updates while updateConstraints is executing.
            // When NSHostingView evaluates ViewGraph transforms during spring/hover animations,
            // it calls setNeedsUpdateConstraints, which triggers an infinite updateConstraints
            // loop on the NSWindow (NSGenericException).
            guard !isUpdatingConstraints || !newValue else { return }
            super.needsUpdateConstraints = newValue
        }
    }

    override func updateConstraints() {
        isUpdatingConstraints = true
        super.updateConstraints()
        isUpdatingConstraints = false
    }

    required init(rootView: Content) {
        super.init(rootView: rootView)
        if #available(macOS 13.0, *) {
            self.sizingOptions = []
        }
    }

    @MainActor required dynamic init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        if #available(macOS 13.0, *) {
            self.sizingOptions = []
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        if let window = self.window, let overlayId = overlayId {
            let pillRect = VisorProWindowManager.shared.pillBounds(for: window, overlayKey: overlayId)
            if !pillRect.contains(point) {
                return nil
            }
        }
        return super.hitTest(point)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }

    override func mouseDown(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            self.window?.makeKey()
        }
        super.mouseDown(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.keyDown(with: event)
            return
        }
        super.keyDown(with: event)
    }

    override func keyUp(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.keyUp(with: event)
            return
        }
        super.keyUp(with: event)
    }

    override func flagsChanged(with event: NSEvent) {
        if let panel = self.window as? VisorProOverlayPanel, panel.isSystemStyle {
            panel.flagsChanged(with: event)
            return
        }
        super.flagsChanged(with: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        if handleSecondaryClick(event: event) {
            return
        }
        super.rightMouseDown(with: event)
    }

    override func otherMouseDown(with event: NSEvent) {
        if handleSecondaryClick(event: event) {
            return
        }
        super.otherMouseDown(with: event)
    }

    private func handleSecondaryClick(event: NSEvent) -> Bool {
        let enable = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") as? Bool ?? (UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool ?? true)
        guard enable, let overlayId = overlayId else { return false }

        if let window = self.window {
            let pillRect = VisorProWindowManager.shared.pillBounds(for: window, overlayKey: overlayId)
            if pillRect.contains(event.locationInWindow) {
                MediaKeyManager.shared.forceHide(overlayId: overlayId)
                return true
            }
        } else if VisorProWindowManager.shared.isWindowUnderMouse(for: overlayId) {
            MediaKeyManager.shared.forceHide(overlayId: overlayId)
            return true
        }
        return false
    }
}
