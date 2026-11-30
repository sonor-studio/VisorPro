import SwiftUI
import AppKit

struct PremiumExtraFeaturesSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's included in Premium")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.primary)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                WidgetPreviewCard(
                    title: "Storage Tracker",
                    description: "Monitor your disk space and get alerts when storage is low.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.purple.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true,
                            progress: 0.85,
                            barColor: .purple,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Macintosh HD",
                            minimalIcon: "internaldrive.fill",
                            systemTitle: "Macintosh HD",
                            systemSubtitle: "142 GB free",
                            systemRightRingValue: 85,
                            systemRightRingProgress: 0.85,
                            systemRightRingColor: .purple,
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "internaldrive.fill")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.6))
                                            .frame(width: 55, height: 7)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 40, height: 5)
                                    }
                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Bluetooth Tracker",
                    description: "Monitor connectivity and battery of AirPods and other devices.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.indigo.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(true),
                            showProgressBar: true, progress: 0.8,
                            barColor: .indigo,
                            customWidth: 160,
                            customCornerRadius: 24,
                            forceGlow: false,
                            isExpandable: false,
                            allowCloseButton: false,
                            minimalText: "AirPods Max",
                            minimalIcon: "airpodsmax",
                            systemTitle: "AirPods Max",
                            systemSubtitle: "Connected",
                            systemRightRingValue: 80,
                            systemRightRingProgress: 0.8,
                            systemRightRingColor: .indigo,
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "airpodsmax")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.6))
                                            .frame(width: 65, height: 7)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 40, height: 5)
                                    }

                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: {
                                HStack(alignment: .bottom, spacing: 20) {
                                    VStack(spacing: 8) {
                                        Image(systemName: "airpodpro.left").font(.system(size: 18, weight: .medium)).foregroundColor(.secondary)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 14, height: 4)
                                    }
                                    VStack(spacing: 8) {
                                        Image(systemName: "airpodspro.chargingcase.wireless.fill").font(.system(size: 18)).foregroundColor(.secondary)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 14, height: 4)
                                    }
                                    VStack(spacing: 8) {
                                        Image(systemName: "airpodpro.right").font(.system(size: 18, weight: .medium)).foregroundColor(.secondary)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 14, height: 4)
                                    }
                                }
                                .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 6)
                            }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Privacy Tracker",
                    description: "Know instantly when your camera, mic, or location is accessed.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 1.0,
                            barColor: .green,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Privacy",
                            minimalIcon: "video.fill",
                            systemTitle: "Camera & Mic",
                            systemSubtitle: "Active in FaceTime",
                            baseContent: {
                                HStack(alignment: .center, spacing: 16) {
                                    Image(systemName: "video.fill").font(.system(size: 18, weight: .medium)).foregroundColor(.primary)
                                    Image(systemName: "mic.fill").font(.system(size: 18, weight: .medium)).foregroundColor(.primary)
                                    Image(systemName: "location.fill").font(.system(size: 18, weight: .medium)).foregroundColor(.primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 16)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "System Tracker",
                    description: "Monitor your real-time memory usage and performance stats.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 0.45,
                            barColor: .orange,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "System",
                            minimalIcon: "cpu",
                            systemTitle: "Apple M-Series",
                            systemSubtitle: "45% Load • 8 GB RAM",
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "cpu")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        // CPU bar
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.2))
                                                RoundedRectangle(cornerRadius: 2).fill(Color.orange.opacity(0.8)).frame(width: geo.size.width * 0.65)
                                            }
                                        }.frame(height: 5)

                                        // RAM bar
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.2))
                                                RoundedRectangle(cornerRadius: 2).fill(Color.orange.opacity(0.5)).frame(width: geo.size.width * 0.4)
                                            }
                                        }.frame(height: 5)
                                    }
                                    .frame(width: 60)

                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Wi-Fi Tracker",
                    description: "Monitor your network connection status and speed.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.cyan.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 1.0,
                            barColor: .cyan,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Wi-Fi",
                            minimalIcon: "wifi",
                            systemTitle: "Home Wi-Fi 5G",
                            systemSubtitle: "Connected • 350 Mbps",
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "wifi")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.6))
                                            .frame(width: 62, height: 7)

                                        HStack(spacing: 8) {
                                            HStack(spacing: 3) { Image(systemName: "arrow.down").font(.system(size: 9, weight: .bold)).foregroundColor(.green); RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 15, height: 4) }
                                            HStack(spacing: 3) { Image(systemName: "arrow.up").font(.system(size: 9, weight: .bold)).foregroundColor(.blue); RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 15, height: 4) }
                                        }
                                    }
                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Display Tracker",
                    description: "Stay informed about your external displays and monitor connections.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.teal.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 1.0,
                            barColor: .teal,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Display",
                            minimalIcon: "display",
                            systemTitle: "LG Ultra HD 4K",
                            systemSubtitle: "Extended Display",
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "display")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.6))
                                            .frame(width: 65, height: 7)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 40, height: 5)
                                    }

                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Trash Tracker",
                    description: "Monitor your trash bin size and empty it directly from the overlay.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.red.opacity(0.05))

                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 1.0,
                            barColor: .red,
                            customWidth: 180,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Trash",
                            minimalIcon: "trash.fill",
                            systemTitle: "Trash",
                            systemSubtitle: "12.5 GB",
                            systemRightButtonIcon: "trash.slash",
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "trash.fill")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.6))
                                            .frame(width: 45, height: 7)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 30, height: 5)
                                    }

                                    Spacer(minLength: 4)

                                    ZStack {
                                        Circle()
                                            .fill(Color.primary.opacity(0.1))
                                            .frame(width: 30, height: 30)
                                        Image(systemName: "arrow.counterclockwise")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.primary)
                                    }
                                }
                                .padding(.leading, 20)
                                .padding(.trailing, 13)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "Focus Tracker",
                    description: "Stay in the zone with alerts when your Focus modes change.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.indigo.opacity(0.05))
                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true, progress: 1.0,
                            barColor: .indigo,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: false,
                            isExpandable: false,
                            minimalText: "Focus",
                            minimalIcon: "moon.fill",
                            systemTitle: "Do Not Disturb",
                            systemSubtitle: "On",
                            baseContent: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "moon.fill")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 26, height: 24)

                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color.primary.opacity(0.6))
                                        .frame(width: 75, height: 7)

                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 20)
                            },
                            expandedContent: { EmptyView() }
                        )
                        .scaleEffect(0.9)
                    }
                )

                WidgetPreviewCard(
                    title: "More Overlays",
                    description: "Display up to 5 active tracker notifications on your screen simultaneously.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.pink.opacity(0.05))

                        VStack(spacing: -18) {
                            UniversalOverlayView(
                                isPreview: true,
                                isExpanded: .constant(false),
                                showProgressBar: true,
                                progress: 1.0,
                                barColor: .pink,
                                customWidth: 140,
                                customHeight: 40,
                                customCornerRadius: 20,
                                forceGlow: false,
                                isExpandable: false,
                                minimalText: "Notification",
                                minimalIcon: "bell.fill",
                                systemTitle: "Notification",
                                systemSubtitle: "VisorPro",
                                baseContent: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "bell.fill").foregroundColor(.primary).font(.system(size: 18, weight: .medium))
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 45, height: 5)
                                        Spacer()
                                    }.padding(.horizontal, 16)
                                },
                                expandedContent: { EmptyView() }
                            )
                            .scaleEffect(0.85).opacity(0.5).zIndex(1)

                            UniversalOverlayView(
                                isPreview: true,
                                isExpanded: .constant(false),
                                showProgressBar: true,
                                progress: 1.0,
                                barColor: .teal,
                                customWidth: 140,
                                customHeight: 40,
                                customCornerRadius: 20,
                                forceGlow: false,
                                isExpandable: false,
                                minimalText: "Messages",
                                minimalIcon: "message.fill",
                                systemTitle: "Messages",
                                systemSubtitle: "New Message",
                                baseContent: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "message.fill").foregroundColor(.primary).font(.system(size: 18, weight: .medium))
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 55, height: 5)
                                        Spacer()
                                    }.padding(.horizontal, 16)
                                },
                                expandedContent: { EmptyView() }
                            )
                            .scaleEffect(0.95).opacity(0.8).zIndex(2)

                            UniversalOverlayView(
                                isPreview: true,
                                isExpanded: .constant(false),
                                showProgressBar: true,
                                progress: 1.0,
                                barColor: .indigo,
                                customWidth: 140,
                                customHeight: 40,
                                customCornerRadius: 20,
                                forceGlow: false,
                                isExpandable: false,
                                minimalText: "Overlays",
                                minimalIcon: "square.3.layers.3d",
                                systemTitle: "Multi-Stack",
                                systemSubtitle: "3 Overlays Active",
                                baseContent: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "square.3.layers.3d").foregroundColor(.primary).font(.system(size: 18, weight: .medium))
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 40, height: 5)
                                        Spacer()
                                    }.padding(.horizontal, 16)
                                },
                                expandedContent: { EmptyView() }
                            )
                            .zIndex(3)
                        }
                        .offset(y: 4)
                    }
                )

                WidgetPreviewCard(
                    title: "Overlay Colors",
                    description: "Customize the color scheme of your overlays with presets or choose your own style.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        HStack(spacing: -8) {
                            Circle().fill(Color.red.opacity(0.8)).frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                            Circle().fill(Color.orange.opacity(0.8)).frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                            Circle().fill(Color.blue.opacity(0.8)).frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                            Circle().fill(Color.purple.opacity(0.8)).frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                        }
                        .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                    }
                )

                WidgetPreviewCard(
                    title: "Inner Glow Effect",
                    description: "Elevate your overlays with the new Inner Glow aesthetic. This subtle lighting effect adds beautiful depth and polish to the glass material.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.purple.opacity(0.05))

                        UniversalOverlayView(
                            isPreview: true,
                            isExpanded: .constant(false),
                            showProgressBar: true,
                            progress: 0.5,
                            barColor: .purple,
                            customWidth: 170,
                            customCornerRadius: 28,
                            forceGlow: true,
                            customGlowOpacity: 0.15,
                            isExpandable: false,
                            minimalText: "Brightness",
                            minimalIcon: "sun.max.fill",
                            systemTitle: "Brightness",
                            systemSubtitle: "50%",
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
                        .scaleEffect(0.85)
                    }
                )
            }
        }
        .padding(.horizontal, 4)
    }
}
