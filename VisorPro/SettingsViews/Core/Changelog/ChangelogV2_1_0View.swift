import SwiftUI
import AppKit

struct ChangelogV2_1_1View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.1.1")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Adds a larger overlay size option, improves audio device handling, and refines overlay content and presentation.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "arrow.up.left.and.arrow.down.right",
                    title: "Big Overlay Size",
                    description: "Choose Big in Design Studio to give supported overlays more room for their content.",
                    preview: HStack(spacing: 8) {
                        ForEach(OverlaySizeMode.allCases) { mode in
                            VStack(spacing: 6) {
                                Image(systemName: mode.iconName)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(mode.displayName)
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundColor(mode == .big ? .orange : .secondary)
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 18)
                )

                ChangelogCard(
                    icon: "circle.righthalf.filled",
                    title: "High Contrast",
                    description: "Adjust the surface contrast of Default and Liquid Glass overlays while keeping their frame colors and glass appearance.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(.regularMaterial)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(Color.primary.opacity(0.32), lineWidth: 1.5)
                            }
                            .frame(width: 174, height: 66)
                            .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                    }
                )

                ChangelogCard(
                    icon: "speaker.wave.2.fill",
                    title: "Audio Device Improvements",
                    description: "Volume and mute now account for aggregate and multi-output devices. Optionally show virtual and aggregate devices in audio device lists.",
                    preview: HStack(spacing: 12) {
                        Image(systemName: "hifispeaker.2.fill")
                            .font(.system(size: 25))
                            .foregroundColor(.blue)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Output devices")
                                .font(.system(size: 11, weight: .semibold))
                            HStack(spacing: 4) {
                                ForEach(0..<5) { index in
                                    Capsule()
                                        .fill(index < 4 ? Color.blue : Color.secondary.opacity(0.2))
                                        .frame(height: 5)
                                }
                            }
                        }
                        .frame(width: 112)
                    }
                )

                ChangelogCard(
                    icon: "sparkles",
                    title: "Overlay Refinements",
                    description: "System, connectivity, battery, and other overlays now better adapt their layout and content to the selected size, with additional Wi-Fi and device details.",
                    preview: HStack(spacing: 10) {
                        Image(systemName: "wifi")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.teal)
                            .frame(width: 42, height: 42)
                            .background(Color.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                        Image(systemName: "battery.100percent")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.green)
                            .frame(width: 42, height: 42)
                            .background(Color.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                        Image(systemName: "airpodspro")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.purple)
                            .frame(width: 42, height: 42)
                            .background(Color.purple.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    }
                )
            }
        }
    }
}

struct ChangelogV2_1_0View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.1.0")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Brings full expandability to System and Classic overlay styles, adds a Menu Bar style switcher, and fixes key overlay behaviour and interactivity issues.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "arrow.up.left.and.arrow.down.right",
                    title: "Expandable System & Classic Styles",
                    description: "Both System and Classic overlays now expand on click to reveal full device lists, charts, and media controls (including a clickable elapsed/remaining Media ring), with a per-style toggle in Design Studio → Behaviour.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.05))

                        VStack(spacing: 6) {
                            // Compact collapsed pill
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color.blue.opacity(0.22))
                                    .frame(width: 14, height: 14)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.primary.opacity(0.55))
                                    .frame(width: 72, height: 6)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.blue)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(width: 150)
                            .background(
                                Capsule()
                                    .fill(Color(NSColor.controlBackgroundColor))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color(NSColor.separatorColor).opacity(0.45), lineWidth: 0.75)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                            Image(systemName: "arrow.down")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.secondary.opacity(0.75))

                            // Universal expanded card
                            VStack(spacing: 5) {
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color.primary.opacity(0.55))
                                        .frame(width: 64, height: 6)
                                    Spacer()
                                }
                                Divider().opacity(0.35)
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 2.5)
                                        .fill(Color.primary.opacity(0.30))
                                        .frame(width: 82, height: 5)
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(.primary)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.primary.opacity(0.08)))
                            }
                            .padding(8)
                            .frame(width: 164)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(NSColor.controlBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.45), lineWidth: 0.75)
                            )
                            .shadow(color: .black.opacity(0.10), radius: 6, y: 2)
                        }
                    }
                )

                ChangelogCard(
                    icon: "menubar.rectangle",
                    title: "Menu Bar Style Switcher",
                    description: "Quickly switch between Default, Liquid Glass, System, and Classic overlay styles directly from the new Overlay Style submenu in the Menu Bar.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.purple.opacity(0.05))

                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(["Default", "Liquid Glass", "System", "Classic"], id: \.self) { label in
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundColor(.primary)
                                        .opacity(label == "System" ? 1 : 0)
                                    Text(label)
                                        .font(.system(size: 10.5, weight: label == "System" ? .semibold : .regular))
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(label == "System" ? Color.accentColor.opacity(0.18) : Color.clear)
                                )
                            }
                        }
                        .padding(8)
                        .frame(width: 146)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(NSColor.controlBackgroundColor))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.primary.opacity(0.10), lineWidth: 0.5)
                        )
                        .shadow(color: .black.opacity(0.10), radius: 6, y: 3)
                    }
                )

                ChangelogCard(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Overlay Behaviour & Stability Fixes",
                    description: "Enforces Allow Interactivity consistently across all styles (hiding quick action buttons when disabled), fixes MarqueeText resets during resize, and improves window anchoring and rapid-toggle stability.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.green.opacity(0.05))

                        ZStack {
                            // Back card: Marquee / Smooth scrolling preview
                            HStack(spacing: 6) {
                                Image(systemName: "text.alignleft")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.secondary)
                                RoundedRectangle(cornerRadius: 2.5)
                                    .fill(Color.primary.opacity(0.35))
                                    .frame(width: 72, height: 5)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(width: 144)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(NSColor.controlBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.4), lineWidth: 0.75)
                            )
                            .shadow(color: .black.opacity(0.07), radius: 4, y: 2)
                            .rotationEffect(.degrees(-5))
                            .offset(x: -12, y: -14)

                            // Front card: Interactivity & Anchoring shield
                            HStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(Color.green.opacity(0.16))
                                        .frame(width: 24, height: 24)
                                    Image(systemName: "checkmark.shield.fill")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.green)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    RoundedRectangle(cornerRadius: 2.5)
                                        .fill(Color.primary.opacity(0.55))
                                        .frame(width: 64, height: 5.5)
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color.secondary.opacity(0.35))
                                        .frame(width: 44, height: 4.5)
                                }

                                Spacer()

                                Image(systemName: "hand.tap.fill")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary.opacity(0.8))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(width: 158)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(NSColor.controlBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.45), lineWidth: 0.75)
                            )
                            .shadow(color: .black.opacity(0.10), radius: 6, y: 3)
                            .offset(x: 8, y: 12)
                        }
                    }
                )
            }
        }
    }
}
