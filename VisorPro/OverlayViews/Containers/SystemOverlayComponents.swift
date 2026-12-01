import SwiftUI

private struct IsSystemOverlayStyleKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

private struct IsClassicOverlayStyleKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var isSystemOverlayStyle: Bool {
        get { self[IsSystemOverlayStyleKey.self] }
        set { self[IsSystemOverlayStyleKey.self] = newValue }
    }

    var isClassicOverlayStyle: Bool {
        get { self[IsClassicOverlayStyleKey.self] }
        set { self[IsClassicOverlayStyleKey.self] = newValue }
    }
}

// MARK: - System Glass Background Modifier (macOS < 26 fallback)
/// Fallback material for macOS < 26 where GlassEffectContainer is not available.
/// On macOS 26+, the System overlay is wrapped directly in GlassEffectContainer
/// and the child uses .glassEffect(.clear) — this modifier is not applied there.
struct SystemGlassBackgroundModifier: ViewModifier {
    var isPreview: Bool = false
    var cornerRadius: CGFloat? = nil
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        let shape = cornerRadius.map { AnyShape(RoundedRectangle(cornerRadius: $0, style: .continuous)) } ?? AnyShape(Capsule())
        content
            .background(AlwaysActiveVisualEffectView(material: .popover, blendingMode: .behindWindow).clipShape(shape))
    }
}

// MARK: - System Segmented Slider Bar
/// Continuous active bar masked by 16 discrete segments, allowing perfectly smooth sub-pixel sliding animations (e.g. smoothly sliding to 0 upon mute).
struct SystemSegmentedSliderBar: View, Animatable {
    var progress: CGFloat
    var activeColor: Color
    var inactiveColor: Color
    var trackWidth: CGFloat = 214.5

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let totalSteps = 16
        let trackHeight: CGFloat = 4.0
        let spacing: CGFloat = 1.5
        let segmentWidth = max(1.0, (trackWidth - CGFloat(totalSteps - 1) * spacing) / CGFloat(totalSteps))
        let activeWidth = max(0, min(trackWidth, trackWidth * progress))

        ZStack(alignment: .leading) {
            Rectangle()
                .fill(Color.black.opacity(0.35))
            Rectangle()
                .fill(inactiveColor)
            Rectangle()
                .fill(activeColor)
                .frame(width: activeWidth)
        }
        .frame(width: trackWidth, height: trackHeight)
        .mask(
            HStack(spacing: spacing) {
                ForEach(0..<totalSteps, id: \.self) { _ in
                    Rectangle()
                        .frame(width: segmentWidth, height: trackHeight)
                }
            }
        )
        .clipShape(Capsule())
    }
}
