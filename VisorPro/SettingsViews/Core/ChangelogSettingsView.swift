import SwiftUI
import AppKit

struct ChangelogSettingsView: View {
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header Area
                HStack(alignment: .top, spacing: 16) {
                    if let appIcon = NSImage(named: NSImage.applicationIconName) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 56, height: 56)
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.1), radius: 2, y: 1)
                    } else {
                        Image(systemName: "app.fill")
                            .resizable()
                            .frame(width: 56, height: 56)
                            .foregroundColor(.blue)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("What's New")
                            .font(.system(size: 22, weight: .bold))
                        
                        Text("Recent updates, new features, and improvements.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            
                        Text("Installed Version: \(appVersion)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(4)
                            .padding(.top, 2)
                    }
                    
                    Spacer()
                }
                .padding(.bottom, 16)
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 2.0.4 Area
                VStack(alignment: .leading, spacing: 16) {
                    Text("VisorPro 2.0.4")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Improves rich clipboard & Cycle Paste reliability, cleans up Bluetooth Remembered Devices, and brings multi-display and stability fixes.")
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
                    }
                }
                .padding(.bottom, 40)
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 2.0.3 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 2.0.2 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 2.0.1 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 2.0.0 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 1.3.2 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 1.3.1 Area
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
                
                Divider()
                    .padding(.bottom, 32)
                
                // Version 1.3.0 Area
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
                
                Divider()
                    .padding(.vertical, 32)
                
                // Version 1.2.0 Area
                VStack(alignment: .leading, spacing: 16) {
                    Text("VisorPro 1.2.0")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Massive update for AirPods & Accessories, custom battery alerts, Date & Trash overlays, and a cleaner system UI.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .padding(.bottom, 8)
                    
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                        
                        ChangelogCard(
                            icon: "airpodspro",
                            title: "Apple AirPods",
                            description: "Unprecedented support for AirPods. Detailed component-level battery alerts, case open overlays, and Listening Mode controls.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.05))
                                
                                ZStack {
                                    // Background tilted block
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.blue.opacity(0.15))
                                        .frame(width: 80, height: 60)
                                        .rotationEffect(.degrees(10))
                                        .offset(x: -12, y: -5)
                                        
                                    // Main card
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 80, height: 60)
                                        .rotationEffect(.degrees(-5))
                                        .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
                                        .overlay(
                                            Image(systemName: "airpodspro")
                                                .font(.system(size: 28))
                                                .foregroundColor(.blue)
                                                .rotationEffect(.degrees(-5))
                                        )
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "magicmouse.fill",
                            title: "Bluetooth Accessories",
                            description: "Devices that report battery life now get their own dedicated settings, distinct from regular Bluetooth or peripheral connections.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.teal.opacity(0.05))
                                
                                VStack(spacing: 0) {
                                    // Row 1: Mouse
                                    HStack(spacing: 12) {
                                        Image(systemName: "magicmouse.fill").foregroundColor(.teal).font(.system(size: 16)).frame(width: 20)
                                        Text("Magic Mouse").font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "battery.75").foregroundColor(.secondary).font(.system(size: 14))
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 10)
                                    
                                    Divider().padding(.leading, 40)
                                    
                                    // Row 2: Keyboard
                                    HStack(spacing: 12) {
                                        Image(systemName: "keyboard.fill").foregroundColor(.teal).font(.system(size: 16)).frame(width: 20)
                                        Text("Magic Keyboard").font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "battery.25").foregroundColor(.secondary).font(.system(size: 14))
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 10)
                                }
                                .frame(width: 190)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(10)
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                            }
                        )
                        
                        ChangelogCard(
                            icon: "battery.100.bolt",
                            title: "Custom Battery Alerts",
                            description: "Set your own percentage thresholds for low or full battery alerts on your Mac, accessories, or even specific AirPods components.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.05))
                                VStack(spacing: 12) {
                                    // Slider mock
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.secondary.opacity(0.2)).frame(width: 130, height: 8)
                                        RoundedRectangle(cornerRadius: 4).fill(Color.green.opacity(0.6)).frame(width: 90, height: 8)
                                        Circle().fill(Color.white).frame(width: 18, height: 18).shadow(color: .black.opacity(0.2), radius: 2).offset(x: 81)
                                    }
                                    HStack {
                                        Image(systemName: "battery.75").font(.system(size: 16)).foregroundColor(.green)
                                        Text("70%").font(.system(size: 16, weight: .bold)).foregroundColor(.green)
                                    }
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "eye.slash.fill",
                            title: "System Overlays Hidden",
                            description: "No more overlapping! We've successfully engineered a way to hide all duplicating native macOS overlays, keeping your screen clean.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.purple.opacity(0.05))
                                
                                VStack(spacing: 0) {
                                    // Screen
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.secondary.opacity(0.4), lineWidth: 2)
                                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(NSColor.controlBackgroundColor)))
                                            .frame(width: 120, height: 75)
                                        
                                        // macOS Native Mock (inside the screen, no slash)
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.15)).frame(width: 40, height: 40)
                                            VStack(spacing: 4) {
                                                Image(systemName: "speaker.wave.3.fill").font(.system(size: 14)).foregroundColor(.secondary.opacity(0.5))
                                                HStack(spacing: 2) {
                                                    ForEach(0..<6, id: \.self) { _ in
                                                        RoundedRectangle(cornerRadius: 1).fill(Color.secondary.opacity(0.4)).frame(width: 3, height: 3)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    
                                    // Stand
                                    RoundedRectangle(cornerRadius: 1).fill(Color.secondary.opacity(0.4)).frame(width: 4, height: 10)
                                    // Base
                                    RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 30, height: 3)
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "sparkles.square.filled.on.square",
                            title: "New Overlays",
                            description: "Introducing beautiful new overlays for Date changes, Trash capacity & deletion events, and precise CPU Temperature monitoring.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.05))
                                
                                ZStack {
                                    // Back (CPU)
                                    HStack(spacing: 12) {
                                        Image(systemName: "thermometer.medium").foregroundColor(.orange).font(.system(size: 14))
                                        Text("CPU at 48°C").font(.system(size: 11, weight: .bold))
                                        Spacer()
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .frame(width: 140)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(8)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                    .offset(x: -12, y: -28)
                                    .rotationEffect(.degrees(-3))
                                    
                                    // Middle (Trash)
                                    HStack(spacing: 12) {
                                        Image(systemName: "trash.fill").foregroundColor(.secondary).font(.system(size: 14))
                                        Text("Trash Emptied").font(.system(size: 11, weight: .bold))
                                        Spacer()
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .frame(width: 140)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(8)
                                    .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                                    
                                    // Front (Date)
                                    HStack(spacing: 12) {
                                        Image(systemName: "calendar.badge.clock").foregroundColor(.red).font(.system(size: 14))
                                        Text("Wed, 24 Sep").font(.system(size: 11, weight: .bold))
                                        Spacer()
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .frame(width: 140)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(8)
                                    .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
                                    .offset(x: 12, y: 28)
                                    .rotationEffect(.degrees(3))
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "hand.tap.fill",
                            title: "Quick Action Buttons",
                            description: "Perform immediate actions directly from overlays. Instantly restore deleted files, empty the trash, or revert keyboard language without expanding.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.05))
                                
                                UniversalOverlayView(
                                    isPreview: true,
                                    forcedStyle: "default",
                                    isExpanded: .constant(false),
                                    showProgressBar: false,
                                    barColor: .indigo,
                                    customWidth: 200,
                                    customCornerRadius: 28,
                                    isExpandable: false,
                                    baseContent: {
                                        HStack(alignment: .center, spacing: 14) {
                                            Image(systemName: "moon.fill")
                                                .font(.system(size: 18, weight: .medium))
                                                .foregroundColor(.indigo)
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
                                            
                                            // Quick Action Button
                                            ZStack {
                                                Circle().fill(Color.secondary.opacity(0.15)).frame(width: 32, height: 32)
                                                Image(systemName: "arrow.uturn.backward").foregroundColor(.secondary).font(.system(size: 14, weight: .bold))
                                            }
                                        }
                                        .padding(.leading, 20)
                                        .padding(.trailing, 18)
                                    },
                                    expandedContent: {
                                        EmptyView()
                                    }
                                )
                                .scaleEffect(0.90)
                                .mask(
                                    LinearGradient(gradient: Gradient(stops: [
                                        .init(color: .clear, location: 0.0),
                                        .init(color: .clear, location: 0.35),
                                        .init(color: .black, location: 0.7),
                                        .init(color: .black, location: 1.0)
                                    ]), startPoint: .leading, endPoint: .trailing)
                                )
                                .offset(x: -40)
                            }
                        )
                        
                        ChangelogCard(
                            icon: "wifi",
                            title: "Wi-Fi Speedtest",
                            description: "The Wi-Fi overlay has been upgraded. You can now run a built-in speedtest directly from the expanded view to check your connection.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.05))
                                
                                VStack(spacing: 8) {
                                    // Header
                                    HStack(alignment: .lastTextBaseline) {
                                        Text("Speed Test Complete")
                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 10))
                                            .foregroundColor(.blue)
                                    }
                                    .padding(.horizontal, 4)
                                    
                                    // Stats box
                                    HStack(spacing: 4) {
                                        // Download
                                        VStack(alignment: .center, spacing: 2) {
                                            Text("Download").font(.system(size: 8, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                            Text("350.5").font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundColor(.primary)
                                            Text("Mbps").font(.system(size: 7, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                        }
                                        .frame(maxWidth: .infinity)
                                        
                                        Divider().frame(height: 16)
                                        
                                        // Upload
                                        VStack(alignment: .center, spacing: 2) {
                                            Text("Upload").font(.system(size: 8, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                            Text("120.2").font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundColor(.primary)
                                            Text("Mbps").font(.system(size: 7, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                        }
                                        .frame(maxWidth: .infinity)
                                        
                                        Divider().frame(height: 16)
                                        
                                        // Ping
                                        VStack(alignment: .center, spacing: 2) {
                                            Text("Ping").font(.system(size: 8, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                            Text("12").font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundColor(.primary)
                                            Text("ms").font(.system(size: 7, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 4)
                                    .background(Color.primary.opacity(0.05))
                                    .cornerRadius(6)
                                }
                                .padding(12)
                                .frame(width: 220)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(10)
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                            }
                        )
                        
                        ChangelogCard(
                            icon: "arrow.uturn.backward",
                            title: "Show Last Overlay",
                            description: "Quickly recall your most recent overlay. This new action is available directly from the Menu Bar or can be triggered via a custom keyboard shortcut.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.indigo.opacity(0.05))
                                
                                // Background (previous) overlay, faded out
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(NSColor.controlBackgroundColor))
                                    .frame(width: 80, height: 50)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.indigo.opacity(0.2), lineWidth: 1)
                                    )
                                    .opacity(0.5)
                                    .scaleEffect(0.85)
                                    .offset(y: -15)
                                    
                                // Foreground (recalled) overlay
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(NSColor.controlBackgroundColor))
                                    .frame(width: 90, height: 60)
                                    .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                                    .overlay(
                                        VStack(spacing: 8) {
                                            Image(systemName: "arrow.uturn.backward")
                                                .font(.system(size: 22, weight: .semibold))
                                                .foregroundColor(.indigo)
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(Color.indigo.opacity(0.4))
                                                .frame(width: 30, height: 4)
                                        }
                                    )
                                    .offset(y: 5)
                            }
                        )
                        
                        ChangelogCard(
                            icon: "bolt.fill",
                            title: "Performance & Fixes",
                            description: "Implemented massive visual refinements, UI logic and performance optimizations, and various bug and crash fixes for a smoother experience.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Color.yellow.opacity(0.05))
                                
                                ZStack(alignment: .bottomTrailing) {
                                    // Window mock
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 100, height: 60)
                                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                        .overlay(
                                            VStack(alignment: .leading, spacing: 6) {
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 60, height: 4)
                                                RoundedRectangle(cornerRadius: 2).fill(Color.yellow.opacity(0.4)).frame(width: 45, height: 4)
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 35, height: 4)
                                            }.padding(12), alignment: .topLeading
                                        )
                                        
                                    // Lightning badge on the corner
                                    ZStack {
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 22, height: 22)
                                            .shadow(color: .black.opacity(0.15), radius: 3, y: 1)
                                        
                                        Image(systemName: "bolt.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundColor(.yellow)
                                    }
                                    .offset(x: 8, y: 8)
                                }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Divider()
                    .padding(.vertical, 32)
                
                // Version 1.1.0 Area
                VStack(alignment: .leading, spacing: 16) {
                    Text("VisorPro 1.1.0")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("New Focus overlay, Free & Premium tiers, Polar license manager, and stability fixes.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .padding(.bottom, 8)
                    
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 32) {
                        
                        ChangelogCard(
                            icon: "signature",
                            title: "Signature & Keychain",
                            description: "Fixed a critical bug related to app signing and the keychain, significantly improving overall app stability and reliability.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.blue.opacity(0.05))
                                
                                // Centered Window Mock
                                ZStack(alignment: .bottomTrailing) {
                                    VStack(spacing: 0) {
                                        HStack(spacing: 4) {
                                            Circle().fill(Color.red.opacity(0.5)).frame(width: 6, height: 6)
                                            Circle().fill(Color.yellow.opacity(0.5)).frame(width: 6, height: 6)
                                            Circle().fill(Color.green.opacity(0.5)).frame(width: 6, height: 6)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(Color.secondary.opacity(0.1))
                                        
                                        VStack(alignment: .leading, spacing: 6) {
                                            RoundedRectangle(cornerRadius: 2).fill(Color.blue.opacity(0.3)).frame(width: 80, height: 4)
                                            RoundedRectangle(cornerRadius: 2).fill(Color.blue.opacity(0.2)).frame(width: 50, height: 4)
                                            Spacer()
                                        }
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .frame(width: 120, height: 70)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(8)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                    
                                    // Shield exactly on the bottom-right corner of the window
                                    Image(systemName: "checkmark.shield.fill")
                                        .font(.system(size: 24))
                                        .foregroundColor(.blue)
                                        .background(Circle().fill(Color(NSColor.windowBackgroundColor)).frame(width: 20, height: 20))
                                        .shadow(color: .black.opacity(0.15), radius: 3, y: 1)
                                        .offset(x: 8, y: 8)
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "moon.stars.fill",
                            title: "The Focus Overlay",
                            description: "A completely new addition! Isolate your workflow, dim distractions, and stay perfectly in the zone with the new Focus mode.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.indigo.opacity(0.05))
                                
                                UniversalOverlayView(
                                    isPreview: true,
                                    forcedStyle: "default",
                                    isExpanded: .constant(false),
                                    showProgressBar: false,
                                    barColor: .indigo,
                                    customWidth: 170,
                                    customCornerRadius: 28,
                                    isExpandable: false,
                                    baseContent: {
                                        HStack(alignment: .center, spacing: 14) {
                                            Image(systemName: "moon.fill")
                                                .font(.system(size: 18, weight: .medium))
                                                .foregroundColor(.indigo)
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
                            icon: "square.split.2x1",
                            title: "Free vs Premium",
                            description: "Features are now divided into Free and Premium tiers.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green.opacity(0.05))
                                
                                // Abstract List Layout
                                VStack(spacing: 10) {
                                    HStack(spacing: 12) {
                                        Image(systemName: "cube.box")
                                            .foregroundColor(.secondary.opacity(0.6))
                                            .font(.system(size: 16))
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.secondary.opacity(0.3))
                                            .frame(width: 60, height: 6)
                                        Spacer()
                                    }
                                    
                                    Divider().frame(width: 110)
                                    
                                    HStack(spacing: 12) {
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundColor(.green)
                                            .font(.system(size: 16))
                                        VStack(alignment: .leading, spacing: 5) {
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(Color.green.opacity(0.5))
                                                .frame(width: 80, height: 6)
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(Color.green.opacity(0.3))
                                                .frame(width: 40, height: 4)
                                        }
                                        Spacer()
                                    }
                                }
                                .padding(.horizontal, 30)
                            }
                        )
                        
                        ChangelogCard(
                            icon: "key.fill",
                            title: "Polar License Manager",
                            description: "We've fully replaced Keychain with a robust license manager via the Polar platform.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.teal.opacity(0.05))
                                
                                // Overlapping abstract cards
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.teal.opacity(0.2))
                                        .frame(width: 90, height: 60)
                                        .rotationEffect(.degrees(-8))
                                        .offset(x: -10, y: 5)
                                    
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 90, height: 60)
                                        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10).stroke(Color.teal.opacity(0.3), lineWidth: 1)
                                        )
                                    
                                    VStack(spacing: 8) {
                                        Image(systemName: "key.fill")
                                            .foregroundColor(.teal)
                                            .font(.system(size: 18))
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color.teal.opacity(0.5))
                                            .frame(width: 40, height: 4)
                                    }
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "xmark.circle",
                            title: "Smart Close Buttons",
                            description: "You can now quickly close any active overlay. Just hover your cursor over it and a close button will intuitively appear.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.pink.opacity(0.05))
                                
                                ZStack(alignment: .topLeading) {
                                    // Abstract Overlay Mock
                                    VStack(alignment: .leading, spacing: 6) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color.pink.opacity(0.3))
                                            .frame(width: 40, height: 4)
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color.pink.opacity(0.2))
                                            .frame(width: 60, height: 4)
                                    }
                                    .padding(12)
                                    .frame(width: 100, height: 60, alignment: .leading)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(12)
                                    .shadow(color: .black.opacity(0.1), radius: 3, y: 2)
                                    
                                    // Hover X button overlapping the corner
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.pink)
                                        .font(.system(size: 18))
                                        .background(Circle().fill(Color(NSColor.windowBackgroundColor)).frame(width: 16, height: 16))
                                        .offset(x: -6, y: -6)
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "paintpalette.fill",
                            title: "Color System",
                            description: "Personalize your overlays with our new color system. Choose from enhanced presets to match your style.",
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
                        
                        ChangelogCard(
                            icon: "doc.on.clipboard.fill",
                            title: "Clipboard History UI",
                            description: "We've added a refined interface for managing your clipboard history, making it easier to access and use your recent clips.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.blue.opacity(0.05))
                                
                                ZStack {
                                    // Background item
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 80, height: 40)
                                        .rotationEffect(.degrees(-8))
                                        .offset(x: -10, y: 15)
                                        .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                        .overlay(
                                            HStack {
                                                Image(systemName: "photo").foregroundColor(.purple.opacity(0.5)).font(.system(size: 14))
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 30, height: 4)
                                            }.padding(.horizontal, 10), alignment: .leading
                                        )
                                        
                                    // Middle item
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 80, height: 40)
                                        .rotationEffect(.degrees(4))
                                        .offset(x: 15, y: -5)
                                        .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                        .overlay(
                                            HStack {
                                                Image(systemName: "link").foregroundColor(.blue.opacity(0.5)).font(.system(size: 14))
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 40, height: 4)
                                            }.padding(.horizontal, 10), alignment: .leading
                                        )
                                        
                                    // Front item
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 90, height: 45)
                                        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                                        .overlay(
                                            HStack {
                                                Image(systemName: "text.alignleft").foregroundColor(.orange.opacity(0.8)).font(.system(size: 14))
                                                VStack(alignment: .leading, spacing: 4) {
                                                    RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.6)).frame(width: 45, height: 4)
                                                    RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.3)).frame(width: 30, height: 4)
                                                }
                                            }.padding(.horizontal, 12), alignment: .leading
                                        )
                                }
                            }
                        )
                        
                        ChangelogCard(
                            icon: "ladybug.fill",
                            title: "Bug Fixes & Optimizations",
                            description: "Resolved background Wi-Fi crashes, fixed headphone audio balance shifts, addressed overlay artifacts, and heavily optimized the app for a smoother experience.",
                            preview: ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green.opacity(0.05))
                                
                                ZStack {
                                    // Background abstract code
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                        .frame(width: 80, height: 60)
                                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                        .overlay(
                                            VStack(alignment: .leading, spacing: 6) {
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 50, height: 4)
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 30, height: 4)
                                                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.2)).frame(width: 40, height: 4)
                                            }.padding(12), alignment: .topLeading
                                        )
                                        .rotationEffect(.degrees(-8))
                                        .offset(x: -10, y: 5)
                                        
                                    // Floating magnifying glass focusing on the code
                                    ZStack {
                                        Image(systemName: "magnifyingglass")
                                            .font(.system(size: 48, weight: .thin))
                                            .foregroundColor(.primary.opacity(0.7))
                                            
                                        // The checkmark and glow grouped to center inside the lens
                                        ZStack {
                                            Circle()
                                                .fill(Color.green.opacity(0.15)) // The glass lens glow
                                                .frame(width: 32, height: 32)
                                                .blur(radius: 4)
                                                
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.green)
                                        }
                                        .offset(x: -5, y: -5) // Adjusted centering over the magnifying glass lens
                                    }
                                    .shadow(color: .black.opacity(0.15), radius: 5, y: 4)
                                    .offset(x: 5, y: -5)
                                }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
            }
            .padding(32)
        }
        .environment(\.overlayForcedStyle, "default")
        .environment(\.overlayForcedMinimal, false)
        .environment(\.disableOverlayPreviewInteraction, true)
    }
}

// MARK: - Components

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
