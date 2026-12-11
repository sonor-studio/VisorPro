import SwiftUI

struct CapsLockOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("capsLockAllowInteractivity") private var capsLockAllowInteractivity: Bool = true
    var isPreview: Bool = false
    var previewIsOn: Bool = true
    @State private var localPreviewIsOn: Bool = true
    
    private var actualIsOn: Bool {
        isPreview ? localPreviewIsOn : overlayState.isCapsLockOn
    }
    
    private var actionColor: Color {
        actualIsOn ? .mint : .offStateGray
    }
    
    private var actionTitle: String {
        actualIsOn ? "Caps Lock ON" : "Caps Lock OFF"
    }
    
    var body: some View {
        let actionTitle = actualIsOn ? "Caps Lock ON" : "Caps Lock OFF"
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: .constant(false),
            showProgressBar: true,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.capsLockEventId,
            barColor: actualIsOn ? OverlayColorManager.shared.getOverlayColor(for: "colorOnCapsLock", defaultColor: .green) : .offStateGray,
            fillCenter: false,
            isMuted: false,
            customWidth: 200,
            supportDragGesture: false,
            onSimpleTap: capsLockAllowInteractivity ? {
                if isPreview {
                    withAnimation { localPreviewIsOn.toggle() }
                } else {
                    mediaKeyManager.toggleCapsLock()
                }
            } : nil,
            isExpandable: false,
            keepAliveId: "capsLock",
            minimalText: actualIsOn ? "Caps ON" : "Caps OFF",
            minimalIcon: actualIsOn ? "capslock.fill" : "capslock",
            systemTitle: "Caps Lock",
            systemSubtitle: actualIsOn ? "On" : "Off",
            systemRightButtonIcon: capsLockAllowInteractivity ? "power" : nil,
            systemRightButtonColor: actualIsOn ? .green : .gray,
            systemOnRightButtonTap: capsLockAllowInteractivity ? {
                if isPreview {
                    withAnimation { localPreviewIsOn.toggle() }
                } else {
                    mediaKeyManager.toggleCapsLock()
                }
            } : nil,
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: actualIsOn ? "capslock.fill" : "capslock")
                        .font(.system(size: overlaySizeMode == .big ? 21 : 18, weight: .medium))
                        .foregroundColor(actualIsOn ? .primary : .secondary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(overlaySizeMode == .big ? (actualIsOn ? "Keyboard • Uppercase" : "Keyboard • Standard") : "Keyboard")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            
                        MarqueeText(text: actionTitle, font: .system(size: overlaySizeMode == .big ? 15 : 14, weight: .semibold, design: .rounded), foregroundColor: .primary)
                    }
                    Spacer(minLength: 8)
                }
                .padding(.horizontal, 16 + 4 + 3)
            },
            expandedContent: {
                EmptyView()
            }
        )
        .onAppear {
            localPreviewIsOn = previewIsOn
        }
    }
}
