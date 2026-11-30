import SwiftUI

// MARK: - Conditional DrawingGroup
// Applies .drawingGroup() only when enabled.
// Must be disabled for overlays with interactive content (e.g. survey buttons),
// because drawingGroup rasterizes the view to a Metal texture which breaks
// interactive SwiftUI controls and causes yellow warning overlays.
struct ConditionalDrawingGroup: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.drawingGroup()
        } else {
            content
        }
    }
}

struct BendedCornerShape: InsettableShape, Sendable {
    typealias InsetShape = BendedCornerShape

    var radius: CGFloat
    var bendAmount: CGFloat
    var absoluteCutoutCenter: CGPoint
    var cutoutRadius: CGFloat
    var frameOffset: CGPoint
    var isRightSide: Bool = false

    var insetAmount: CGFloat = 0

    nonisolated var animatableData: CGFloat {
        get { bendAmount }
        set { bendAmount = newValue }
    }

    nonisolated func inset(by amount: CGFloat) -> BendedCornerShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }

    nonisolated func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = max(0, radius - insetAmount)
        let w = rect.width
        let h = rect.height

        p.move(to: CGPoint(x: w - r - insetAmount, y: insetAmount))
        p.addArc(center: CGPoint(x: w - r - insetAmount, y: insetAmount + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)

        p.addLine(to: CGPoint(x: w - insetAmount, y: h - r - insetAmount))
        p.addArc(center: CGPoint(x: w - r - insetAmount, y: h - r - insetAmount), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)

        p.addLine(to: CGPoint(x: insetAmount + r, y: h - insetAmount))
        p.addArc(center: CGPoint(x: insetAmount + r, y: h - r - insetAmount), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)

        let cx = absoluteCutoutCenter.x - frameOffset.x
        let cy = absoluteCutoutCenter.y - frameOffset.y

        let C2_x = insetAmount + r
        let C2_y = insetAmount + r
        let R2 = r

        let dx = C2_x - cx
        let dy = C2_y - cy
        let d = max(sqrt(dx*dx + dy*dy), 0.001) // Prevent division by zero

        let targetR1 = cutoutRadius + insetAmount
        let gap = d - R2
        let effectiveBend = max(0, min(1, bendAmount))
        let R1 = gap + (targetR1 - gap) * effectiveBend

        let a = (R1*R1 - R2*R2 + d*d) / (2 * d)
        let hSquared = R1*R1 - a*a

        let P2_x = cx + a * dx / d
        let P2_y = cy + a * dy / d

        let cornerCenterY = insetAmount + r
        let cornerCenterX = insetAmount + r

        // Line intersections (fallback when cutout swallows corner)
        let valA = R1*R1 - (insetAmount - cx)*(insetAmount - cx)
        let yA = cy + (valA >= 0 ? sqrt(valA) : 0)
        let intALine = CGPoint(x: insetAmount, y: yA)

        let valB = R1*R1 - (insetAmount - cy)*(insetAmount - cy)
        let xB = cx + (valB >= 0 ? sqrt(valB) : 0)
        let intBLine = CGPoint(x: xB, y: insetAmount)

        var intA = intALine
        var intB = intBLine

        if hSquared >= 0 && R2 > 0.1 {
            let h_val = sqrt(hSquared)
            let i1_x = P2_x + h_val * dy / d
            let i1_y = P2_y - h_val * dx / d
            let i2_x = P2_x - h_val * dy / d
            let i2_y = P2_y + h_val * dx / d

            let cIntA = i1_y > i2_y ? CGPoint(x: i1_x, y: i1_y) : CGPoint(x: i2_x, y: i2_y)
            let cIntB = i1_y > i2_y ? CGPoint(x: i2_x, y: i2_y) : CGPoint(x: i1_x, y: i1_y)

            // Only use circle-circle intersection if it lies ON the corner arc
            if cIntA.x >= insetAmount && cIntA.y <= cornerCenterY {
                intA = cIntA
            }
            if cIntB.y >= insetAmount && cIntB.x <= cornerCenterX {
                intB = cIntB
            }
        }

        let leftLineEndY = (effectiveBend > 0.03 && intA.y > cornerCenterY) ? intA.y : cornerCenterY
        p.addLine(to: CGPoint(x: insetAmount, y: leftLineEndY))

        // Top left corner (the bended one)
        if effectiveBend > 0.03 {
            func norm(_ a: CGFloat) -> CGFloat { return a < 0 ? a + 2 * .pi : a }

            if intA.y <= cornerCenterY {
                let angleStart1 = norm(atan2(0, -r))
                let angleEnd1 = norm(atan2(intA.y - C2_y, intA.x - C2_x))
                p.addArc(center: CGPoint(x: C2_x, y: C2_y), radius: R2, startAngle: Angle(radians: Double(angleStart1)), endAngle: Angle(radians: Double(angleEnd1)), clockwise: false)
            }

            let angleStart2 = atan2(intA.y - cy, intA.x - cx)
            let angleEnd2 = atan2(intB.y - cy, intB.x - cx)

            var sA = angleStart2
            let eA = angleEnd2
            if sA < eA { sA += 2 * .pi } // Force DECREASING direction

            let steps = 24
            for i in 1...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let currentAngle = sA + (eA - sA) * t
                p.addLine(to: CGPoint(x: cx + R1 * cos(currentAngle), y: cy + R1 * sin(currentAngle)))
            }

            if intB.x <= cornerCenterX {
                let angleStart3 = norm(atan2(intB.y - C2_y, intB.x - C2_x))
                let angleEnd3 = norm(atan2(-r, 0))
                p.addArc(center: CGPoint(x: C2_x, y: C2_y), radius: R2, startAngle: Angle(radians: Double(angleStart3)), endAngle: Angle(radians: Double(angleEnd3)), clockwise: false)
            }
        } else {
            p.addArc(center: CGPoint(x: cornerCenterX, y: cornerCenterY), radius: r, startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: false)
        }

        p.closeSubpath()

        if isRightSide {
            let transform = CGAffineTransform(translationX: rect.width, y: 0)
                .scaledBy(x: -1, y: 1)
            return p.applying(transform)
        }

        return p
    }
}

struct ExpandedHeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct BouncyHeightModifier: AnimatableModifier {
    var height: CGFloat
    var alignment: Alignment = .top

    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }

    func body(content: Content) -> some View {
        content
            .frame(height: round(max(0, height)), alignment: alignment)
            .clipped()
            .opacity(height > 0 ? 1 : 0)
    }
}

private struct OverlayForcedStyleKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

private struct OverlayForcedMinimalKey: EnvironmentKey {
    static let defaultValue: Bool? = nil
}

private struct DisableOverlayPreviewInteractionKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var overlayForcedStyle: String? {
        get { self[OverlayForcedStyleKey.self] }
        set { self[OverlayForcedStyleKey.self] = newValue }
    }
    var overlayForcedMinimal: Bool? {
        get { self[OverlayForcedMinimalKey.self] }
        set { self[OverlayForcedMinimalKey.self] = newValue }
    }
    var disableOverlayPreviewInteraction: Bool {
        get { self[DisableOverlayPreviewInteractionKey.self] }
        set { self[DisableOverlayPreviewInteractionKey.self] = newValue }
    }
}
