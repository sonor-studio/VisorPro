import SwiftUI

struct ThemeOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("themeAllowInteractivity") private var themeAllowInteractivity: Bool = true
    
    var isPreview: Bool = false
    var previewIsDark: Bool = false
    @State private var localPreviewIsDark: Bool = false
    
    private var actualIsDark: Bool {
        isPreview ? localPreviewIsDark : overlayState.isDarkMode
    }
    
    var body: some View {
        let titleText: String
        let iconName: String
        let iconColor: Color
        
        if actualIsDark {
            titleText = "Dark Theme"
            iconName = "moon.fill"
            iconColor = Color(red: 0.45, green: 0.5, blue: 0.9)
        } else {
            titleText = "Light Theme"
            iconName = "sun.max.fill"
            iconColor = Color(red: 1.0, green: 0.72, blue: 0.0)
        }
        

        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: .constant(false),
            showProgressBar: true,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.themeEventId,
            barColor: OverlayColorManager.shared.getOverlayColor(for: actualIsDark ? "colorOnThemeDark" : "colorOnThemeLight", defaultColor: iconColor),
            fillCenter: false, // It was using strokeBorder
            isMuted: false,
            customWidth: (MediaKeyManager.shared.effectiveOverlayStyle == "system") ? 188 : 260,
            supportDragGesture: false,
            onSimpleTap: themeAllowInteractivity ? {
                if isPreview {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        localPreviewIsDark.toggle()
                    }
                } else if PermissionHelper.isAutomationAuthorized(for: "com.apple.systemevents") {
                    toggleSystemTheme()
                }
            } : nil,
            isExpandable: false,
            keepAliveId: "theme",
            minimalText: titleText,
            minimalIcon: iconName,
            systemTitle: "Theme",
            systemSubtitle: actualIsDark ? "Dark Mode" : "Light Mode",
            systemRightButtonIcon: themeAllowInteractivity ? (actualIsDark ? "sun.max.fill" : "moon.fill") : nil,
            systemRightButtonColor: Color(white: 0.5, opacity: 0.25),
            systemOnRightButtonTap: themeAllowInteractivity ? {
                if isPreview {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        localPreviewIsDark.toggle()
                    }
                } else if PermissionHelper.isAutomationAuthorized(for: "com.apple.systemevents") {
                    toggleSystemTheme()
                }
            } : nil,
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 26, height: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Theme")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                        
                        MarqueeText(text: titleText, font: .system(size: 14, weight: .semibold, design: .rounded), foregroundColor: .primary)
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
            localPreviewIsDark = previewIsDark
        }
    }
    
    private func toggleSystemTheme() {
        let newIsDark = !actualIsDark
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            overlayState.isDarkMode = newIsDark
            overlayState.themeEventId = UUID()
        }
        
        if newIsDark {
            if mediaKeyManager.notifyOnThemeDark {
                mediaKeyManager.playNotificationSound(named: mediaKeyManager.soundOnThemeDark)
            }
        } else {
            if mediaKeyManager.notifyOnThemeLight {
                mediaKeyManager.playNotificationSound(named: mediaKeyManager.soundOnThemeLight)
            }
        }
        
        mediaKeyManager.cancelOverlayHide(for: "theme")
        mediaKeyManager.scheduleOverlayHide(for: "theme")
        
        DisplaySettingsManager.shared.toggleDarkMode()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            PermissionManager.shared.refresh()
        }
    }
}
