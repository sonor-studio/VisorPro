import SwiftUI

struct KeyboardBrightnessOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("keyboardBrightnessFillCenter") private var keyboardBrightnessFillCenter: Bool = false
    @AppStorage("keyboardBrightnessAllowInteractivity") private var keyboardBrightnessAllowInteractivity: Bool = true
    @State private var animatedBrightnessProgress: CGFloat = 0.0
    @State private var previewBrightness: Int = 75
    var isPreview: Bool = false
    
    private var actualBrightness: Int {
        isPreview ? previewBrightness : overlayState.currentKeyboardBrightness
    }
    
    private var iconName: String {
        return "lightbulb.fill"
    }
    
    var body: some View {
        let kbPos = MediaKeyManager.shared.getOverlayPosition(for: "keyboardBrightnessOverlayPosition")
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: .constant(false),
            showProgressBar: true,
            progress: animatedBrightnessProgress,
            barColor: OverlayColorManager.shared.getOverlayColor(for: "colorOnKeyboardBrightness", defaultColor: .orange),
            fillCenter: keyboardBrightnessFillCenter,
            customWidth: 260,
            customHeight: 56,
            supportDragGesture: keyboardBrightnessAllowInteractivity,
            onDrag: { v in
                if isPreview {
                    let val = max(0, min(100, Int(round(v * 100))))
                    previewBrightness = val
                    animatedBrightnessProgress = CGFloat(val) / 100.0
                } else {
                    mediaKeyManager.setKeyboardBrightness(to: Int(v * 100))
                }
            },
            isExpandable: false,
            expandUpwards: kbPos.hasPrefix("bottom"),
            keepAliveId: "keyboardBrightness",
            disableTimeoutMode: true,
            minimalText: "\(actualBrightness)%",
            minimalIcon: iconName,
            systemTitle: "Keyboard",
            systemSubtitle: "\(actualBrightness)%",
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: iconName)
                        .font(.system(size: overlaySizeMode == .big ? 22 : 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                    
                    if overlaySizeMode == .big {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Keyboard")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Text("Backlight Brightness")
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    } else {
                        Text("Keyboard")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                    }
                    
                    Spacer(minLength: 8)
                    
                    AnimatablePercentageText(progress: animatedBrightnessProgress, isTopTitle: true, color: .primary, isPluggedIn: false, customText: "%d%")
                }
                .padding(.horizontal, 16 + 4 + 3)
            },
            expandedContent: {
                EmptyView()
            }
        )

        .onAppear {
            if isPreview {
                animatedBrightnessProgress = 0.1
                withAnimation(.easeInOut(duration: 1.2)) {
                    animatedBrightnessProgress = CGFloat(previewBrightness) / 100.0
                }
            } else {
                let targetProgress = CGFloat(actualBrightness) / 100.0
                animatedBrightnessProgress = targetProgress
                withAnimation(.easeInOut(duration: 0.2)) {
                    animatedBrightnessProgress = targetProgress
                }
            }
        }
        .onChange(of: actualBrightness) { _, newValue in
            if !isPreview {
                let targetProgress = CGFloat(newValue) / 100.0
                withAnimation(.easeInOut(duration: 0.2)) {
                    animatedBrightnessProgress = targetProgress
                }
            }
        }
    }
}

