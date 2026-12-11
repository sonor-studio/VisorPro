import SwiftUI

struct AppearancePremiumBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.seal.fill")
            Text("Premium")
                .fontWeight(.bold)
        }
        .font(.system(size: 9))
        .foregroundColor(.white)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(Color.green)
        .cornerRadius(3)
    }
}

struct AppearanceGlowPopover: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Enable Inner Glow")
                            .font(.system(size: 13, weight: .medium))
                        if savedLicenseKey.isEmpty {
                            AppearancePremiumBadge()
                        }
                    }
                    Text("Colorful background glow behind the glass.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 20)
                Toggle("", isOn: Binding(
                    get: { mediaKeyManager.enableGlowEffect },
                    set: { if !savedLicenseKey.isEmpty { mediaKeyManager.enableGlowEffect = $0 } }
                ))
                .disabled(savedLicenseKey.isEmpty)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
            }

            if mediaKeyManager.enableGlowEffect {
                Divider()

                HStack {
                    Text("Show Glow In")
                        .font(.system(size: 12, weight: .medium))
                    Spacer(minLength: 20)
                    Picker("", selection: $mediaKeyManager.glowEffectTheme) {
                        Text("Both").tag("both")
                        Text("Dark").tag("dark")
                        Text("Light").tag("light")
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }

                HStack {
                    Text("Glow on Expanded")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Toggle("", isOn: $mediaKeyManager.glowOnExpanded)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }

                HStack {
                    Text("Intensity")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Slider(value: $mediaKeyManager.glowIntensity, in: 0.1...2.0, step: 0.1)
                        .frame(width: 120)
                }
            }
        }
        .frame(width: 280)
    }
}

struct AppearanceBehaviorPopover: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @AppStorage("notificationDuration") private var notificationDuration = 3.0
    @AppStorage("centerSystemOverlayOnFullScreen") private var centerSystemOverlayOnFullScreen = true
    @AppStorage("systemMenuBarIconTransform") private var systemMenuBarIconTransform = true
    @AppStorage("enableSystemExpansion") private var enableSystemExpansion = true
    @AppStorage("enableClassicExpansion") private var enableClassicExpansion = true
    @AppStorage("enableBouncyExpansion") private var enableBouncyExpansion = true
    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Display duration
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Display duration")
                        .font(.system(size: 13, weight: .medium))
                    Text("How long the overlay stays visible.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 20)
                HStack(spacing: 8) {
                    Slider(value: $notificationDuration, in: 1...10, step: 1)
                        .frame(width: 80)
                    Text("\(Int(notificationDuration))s")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary)
                        .frame(width: 24, alignment: .trailing)
                }
            }

            if #available(macOS 26.0, *) {
                if mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.overlayStyle == "system" {
                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Center in Full Screen")
                                .font(.system(size: 13, weight: .medium))
                            Text("Center overlays horizontally when in full screen.")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        Spacer(minLength: 20)
                        Toggle("", isOn: $centerSystemOverlayOnFullScreen)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .onChange(of: centerSystemOverlayOnFullScreen) { _, _ in
                                MediaKeyManager.shared.notifyOverlayStateChanged()
                            }
                    }

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Change Menu Bar Icon")
                                .font(.system(size: 13, weight: .medium))
                            Text("Change the menu bar icon and display an accent highlight to reflect the active system overlay.")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        Spacer(minLength: 20)
                        Toggle("", isOn: $systemMenuBarIconTransform)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .onChange(of: systemMenuBarIconTransform) { _, isEnabled in
                                if !isEnabled {
                                    MenuBarManager.shared.morphIcon(to: nil)
                                }
                            }
                    }
                }
            }

            if mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.effectiveOverlayStyle == "classic" {
                Divider()

                let isSystem = (mediaKeyManager.effectiveOverlayStyle == "system")
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Allow expansion")
                            .font(.system(size: 13, weight: .medium))
                        Text("Allow \(isSystem ? "system" : "classic") overlays to expand on click.")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 20)
                    Toggle("", isOn: isSystem ? $enableSystemExpansion : $enableClassicExpansion)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
            }

            if mediaKeyManager.effectiveOverlayStyle != "system" && mediaKeyManager.effectiveOverlayStyle != "classic" {
                Divider()

                // Maximum tiles
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Maximum overlays")
                                .font(.system(size: 13, weight: .medium))
                            if savedLicenseKey.isEmpty {
                                AppearancePremiumBadge()
                            }
                        }
                        Text("Maximum number of tiles shown at once.")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 20)
                    HStack(spacing: 8) {
                        Slider(value: Binding(
                            get: { Double(mediaKeyManager.maxSimultaneousNotifications) },
                            set: { if !savedLicenseKey.isEmpty { mediaKeyManager.maxSimultaneousNotifications = Int($0) } }
                        ), in: 1...5, step: 1)
                        .disabled(savedLicenseKey.isEmpty)
                        .frame(width: 80)

                        Text("\(mediaKeyManager.maxSimultaneousNotifications)")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 24, alignment: .trailing)
                    }
                }
            }

            if mediaKeyManager.isExpansionEnabledForCurrentStyle {
                let isIndented = (mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.effectiveOverlayStyle == "classic")
                if !isIndented {
                    Divider()
                }

                // Bouncy expansion
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bouncy expansion")
                            .font(.system(size: 13, weight: .medium))
                        Text("Spring effect when overlay expands.")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 20)
                    Toggle("", isOn: $enableBouncyExpansion)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                .padding(.leading, isIndented ? 16 : 0)
            }
        }
        .frame(width: 320)
    }
}

struct AppearanceDismissPopover: View {
    @AppStorage("enableCloseButton") private var enableCloseButton = true
    @AppStorage("closeButtonOnRight") private var closeButtonOnRight = false
    @AppStorage("keepCloseButtonWhenExpanded") private var keepCloseButtonWhenExpanded = true
    @AppStorage("enableSwipeToDismiss") private var enableSwipeToDismiss = true
    @AppStorage("reverseSwipeDirection") private var reverseSwipeDirection = false
    @AppStorage("enableThreeFingerClickToDismiss") private var enableThreeFingerClickToDismiss = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Show close button")
                        .font(.system(size: 13, weight: .medium))
                    Text("'X' button to quickly dismiss the overlay.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 20)
                Toggle("", isOn: $enableCloseButton)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            if enableCloseButton {
                Divider()

                HStack {
                    Text("Button position")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Picker("", selection: $closeButtonOnRight) {
                        Text("Left").tag(false)
                        Text("Right").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 110)
                }

                HStack {
                    Text("Keep visible when expanded")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Toggle("", isOn: $keepCloseButtonWhenExpanded)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Swipe to dismiss")
                        .font(.system(size: 13, weight: .medium))
                    Text("Swipe overlay towards screen edge.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 20)
                Toggle("", isOn: $enableSwipeToDismiss)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            if enableSwipeToDismiss {
                HStack {
                    Text("Invert swipe direction")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Toggle("", isOn: $reverseSwipeDirection)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                .padding(.leading, 12)
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Three-finger click to dismiss")
                        .font(.system(size: 13, weight: .medium))
                    Text("Click with three fingers or middle-click.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 20)
                Toggle("", isOn: $enableThreeFingerClickToDismiss)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
        }
        .frame(width: 280)
    }
}

struct AppearanceHighContrastPopover: View {
    @AppStorage("highContrastLevel") private var highContrastLevel: Double = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("High Contrast")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Text(highContrastLevel <= 0.001 ? "Off" : "\(Int(round(highContrastLevel * 100)))%")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Slider(value: $highContrastLevel, in: 0.0...1.0, step: 0.05)
                .frame(width: 220)

            Text("Darkens the overlay background for better visibility on bright screens.")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 230)
    }
}
