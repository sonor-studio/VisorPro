import SwiftUI
import AppKit

struct ChangelogCard<Preview: View>: View {
    let icon: String
    let title: String
    let description: String
    let preview: Preview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Preview Area
            ZStack {
                Color.primary.opacity(0.04)

                preview
            }
            .frame(height: 140)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
            )
            .allowsHitTesting(false)

            // Text Area
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .foregroundColor(.secondary)
                        .font(.system(size: 14, weight: .semibold))
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                }

                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Three-Finger Dismiss Preview Component

struct ThreeFingerDismissChangelogPreview: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.blue.opacity(0.05))

            // Centered Trackpad Glass Surface Mock
            ZStack {
                // Glass Body
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(NSColor.controlBackgroundColor).opacity(0.95),
                                Color(NSColor.windowBackgroundColor).opacity(0.7)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 162, height: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)

                // Trackpad top alignment seam / notch
                VStack {
                    Capsule()
                        .fill(Color.secondary.opacity(0.22))
                        .frame(width: 36, height: 2.5)
                        .padding(.top, 6)
                    Spacer()
                }
                .frame(width: 162, height: 96)

                // 3 Tactile Touch Points in an ergonomic arch
                HStack(spacing: 20) {
                    TouchPointPreviewDot(offsetY: 3)
                    TouchPointPreviewDot(offsetY: -3)
                    TouchPointPreviewDot(offsetY: 3)
                }
            }
        }
    }
}

private struct TouchPointPreviewDot: View {
    let offsetY: CGFloat

    var body: some View {
        ZStack {
            // Pressure ripple
            Circle()
                .stroke(Color.blue.opacity(0.28), lineWidth: 1.5)
                .frame(width: 30, height: 30)

            // Soft aura
            Circle()
                .fill(Color.blue.opacity(0.12))
                .frame(width: 20, height: 20)

            // Vibrant touch core
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.blue, Color.blue.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 12, height: 12)
                .shadow(color: Color.blue.opacity(0.4), radius: 2)

            // Specular reflection
            Circle()
                .fill(Color.white.opacity(0.85))
                .frame(width: 3, height: 3)
                .offset(x: -2, y: -2)
        }
        .offset(y: offsetY)
    }
}

// MARK: - Overlay Styles Preview Component

struct OverlayStylesChangelogPreview: View {
    @State private var previewSelectedStyle: String = "capsule"

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.indigo.opacity(0.05))

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    previewStyleButton(title: "Default", icon: "rectangle.roundedtop", value: "default")
                    previewStyleButton(title: "Liquid Glass", icon: "drop.fill", value: "capsule")
                }
                HStack(spacing: 10) {
                    previewStyleButton(title: "System", icon: "apple.logo", value: "system")
                    previewStyleButton(title: "Classic", icon: "square.fill", value: "classic")
                }
            }
        }
    }

    private func previewStyleButton(title: String, icon: String, value: String) -> some View {
        let isSelected = previewSelectedStyle == value
        return Button {
            previewSelectedStyle = value
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
        }
        .buttonStyle(InteractiveGlassButtonStyle(isActive: isSelected))
    }
}

// MARK: - Cycle Paste History Preview Component

struct CyclePasteChangelogPreview: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.blue.opacity(0.05))

            VStack(spacing: 12) {
                CopyOverlayView(
                    isPreview: true,
                    previewAction: "cyclePaste",
                    previewCustomText: "https://apple.com/macos"
                )
                .scaleEffect(0.92)

                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        ChangelogKeyCap(text: "⌘")
                        Text("+")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundColor(.secondary)
                        ChangelogKeyCap(text: "V")
                    }

                    Text("Hold ⌘ to cycle, release to paste")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Custom Steps Preview Component

struct CustomStepsChangelogPreview: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.blue.opacity(0.04))

            VStack(spacing: 12) {
                // Normal Step comparison row
                HStack(spacing: 10) {
                    HStack(spacing: 3) {
                        ChangelogKeyCap(text: "F12")
                    }
                    .frame(width: 44, alignment: .leading)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.12))
                            .frame(width: 84, height: 5)
                        Capsule()
                            .fill(Color.secondary.opacity(0.45))
                            .frame(width: 24, height: 5)
                    }

                    Text("+6%")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                        .frame(width: 34, alignment: .trailing)
                }

                // Boosted Step with Modifier row
                HStack(spacing: 10) {
                    HStack(spacing: 3) {
                        ChangelogKeyCap(text: "⌥", accent: true)
                        ChangelogKeyCap(text: "F12")
                    }
                    .frame(width: 44, alignment: .leading)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.blue.opacity(0.15))
                            .frame(width: 84, height: 5)
                        Capsule()
                            .fill(Color.blue.opacity(0.85))
                            .frame(width: 64, height: 5)
                    }

                    Text("+25%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.blue)
                        .frame(width: 34, alignment: .trailing)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 3, y: 1)
        }
    }
}

private struct ChangelogKeyCap: View {
    let text: String
    var accent: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: accent ? .bold : .medium, design: .rounded))
            .foregroundColor(accent ? .blue : .primary)
            .frame(height: 17)
            .frame(minWidth: 17)
            .padding(.horizontal, text.count > 1 ? 3 : 0)
            .background(accent ? Color.blue.opacity(0.08) : Color(NSColor.windowBackgroundColor))
            .cornerRadius(3.5)
            .overlay(
                RoundedRectangle(cornerRadius: 3.5)
                    .stroke(accent ? Color.blue.opacity(0.35) : Color.secondary.opacity(0.2), lineWidth: 0.8)
            )
    }
}
