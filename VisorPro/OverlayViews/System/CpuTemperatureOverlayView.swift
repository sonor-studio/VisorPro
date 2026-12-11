import SwiftUI

struct CpuTemperatureOverlayView: View {
    @State private var isExpanded: Bool = false
    
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("cpuAllowExpansion") private var cpuAllowExpansion: Bool = true
    @ObservedObject var metrics = SystemMetricsRelay.shared
    var isPreview: Bool = false
    
    var body: some View {
        let temp = isPreview ? 65.0 : metrics.cpuTemperature
        let history = isPreview ? [40.0, 45.0, 50.0, 60.0, 65.0, 70.0, 68.0, 65.0] : metrics.cpuTempHistory
        
        // Celsius
        let tempString = String(format: "%.1f°C", temp)
        
        let themeColor = OverlayColorManager.shared.getOverlayColor(for: "colorOnHighCpuTemp", defaultColor: .red)
        let chartColor: Color = themeColor
        let barColor: Color = themeColor
        let cpuPos = MediaKeyManager.shared.getOverlayPosition(for: "cpuOverlayPosition")
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            progress: temp / 100.0,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.cpuEventId,
            barColor: barColor,
            fillCenter: false,
            isMuted: false,
            customWidth: (mediaKeyManager.effectiveOverlayStyle == "system") ? 216 : 260,
            supportDragGesture: false,
            onSimpleTap: {
                if !isPreview {
                    mediaKeyManager.keepAlive(for: "cpu", isHovering: true)
                }
            },
            isExpandable: cpuAllowExpansion,
            expandUpwards: cpuPos.hasPrefix("bottom"),
            keepAliveId: "cpu",
            minimalText: tempString,
            minimalIcon: "thermometer",
            systemTitle: temp >= 75.0 ? "High Temperature" : "CPU Temperature",
            systemSubtitle: tempString,
            systemRightRingValue: Int(round(temp)),
            systemRightRingProgress: temp / 100.0,
            systemRightRingColor: barColor,
            baseContent: {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "thermometer")
                        .font(.system(size: overlaySizeMode == .big ? 21 : 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                        .padding(.leading, 23)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CPU Temp")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                        
                        Text(tempString)
                            .font(.system(size: overlaySizeMode == .big ? 15 : 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.primary)
                    }
                    Spacer(minLength: 8)

                    if overlaySizeMode == .big {
                        let topProcess: (String, Double)? = isPreview
                            ? ("Final Cut Pro", 45.2)
                            : metrics.cpuTopProcesses.first.map { ($0.0, $0.1) }
                        if let top = topProcess {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Top Process (\(String(format: "%.0f%%", top.1)))")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                MarqueeText(
                                    text: top.0,
                                    font: .system(size: 12, weight: .semibold, design: .rounded),
                                    foregroundColor: .primary,
                                    alignment: .trailing
                                )
                                .frame(height: 15)
                            }
                            .frame(maxWidth: 145, alignment: .trailing)
                        }
                    }
                }
                .padding(.trailing, overlaySizeMode == .big ? 23 : 16)
            },
            expandedContent: {
                let getIcon = { (name: String) -> NSImage? in
                    if let path = NSWorkspace.shared.perform(NSSelectorFromString("fullPathForApplication:"), with: name)?.takeUnretainedValue() as? String {
                        return NSWorkspace.shared.icon(forFile: path)
                    }
                    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: name) {
                        return NSWorkspace.shared.icon(forFile: url.path)
                    }
                    return nil
                }
                let processes = isPreview ? [
                    ("Final Cut Pro", 45.2, NSImage(named: "PreviewFinalCut") ?? getIcon("com.apple.FinalCut")),
                    ("Logic Pro", 32.5, NSImage(named: "PreviewLogicPro") ?? getIcon("com.apple.logic10")),
                    ("WindowServer", 18.1, NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil)),
                    ("Xcode", 12.4, NSImage(named: "PreviewXcode") ?? getIcon("com.apple.dt.Xcode")),
                    ("kernel_task", 5.2, NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil))
                ] : metrics.cpuTopProcesses
                
                VStack(spacing: 8) {
                    RamChartView(history: history, color: chartColor, unit: "°C", timeLabel: "-1m")
                        .frame(height: 55)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 4)
                        
                    if !processes.isEmpty {
                        Divider()
                            .padding(.horizontal, 16)
                            .opacity(0.5)
                        
                        VStack(spacing: 6) {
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
                                    Text(String(format: "%.1f%%", process.1))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                }
                .padding(.bottom, 8)
            }
        )
    }
}
