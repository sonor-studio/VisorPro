import SwiftUI

// MARK: - Tapered Bottom Capsule Track Shape
/// A custom shape representing the bottom contour of a capsule HUD.
/// It runs horizontally along the bottom edge with 0 gap/inset from the rim,
/// curving slightly into the bottom corners and tapering smoothly to a sharp point at the ends.
/// When the container expands, it stays anchored to the bottom edge.
struct TaperedBottomCapsuleTrack: Shape {
    var inset: CGFloat = 0.0
    var strokeWidth: CGFloat = 3.5
    var cornerRadius: CGFloat = 28.0
    var startAngle: Double = 132.0 // ~7:30-8:00 position (low in bottom-left corner)
    var endAngle: Double = 48.0   // ~4:00-4:30 position (low in bottom-right corner)

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        guard w > 20 && h > 10 else { return p }

        let r = min(cornerRadius, min(w / 2.0, h / 2.0))
        let effectiveR = max(0.1, r - inset)
        let innerR = max(0.1, effectiveR - strokeWidth)

        let centerL = CGPoint(x: r, y: h - r)
        let centerR = CGPoint(x: w - r, y: h - r)

        let radStart = startAngle * .pi / 180.0

        // Tip on the left:
        let tipL = CGPoint(
            x: centerL.x + effectiveR * CGFloat(cos(radStart)),
            y: centerL.y + effectiveR * CGFloat(sin(radStart))
        )

        // Move to left tip
        p.move(to: tipL)

        // 1. Left outer arc from startAngle (132°) down to 90° (decreasing angle -> clockwise: true)
        p.addArc(center: centerL, radius: effectiveR, startAngle: .degrees(startAngle), endAngle: .degrees(90), clockwise: true)

        // 2. Straight line across the bottom edge (touches very bottom: y = h - inset)
        p.addLine(to: CGPoint(x: w - r, y: h - inset))

        // 3. Right outer arc from 90° down to endAngle (48°) (decreasing angle -> clockwise: true)
        p.addArc(center: centerR, radius: effectiveR, startAngle: .degrees(90), endAngle: .degrees(endAngle), clockwise: true)

        // Turn around at tipR to draw inner contour tapering from 0.5 up to strokeWidth:
        let steps = 6
        for i in (0...steps).reversed() {
            let frac = CGFloat(i) / CGFloat(steps)
            let angleDeg = 48.0 + (72.0 - 48.0) * Double(frac)
            let rad = angleDeg * .pi / 180.0
            let currentThickness = 0.5 + (strokeWidth - 0.5) * frac
            let currentRadius = effectiveR - currentThickness
            p.addLine(to: CGPoint(
                x: centerR.x + currentRadius * CGFloat(cos(rad)),
                y: centerR.y + currentRadius * CGFloat(sin(rad))
            ))
        }

        // From 72° to 90° at full inner radius (increasing angle -> clockwise: false)
        p.addArc(center: centerR, radius: innerR, startAngle: .degrees(72), endAngle: .degrees(90), clockwise: false)

        // Bottom inner straight line back to left
        p.addLine(to: CGPoint(x: r, y: h - inset - strokeWidth))

        // From 90° to 108° on left at full inner radius (increasing angle -> clockwise: false)
        p.addArc(center: centerL, radius: innerR, startAngle: .degrees(90), endAngle: .degrees(108), clockwise: false)

        // From 108° to 132°, thickness tapers from strokeWidth down to 0.5 at tipL:
        for i in 0...steps {
            let frac = CGFloat(i) / CGFloat(steps)
            let angleDeg = 108.0 + (132.0 - 108.0) * Double(frac)
            let rad = angleDeg * .pi / 180.0
            let currentThickness = strokeWidth - (strokeWidth - 0.5) * frac
            let currentRadius = effectiveR - currentThickness
            p.addLine(to: CGPoint(
                x: centerL.x + currentRadius * CGFloat(cos(rad)),
                y: centerL.y + currentRadius * CGFloat(sin(rad))
            ))
        }

        p.closeSubpath()
        return p
    }
}

// MARK: - Liquid Glass Rim Overlay
/// A subtle specular glass rim. When isAround is false, it highlights the top and bottom edges while smoothly vanishing on the curved lateral sides.
/// When isAround is true, it provides a continuous crisp specular highlight around the entire perimeter.
/// The cutout notch area is completely excluded so no bright frame appears around the close button.
struct LiquidGlassRimOverlay: View {
    var shape: BendedCornerShape
    var bendProgress: CGFloat = 0.0
    var buttonCenter: CGPoint = .zero
    var cutoutSize: CGFloat = 12.0
    var isAround: Bool = false
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        shape
            .strokeBorder(
                LinearGradient(
                    colors: [
                        Color.white.opacity(colorScheme == .dark ? 0.22 : 0.45),
                        Color.white.opacity(colorScheme == .dark ? 0.08 : 0.20)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1.0
            )
            .modifier(ConditionalRimMask(isAround: isAround))
            .allowsHitTesting(false)
    }
}

struct ConditionalRimMask: ViewModifier {
    var isAround: Bool
    func body(content: Content) -> some View {
        if isAround {
            content
        } else {
            content.mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .clear, location: 0.04),
                        .init(color: .black, location: 0.14),
                        .init(color: .black, location: 0.86),
                        .init(color: .clear, location: 0.96),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
    }
}

// MARK: - Liquid Glass Background Modifier
/// Applies Apple's native glassEffect to the dynamically bended container shape.
struct LiquidGlassBackgroundModifier: ViewModifier {
    var shape: BendedCornerShape
    var isPreview: Bool = false
    var isDark: Bool = true
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("highContrastLevel") private var highContrastLevel: Double = 0.0

    func body(content: Content) -> some View {
        let hc = min(1.0, max(0.0, highContrastLevel))
        let backingColor: Color = hc > 0.001
            ? Color.black.opacity((isDark ? 0.05 : 0.0) + (isDark ? 0.50 : 0.20) * hc)
            : (isDark ? Color.black.opacity(0.05) : Color.white.opacity(0.04))
        if #available(macOS 26.0, *) {
            content
                .background(
                    shape.fill(backingColor)
                )
                .glassEffect(.regular, in: shape)
                .materialActiveAppearance(.active)
                .environment(\.controlActiveState, .key)
                .animation(nil, value: highContrastLevel)
        } else {
            content
                .background(.regularMaterial, in: shape)
                .animation(nil, value: highContrastLevel)
        }
    }
}

// MARK: - Liquid Glass Circle Modifier (Close Button)
/// Applies Apple's native glassEffect to a circular shape, matching the main capsule overlay material.
struct LiquidGlassCircleModifier: ViewModifier {
    var isPreview: Bool = false
    var isDark: Bool = true
    var isClear: Bool = false
    var customBackingOpacity: Double? = nil
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content
                .background(
                    Circle().fill(
                        isClear
                            ? Color.black.opacity(customBackingOpacity ?? (isDark ? 0.25 : 0.15))
                            : (isDark ? Color.black.opacity(0.05) : Color.white.opacity(0.04))
                    )
                )
                .background(
                    Group {
                        if isClear {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .opacity(0.06)
                        }
                    }
                )
                .glassEffect(isClear ? .clear : .regular, in: Circle())
                .materialActiveAppearance(.active)
                .environment(\.controlActiveState, .key)
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: isDark ? [
                                    Color.white.opacity(0.30),
                                    Color.white.opacity(0.08)
                                ] : [
                                    Color.white.opacity(0.45),
                                    Color.black.opacity(0.06)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.75
                        )
                )
        } else {
            content
                .background(.regularMaterial, in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(
                            Color.white.opacity(isDark ? 0.20 : 0.35),
                            lineWidth: 0.75
                        )
                )
        }
    }
}
