import SwiftUI
import ApplicationServices
import Combine

struct WelcomeScreen: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("hasCompletedWelcome") private var hasCompletedWelcome = false
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @State private var launchAtLoginWelcome = true
    @State private var currentTab = UserDefaults.standard.bool(forKey: "hasCompletedWelcome") ? 7 : 0
    @State private var isTrusted = checkAXIsProcessTrustedReliably()
    @State private var goForward: Bool = true
    @State private var window: NSWindow?

    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        let activeTransition = AnyTransition.asymmetric(
            insertion: .move(edge: goForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: goForward ? .leading : .trailing).combined(with: .opacity)
        )

        ZStack {
            VisualEffectView(material: .underWindowBackground, blendingMode: .behindWindow)
                .ignoresSafeArea()

            switch currentTab {
            case 0:
                WelcomeFirstStepView(onContinue: { navigate(to: 1, forward: true) })
                    .transition(activeTransition)
            case 1:
                WelcomeThemeStepView(
                    onBack: { navigate(to: 0, forward: false) },
                    onContinue: { navigate(to: 2, forward: true) }
                )
                .transition(activeTransition)
            case 2:
                WelcomeTutorialOneStepView(
                    onBack: { navigate(to: 1, forward: false) },
                    onContinue: { navigate(to: 3, forward: true) }
                )
                .transition(activeTransition)
            case 3:
                WelcomeTutorialTwoStepView(
                    onBack: { navigate(to: 2, forward: false) },
                    onContinue: { navigate(to: 4, forward: true) }
                )
                .transition(activeTransition)
            case 4:
                WelcomeTutorialClickActionsStepView(
                    onBack: { navigate(to: 3, forward: false) },
                    onContinue: { navigate(to: 5, forward: true) }
                )
                .transition(activeTransition)
            case 5:
                WelcomeTutorialThreeStepView(
                    onBack: { navigate(to: 4, forward: false) },
                    onContinue: { navigate(to: 6, forward: true) }
                )
                .transition(activeTransition)
            case 6:
                WelcomeAutostartStepView(
                    launchAtLoginWelcome: $launchAtLoginWelcome,
                    launchAtLogin: $launchAtLogin,
                    onBack: { navigate(to: 5, forward: false) },
                    onContinue: { navigate(to: 7, forward: true) }
                )
                .transition(activeTransition)
            default:
                WelcomePermissionsStepView(
                    hasCompletedWelcome: $hasCompletedWelcome,
                    isTrusted: isTrusted,
                    onBack: { navigate(to: 6, forward: false) }
                )
                .transition(activeTransition)
            }
        }
        .frame(width: 600, height: 500)
        .environment(\.overlayForcedStyle, "default")
        .environment(\.overlayForcedMinimal, false)
        .overlay(
            VStack {
                Spacer()
                ZStack(alignment: .bottom) {
                    HStack {
                        Spacer()
                        if currentTab < 7 {
                            Button("Skip") {
                                if isTrusted {
                                    hasCompletedWelcome = true
                                } else {
                                    navigate(to: 7, forward: true)
                                }
                            }
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())
                            .padding(.trailing, 30)
                            .padding(.bottom, 56)
                        }
                    }

                    if currentTab < 8 {
                        HStack(spacing: 8) {
                            ForEach(0..<8) { index in
                                Circle()
                                    .fill(currentTab == index ? Color.primary : Color.secondary.opacity(0.3))
                                    .frame(width: 8, height: 8)
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
            }
        )
        .background(WindowAccessor(window: $window))
        .onChange(of: window) { _, newWindow in
            if let w = newWindow {
                w.isOpaque = false
                w.backgroundColor = .clear
                w.styleMask.remove(.resizable)
                w.styleMask.remove(.miniaturizable)
                w.minSize = NSSize(width: 600, height: 500)
                w.setContentSize(NSSize(width: 600, height: 500))
                w.center()
            }
        }
        .onReceive(timer) { _ in
            let trusted = checkAXIsProcessTrustedReliably()
            if isTrusted != trusted {
                withAnimation(.spring()) {
                    isTrusted = trusted
                }
                if !trusted && hasCompletedWelcome {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        currentTab = 7
                    }
                }
            }
            mediaKeyManager.syncPermissions()
        }
        .task {
            await preloadWallpaperPreviewIfNeeded()
        }
    }

    private func preloadWallpaperPreviewIfNeeded() async {
        let style = UserDefaults.standard.string(forKey: "previewBackgroundStyle") ?? "gradient"
        if style == "wallpaper", WallpaperHelper.cachedWallpaper == nil, WallpaperHelper.cachedColor == nil {
            if let wallpaperURL = await WallpaperHelper.getActiveDynamicWallpaperURL() {
                if wallpaperURL.pathExtension.lowercased() == "mov",
                   let image = await WallpaperHelper.generateImageFromVideoWallpaper(videoURL: wallpaperURL, targetSize: 800) {
                    WallpaperHelper.cachedWallpaper = image
                    return
                } else if let image = await WallpaperHelper.loadThumbnail(from: wallpaperURL, targetSize: 800) {
                    WallpaperHelper.cachedWallpaper = image
                    return
                }
            }
            if let screen = NSScreen.screens.first,
               let url = NSWorkspace.shared.desktopImageURL(for: screen),
               let image = await WallpaperHelper.loadThumbnail(from: url, targetSize: 800) {
                WallpaperHelper.cachedWallpaper = image
                return
            }
            if let screen = NSScreen.screens.first,
               let color = NSWorkspace.shared.desktopImageOptions(for: screen)?[.fillColor] as? NSColor {
                WallpaperHelper.cachedColor = color
            }
        }
    }

    private func navigate(to tab: Int, forward: Bool) {
        goForward = forward
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            currentTab = tab
        }
    }
}
