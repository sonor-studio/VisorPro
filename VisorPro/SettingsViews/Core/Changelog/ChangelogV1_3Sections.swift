import SwiftUI
import AppKit

struct ChangelogV1_3_2View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 1.3.2")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("New Quick Actions, elegant monochrome aesthetics, and significantly improved multi-screen display logic.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "sun.and.horizon.fill",
                    title: "Display Quick Actions",
                    description: "Control Dark Mode, Night Shift, and True Tone straight from your expanded brightness overlay. Designed with native monochrome styles and depth shadows.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.05))

                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(Color.primary.opacity(0.85)).frame(width: 44, height: 44)
                                Image(systemName: "moon.fill").font(.system(size: 18)).foregroundColor(Color(NSColor.windowBackgroundColor))
                            }
                            ZStack {
                                Circle().fill(Color.primary.opacity(0.1)).frame(width: 44, height: 44)
                                Image(systemName: "sun.and.horizon").font(.system(size: 18)).foregroundColor(.primary.opacity(0.5))
                            }
                            ZStack {
                                Circle().fill(Color.primary.opacity(0.85)).frame(width: 44, height: 44)
                                Image(systemName: "sun.max.fill").font(.system(size: 18)).foregroundColor(Color(NSColor.windowBackgroundColor))
                            }
                        }
                    }
                )

                ChangelogCard(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Engine Refinements",
                    description: "Resolved several bugs related to system overlays. We've significantly improved the core logic and interactions for the brightness overlay, resulting in flawless stability.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.teal.opacity(0.05))

                        ZStack(alignment: .bottomTrailing) {
                            // Overlay Window mock
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 90, height: 60)
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                .overlay(
                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 40, height: 4)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.teal.opacity(0.4)).frame(width: 65, height: 4)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 50, height: 4)
                                    }
                                    .padding(12), alignment: .topLeading
                                )

                            // Badge on the corner
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 26, height: 26)
                                    .shadow(color: .black.opacity(0.15), radius: 3, y: 1)

                                Image(systemName: "checkmark.shield.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.teal)
                            }
                            .offset(x: 10, y: 10)
                        }
                    }
                )

                ChangelogCard(
                    icon: "display.2",
                    title: "Displays & Multi-Screen",
                    description: "Significantly improved logic across multiple screens. Added a Mirror Mode Quick Action to the Display overlay and introduced a new 'Screen with cursor' targeting option.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.indigo.opacity(0.05))

                        ZStack {
                            Circle()
                                .stroke(Color.indigo.opacity(0.25), lineWidth: 4)
                                .frame(width: 66, height: 66)

                            Image(systemName: "rectangle.on.rectangle")
                                .font(.system(size: 32, weight: .regular))
                                .foregroundColor(.indigo)
                                .shadow(color: .indigo.opacity(0.4), radius: 5, y: 0)

                            Image(systemName: "cursorarrow")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.primary)
                                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                                .offset(x: 16, y: 14)
                        }
                    }
                )
            }
        }
        .padding(.bottom, 32)
    }
}

struct ChangelogV1_3_1View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 1.3.1")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Massive performance optimizations and buttery smooth overlay animations for an even better user experience.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "bolt.fill",
                    title: "Performance Optimizations",
                    description: "Eliminated rendering hitches by optimizing macOS Window Server handling and removing thousands of redundant background tasks during animations. Changing volume is now buttery smooth.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        ZStack {
                            Circle()
                                .stroke(Color.orange.opacity(0.3), lineWidth: 4)
                                .frame(width: 60, height: 60)

                            Image(systemName: "bolt.fill")
                                .font(.system(size: 32))
                                .foregroundColor(.orange)
                                .shadow(color: .orange.opacity(0.5), radius: 5, y: 0)
                        }
                    }
                )

                ChangelogCard(
                    icon: "wand.and.stars",
                    title: "Fluid Animations",
                    description: "Expanding overlays now features a satisfying bouncy effect, while collapsing is instantly snappy. Gesture conflicts that caused dropped fast clicks have been fully resolved.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.cyan.opacity(0.05))

                        Image(systemName: "gauge.with.needle")
                            .font(.system(size: 56, weight: .ultraLight))
                            .foregroundColor(.cyan)
                            .shadow(color: .cyan.opacity(0.4), radius: 6, y: 2)
                    }
                )
            }
        }
        .padding(.bottom, 32)
    }
}

struct ChangelogV1_3_0View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 1.3.0")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Introducing Seamless Auto-Updates, Inner Glow aesthetics, and fully customizable Corner Radius for your overlays.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Seamless Auto-Updates",
                    description: "No more manual GitHub downloads or Gatekeeper warnings. Update to the latest VisorPro version instantly with a single click directly inside the app.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.05))

                        // Mini macOS window mock
                        ZStack(alignment: .bottomTrailing) {
                            VStack(spacing: 0) {
                                HStack(spacing: 4) {
                                    Circle().fill(Color.red.opacity(0.8)).frame(width: 6, height: 6)
                                    Circle().fill(Color.yellow.opacity(0.8)).frame(width: 6, height: 6)
                                    Circle().fill(Color.green.opacity(0.8)).frame(width: 6, height: 6)
                                    Spacer()
                                }
                                .padding(.horizontal, 8)
                                .frame(height: 20)
                                .background(Color.secondary.opacity(0.1))

                                VStack(spacing: 8) {
                                    Image(systemName: "arrow.2.circlepath.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(.blue)
                                    RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 60, height: 4)
                                    RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 40, height: 3)
                                    Spacer(minLength: 0)
                                }
                                .padding(.top, 14)
                                .padding(.bottom, 12)
                            }
                            .frame(width: 120, height: 95, alignment: .top)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                            // Abstract update complete badge
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.green)
                                .background(Circle().fill(Color.white).frame(width: 16, height: 16))
                                .shadow(color: .black.opacity(0.15), radius: 3, y: 1)
                                .offset(x: 6, y: 6)
                        }
                    }
                )

                ChangelogCard(
                    icon: "lightbulb.fill",
                    title: "Inner Glow Effect",
                    description: "Elevate your overlays with the new Inner Glow aesthetic. This subtle lighting effect adds beautiful depth and polish to the glass material.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.purple.opacity(0.05))

                        UniversalOverlayView(
                            isPreview: true,
                            forcedStyle: "default",
                            isExpanded: .constant(false),
                            showProgressBar: true,
                            progress: 0.5,
                            barColor: .purple,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: true,
                            customGlowOpacity: 0.15,
                            isExpandable: false,
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "sun.max.fill")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 40, height: 6)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.5))
                                            .frame(width: 65, height: 8)
                                    }
                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: {
                                EmptyView()
                            }
                        )
                        .scaleEffect(0.95)
                    }
                )

                ChangelogCard(
                    icon: "rectangle.roundedtop.fill",
                    title: "Custom Corner Radius",
                    description: "Take full control of your overlay's shape. You can now adjust the corner rounding in settings to match your exact visual preference.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.05))

                        VStack(spacing: 14) {
                            // Abstract overlay
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 130, height: 44)
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.orange.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [4]))
                                )
                                .overlay(
                                    HStack(spacing: 10) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.orange.opacity(0.4)).frame(width: 16, height: 16)
                                        VStack(alignment: .leading, spacing: 4) {
                                            RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 45, height: 4)
                                            RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 25, height: 4)
                                        }
                                        Spacer()
                                    }.padding(.horizontal, 12)
                                )

                            // Slider mock
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3).fill(Color.secondary.opacity(0.2)).frame(width: 110, height: 6)
                                RoundedRectangle(cornerRadius: 3).fill(Color.orange.opacity(0.6)).frame(width: 70, height: 6)
                                Circle().fill(Color.white).frame(width: 14, height: 14).shadow(color: .black.opacity(0.2), radius: 2).offset(x: 63)
                            }
                        }
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
