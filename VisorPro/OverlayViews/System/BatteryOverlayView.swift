import SwiftUI

struct BatteryOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("batteryFillCenter") private var batteryFillCenter: Bool = false
    @AppStorage("batteryAllowExpansion") private var batteryAllowExpansion: Bool = true
    @State private var animatedBatteryProgress: CGFloat = 0.0
    @State private var isExpanded: Bool = false
    @State private var hasFinishedChargeAnimation: Bool = false
    
    var isWarningMode: Bool = false
    var isPreview: Bool = false
    var previewType: String = "plugged"
    
    private var actualPercentage: Int {
        if isPreview {
            if previewType == "full" { return 100 }
            if previewType == "low20" { return 20 }
            if previewType == "low10" { return 10 }
            return 82
        }
        return overlayState.currentBatteryPercentage
    }
    
    private var actualIsPluggedIn: Bool {
        if isPreview {
            if previewType == "unplugged" || previewType.hasPrefix("low") { return false }
            return true
        }
        if overlayState.batteryOverlayMode == .charging { return true }
        if overlayState.batteryOverlayMode == .unplugged { return false }
        return overlayState.isPluggedIn
    }
    
    private var effectiveWarningMode: Bool {
        if isPreview { return isWarningMode }
        return overlayState.batteryOverlayMode == .warning
    }
    
    private var isLowBattery: Bool {
        actualPercentage <= 20
    }
    
    private var isFullyCharged: Bool {
        if isPreview { return previewType == "full" }
        return actualPercentage == 100 || (actualIsPluggedIn && overlayState.isEffectivelyFullyCharged)
    }
    
    private var batteryColor: Color {
        if mediaKeyManager.overlayColorMode == "preset_monochrome" {
            return OverlayColorManager.shared.parseColor("White/Black")
        }
        return Color.batteryLevelColor(for: actualPercentage)
    }
    
    private var iconName: String {
        if isFullyCharged {
            return "battery.100"
        }
        if actualIsPluggedIn {
            return "bolt.fill"
        }
        if actualPercentage <= 10 {
            return "battery.0"
        } else if actualPercentage <= 25 {
            return "battery.25"
        } else if actualPercentage <= 50 {
            return "battery.50"
        } else if actualPercentage <= 75 {
            return "battery.75"
        } else {
            return "battery.100"
        }
    }

    private func mockedTimeRemaining(for percentage: Int) -> String {
        if isPreview {
            if previewType == "full" { return "You can unplug now" }
            if previewType == "unplugged" { return "About 2h 45m remaining" }
            if previewType.hasPrefix("low") { return "About 25m remaining" }
            return "About 1h 20m to full"
        }
        return overlayState.batteryTimeRemaining
    }

    var body: some View {
        let batPos = MediaKeyManager.shared.getOverlayPosition(for: "batteryOverlayPosition")
        let isFullyCharged = actualPercentage == 100 || (actualIsPluggedIn && overlayState.isEffectivelyFullyCharged && !isPreview)
        let systemTitle: String = {
            if effectiveWarningMode {
                return isLowBattery ? "Low Battery" : "Battery Alert"
            }
            return isLowBattery ? "Low Battery" : "Battery"
        }()
        let systemSub: String = {
            if isFullyCharged { return "Fully Charged" }
            if effectiveWarningMode { return "\(actualPercentage)%" }
            return actualIsPluggedIn ? "Charging" : "Unplugged"
        }()
        
        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            progress: animatedBatteryProgress,
            barColor: batteryColor,
            fillCenter: batteryFillCenter,
            isMuted: !actualIsPluggedIn && !effectiveWarningMode,
            isWarningMode: effectiveWarningMode,
            customWidth: (MediaKeyManager.shared.effectiveOverlayStyle == "system") ? 200 : 260,
            customHeight: isFullyCharged ? 56 : 72,
            supportDragGesture: false,
            isExpandable: batteryAllowExpansion,
            expandUpwards: batPos.hasPrefix("bottom"),
            keepAliveId: "battery",
            disableTimeoutMode: true,
            minimalText: isFullyCharged ? "100%" : "\(actualPercentage)%",
            minimalIcon: iconName,
            systemTitle: systemTitle,
            systemSubtitle: systemSub,
            systemRightRingValue: actualPercentage,
            systemRightRingProgress: Double(actualPercentage) / 100.0,
            systemRightRingColor: batteryColor,
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: iconName)
                        .font(.system(size: overlaySizeMode == .big ? 21 : 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: overlaySizeMode == .big ? 30 : 26, height: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        if isFullyCharged {
                            Text("Fully Charged")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                            if hasFinishedChargeAnimation {
                                MarqueeText(text: actualPercentage == 100 ? "You can unplug now" : "Charge limit \(overlayState.chargeLimit)%", font: .system(size: overlaySizeMode == .big ? 14 : 13, weight: .bold, design: .rounded), foregroundColor: .primary)
                            } else {
                                AnimatablePercentageText(progress: animatedBatteryProgress, isTopTitle: false, color: .primary, isPluggedIn: true)
                            }
                        } else {
                            Text(effectiveWarningMode ? (isLowBattery ? "Low Battery" : "Battery Alert") : (isLowBattery ? "Low Battery" : (actualIsPluggedIn ? "Charging" : "Unplugged")))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                            AnimatablePercentageText(progress: animatedBatteryProgress, isTopTitle: false, color: .primary, isPluggedIn: actualIsPluggedIn)
                            MarqueeText(text: mockedTimeRemaining(for: actualPercentage), font: .system(size: 11, weight: .medium, design: .rounded), foregroundColor: .secondary)
                        }
                    }
                    Spacer(minLength: 8)

                    if overlaySizeMode == .big {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text((effectiveWarningMode || !actualIsPluggedIn) ? overlayState.batteryCondition : overlayState.batteryPowerDraw)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Text("\(overlayState.batteryHealthPercentage)% Health")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.leading, 23)
                .padding(.trailing, 23)
                .frame(maxWidth: .infinity, alignment: .leading)
            },
            expandedContent: {
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        VStack(alignment: .center, spacing: 4) {
                            Text((effectiveWarningMode || !actualIsPluggedIn) ? "Condition" : "Power")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text((effectiveWarningMode || !actualIsPluggedIn) ? overlayState.batteryCondition : overlayState.batteryPowerDraw)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        
                        Divider()
                            .frame(height: 24)
                        
                        VStack(alignment: .center, spacing: 4) {
                            Text("Capacity")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text("\(overlayState.batteryHealthPercentage)%")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        
                        Divider()
                            .frame(height: 24)
                        
                        VStack(alignment: .center, spacing: 4) {
                            Text("Cycles")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text("\(overlayState.batteryCycleCount)")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    

                    let consumers: [(name: String, power: String, icon: NSImage?)] = isPreview ? [
                        (name: "Final Cut Pro", power: "45.2", icon: NSImage(named: "PreviewFinalCut")),
                        (name: "Xcode", power: "32.5", icon: NSImage(named: "PreviewXcode")),
                        (name: "WindowServer", power: "18.1", icon: NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil))
                    ] : overlayState.topBatteryConsumers

                    if (effectiveWarningMode || isPreview) && !consumers.isEmpty {
                        Divider()
                            .padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("High Energy Usage")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                            
                            ForEach(Array(consumers.enumerated()), id: \.offset) { i, consumer in
                                HStack {
                                    HStack(spacing: 8) {
                                        if let nsImage = consumer.icon {
                                            Image(nsImage: nsImage)
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 14, height: 14)
                                        } else {
                                            Image(systemName: "cpu")
                                                .font(.system(size: 12))
                                                .foregroundColor(.secondary)
                                                .frame(width: 14, height: 14)
                                        }
                                        
                                        Text(consumer.name)
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundColor(.primary)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                    }
                                    Spacer()
                                    Text("\(consumer.power)%")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(.secondary)
                                        .fixedSize()
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    
                    Button(action: {
                        if !isPreview {
                            mediaKeyManager.openBatterySettings()
                        }
                    }) {
                        Text("Open Battery Settings")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.primary.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 20)
                    .pointingHandCursor()
                    
                }
            }
        )
        .onAppear {
            runAnimation()
        }
        .onChange(of: previewType) { _, _ in
            runAnimation()
        }
        .onChange(of: actualPercentage) { _, newValue in
            withAnimation(.easeInOut(duration: 0.8)) {
                animatedBatteryProgress = CGFloat(newValue) / 100.0
            }
        }
    }
    
    private func runAnimation() {
        let targetProgress = CGFloat(actualPercentage) / 100.0
        animatedBatteryProgress = effectiveWarningMode ? 1.0 : 0.0
        hasFinishedChargeAnimation = false
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let distance = effectiveWarningMode ? (1.0 - targetProgress) : targetProgress
            let actualDuration = effectiveWarningMode ? 1.2 : (1.5 * Double(distance))
            
            let animation: Animation
            if effectiveWarningMode {
                animation = Animation.easeOut(duration: actualDuration)
            } else {
                animation = Animation.timingCurve(0.4, 0.0, 0.2, 1.0, duration: actualDuration)
            }
            
            withAnimation(animation) {
                animatedBatteryProgress = targetProgress
            }
            
            if isFullyCharged {
                DispatchQueue.main.asyncAfter(deadline: .now() + actualDuration + 0.1) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        hasFinishedChargeAnimation = true
                    }
                }
            }
        }
    }
}
