import SwiftUI

// MARK: - Classic OS X HUD Bezel Overlay View
/// A pixel-exact reproduction of Apple's iconic classic OS X / macOS HUD Bezel (OSDUIHelper).
/// Specifications:
/// - Bezel: 200 × 200 pt, corner radius 18 pt, near-black at 62 % opacity over hudWindow blur.
/// - Position: Centred horizontally; bottom edge 140 pt above the display's bottom.
/// - Glyph centre: exactly 84 pt below the bezel's top.
/// - Level Bar: 16 segments, 9 pt wide, 1 pt apart, 6 pt tall, exactly 160 pt below the bezel's top on a darker track.
/// - Non-level / status bezels: No bottom bar; icon and content are placed dead-center in the 200 × 200 bezel.
struct UniversalClassicOverlayView<ExpandedContent: View>: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    
    @Binding var isExpanded: Bool
    var isPreview: Bool = false
    var icon: String? = nil
    var title: String? = nil
    var subtitle: String? = nil
    var tertiaryText: String? = nil
    var progress: Double = 0.0
    var showProgressBar: Bool = false
    var isTimeoutMode: Bool = false
    var barColor: Color = .blue
    var isMuted: Bool = false
    var isWarning: Bool = false
    var customWidth: CGFloat = 200
    var customHeight: CGFloat = 200
    var customCornerRadius: CGFloat? = nil
    var allowCloseButton: Bool = true
    var keepAliveId: String? = nil
    var isExpandable: Bool = true
    var fixedExpandedHeight: CGFloat? = nil
    var supportDragGesture: Bool = false
    var onDrag: ((CGFloat) -> Void)? = nil
    var onLeftTap: (() -> Void)? = nil
    var onSimpleTap: (() -> Void)? = nil
    var baseContent: (() -> AnyView)? = nil
    @ViewBuilder var expandedContent: () -> ExpandedContent
    
    @State private var isHovering: Bool = false
    @State private var isCloseButtonHovered: Bool = false
    @State private var isDraggingSlider: Bool = false
    @State private var dragProgress: CGFloat? = nil
    @State private var expandedHeight: CGFloat = 0
    @State private var expandedKeepAliveTimer: Timer? = nil
    @State private var lastTapTime: CFTimeInterval = 0
    
    @AppStorage("enableCloseButton") private var enableCloseButton = true
    @AppStorage("closeButtonOnRight") private var closeButtonOnRight = false
    @AppStorage("enableBouncyExpansion") private var enableBouncyExpansion = true
    
    private var isLightMode: Bool {
        if mediaKeyManager.overlayTheme == "light" {
            return true
        } else if mediaKeyManager.overlayTheme == "dark" {
            return false
        }
        return colorScheme == .light
    }
    /// Only overlays with actual continuous level adjustments (Volume, Brightness, Keyboard, Display)
    /// display the 16-segment level bar. Status overlays (Caps Lock, Trash, WiFi, etc.) have no bottom bar.
    private var isSliderMode: Bool {
        if isTimeoutMode { return false }
        if let id = keepAliveId {
            if id.contains("volume") || id.contains("brightness") || id.contains("keyboard") {
                return true
            }
        }
        if let icon = icon {
            if icon.contains("speaker") || icon.contains("sun") || icon.contains("keyboard") || icon.contains("display") {
                return true
            }
        }
        return false
    }
    
    private var clampedProgress: CGFloat {
        if let drag = dragProgress {
            return max(0.0, min(1.0, drag))
        }
        return CGFloat(max(0.0, min(1.0, progress)))
    }
    
    private var sliderIconName: String {
        if let id = keepAliveId, id.contains("keyboard") {
            return "lightbulb.fill"
        }
        if let icon = icon, !icon.isEmpty {
            if icon.contains("speaker") {
                if isMuted || clampedProgress < 0.01 {
                    return "speaker.slash.fill"
                } else if clampedProgress < 0.33 {
                    return "speaker.wave.1.fill"
                } else if clampedProgress < 0.66 {
                    return "speaker.wave.2.fill"
                } else {
                    return "speaker.wave.3.fill"
                }
            } else if icon.contains("sun") || icon.contains("display") {
                if clampedProgress < 0.01 {
                    return "sun.min"
                } else if clampedProgress < 0.33 {
                    return "sun.min.fill"
                } else if clampedProgress < 0.66 {
                    return "sun.max"
                } else {
                    return "sun.max.fill"
                }
            } else if icon.contains("keyboard") || icon.contains("lightbulb") {
                return "lightbulb.fill"
            }
            return icon
        }
        return isMuted ? "speaker.slash.fill" : "speaker.wave.3.fill"
    }
    
    /// Apple's exact bezel corner radius is rigidly fixed to 18 pt (never affected by multiplier slider).
    private var cornerRadius: CGFloat {
        18.0
    }
    
    private func triggerKeepAlive(hoveringOverride: Bool? = nil, expandedOverride: Bool? = nil) {
        guard let id = keepAliveId, !isPreview else { return }
        let shouldHover = hoveringOverride ?? isHovering
        let currentExpanded = expandedOverride ?? isExpanded
        DispatchQueue.main.async {
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                mediaKeyManager.keepAlive(for: id, isHovering: shouldHover || currentExpanded)
                mediaKeyManager.setActualHover(for: id, isHovering: shouldHover)
            }
        }
    }
    
    var body: some View {
        let isSurvey = keepAliveId == "survey"
        let isAirPodsGroup = keepAliveId == "airpodsGroupBattery"
        let baseW: CGFloat = (isSurvey || isAirPodsGroup) ? 260 : 200
        let baseH: CGFloat = isSurvey ? customHeight : (isAirPodsGroup ? 140 : 200)
        let expandedW: CGFloat = max(baseW, 260)
        let w: CGFloat = isExpanded ? expandedW : baseW
        let currentExpandedH: CGFloat = isExpanded ? (fixedExpandedHeight ?? expandedHeight) : 0
        let r = cornerRadius
        let light = isLightMode
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        let contentColor: Color = light ? Color(white: 0.12) : Color.white
        
        VStack(spacing: 0) {
            ZStack {
                if (isSurvey || isAirPodsGroup), let content = baseContent {
                    content()
                        .padding(12)
                } else if isSliderMode {
                    levelBezelBody
                } else {
                    statusBezelBody
                }
            }
            .frame(width: w, height: baseH)
            .contentShape(Rectangle())
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { event in
                        guard !isSurvey && !isAirPodsGroup else { return }
                        let now = CACurrentMediaTime()
                        guard now - lastTapTime > 0.25 else { return }
                        lastTapTime = now

                        if isSliderMode {
                            // Ignore taps on the 16-segment track (around y = 160) or center mute glyph (around y = 84)
                            if abs(event.location.y - 160) <= 18 && supportDragGesture { return }
                            if onLeftTap != nil && !isPreview && abs(event.location.x - (w / 2)) <= 42 && abs(event.location.y - 84) <= 42 {
                                return
                            }
                        } else if isExpandable && (onLeftTap ?? onSimpleTap) != nil && !isPreview {
                            // When expandable and the center icon has its own action, tapping the icon should not expand
                            if abs(event.location.x - (w / 2)) <= 46 && event.location.y >= 25 && event.location.y <= 120 {
                                return
                            }
                        }

                        if isExpandable {
                            let anim: Animation = !isExpanded
                                ? (enableBouncyExpansion ? .spring(response: 0.4, dampingFraction: 0.6) : .easeInOut(duration: 0.25))
                                : .easeOut(duration: 0.2)
                            withAnimation(anim) {
                                isExpanded.toggle()
                            }
                        } else {
                            (onLeftTap ?? onSimpleTap)?()
                        }
                    }
            )

            // MARK: Expanded Content Section
            VStack(spacing: 0) {
                expandedContent()
                    .environment(\.colorScheme, light ? .light : .dark)
                    .environment(\.isClassicOverlayStyle, true)
                    .tint(contentColor)
                    .accentColor(contentColor)
                    .padding(.top, 2)
                    .padding(.bottom, 12)
            }
            .frame(width: expandedW)
            .fixedSize(horizontal: false, vertical: true)
            .background(
                Group {
                    if fixedExpandedHeight == nil {
                        GeometryReader { proxy in
                            Color.clear.preference(key: ExpandedHeightPreferenceKey.self, value: proxy.size.height)
                        }
                    }
                }
            )
            .modifier(BouncyHeightModifier(
                height: currentExpandedH,
                alignment: .top
            ))
            .animation(enableBouncyExpansion ? .spring(response: 0.4, dampingFraction: 0.6) : .easeInOut(duration: 0.25), value: expandedHeight)
            .allowsHitTesting(isExpanded)
            .onPreferenceChange(ExpandedHeightPreferenceKey.self) { height in
                DispatchQueue.main.async {
                    if fixedExpandedHeight == nil && height > 0 && abs(height - expandedHeight) > 2.0 {
                        expandedHeight = height
                        if isExpanded && !isPreview, let id = keepAliveId {
                            VisorProWindowManager.shared.setOverlayExpandedHeight(
                                overlayId: id,
                                pillHeight: baseH + height,
                                pillWidth: expandedW,
                                isExpanded: true
                            )
                        }
                    }
                }
            }
        }
        .frame(width: w, alignment: .top)
        .background(
            ZStack {
                // MARK: Authentic Native Material Blur (No glassEffect)
                shape
                    .fill(.ultraThinMaterial)

                // Subtle tint for classic contrast
                shape
                    .fill(
                        light
                            ? Color.white.opacity(0.15)
                            : Color.black.opacity(0.25)
                    )

                // MARK: Flat Classic Bezel Outline
                shape
                    .strokeBorder(
                        light
                            ? Color.black.opacity(0.08)
                            : Color.white.opacity(0.12),
                        lineWidth: 0.5
                    )
            }
        )
        .clipShape(shape)
        // MARK: Close Button (Positioned on the corner, protruding outward)
        .overlay(alignment: .topLeading) {
            if enableCloseButton && allowCloseButton && isHovering {
                closeButtonOverlay(width: w)
            }
        }
        // MARK: Drop Shadow
        .shadow(
            color: light ? Color.black.opacity(0.20) : Color.black.opacity(0.38),
            radius: light ? 16 : 18,
            x: 0,
            y: light ? 6 : 8
        )
        .onHover { hovering in
            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                isHovering = hovering
            }
            triggerKeepAlive(hoveringOverride: hovering)
        }
        .onChange(of: isExpandable) { _, newValue in
            if !newValue && isExpanded {
                withAnimation(.easeOut(duration: 0.2)) {
                    isExpanded = false
                }
            }
        }
        .onChange(of: isExpanded) { _, expanded in
            let expandedH = expanded ? (fixedExpandedHeight ?? expandedHeight) : 0
            let targetWidth = expanded ? expandedW : baseW
            if !isPreview, let id = keepAliveId {
                VisorProWindowManager.shared.setOverlayExpandedHeight(
                    overlayId: id,
                    pillHeight: baseH + expandedH,
                    pillWidth: targetWidth,
                    isExpanded: expanded
                )
            }
            if expanded {
                expandedKeepAliveTimer?.invalidate()
                expandedKeepAliveTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                    DispatchQueue.main.async {
                        triggerKeepAlive(expandedOverride: true)
                    }
                }
                DispatchQueue.main.async {
                    triggerKeepAlive(expandedOverride: true)
                }
            } else {
                expandedKeepAliveTimer?.invalidate()
                expandedKeepAliveTimer = nil
                DispatchQueue.main.async {
                    triggerKeepAlive(expandedOverride: false)
                }
            }
        }
        .onChange(of: fixedExpandedHeight) { _, newH in
            if isExpanded, let newH = newH, !isPreview, let id = keepAliveId {
                VisorProWindowManager.shared.setOverlayExpandedHeight(
                    overlayId: id,
                    pillHeight: baseH + newH,
                    pillWidth: expandedW,
                    isExpanded: true
                )
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("PreviewWillExit"))) { _ in
            if isPreview && isExpanded {
                withAnimation(.easeOut(duration: 0.2)) {
                    isExpanded = false
                }
            }
        }
        .onChange(of: OverlayStateRelay.shared.closingPanels.contains(keepAliveId ?? "")) { _, isClosing in
            if isClosing && isExpanded {
                withAnimation(.easeOut(duration: 0.2)) {
                    isExpanded = false
                }
            }
        }
        .onDisappear {
            expandedKeepAliveTimer?.invalidate()
            expandedKeepAliveTimer = nil
            if !isPreview, let id = keepAliveId {
                VisorProWindowManager.shared.setOverlayExpandedHeight(
                    overlayId: id,
                    pillHeight: baseH,
                    pillWidth: baseW,
                    isExpanded: false,
                    animated: false
                )
            }
        }
    }
    
    // MARK: - Level Bezel Body (Volume, Brightness, Keyboard)
    /// Exact Apple specs:
    /// - Glyph centre: 84 pt below bezel's top.
    /// - 16 segments: 9 pt wide, 1 pt apart, 6 pt tall, located 160 pt below bezel's top on a darker track.
    @ViewBuilder
    private var levelBezelBody: some View {
        let totalBlocks = 16
        let blockWidth: CGFloat = 9.0
        let blockHeight: CGFloat = 6.0
        let blockSpacing: CGFloat = 1.0
        let trackWidth: CGFloat = CGFloat(totalBlocks) * blockWidth + CGFloat(totalBlocks - 1) * blockSpacing // 159.0 pt
        
        let activeCount: Int = {
            if isMuted || clampedProgress < 0.005 { return 0 }
            let count = Int(round(clampedProgress * CGFloat(totalBlocks)))
            return max(1, min(totalBlocks, count))
        }()
        
        let light = isLightMode
        let glyphColor = light ? Color(white: 0.22) : (isMuted ? Color.white.opacity(0.55) : Color.white.opacity(0.96))
        let glyphShadowColor = light ? Color.clear : Color.black.opacity(0.30)
        let glyphShadowY: CGFloat = 1.0
        
        ZStack {
            // Glyph: centred horizontally, glyph centre exactly 84 pt below bezel's top
            let glyphView = Image(systemName: sliderIconName)
                .font(.system(size: 68, weight: .regular))
                .foregroundColor(glyphColor)
                .shadow(color: glyphShadowColor, radius: light ? 0 : 1, x: 0, y: glyphShadowY)
                .frame(width: 76, height: 76, alignment: .center)
            
            if let onLeftTap = onLeftTap, !isPreview {
                Button {
                    onLeftTap()
                } label: {
                    glyphView
                }
                .buttonStyle(.plain)
                .focusable(false)
                .pointingHandCursor()
                .position(x: 100, y: 84)
            } else {
                glyphView
                    .position(x: 100, y: 84)
            }
            
            // 16-Segment Level Bar: centred horizontally, exactly 160 pt below bezel's top
            ZStack {
                // Background track behind segments
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(light ? Color.black.opacity(0.12) : Color.black.opacity(0.35))
                    .frame(width: trackWidth + 4, height: blockHeight + 3)
                
                HStack(spacing: blockSpacing) {
                    ForEach(0..<totalBlocks, id: \.self) { index in
                        let isActive = index < activeCount
                        let activeBlockColor = light ? Color(white: 0.22) : Color.white
                        let inactiveBlockColor = light ? Color.black.opacity(0.10) : Color.white.opacity(0.18)
                        RoundedRectangle(cornerRadius: 1.0)
                            .fill(isActive ? activeBlockColor : inactiveBlockColor)
                            .frame(width: blockWidth, height: blockHeight)
                    }
                }
            }
            .frame(width: trackWidth, height: 20)
            .contentShape(Rectangle())
            .conditionalPointingHandCursor(isEnabled: supportDragGesture && !isPreview)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard supportDragGesture else { return }
                        isDraggingSlider = true
                        let localX = value.location.x
                        let newProgress = max(0.0, min(1.0, localX / trackWidth))
                        dragProgress = newProgress
                        onDrag?(newProgress)
                        triggerKeepAlive(hoveringOverride: true)
                    }
                    .onEnded { value in
                        guard supportDragGesture else { return }
                        let localX = value.location.x
                        let newProgress = max(0.0, min(1.0, localX / trackWidth))
                        dragProgress = nil
                        isDraggingSlider = false
                        onDrag?(newProgress)
                        triggerKeepAlive()
                    }
            )
            .position(x: 100, y: 160)
        }
        .frame(width: 200, height: 200)
    }
    
    // MARK: - Status Bezel Body (Caps Lock, Trash, WiFi, Bluetooth, Mic, etc.)
    /// Non-level overlays have NO bottom bar.
    /// The icon and content are placed dead-center together in the 200 × 200 bezel.
    @ViewBuilder
    private var statusBezelBody: some View {
        let light = isLightMode
        let iconColor = light ? Color(white: 0.22) : Color.white.opacity(0.96)
        let iconShadowColor = light ? Color.clear : Color.black.opacity(0.30)
        let titleColor = light ? Color(white: 0.12) : Color.white.opacity(0.96)
        let subtitleColor = light ? Color(white: 0.20) : Color.white.opacity(0.75)
        
        let tapAction = onLeftTap ?? onSimpleTap
        
        VStack(spacing: 12) {
            if let icon = icon, !icon.isEmpty {
                let iconImageView = Image(systemName: icon)
                    .font(.system(size: 72, weight: .regular))
                    .foregroundColor(iconColor)
                    .shadow(color: iconShadowColor, radius: light ? 0 : 1, x: 0, y: light ? 0 : 1)
                    .frame(width: 86, height: 76, alignment: .center)
                
                if isExpandable, let tapAction = tapAction, !isPreview {
                    Button {
                        tapAction()
                    } label: {
                        iconImageView
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .pointingHandCursor()
                } else {
                    iconImageView
                }
            }
            
            VStack(spacing: 4) {
                if let title = title, !title.isEmpty {
                    MarqueeText(
                        text: title,
                        font: .system(size: 17, weight: .semibold, design: .default),
                        foregroundColor: titleColor,
                        alignment: .center
                    )
                    .lineLimit(1)
                }
                
                if let subtitle = subtitle, !subtitle.isEmpty {
                    MarqueeText(
                        text: subtitle,
                        font: .system(size: 13, weight: .regular, design: .default),
                        foregroundColor: subtitleColor,
                        alignment: .center
                    )
                    .lineLimit(1)
                }
                
                if let tertiaryText = tertiaryText, !tertiaryText.isEmpty {
                    MarqueeText(
                        text: tertiaryText,
                        font: .system(size: 11.5, weight: .semibold, design: .default),
                        foregroundColor: subtitleColor.opacity(0.85),
                        alignment: .center
                    )
                    .lineLimit(1)
                }
            }
            .padding(.horizontal, 18)
        }
        .frame(width: 200, height: 200, alignment: .center)
    }
    
    // MARK: - Close Button Overlay (Corner Protruding)
    @ViewBuilder
    private func closeButtonOverlay(width: CGFloat) -> some View {
        let light = isLightMode
        let edgeInset: CGFloat = 8.0
        let buttonCenter = CGPoint(
            x: closeButtonOnRight ? width - edgeInset : edgeInset,
            y: -2 + 10
        )
        
        Button {
            if isPreview {
                NotificationCenter.default.post(name: NSNotification.Name("PreviewDismissTriggered"), object: nil)
            } else if let id = keepAliveId {
                MediaKeyManager.shared.forceHide(overlayId: id)
            }
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(light ? Color.black.opacity(0.65) : Color.white.opacity(0.85))
                .frame(width: 20, height: 20)
                .background(
                    Circle()
                        .fill(light ? Color.white.opacity(0.15) : Color.black.opacity(0.25))
                )
                .background(
                    Circle()
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    Circle()
                        .strokeBorder(
                            light ? Color.black.opacity(0.12) : Color.white.opacity(0.18),
                            lineWidth: 0.5
                        )
                )
                .shadow(color: Color.black.opacity(light ? 0.15 : 0.35), radius: 2.0, x: 0, y: 1)
                .scaleEffect(isCloseButtonHovered ? 1.08 : 1.0)
        }
        .buttonStyle(.plain)
        .onHover { h in
            isCloseButtonHovered = h
            if h { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .offset(x: buttonCenter.x - 10, y: -2)
        .transition(.scale.combined(with: .opacity))
    }
}
