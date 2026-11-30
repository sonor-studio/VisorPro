import SwiftUI

struct WelcomeFirstStepView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Spacer(minLength: 0)

                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 70, height: 70)
                    .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)

                VStack(spacing: 4) {
                    Text("Welcome to VisorPro")
                        .font(.system(size: 26, weight: .bold, design: .rounded))

                    Text("A new dimension of OSD notifications for macOS.")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 12) {
                    FeatureRow(icon: "bell.badge.fill", color: .blue, title: "Modern OSD", description: "Elegant notifications for volume, brightness, or battery status changes.")
                    FeatureRow(icon: "slider.horizontal.3", color: .purple, title: "Full Customization", description: "Enable and disable features in Settings according to your needs.")
                    FeatureRow(icon: "sparkles", color: .orange, title: "Native Experience", description: "Seamlessly integrates with macOS for a frictionless experience.")
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondary.opacity(0.1))
                )
                .padding(.horizontal, 10)

                Spacer(minLength: 16)
            }
            .frame(maxHeight: .infinity)

            Button(action: onContinue) {
                Text("Continue")
                    .font(.headline)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
        .padding(.bottom, 50)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct WelcomeThemeStepView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .indigo,
            badgeIcon: "paintpalette.fill",
            title: "Choose a Theme",
            subtitle: "Select the appearance of the overlays. You can change this later in Settings.",
            headerBottomPadding: 16,
            onBack: onBack,
            onContinue: onContinue
        ) {
            HStack(spacing: 20) {
                ThemeSelectionCard(title: "System", themeValue: "system", isSelected: mediaKeyManager.overlayTheme == "system") {
                    mediaKeyManager.overlayTheme = "system"
                }
                ThemeSelectionCard(title: "Dark", themeValue: "dark", isSelected: mediaKeyManager.overlayTheme == "dark") {
                    mediaKeyManager.overlayTheme = "dark"
                }
                ThemeSelectionCard(title: "Light", themeValue: "light", isSelected: mediaKeyManager.overlayTheme == "light") {
                    mediaKeyManager.overlayTheme = "light"
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}

struct WelcomeTutorialOneStepView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .blue,
            badgeIcon: "arrow.up.left.and.arrow.down.right",
            title: "Expandable Overlays",
            subtitle: "Click on the overlay to expand it or perform an action. For example, clicking the speaker icon mutes the sound, while clicking the rest of the overlay expands it to show more options.",
            contentSpacing: 8,
            headerBottomPadding: 8,
            bottomSpacerMinLength: 8,
            onBack: onBack,
            onContinue: onContinue
        ) {
            AnimatedTutorialOne()
                .applyTheme(mediaKeyManager.overlayTheme)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondary.opacity(0.1))
                )
        }
    }
}

struct WelcomeTutorialTwoStepView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .purple,
            badgeIcon: "arrow.left.and.right",
            title: "Smooth Control",
            subtitle: "Hold and drag anywhere on the overlay to smoothly adjust values, such as volume or brightness. It's an intuitive way to control your Mac directly from the notification.",
            headerBottomPadding: 8,
            onBack: onBack,
            onContinue: onContinue
        ) {
            AnimatedTutorialTwo()
                .applyTheme(mediaKeyManager.overlayTheme)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondary.opacity(0.1))
                )
        }
    }
}

struct WelcomeTutorialClickActionsStepView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .orange,
            badgeIcon: "hand.tap.fill",
            title: "Click Actions",
            subtitle: "Not all overlays expand. Some simply perform an action when clicked, like toggling a feature on or off.",
            headerBottomPadding: 8,
            onBack: onBack,
            onContinue: onContinue
        ) {
            AnimatedTutorialClickActions()
                .applyTheme(mediaKeyManager.overlayTheme)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondary.opacity(0.1))
                )
        }
    }
}

struct WelcomeTutorialThreeStepView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .pink,
            badgeIcon: "timer",
            title: "Timeout Indicators",
            subtitle: "Some overlays use their border as a timer to show when they will disappear. You can still interact with them before they vanish! Hovering over the overlay or expanding it will pause the timer.",
            headerBottomPadding: 8,
            onBack: onBack,
            onContinue: onContinue
        ) {
            AnimatedTutorialThree()
                .applyTheme(mediaKeyManager.overlayTheme)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondary.opacity(0.1))
                )
        }
    }
}
