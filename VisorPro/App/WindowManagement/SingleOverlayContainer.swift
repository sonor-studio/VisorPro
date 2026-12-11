import SwiftUI

struct SingleOverlayContainer: View {
    let overlay: VisorProWindowManager.ActiveOverlay
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var stateRelay: OverlayStateRelay
    @State private var appearScaleX: CGFloat
    @State private var appearScaleY: CGFloat
    @State private var appearBlur: CGFloat
    @State private var appearOffset: CGFloat
    @State private var appearAngle: Double
    @State private var appearOpacity: Double
    @State private var appearCornerRadius: CGFloat
    @AppStorage("overlayAnimationType") private var animType: String = "fluid_bounce"
    @AppStorage("overlaySizeMode") private var storedSizeMode: String = ""
    @AppStorage("enableMinimalMode") private var enableMinimalMode: Bool = false

    private var effectiveSizeMode: OverlaySizeMode {
        let raw: OverlaySizeMode = !storedSizeMode.isEmpty
            ? (OverlaySizeMode(rawValue: storedSizeMode) ?? .normal)
            : (enableMinimalMode ? .mini : .normal)
        return OverlaySizeMode.effectiveMode(for: mediaKeyManager.effectiveOverlayStyle, mode: raw)
    }

    private var targetCornerRadius: CGFloat {
        if mediaKeyManager.effectiveOverlayStyle == "system" {
            return 32.0
        } else if mediaKeyManager.effectiveOverlayStyle == "classic" {
            return 18.0
        }
        let baseRadius: CGFloat = mediaKeyManager.effectiveOverlayStyle == "capsule" ? (56.0 / 2.0) : (52.0 / 2.0)
        return baseRadius * CGFloat(mediaKeyManager.cornerRoundingMultiplier)
    }

    init(overlay: VisorProWindowManager.ActiveOverlay) {
        self.overlay = overlay

        let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
        let settings = MediaKeyManager.shared.airPodsSettings()
        let isCard = (overlay.type == .airpodsGroupBattery && isSysOrClassic && settings.caseOpenStyle == "iosCard")

        if isCard {
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 1.0)
            _appearCornerRadius = State(initialValue: 38.0)
            return
        }

        let anim = UserDefaults.standard.string(forKey: "overlayAnimationType") ?? "fluid_bounce"
        let currentPos = MediaKeyManager.shared.getOverlayPosition(for: VisorProWindowManager.positionKey(for: overlay.id))
        let isTop = currentPos.hasPrefix("top") || (MediaKeyManager.shared.effectiveOverlayStyle == "system")
        let isSystemPillEntry = (MediaKeyManager.shared.effectiveOverlayStyle == "system") && !(overlay.type == .airpodsGroupBattery && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
        let topSlideOffset: CGFloat = isSystemPillEntry ? -8.0 : -20.0
        let topBounceOffset: CGFloat = isSystemPillEntry ? -8.0 : -24.0

        switch anim {
        case "system":
            _appearScaleX = State(initialValue: 0.90)
            _appearScaleY = State(initialValue: 0.90)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "fluid_drop":
            _appearScaleX = State(initialValue: 0.0846)
            _appearScaleY = State(initialValue: 0.4231)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? topBounceOffset : 24.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "scale":
            _appearScaleX = State(initialValue: 0.6)
            _appearScaleY = State(initialValue: 0.6)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "fluid_bounce":
            _appearScaleX = State(initialValue: 0.3)
            _appearScaleY = State(initialValue: 0.3)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? topSlideOffset : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "ripple":
            _appearScaleX = State(initialValue: 0.08)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "flip":
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: -50.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "unfold":
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 0.03)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: 0.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        case "pop":
            _appearScaleX = State(initialValue: 0.75)
            _appearScaleY = State(initialValue: 0.35)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? topSlideOffset : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        default:
            _appearScaleX = State(initialValue: 1.0)
            _appearScaleY = State(initialValue: 1.0)
            _appearBlur = State(initialValue: 0.0)
            _appearOffset = State(initialValue: isTop ? topSlideOffset : 20.0)
            _appearAngle = State(initialValue: 0.0)
            _appearOpacity = State(initialValue: 0.0)
            _appearCornerRadius = State(initialValue: 26.0)
        }
    }

    var body: some View {
        let currentPos = MediaKeyManager.shared.getOverlayPosition(for: VisorProWindowManager.positionKey(for: overlay.id))
        let isAirPodsIOSCard: Bool = {
            guard overlay.type == .airpodsGroupBattery else { return false }
            let isSysOrClassic = (mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.effectiveOverlayStyle == "classic")
            guard isSysOrClassic else { return false }
            let settings = MediaKeyManager.shared.airPodsSettings()
            return settings.caseOpenStyle == "iosCard"
        }()
        let isSystemPill = (mediaKeyManager.effectiveOverlayStyle == "system") && !isAirPodsIOSCard
        let isClassicStyle = (mediaKeyManager.effectiveOverlayStyle == "classic") && !isAirPodsIOSCard
        let isTop = isSystemPill || (!isClassicStyle && currentPos.hasPrefix("top"))
        let isBottom = isClassicStyle || currentPos.hasPrefix("bottom")
        let positionAnchor: UnitPoint = isTop ? .top : (isBottom ? .bottom : .center)
        let rotationAnchor: UnitPoint = (animType == "flip") ? .top : positionAnchor
        let scaleAnchor: UnitPoint = (animType == "unfold") ? .top : positionAnchor

        let isSlider = (overlay.type == .volume || overlay.type == .brightness || overlay.type == .keyboardBrightness)
        let isSystemStyle = (mediaKeyManager.effectiveOverlayStyle == "system")

        ZStack(alignment: isTop ? .top : (isBottom ? .bottom : .center)) {
            overlayView(for: overlay)
                .environment(\.overlaySizeMode, effectiveSizeMode)
                .applyTheme((isSystemStyle && isSlider) ? "dark" : mediaKeyManager.overlayTheme)
                .swipeToDismiss(overlayId: overlay.id, isTopPosition: isTop)
                .threeFingerClickToDismiss(overlayId: overlay.id)
                .activeMaterialAppearanceIfAvailable()
                .environment(\.controlActiveState, .key)
                .rotation3DEffect(
                    .degrees(appearAngle),
                    axis: (x: 1, y: 0, z: 0),
                    anchor: rotationAnchor,
                    perspective: 0.08
                )
                .scaleEffect(x: appearScaleX, y: appearScaleY, anchor: scaleAnchor)
                .modifier(OptionalBlurModifier(radius: appearBlur))
                .offset(y: appearOffset)
                .opacity(appearOpacity)
        }
        .padding(
            isSystemPill
            ? EdgeInsets(
                top: VisorProWindowManager.systemTopPadding,
                leading: VisorProWindowManager.systemSidePadding,
                bottom: VisorProWindowManager.systemBottomPadding,
                trailing: VisorProWindowManager.systemSidePadding
            )
            : EdgeInsets(top: VisorProWindowManager.panelPadding, leading: VisorProWindowManager.panelPadding, bottom: VisorProWindowManager.panelPadding, trailing: VisorProWindowManager.panelPadding)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isTop ? .top : (isBottom ? .bottom : .center))
        .onAppear {
            let isSysOrClassic = (MediaKeyManager.shared.effectiveOverlayStyle == "system" || MediaKeyManager.shared.effectiveOverlayStyle == "classic")
            let settings = MediaKeyManager.shared.airPodsSettings()
            if overlay.type == .airpodsGroupBattery && isSysOrClassic && settings.caseOpenStyle == "iosCard" {
                return
            }

            DispatchQueue.main.async {
                switch animType {
                case "system":
                    withAnimation(.easeOut(duration: 0.22)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOpacity = 1.0
                        appearBlur = 0.0
                        appearOffset = 0.0
                    }
                case "scale":
                    withAnimation(.easeOut(duration: 0.15)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.interpolatingSpring(stiffness: 300, damping: 20)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearBlur = 0.0
                    }
                case "fluid_bounce":
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOffset = 0.0
                        appearOpacity = 1.0
                    }
                case "fluid_drop":
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                        appearOffset = 0.0
                        appearOpacity = 1.0
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearBlur = 0.0
                        appearCornerRadius = targetCornerRadius
                    }
                case "ripple":
                    withAnimation(.easeOut(duration: 0.12)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.60)) {
                        appearScaleX = 1.0
                        appearBlur = 0.0
                    }
                case "flip":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                        appearAngle = 0.0
                        appearBlur = 0.0
                    }
                case "unfold":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) {
                        appearScaleY = 1.0
                        appearBlur = 0.0
                    }
                case "pop":
                    withAnimation(.easeOut(duration: 0.10)) {
                        appearOpacity = 1.0
                    }
                    withAnimation(.spring(response: 0.40, dampingFraction: 0.55)) {
                        appearScaleX = 1.0
                        appearScaleY = 1.0
                        appearOffset = 0.0
                        appearBlur = 0.0
                    }
                default:
                    withAnimation(.easeOut(duration: 0.20)) {
                        appearOffset = 0.0
                        appearOpacity = 1.0
                    }
                }
            }
        }
        .onChange(of: stateRelay.closingPanels.contains(overlay.id)) { oldValue, isClosing in
            let currentPos = MediaKeyManager.shared.getOverlayPosition(for: VisorProWindowManager.positionKey(for: overlay.id))
            let isTop = currentPos.hasPrefix("top") || (mediaKeyManager.effectiveOverlayStyle == "system")
            let isSysPillExit = (mediaKeyManager.effectiveOverlayStyle == "system") && !(overlay.type == .airpodsGroupBattery && MediaKeyManager.shared.airPodsSettings().caseOpenStyle == "iosCard")
            let topExitSlide: CGFloat = isSysPillExit ? -8.0 : -20.0
            let topExitBounce: CGFloat = isSysPillExit ? -8.0 : -24.0
            if isClosing {
                if animType == "system" {
                    withAnimation(.easeIn(duration: 0.16)) {
                        appearScaleX = 0.92
                        appearScaleY = 0.92
                        appearBlur = 0.0
                        appearOffset = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "scale" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.6
                        appearScaleY = 0.6
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "fluid_bounce" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.3
                        appearScaleY = 0.3
                        appearOffset = isTop ? topExitBounce : 24.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "fluid_drop" {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.75)) {
                        appearScaleX = 0.0846
                        appearScaleY = 0.4231
                        appearBlur = 0.0
                        appearCornerRadius = 26.0
                        appearOffset = isTop ? topExitBounce : 24.0
                        appearOpacity = 0.0
                    }
                } else if animType == "ripple" {
                    withAnimation(.easeIn(duration: 0.22)) {
                        appearScaleX = 0.08
                        appearScaleY = 1.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "flip" {
                    withAnimation(.easeIn(duration: 0.22)) {
                        appearAngle = -50.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "unfold" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 1.0
                        appearScaleY = 0.03
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else if animType == "pop" {
                    withAnimation(.easeIn(duration: 0.20)) {
                        appearScaleX = 0.75
                        appearScaleY = 0.35
                        appearOffset = isTop ? topExitSlide : 20.0
                        appearBlur = 0.0
                        appearOpacity = 0.0
                    }
                } else {
                    // Default Fade (Slide out to top with fade)
                    withAnimation(.easeIn(duration: 0.18)) {
                        appearOffset = isTop ? topExitSlide : 20.0
                        appearOpacity = 0.0
                    }
                }
            } else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    appearScaleX = 1.0
                    appearScaleY = 1.0
                    appearBlur = 0.0
                    appearAngle = 0.0
                    appearOffset = 0.0
                    appearOpacity = 1.0
                    appearCornerRadius = targetCornerRadius
                }
            }
        }
    }

    @ViewBuilder
    private func overlayView(for overlay: VisorProWindowManager.ActiveOverlay) -> some View {
        switch overlay.type {
        case .volume: VolumeOverlayView()
        case .brightness: BrightnessOverlayView()
        case .keyboardBrightness: KeyboardBrightnessOverlayView()
        case .battery: BatteryOverlayView(isWarningMode: OverlayStateRelay.shared.batteryOverlayMode == .warning)
        case .copy: CopyOverlayView()
        case .capsLock: CapsLockOverlayView()
        case .bluetooth: BluetoothOverlayView(notification: overlay.notification)
        case .airpodsMode: AirPodsModeOverlayView()
        case .language: LanguageOverlayView()
        case .media: MediaOverlayView()
        case .theme: ThemeOverlayView()
        case .focus: FocusOverlayView()
        case .mic: MicOverlayView()
        case .camera: CameraOverlayView()
        case .location: LocationOverlayView()
        case .wifi: WiFiOverlayView()
        case .date: DateOverlayView()
        case .peripheral: PeripheralOverlayView(notification: overlay.notification)
        case .display: DisplayOverlayView(notification: overlay.notification)
        case .ram: RamOverlayView()
        case .accessoryBattery: AccessoryBatteryOverlayView()
        case .airpodsGroupBattery: AirPodsGroupBatteryOverlayView()
        case .cpu: CpuTemperatureOverlayView(isPreview: false)
        case .trash: TrashOverlayView()
        case .fileDeleted: FileDeletedOverlayView()
        case .smartRouting: SmartRoutingOverlayView()
        case .survey: SurveyOverlayView()
        }
    }
}

private struct OptionalBlurModifier: ViewModifier {
    let radius: CGFloat
    func body(content: Content) -> some View {
        if radius > 0.05 {
            content.blur(radius: radius)
        } else {
            content
        }
    }
}
