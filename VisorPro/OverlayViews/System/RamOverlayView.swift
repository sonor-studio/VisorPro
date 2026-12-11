import SwiftUI

struct RamOverlayView: View {
    @State private var isExpanded: Bool = false
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("ramAllowExpansion") private var ramAllowExpansion: Bool = true
    @ObservedObject var metrics = SystemMetricsRelay.shared
    var isPreview: Bool = false
    
    var body: some View {
        let ramOverlayPosition = MediaKeyManager.shared.getOverlayPosition(for: "ramOverlayPosition")
        let percent = isPreview ? 95.0 : metrics.ramUsagePercent
        let used = isPreview ? 15.2 : metrics.usedRamGB
        let total = isPreview ? 16.0 : metrics.totalRamGB
        let history = isPreview ? [62.0, 65.0, 68.0, 72.0, 70.0, 75.0, 78.0, 82.0, 80.0, 85.0, 88.0, 91.0, 89.0, 93.0, 95.0, 95.0] : metrics.ramUsageHistory
        let getIcon = { (name: String) -> NSImage? in
            if let path = NSWorkspace.shared.perform(NSSelectorFromString("fullPathForApplication:"), with: name)?.takeUnretainedValue() as? String {
                return NSWorkspace.shared.icon(forFile: path)
            }
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: name) {
                return NSWorkspace.shared.icon(forFile: url.path)
            }
            return nil
        }
        let processes: [(name: String, ramGB: Double, icon: NSImage?)] = isPreview ? [
            ("DaVinci Resolve", 2.5, NSImage(named: "PreviewResolve")),
            ("Adobe Photoshop", 1.8, NSImage(named: "PreviewPhotoshop")),
            ("Safari", 0.9, getIcon("com.apple.Safari")),
            ("Microsoft Word", 0.5, NSImage(named: "PreviewWord")),
            ("Terminal", 0.2, getIcon("com.apple.Terminal"))
        ] : metrics.ramTopProcesses
        
        let themeColor = OverlayColorManager.shared.getOverlayColor(for: "colorOnHighRam", defaultColor: .red)
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            progress: percent / 100.0,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.ramEventId,
            barColor: OverlayColorManager.shared.getOverlayColor(for: "colorOnHighRam", defaultColor: .red),
            fillCenter: false,
            isMuted: false,
            customWidth: (mediaKeyManager.effectiveOverlayStyle == "system") ? 216 : 260,
            supportDragGesture: false,
            onSimpleTap: {
                if !isPreview {
                    mediaKeyManager.keepAlive(for: "ram", isHovering: true)
                }
            },
            isExpandable: ramAllowExpansion,
            expandUpwards: ramOverlayPosition.hasPrefix("bottom"),
            keepAliveId: "ram",
            minimalText: "\(Int(percent))% RAM",
            minimalIcon: "memorychip",
            systemTitle: percent >= 80.0 ? "High RAM Usage" : "Memory Usage",
            systemSubtitle: "\(Int(percent))% Used (\(String(format: "%.1f", used)) GB)",
            systemRightRingValue: Int(round(percent)),
            systemRightRingProgress: percent / 100.0,
            systemRightRingColor: themeColor,
            baseContent: {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "memorychip")
                        .font(.system(size: overlaySizeMode == .big ? 21 : 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                        .padding(.leading, 16 + 4 + 3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("RAM Usage")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                        
                        HStack(alignment: .bottom, spacing: 4) {
                            Text(String(format: "%.1f", used))
                                .font(.system(size: overlaySizeMode == .big ? 15 : 14, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                            Text(String(format: "/ %.1f GB", total))
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .padding(.bottom, 1)
                            if overlaySizeMode != .big {
                                Text(String(format: "(%.0f%%)", percent))
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .padding(.bottom, 1)
                            }
                        }
                    }
                    Spacer(minLength: 8)

                    if overlaySizeMode == .big, let top = processes.first {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Top App (\(String(format: "%.1f", top.ramGB)) GB)")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            MarqueeText(
                                text: top.name,
                                font: .system(size: 12, weight: .semibold, design: .rounded),
                                foregroundColor: .primary,
                                alignment: .trailing
                            )
                            .frame(height: 15)
                        }
                        .frame(maxWidth: 135, alignment: .trailing)
                        .padding(.trailing, 23)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            },
            expandedContent: {
                VStack(spacing: 8) {
                    // RAM usage history chart
                    RamChartView(history: history, color: themeColor, unit: "%", timeLabel: "-1m")
                        .frame(height: 55)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 4)
                        
                    Divider()
                        .padding(.horizontal, 16)
                        .opacity(0.5)
                        
                    ForEach(Array(processes.enumerated()), id: \.offset) { index, process in
                        HStack {
                            if let icon = process.2 {
                                Image(nsImage: icon)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 14, height: 14)
                            }
                            Text(process.0)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer()
                            Text(String(format: "%.2f GB", process.1))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        )
    }
}
