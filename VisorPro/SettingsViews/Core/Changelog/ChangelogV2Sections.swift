import SwiftUI
import AppKit

struct ChangelogV2_0_4View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.0.4")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Improves rich clipboard & Cycle Paste reliability, cleans up Bluetooth Remembered Devices, refines Welcome Screen & Survey styles, and boosts overall performance.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "doc.on.clipboard.fill",
                    title: "Rich Clipboard & Cycle Paste",
                    description: "Preserves full formatting and local images deeper in clipboard history, prevents duplicate entries when pasting older items, and keeps Clipboard active even with Keyboard disabled.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.indigo.opacity(0.05))

                        UniversalOverlayView(
                            isPreview: true,
                            forcedStyle: "default",
                            isExpanded: .constant(false),
                            showProgressBar: false,
                            barColor: .indigo,
                            customWidth: 188,
                            customHeight: 56,
                            isExpandable: false,
                            baseContent: {
                                HStack(alignment: .center, spacing: 12) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.indigo)
                                        .frame(width: 24, height: 22)

                                    VStack(alignment: .leading, spacing: 5) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 48, height: 6)
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.primary.opacity(0.5))
                                            .frame(width: 74, height: 8)
                                    }
                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, 18)
                            },
                            expandedContent: {
                                EmptyView()
                            }
                        )
                        .scaleEffect(0.88)
                    }
                )

                ChangelogCard(
                    icon: "ladybug.fill",
                    title: "Bluetooth & Stability Fixes",
                    description: "Cleans system banners from Bluetooth Remembered Devices, fixes All Screens multi-monitor mode, Trash startup sizing, 100% battery sound, and general overlay stability.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.green.opacity(0.05))

                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 82, height: 60)
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                .overlay(
                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 50, height: 4)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 30, height: 4)
                                        RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 42, height: 4)
                                    }.padding(12), alignment: .topLeading
                                )
                                .rotationEffect(.degrees(-8))
                                .offset(x: -10, y: 5)

                            ZStack {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 46, weight: .thin))
                                    .foregroundColor(.primary.opacity(0.7))

                                ZStack {
                                    Circle()
                                        .fill(Color.green.opacity(0.15))
                                        .frame(width: 30, height: 30)
                                        .blur(radius: 4)

                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.green)
                                }
                                .offset(x: -5, y: -5)
                            }
                            .shadow(color: .black.opacity(0.15), radius: 5, y: 4)
                            .offset(x: 6, y: -4)
                        }
                    }
                )

                ChangelogCard(
                    icon: "sparkles.rectangle.stack.fill",
                    title: "Welcome Screen & Surveys",
                    description: "Locks Welcome Screen tutorials to the Default style, fixes theme card wallpaper glitches on first load, and keeps Surveys interactive in Default or Liquid Glass.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.08), Color.indigo.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        VStack(spacing: 6) {
                            HStack(spacing: 5) {
                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.blue)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.primary.opacity(0.65))
                                    .frame(width: 68, height: 6)
                            }
                            .padding(.bottom, 2)

                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(Color.blue.opacity(0.18))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .strokeBorder(Color.blue.opacity(0.45), lineWidth: 1)
                                    )
                                    .overlay(
                                        HStack(spacing: 4) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 9))
                                                .foregroundColor(.blue)
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(Color.blue.opacity(0.65))
                                                .frame(width: 26, height: 4)
                                        }
                                    )
                                    .frame(width: 56, height: 22)

                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(Color.secondary.opacity(0.12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color.secondary.opacity(0.4))
                                            .frame(width: 30, height: 4)
                                    )
                                    .frame(width: 56, height: 22)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        )
                    }
                )

                ChangelogCard(
                    icon: "bolt.fill",
                    title: "Performance & Memory Polish",
                    description: "Improves window closing memory cleanup, caches screen lookups, trims overhead across observers and overlays, and keeps animations smooth.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        Image(systemName: "gauge.with.dots.needle.67percent")
                            .font(.system(size: 40, weight: .light))
                            .foregroundColor(.orange)
                    }
                )
            }
        }
        .padding(.bottom, 40)
    }
}

struct ChangelogV2_0_3View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.0.3")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Fixes disabled overlays re-appearing, adds Apple TV media detection, refines the AirPods iOS Card low-battery ring, and polishes PiP layering and layout.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "eye.slash.fill",
                    title: "Disabled Overlays Stay Hidden",
                    description: "Fixes a bug where turned-off overlay modules could still appear unexpectedly. Disabling a module now immediately hides active overlays and keeps them off.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        VStack(spacing: 10) {
                            // Faded pill representing dismissed overlay
                            HStack(spacing: 8) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Capsule()
                                    .fill(Color.secondary.opacity(0.25))
                                    .frame(width: 64, height: 4)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(NSColor.controlBackgroundColor).opacity(0.6))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                    .foregroundColor(.secondary.opacity(0.3))
                            )
                            .opacity(0.65)

                            // Settings toggle row in OFF state
                            HStack(spacing: 8) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(Color.orange.opacity(0.15))
                                        .frame(width: 20, height: 20)
                                    Image(systemName: "eye.slash.fill")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.orange)
                                }
                                Text("Overlay")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                                Spacer()
                                Capsule()
                                    .fill(Color.secondary.opacity(0.25))
                                    .frame(width: 28, height: 16)
                                    .overlay(
                                        Circle()
                                            .fill(Color.white)
                                            .shadow(color: .black.opacity(0.15), radius: 1, y: 0.5)
                                            .frame(width: 12, height: 12)
                                            .padding(.leading, 2),
                                        alignment: .leading
                                    )
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(width: 166)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                        }
                    }
                )

                ChangelogCard(
                    icon: "airpodsmax",
                    title: "AirPods iOS Card & Low Battery Ring",
                    description: "Highlights AirPods battery rings in red at 20% or below even while charging, fixes AirPods Max detection, and adds a quick-revert button to AirPods Mode.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.red.opacity(0.05))

                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 132, height: 86)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.08), radius: 5, y: 3)

                            HStack(spacing: 22) {
                                VStack(spacing: 7) {
                                    Image(systemName: "airpodspro")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.primary)
                                    ZStack {
                                        Circle()
                                            .stroke(Color.secondary.opacity(0.2), lineWidth: 2.5)
                                        Circle()
                                            .trim(from: 0, to: 0.18)
                                            .stroke(Color(nsColor: .systemRed), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                            .rotationEffect(.degrees(-90))
                                    }
                                    .frame(width: 18, height: 18)
                                    Text("18%")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(.primary)
                                }

                                VStack(spacing: 7) {
                                    Image(systemName: "airpodspro.chargingcase.wireless.fill")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.primary)
                                    ZStack {
                                        Circle()
                                            .stroke(Color.secondary.opacity(0.2), lineWidth: 2.5)
                                        Circle()
                                            .trim(from: 0, to: 0.85)
                                            .stroke(Color(nsColor: .systemGreen), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                            .rotationEffect(.degrees(-90))
                                    }
                                    .frame(width: 18, height: 18)
                                    Text("85%")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                )

                ChangelogCard(
                    icon: "tv.fill",
                    title: "Apple TV & Native Media Detection",
                    description: "Fixes Now Playing detection for native apps like Apple TV, improves media key responsiveness, and checks window visibility so minimized players still show overlays.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.05))

                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(Color.primary.opacity(0.08))
                                    .frame(width: 26, height: 26)
                                Image(systemName: "tv.fill")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.primary)
                            }

                            VStack(alignment: .leading, spacing: 1.5) {
                                Text("Now Playing")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                Text("Apple TV")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 6)

                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(width: 24, height: 24)
                                Image(systemName: "play.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.blue)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .frame(width: 196)
                        .background(Color(NSColor.controlBackgroundColor))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.07), radius: 5, y: 2)
                    }
                )

                ChangelogCard(
                    icon: "pip.fill",
                    title: "PiP Layering & Visual Polish",
                    description: "Ensures overlays stay visible above Picture-in-Picture windows, refines menu bar behavior in fullscreen, and improves text spacing and visual consistency.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.teal.opacity(0.05))

                        ZStack(alignment: .top) {
                            // Centered PiP window mockup
                            RoundedRectangle(cornerRadius: 11)
                                .fill(Color(NSColor.controlBackgroundColor).opacity(0.75))
                                .frame(width: 158, height: 74)
                                .overlay(
                                    HStack(spacing: 6) {
                                        Image(systemName: "pip.fill")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.secondary)
                                        Text("Picture-in-Picture")
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11)
                                        .stroke(Color.secondary.opacity(0.22), lineWidth: 1)
                                )
                                .offset(y: 12)

                            // Real VisorPro Default overlay floating above PiP
                            UniversalOverlayView(
                                isPreview: true,
                                forcedStyle: "default",
                                isExpanded: .constant(false),
                                showProgressBar: true,
                                progress: 0.7,
                                barColor: .teal,
                                customWidth: 185,
                                customHeight: 54,
                                isExpandable: false,
                                baseContent: {
                                    HStack(alignment: .center, spacing: 12) {
                                        Image(systemName: "wifi")
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundColor(.teal)
                                            .frame(width: 24, height: 22)

                                        VStack(alignment: .leading, spacing: 5) {
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(Color.secondary.opacity(0.4))
                                                .frame(width: 44, height: 6)
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(Color.primary.opacity(0.5))
                                                .frame(width: 68, height: 8)
                                        }
                                        Spacer(minLength: 8)
                                    }
                                    .padding(.horizontal, 18)
                                },
                                expandedContent: {
                                    EmptyView()
                                }
                            )
                            .scaleEffect(0.76)
                            .offset(y: -14)
                        }
                    }
                )
            }
        }
        .padding(.bottom, 40)
    }
}

struct ChangelogV2_0_2View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.0.2")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Introduces iOS AirPods Cards with 3D animations, a modernized permission lifecycle, and stability improvements.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "airpodspro",
                    title: "iOS AirPods Card & 3D Animations",
                    description: "Brand-new iOS Card overlay for AirPods featuring smooth 360° 3D animations and split battery status for earbuds and case when opening the lid.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.05))

                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 120, height: 84)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.08), radius: 5, y: 3)

                            HStack(spacing: 24) {
                                // Left column: Earbuds icon & battery gauge
                                VStack(spacing: 10) {
                                    Image(systemName: "airpodspro")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 32, height: 22)

                                    Circle()
                                        .stroke(Color.green, lineWidth: 2.5)
                                        .frame(width: 16, height: 16)
                                }
                                .frame(width: 32)

                                // Right column: Case icon & battery gauge
                                VStack(spacing: 10) {
                                    Image(systemName: "airpodspro.chargingcase.wireless.fill")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.primary)
                                        .frame(width: 32, height: 22)

                                    Circle()
                                        .stroke(Color.green, lineWidth: 2.5)
                                        .frame(width: 16, height: 16)
                                }
                                .frame(width: 32)
                            }
                        }
                    }
                )

                ChangelogCard(
                    icon: "menubar.rectangle",
                    title: "Dynamic Menu Bar Icon",
                    description: "In System overlay style, the menu bar icon smoothly changes to match the active system overlay (volume, brightness, AirPods, etc.) and returns to VisorPro when dismissed.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(NSColor.controlBackgroundColor))
                                .frame(width: 120, height: 72)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                            HStack(spacing: 12) {
                                Image("MenuBarIcon")
                                    .renderingMode(.template)
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary.opacity(0.5))

                                Image(systemName: "speaker.wave.3.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                )

                ChangelogCard(
                    icon: "lock.shield.fill",
                    title: "Modernized Permission System",
                    description: "Complete overhaul of the permission architecture with a centralized PermissionManager, native macOS inline status cards, and deferred prompts to eliminate disruptive popups on launch.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.05))

                        ZStack(alignment: .bottomTrailing) {
                            // Tilted background card
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue.opacity(0.18))
                                .frame(width: 96, height: 64)
                                .rotationEffect(.degrees(-7))
                                .offset(x: -8, y: -4)

                            // Main card
                            VStack(spacing: 7) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(.blue)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.blue.opacity(0.5))
                                    .frame(width: 44, height: 4)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.secondary.opacity(0.25))
                                    .frame(width: 28, height: 3)
                            }
                            .frame(width: 96, height: 64)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                            // Status badge on corner
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.green)
                                .background(Circle().fill(Color(NSColor.windowBackgroundColor)).frame(width: 14, height: 14))
                                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                .offset(x: 6, y: 6)
                        }
                    }
                )

                ChangelogCard(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Stability, Observers & Bug Fixes",
                    description: "Fixed settings window dismissal during system dialogs, prevented startup focus stealing, rebuilt TrashObserver on a serial queue with debounce protection, and eliminated animation tearing.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.teal.opacity(0.05))

                        ZStack(alignment: .bottomTrailing) {
                            // Tilted background card
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.teal.opacity(0.18))
                                .frame(width: 96, height: 64)
                                .rotationEffect(.degrees(7))
                                .offset(x: 8, y: -4)

                            // Main card
                            VStack(spacing: 7) {
                                Image(systemName: "wrench.and.screwdriver.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.teal)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.teal.opacity(0.5))
                                    .frame(width: 44, height: 4)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.secondary.opacity(0.25))
                                    .frame(width: 28, height: 3)
                            }
                            .frame(width: 96, height: 64)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                            // Status badge on corner
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.teal)
                                .background(Circle().fill(Color(NSColor.windowBackgroundColor)).frame(width: 14, height: 14))
                                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                .offset(x: 6, y: 6)
                        }
                    }
                )
            }
        }
        .padding(.bottom, 32)
    }
}

struct ChangelogV2_0_1View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.0.1")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("Introduces customizable modifier key step sizes for sliders and key bug fixes.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "slider.horizontal.2.square",
                    title: "Custom Modifier Steps",
                    description: "Hold a customizable modifier key (Option, Control, or Command) while pressing Volume, Brightness, or Keyboard Brightness keys to adjust values by an alternative or larger custom step.",
                    preview: CustomStepsChangelogPreview()
                )

                ChangelogCard(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Desktop Log Bug Fix & Refinements",
                    description: "Resolved an issue where a debug log file (VisorProWiFiLog.txt) was mistakenly created on the user's Desktop. Included general stability refinements and smoother key interception.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.teal.opacity(0.05))

                        ZStack {
                            Circle()
                                .stroke(Color.teal.opacity(0.25), lineWidth: 4)
                                .frame(width: 60, height: 60)

                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.teal)
                        }
                    }
                )
            }
        }
        .padding(.bottom, 32)
    }
}

struct ChangelogV2_0_0View: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("VisorPro 2.0.0")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Text("A major milestone update featuring new overlay appearance styles, interactive Cycle Paste history, the Overlay Design Studio, fluid animations, trackpad gestures, and stability refinements.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                ChangelogCard(
                    icon: "paintpalette.fill",
                    title: "Overlay Appearance Styles",
                    description: "Choose from four distinct looks in Design Studio: modern Default pill, translucent Liquid Glass, authentic System HUD, and retro Classic styling.",
                    preview: OverlayStylesChangelogPreview()
                )

                ChangelogCard(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Cycle Paste History",
                    description: "Hold Command and tap Paste (⌘V) to cycle through recent copies with a live index counter. Keep holding to preview, release to paste.",
                    preview: CyclePasteChangelogPreview()
                )

                ChangelogCard(
                    icon: "paintbrush.fill",
                    title: "Overlay Design Studio",
                    description: "A new dedicated settings tab for fine-tuning overlay visuals. Adjust glass material, corner radius, swipe dismiss behavior, and close button style — all with a live interactive preview.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.indigo.opacity(0.05))

                        VStack(spacing: 0) {
                            // Row 1: Slider control
                            HStack(spacing: 8) {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.indigo)

                                Spacer(minLength: 4)

                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.secondary.opacity(0.2))
                                        .frame(width: 58, height: 4)
                                    Capsule()
                                        .fill(Color.indigo.opacity(0.65))
                                        .frame(width: 36, height: 4)
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 10, height: 10)
                                        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 0.5)
                                        .offset(x: 31)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)

                            Divider()
                                .padding(.horizontal, 6)

                            // Row 2: Design Studio toggle switch control
                            HStack(spacing: 8) {
                                Image(systemName: "paintbrush.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(.indigo.opacity(0.85))

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.secondary.opacity(0.35))
                                    .frame(width: 36, height: 4)

                                Spacer(minLength: 4)

                                Capsule()
                                    .fill(Color.indigo.opacity(0.85))
                                    .frame(width: 22, height: 12)
                                    .overlay(
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 10, height: 10)
                                            .shadow(color: .black.opacity(0.15), radius: 1)
                                            .offset(x: 5)
                                    )
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                        }
                        .frame(width: 130)
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    }
                )

                ChangelogCard(
                    icon: "play.circle.fill",
                    title: "Entrance & Exit Animations",
                    description: "Customize overlay transition dynamics with your choice of animation style: Default, Scale, Fluid Bounce, or the re-engineered Fluid Drop with droplet physics and live preview testing.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.cyan.opacity(0.05))

                        HStack(spacing: 8) {
                            // Animation Pill (mimicking Design Studio animation control)
                            HStack(spacing: 7) {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.cyan)

                                Text("Animation")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.primary)

                                // Dropdown mock showing "Droplet"
                                HStack(spacing: 3) {
                                    Text("Droplet")
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundColor(.secondary)

                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 7, weight: .semibold))
                                        .foregroundColor(.secondary.opacity(0.6))
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.secondary.opacity(0.12))
                                .cornerRadius(5)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 3, y: 1.5)

                            // Circular Play Button
                            ZStack {
                                Circle()
                                    .fill(Color.cyan.opacity(0.85))
                                    .frame(width: 32, height: 32)
                                    .shadow(color: .black.opacity(0.12), radius: 3, y: 1.5)

                                Image(systemName: "play.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                    .offset(x: -0.75)
                            }
                        }
                    }
                )

                ChangelogCard(
                    icon: "hand.tap.fill",
                    title: "Three-Finger Dismiss Gesture",
                    description: "Dismiss any active overlay instantly with a quick three-finger tap on your trackpad. Seamlessly configurable in Design Studio alongside swipe to dismiss.",
                    preview: ThreeFingerDismissChangelogPreview()
                )

                ChangelogCard(
                    icon: "speedometer",
                    title: "Refined Speed Test Engine",
                    description: "Optimized the built-in Wi-Fi Speed Test for lighter background execution. Features low-latency ping measurement and smoother, more responsive throughput tracking.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.05))

                        ZStack {
                            Circle()
                                .stroke(Color.orange.opacity(0.25), lineWidth: 4)
                                .frame(width: 60, height: 60)

                            Image(systemName: "speedometer")
                                .font(.system(size: 28))
                                .foregroundColor(.orange)
                        }
                    }
                )

                ChangelogCard(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Overlay Logic & Bug Fixes",
                    description: "Extensively resolved bugs and refined overlay behaviors. Fixed close button clipping, 100% battery indicators, full-screen menu bar interactions, and eliminated false triggers across system overlays.",
                    preview: ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.teal.opacity(0.05))

                        ZStack {
                            Circle()
                                .stroke(Color.teal.opacity(0.25), lineWidth: 4)
                                .frame(width: 60, height: 60)

                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.teal)
                        }
                    }
                )
            }
        }
        .padding(.bottom, 32)
    }
}
