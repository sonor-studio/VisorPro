import Foundation
import AppKit

extension VisorProWindowManager {

    private func assignSlots(overlays: [ActiveOverlay], limit: Int) -> [String: Int] {
        var slotMap: [String: Int] = [:]
        var filledSlots = Set<Int>()

        let lefts = overlays.filter { $0.position.hasSuffix("_left") }
        let rights = overlays.filter { $0.position.hasSuffix("_right") }
        let centers = overlays.filter { !$0.position.hasSuffix("_left") && !$0.position.hasSuffix("_right") }

        for overlay in lefts {
            for i in 0..<limit {
                if !filledSlots.contains(i) {
                    slotMap[overlay.id] = i
                    filledSlots.insert(i)
                    break
                }
            }
        }

        for overlay in rights {
            for i in (0..<limit).reversed() {
                if !filledSlots.contains(i) {
                    slotMap[overlay.id] = i
                    filledSlots.insert(i)
                    break
                }
            }
        }

        let middle = limit / 2
        for overlay in centers {
            var bestSlot = -1
            var minDistance = Int.max
            for i in 0..<limit {
                if !filledSlots.contains(i) {
                    let dist = abs(i - middle)
                    if dist < minDistance {
                        minDistance = dist
                        bestSlot = i
                    } else if dist == minDistance && i < bestSlot {
                        bestSlot = i
                    }
                }
            }
            if bestSlot != -1 {
                slotMap[overlay.id] = bestSlot
                filledSlots.insert(bestSlot)
            }
        }

        return slotMap
    }

    func isOverlayHovered(id: String) -> Bool {
        let baseId = id.components(separatedBy: "_screen_").first ?? id
        let actual = OverlayStateRelay.shared.actualHoveredTypes
        let global = OverlayStateRelay.shared.globalHoveredTypes
        if actual.contains(baseId) || global.contains(baseId) { return true }
        for type in actual.union(global) {
            if baseId.hasPrefix(type) || type.hasPrefix(baseId) {
                return true
            }
        }
        for prefix in ["ram", "bluetooth", "peripheral", "display", "battery", "focus"] {
            if baseId.hasPrefix(prefix) && (actual.contains(prefix) || global.contains(prefix)) {
                return true
            }
        }
        return false
    }

    func effectiveOverlayWidth(for overlay: ActiveOverlay) -> CGFloat {
        let style = OverlayStyle.effectiveStyle(for: MediaKeyManager.shared.effectiveOverlayStyle, overlayType: overlay.type)
        if style == "system" {
            if overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness {
                return 308
            } else if overlay.type == .survey {
                return 260
            } else if overlay.type == .date {
                return DateOverlayView.effectiveWidth(style: style)
            } else if overlay.type == .airpodsGroupBattery {
                let isSysOrClassic = (style == "system" || style == "classic")
                let settings = MediaKeyManager.shared.airPodsSettings()
                return (isSysOrClassic && settings.caseOpenStyle == "iosCard") ? 318 : 260
            } else if overlay.type == .trash {
                return 180
            } else if overlay.type == .theme {
                return 188
            } else if overlay.type == .capsLock {
                return 200
            } else if overlay.type == .focus {
                return 220
            } else if overlay.type == .battery {
                return 200
            } else if overlay.type == .wifi || overlay.type == .peripheral || overlay.type == .mic || overlay.type == .camera || overlay.type == .location {
                return 208
            } else if overlay.type == .language {
                return 210
            } else if overlay.type == .display {
                return 212
            } else if overlay.type == .fileDeleted {
                return 216
            } else if overlay.type == .bluetooth {
                return 218
            } else if overlay.type == .copy {
                return 220
            } else if overlay.type == .media || overlay.type == .smartRouting {
                return 260
            } else if overlay.type == .accessoryBattery || overlay.type == .airpodsMode || overlay.type == .cpu || overlay.type == .ram {
                return 216
            } else {
                return 208
            }
        } else if style == "classic" {
            if overlay.type == .survey {
                return 260
            } else if overlay.type == .airpodsGroupBattery {
                return 260
            }
            return 200
        }

        // Non-system styles (Default, Capsule, Liquid Glass)
        let baseWidth: CGFloat
        if overlay.type == .capsLock {
            baseWidth = 200
        } else if overlay.type == .focus {
            baseWidth = 260
        } else if overlay.type == .date {
            baseWidth = DateOverlayView.effectiveWidth(style: style)
        } else {
            baseWidth = 260
        }
        let supportsBig = (overlay.type != .survey)
        if supportsBig && OverlaySizeMode.effectiveMode(for: style) == .big {
            return baseWidth + OverlaySizeMode.bigWidthBonus
        }
        return baseWidth
    }

    private func getSlotX(index: Int, totalSlots: Int, in size: CGSize) -> CGFloat {
        if totalSlots <= 1 {
            return size.width / 2
        }
        let margin: CGFloat = 40
        let sizeMode = OverlaySizeMode.current
        let averageWidth: CGFloat = sizeMode == .mini ? 140 : (sizeMode == .big ? 320 : 260)
        let availableWidth = size.width - 2 * margin
        let spacing = (availableWidth - CGFloat(totalSlots) * averageWidth) / CGFloat(totalSlots - 1)

        return margin + (averageWidth / 2) + CGFloat(index) * (averageWidth + spacing)
    }

    func computeLayerPositions(overlays: [ActiveOverlay], limit: Int, size: CGSize) -> [String: CGFloat] {
        let lefts = overlays.filter { $0.position.hasSuffix("_left") }
        let rights = overlays.filter { $0.position.hasSuffix("_right") }
        let centers = overlays.filter { !$0.position.hasSuffix("_left") && !$0.position.hasSuffix("_right") }

        let s: CGFloat = 20
        let marginVal = UserDefaults.standard.object(forKey: "overlayMargin")
        let m: CGFloat = marginVal != nil ? CGFloat((marginVal as? NSNumber)?.doubleValue ?? 30.0) : 30.0

        let countLeft = lefts.count
        let countCenter = centers.count
        let countRight = rights.count

        var currentX = m
        var leftPositions: [String: CGFloat] = [:]
        for overlay in lefts {
            let w = effectiveOverlayWidth(for: overlay)
            leftPositions[overlay.id] = currentX + (w / 2)
            currentX += w + s
        }
        let leftEnd = countLeft > 0 ? (currentX - s) : 0

        var currentRightX = size.width - m
        var rightPositions: [String: CGFloat] = [:]
        for overlay in rights {
            let w = effectiveOverlayWidth(for: overlay)
            rightPositions[overlay.id] = currentRightX - (w / 2)
            currentRightX -= (w + s)
        }
        let rightStart = countRight > 0 ? (currentRightX + s) : size.width

        let totalCenterWidth = centers.reduce(CGFloat(0)) { $0 + effectiveOverlayWidth(for: $1) } + CGFloat(max(0, countCenter - 1)) * s
        let centerStart = (size.width - totalCenterWidth) / 2
        let centerEnd = centerStart + totalCenterWidth

        var hasCollision = false
        if countLeft > 0 && countRight > 0 && countCenter == 0 {
            if leftEnd + s > rightStart { hasCollision = true }
        }
        if countCenter > 0 {
            if countLeft > 0 && (leftEnd + s > centerStart) { hasCollision = true }
            if countRight > 0 && (centerEnd + s > rightStart) { hasCollision = true }
        }

        var result: [String: CGFloat] = [:]

        if !hasCollision {
            result.merge(leftPositions) { (current, _) in current }
            result.merge(rightPositions) { (current, _) in current }

            var currentCenterX = centerStart
            for overlay in centers {
                let w = effectiveOverlayWidth(for: overlay)
                result[overlay.id] = currentCenterX + (w / 2)
                currentCenterX += w + s
            }
        } else {
            let slotMap = assignSlots(overlays: overlays, limit: limit)
            for (id, slotIndex) in slotMap {
                result[id] = getSlotX(index: slotIndex, totalSlots: limit, in: size)
            }
        }

        return result
    }

    func yPos(for position: String, in size: CGSize, targetHeight: CGFloat) -> CGFloat {
        let marginVal = UserDefaults.standard.object(forKey: "overlayMargin")
        let margin = marginVal != nil ? CGFloat((marginVal as? NSNumber)?.doubleValue ?? 30.0) : 30.0
        let bottomPadding: CGFloat = margin
        let topPadding: CGFloat = margin
        if position.hasPrefix("top") {
            return size.height - topPadding - (targetHeight / 2)
        }
        if position == "center" {
            return size.height / 2
        }
        return bottomPadding + (targetHeight / 2)
    }

    func pillBounds(for panel: NSWindow, overlayKey: String) -> NSRect {
        let rawStyle = UserDefaults.standard.string(forKey: "overlayStyle") ?? "default"
        let style = overlayKey.hasPrefix("survey")
            ? OverlayStyle.effectiveStyle(for: rawStyle, overlayType: .survey)
            : OverlayStyle.effectiveStyle(for: rawStyle)
        let isDefault = style == "default" || style == "capsule"
        let enableMinimal = isDefault && (OverlaySizeMode.current == .mini)
        let isMinimal = enableMinimal && !isOverlayHovered(id: overlayKey)
        let pad = VisorProWindowManager.panelPadding
        let margin = pad * 2

        let isAirPodsIOSCard = overlayKey.contains("airpodsGroupBattery") && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard"
        let isSystemPill = (style == "system") && !isAirPodsIOSCard

        let pillWidth: CGFloat
        let pillHeight: CGFloat
        if isMinimal {
            pillWidth = 140
            pillHeight = 38
        } else if style == "classic" {
            pillWidth = max(0, panel.frame.width - margin)
            pillHeight = max(0, panel.frame.height - margin)
        } else if isSystemPill {
            pillWidth = max(0, panel.frame.width - (VisorProWindowManager.systemSidePadding * 2))
            pillHeight = max(0, panel.frame.height - VisorProWindowManager.systemTopPadding - VisorProWindowManager.systemBottomPadding)
        } else {
            pillWidth = max(0, panel.frame.width - margin)
            pillHeight = max(0, panel.frame.height - margin)
        }

        let localX: CGFloat = isSystemPill ? VisorProWindowManager.systemSidePadding : ((panel.frame.width - pillWidth) / 2)
        let localY: CGFloat
        if isSystemPill {
            localY = VisorProWindowManager.systemBottomPadding
        } else if let overlayPanel = panel as? VisorProOverlayPanel {
            switch overlayPanel.anchorMode {
            case .top:
                localY = panel.frame.height - pad - pillHeight
            case .bottom:
                localY = pad
            case .center:
                localY = (panel.frame.height - pillHeight) / 2
            }
        } else {
            localY = (panel.frame.height - pillHeight) / 2
        }

        var rect = NSRect(x: localX, y: localY, width: pillWidth, height: pillHeight)
        if UserDefaults.standard.bool(forKey: "enableCloseButton") {
            rect = rect.insetBy(dx: -4, dy: -4)
        }
        return rect
    }

    func pillScreenFrame(for panel: NSWindow, overlayKey: String) -> NSRect {
        let local = pillBounds(for: panel, overlayKey: overlayKey)
        return NSRect(
            x: panel.frame.origin.x + local.origin.x,
            y: panel.frame.origin.y + local.origin.y,
            width: local.width,
            height: local.height
        )
    }

    func isWindowUnderMouse(for overlayId: String) -> Bool {
        let mouseLoc = NSEvent.mouseLocation

        for (key, panel) in windows {
            guard key.hasPrefix(overlayId) else { continue }
            guard panel.isVisible else { continue }
            let visibleFrame = pillScreenFrame(for: panel, overlayKey: key)
            if visibleFrame.contains(mouseLoc) {
                return true
            }
        }

        return false
    }

    func isOverlayHit(by event: NSEvent, overlayId: String) -> Bool {
        if let eventWindow = event.window {
            if let match = windows.first(where: { $0.value === eventWindow }), match.key.hasPrefix(overlayId) {
                let localPoint = event.locationInWindow
                let pillRect = pillBounds(for: eventWindow, overlayKey: match.key)
                if pillRect.contains(localPoint) {
                    return true
                }
                return false
            }
        }

        return isOverlayHovered(id: overlayId)
    }
}
