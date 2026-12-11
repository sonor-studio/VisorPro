import SwiftUI
import Combine

// MARK: - Appearance Editor View
/// A visual overlay customization page with full-bleed preview background
/// and floating popover controls arranged around a centered overlay preview.
struct AppearanceEditorView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.colorScheme) var colorScheme

    // Popover state
    @State private var showGlowPopover = false
    @State private var showDismissPopover = false
    @State private var showBehaviorPopover = false
    @State private var showHighContrastPopover = false

    // AppStorage bindings for appearance options
    @AppStorage("enableThreeFingerClickToDismiss") private var enableThreeFingerClickToDismiss = true
    @AppStorage("overlayAnimationType") private var overlayAnimationType: String = "fluid_bounce"
    @AppStorage("enableMinimalMode") private var enableMinimalMode = false
    @AppStorage("overlaySizeMode") private var storedSizeMode: String = ""
    @AppStorage("highContrastLevel") private var highContrastLevel: Double = 0.0

    private var currentSizeMode: OverlaySizeMode {
        if !storedSizeMode.isEmpty, let mode = OverlaySizeMode(rawValue: storedSizeMode) {
            return mode
        }
        return enableMinimalMode ? .mini : .normal
    }

    @State private var animationTrigger = false
    @State private var dismissTrigger = false
    @State private var isPreviewPlaying = false
    @State private var skipExitAnimation = false
    @State private var scrollMonitor: Any?
    @State private var rightClickMonitor: Any?
    @State private var previewDebounceTimer: Timer?
    @State private var previewSwipeOffset: CGFloat = 0
    @State private var isDismissingSwipe = false
    @State private var isDismissingRightClick = false
    @State private var previewForceStopTrigger = false
    @State private var ignoreUntilNewGesture = false
    @State private var isHoveringPreview = false

    enum PreviewOverlayType: String, CaseIterable {
        case volume, brightness, media, keyboard
    }
    @State private var currentPreviewOverlay: PreviewOverlayType = .volume
    private var previewTypes = PreviewOverlayType.allCases
    private var currentPreviewIndex: Int {
        previewTypes.firstIndex(of: currentPreviewOverlay) ?? 0
    }

    @ViewBuilder
    private var currentOverlayView: some View {
        switch currentPreviewOverlay {
        case .volume:
            VolumeOverlayView(isPreview: true)
        case .brightness:
            BrightnessOverlayView(isPreview: true)
        case .media:
            MediaOverlayView(isPreview: true)
        case .keyboard:
            KeyboardBrightnessOverlayView(isPreview: true)
        }
    }

    private var isCurrentPreviewSlider: Bool {
        currentPreviewOverlay == .volume || currentPreviewOverlay == .brightness || currentPreviewOverlay == .keyboard
    }

    private func triggerPreviewAnimation() {
        animationTrigger.toggle()
    }

    var body: some View {
        ZStack {
            // MARK: Full-bleed preview background
            PreviewBackgroundView(minHeight: 620, fullBleed: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

            // Dim scrim for readability
            Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05)

            // Tap-catcher behind all content to dismiss popovers
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    dismissPopovers()
                }

            // MARK: Content layout
            VStack(spacing: 0) {
                // Top: Theme buttons
                themeButtons
                    .padding(.top, 20)

                Spacer()

                // Above overlay: Style switcher and Corners control
                VStack(spacing: 12) {
                    styleButtons

                    cornerRadiusControl
                        .opacity((mediaKeyManager.effectiveOverlayStyle != "system" && mediaKeyManager.effectiveOverlayStyle != "classic") ? 1.0 : 0.0)
                        .frame(height: (mediaKeyManager.effectiveOverlayStyle != "system" && mediaKeyManager.effectiveOverlayStyle != "classic") ? nil : 0)
                        .clipped()
                        .allowsHitTesting(mediaKeyManager.effectiveOverlayStyle != "system" && mediaKeyManager.effectiveOverlayStyle != "classic")
                }
                .padding(.bottom, 16)

                // Center: Overlay preview with arrows
                ZStack {
                    PreviewAnimationWrapper(
                        animType: overlayAnimationType,
                        playTrigger: animationTrigger,
                        dismissTrigger: dismissTrigger,
                        isPlaying: $isPreviewPlaying,
                        skipExitAnimation: $skipExitAnimation,
                        forceStopTrigger: $previewForceStopTrigger
                    ) {
                        let isSystemStyle = mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.overlayStyle == "system"
                        let effectiveSizeMode = OverlaySizeMode.effectiveMode(for: mediaKeyManager.effectiveOverlayStyle, mode: currentSizeMode)
                        currentOverlayView
                            .environment(\.overlaySizeMode, effectiveSizeMode)
                            .applyTheme((isSystemStyle && isCurrentPreviewSlider) ? "dark" : mediaKeyManager.overlayTheme)
                            .animation(nil, value: highContrastLevel)
                            .id("\(currentPreviewOverlay.rawValue)_\(mediaKeyManager.effectiveOverlayStyle)_\(currentSizeMode.rawValue)")
                    }
                    .offset(y: previewSwipeOffset)
                    .opacity(max(0.0, 1.0 - (abs(previewSwipeOffset) / 60.0)))
                    .contentShape(Rectangle())
                    .onHover { isHoveringPreview = $0 }

                    HStack {
                        Button {
                            let idx = currentPreviewIndex - 1
                            if idx >= 0 {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    currentPreviewOverlay = previewTypes[idx]
                                }
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(width: 36, height: 36)
                                .background(Color.primary.opacity(0.05))
                                .nativeGlassBackground()
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.primary.opacity(0.15), lineWidth: 0.5))
                                .shadow(color: .black.opacity(0.2), radius: 5, y: 2)
                        }
                        .buttonStyle(CircleGlassButtonStyle())
                        .opacity(currentPreviewIndex > 0 ? 1.0 : 0.3)
                        .disabled(currentPreviewIndex == 0)

                        Spacer()

                        Button {
                            let idx = currentPreviewIndex + 1
                            if idx < previewTypes.count {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    currentPreviewOverlay = previewTypes[idx]
                                }
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(width: 36, height: 36)
                                .background(Color.primary.opacity(0.05))
                                .nativeGlassBackground()
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.primary.opacity(0.15), lineWidth: 0.5))
                                .shadow(color: .black.opacity(0.2), radius: 5, y: 2)
                        }
                        .buttonStyle(CircleGlassButtonStyle())
                        .opacity(currentPreviewIndex < previewTypes.count - 1 ? 1.0 : 0.3)
                        .disabled(currentPreviewIndex == previewTypes.count - 1)
                    }
                    .padding(.horizontal, 40)
                    .zIndex(10)
                }
                .frame(maxWidth: .infinity)
                .frame(height: mediaKeyManager.effectiveOverlayStyle == "classic" ? 250 : 164)

                // Directly below preview: Mode switcher (Big / Normal / Mini) - available for Default and Liquid Glass
                let supportsFullMini = mediaKeyManager.effectiveOverlayStyle == "default" || mediaKeyManager.effectiveOverlayStyle == "capsule"
                overlayModeControl
                    .padding(.top, 14)
                    .opacity(supportsFullMini ? 1.0 : 0.0)
                    .frame(height: supportsFullMini ? nil : 0)
                    .clipped()
                    .allowsHitTesting(supportsFullMini)

                Spacer()

                // Bottom: Action buttons
                bottomControls
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("PreviewDismissTriggered"))) { _ in
            if !isPreviewPlaying {
                isPreviewPlaying = true
            }
            dismissTrigger.toggle()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if self.previewSwipeOffset != 0 { self.previewSwipeOffset = 0 }
                if self.skipExitAnimation { self.skipExitAnimation = false }
            }
            // Block consecutive swipes (isDismissingSwipe) until entrance animation completes fully!
            // Eliminates duplicated animations and glitches caused by trackpad movement during entrance.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if self.isDismissingSwipe { self.isDismissingSwipe = false }
                if self.isDismissingRightClick { self.isDismissingRightClick = false }
            }
        }
        .onChange(of: enableThreeFingerClickToDismiss) { _, newValue in
            UserDefaults.standard.set(newValue, forKey: "enableTwoFingerClickToDismiss")
        }
        .onAppear {
            let hasThree = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") != nil
            if !hasThree, let oldTwo = UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool {
                enableThreeFingerClickToDismiss = oldTwo
            }
            if overlayAnimationType == "slide" {
                overlayAnimationType = "fade"
            }
            if UserDefaults.standard.object(forKey: "hasMigratedOverlayAnimationToFluid") == nil {
                if UserDefaults.standard.string(forKey: "overlayAnimationType") == nil || UserDefaults.standard.string(forKey: "overlayAnimationType") == "default" {
                    overlayAnimationType = "fluid_bounce"
                }
                UserDefaults.standard.set(true, forKey: "hasMigratedOverlayAnimationToFluid")
            }
            setupPreviewScrollMonitor()
            setupPreviewRightClickMonitor()
        }
        .onDisappear {
            if let monitor = scrollMonitor {
                NSEvent.removeMonitor(monitor)
                scrollMonitor = nil
            }
            if let monitor = rightClickMonitor {
                NSEvent.removeMonitor(monitor)
                rightClickMonitor = nil
            }
        }
    }

    private func dismissPopovers() {
        showGlowPopover = false
        showDismissPopover = false
        showBehaviorPopover = false
        showHighContrastPopover = false
    }

    // MARK: - Theme Buttons (simple pills, no preview cards)
    private var themeButtons: some View {
        HStack(spacing: 10) {
            themeButton(title: "System", icon: "circle.lefthalf.filled", value: "system")
            themeButton(title: "Dark", icon: "moon.fill", value: "dark")
            themeButton(title: "Light", icon: "sun.max.fill", value: "light")
        }
    }

    private func themeButton(title: String, icon: String, value: String) -> some View {
        let isSelected = mediaKeyManager.overlayTheme == value
        return Button {
            mediaKeyManager.overlayTheme = value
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

    // MARK: - Style Buttons
    private var styleButtons: some View {
        HStack(spacing: 8) {
            styleButton(title: "Default", icon: "rectangle.roundedtop", value: "default")
            if #available(macOS 26.0, *) {
                styleButton(title: "Liquid Glass", icon: "drop.fill", value: "capsule")
            }
            styleButton(title: "System", icon: "apple.logo", value: "system")
            if #available(macOS 26.0, *) {
                styleButton(title: "Classic", icon: "square.fill", value: "classic")
            }
        }
    }

    private func styleButton(title: String, icon: String, value: String) -> some View {
        let isSelected = mediaKeyManager.overlayStyle == value
        return Button {
            mediaKeyManager.overlayStyle = value
            MediaKeyManager.shared.notifyOverlayStateChanged()
            TelemetryHelper.signal("DesignStudioStyleChanged", parameters: [
                "style": value,
                "effective_style": OverlayStyle.effectiveStyle(for: value)
            ])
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

    // MARK: - Overlay Mode Control (Big / Normal / Mini)
    private var overlayModeControl: some View {
        HStack(spacing: 8) {
            ForEach(OverlaySizeMode.allCases) { mode in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        storedSizeMode = mode.rawValue
                        enableMinimalMode = (mode == .mini)
                    }
                    TelemetryHelper.signal("DesignStudioSizeModeChanged", parameters: [
                        "size_mode": mode.rawValue,
                        "style": mediaKeyManager.overlayStyle
                    ])
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: mode.iconName)
                            .font(.system(size: 13, weight: .semibold))
                        Text(mode.displayName)
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
                .buttonStyle(InteractiveGlassButtonStyle(
                    isActive: currentSizeMode == mode,
                    tintColor: mode == .mini ? .blue : .accentColor
                ))
            }
        }
    }

    // MARK: - Bottom Controls (action buttons only)
    private var bottomControls: some View {
        HStack(alignment: .bottom) {
            // Left: High Contrast + Inner Glow + Animation
            VStack(alignment: .leading, spacing: 12) {
                if mediaKeyManager.effectiveOverlayStyle == "default" || mediaKeyManager.effectiveOverlayStyle == "capsule" {
                    FloatingActionButton(
                        icon: "circle.righthalf.filled",
                        label: "High Contrast",
                        isActive: showHighContrastPopover || highContrastLevel > 0.001
                    ) {
                        showHighContrastPopover.toggle()
                    }
                    .popover(isPresented: $showHighContrastPopover, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                        AppearanceHighContrastPopover()
                            .padding(14)
                    }
                }

                if mediaKeyManager.overlayStyle == "default" {
                    FloatingActionButton(
                        icon: "sparkles",
                        label: "Inner Glow",
                        isActive: showGlowPopover
                    ) {
                        showGlowPopover.toggle()
                    }
                    .popover(isPresented: $showGlowPopover, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                        AppearanceGlowPopover()
                            .padding(14)
                    }
                }

                animationControl
            }

            Spacer()

            // Right: Behavior & Close
            VStack(alignment: .trailing, spacing: 12) {
                FloatingActionButton(
                    icon: "slider.horizontal.3",
                    label: "Behavior",
                    isActive: showBehaviorPopover
                ) {
                    showBehaviorPopover.toggle()
                }
                .popover(isPresented: $showBehaviorPopover, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                    AppearanceBehaviorPopover()
                        .padding(14)
                }

                FloatingActionButton(
                    icon: "xmark.circle",
                    label: "Close & Dismiss",
                    isActive: showDismissPopover
                ) {
                    showDismissPopover.toggle()
                }
                .popover(isPresented: $showDismissPopover, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                    AppearanceDismissPopover()
                        .padding(14)
                }
            }
        }
    }

    // MARK: - Corner Radius inline control (above overlay)
    private var cornerRadiusControl: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle.roundedtop")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)

            Text("Corners")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)

            Slider(
                value: $mediaKeyManager.cornerRoundingMultiplier,
                in: 0.6...1.0,
                step: 0.05
            )
            .frame(width: 100)

            Text("\(Int(mediaKeyManager.cornerRoundingMultiplier * 100))%")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .nativeGlassBackground()
    }

    // MARK: - Animation inline control
    private var animationControl: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)

                Text("Animation")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                Picker("", selection: $overlayAnimationType) {
                    Text("Fade").tag("fade")
                    Text("Scale").tag("scale")
                    Text("System").tag("system")
                    Text("Fluid").tag("fluid_bounce")
                    Text("Droplet").tag("fluid_drop")
                    Text("Ripple").tag("ripple")
                    Text("3D Flip").tag("flip")
                    Text("Unfold").tag("unfold")
                    Text("Glance").tag("pop")
                }
                .labelsHidden()
                .pickerStyle(MenuPickerStyle())
                .frame(width: 100)
                .onChange(of: overlayAnimationType) { _, newValue in
                    triggerPreviewAnimation()
                    TelemetryHelper.signal("DesignStudioAnimationChanged", parameters: [
                        "animation_type": newValue,
                        "style": mediaKeyManager.overlayStyle
                    ])
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .nativeGlassBackground()

            Button {
                if isPreviewPlaying {
                    // Immediate stop without animation
                    isPreviewPlaying = false
                    previewForceStopTrigger.toggle()
                    withAnimation(nil) {
                        previewSwipeOffset = 0
                    }
                    skipExitAnimation = false
                    isDismissingSwipe = false
                } else {
                    triggerPreviewAnimation()
                }
            } label: {
                Image(systemName: isPreviewPlaying ? "square.fill" : "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(InteractiveCircleGlassButtonStyle())
        }
    }

    private func setupPreviewScrollMonitor() {
        var localScrollDelta: CGFloat = 0
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            let swipeEnabled = UserDefaults.standard.object(forKey: "enableSwipeToDismiss") as? Bool ?? true
            guard swipeEnabled else { return event }
            guard self.isHoveringPreview else { return event }

            let phase = event.phase
            let momentum = event.momentumPhase
            let isTrackpad = event.hasPreciseScrollingDeltas
            let rawDelta = event.scrollingDeltaY
            let reverseSwipe = UserDefaults.standard.bool(forKey: "reverseSwipeDirection")
            let delta = reverseSwipe ? rawDelta : -rawDelta

            // Only trackpads send .began. We use this to reliably unlock the gesture.
            if phase == .began {
                if self.ignoreUntilNewGesture { self.ignoreUntilNewGesture = false }
                localScrollDelta = 0
                if self.previewSwipeOffset != 0 { self.previewSwipeOffset = 0 }
            }

            if !self.ignoreUntilNewGesture && !self.isDismissingSwipe {
                if abs(delta) > 0.5 {
                    localScrollDelta += delta
                }

                var calculatedOffset = localScrollDelta
                if calculatedOffset > 0 {
                    if localScrollDelta > 0 { localScrollDelta = 0 }
                    calculatedOffset = 0
                } else if calculatedOffset < -12 {
                    calculatedOffset += 12
                } else {
                    calculatedOffset = 0
                }

                if self.previewSwipeOffset != calculatedOffset {
                    self.previewSwipeOffset = calculatedOffset
                }

                if calculatedOffset < -60 {
                    self.isDismissingSwipe = true
                    self.skipExitAnimation = true
                    self.ignoreUntilNewGesture = true
                    localScrollDelta = 0

                    withAnimation(.easeOut(duration: 0.3)) {
                        self.previewSwipeOffset = -300
                    }

                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDismissTriggered"), object: nil)
                }
            }

            let isEnding = (phase == .ended || phase == .cancelled || momentum == .ended || momentum == .cancelled)
            let isEmptyPhase = (phase.rawValue == 0 && momentum.rawValue == 0)

            if isEnding || isEmptyPhase {
                previewDebounceTimer?.invalidate()
                previewDebounceTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in
                    DispatchQueue.main.async {
                        // For standard mice (which do not send .began), unlock via timer.
                        // Trackpads retain inertia block until touched again (.began).
                        if !isTrackpad {
                            if self.ignoreUntilNewGesture { self.ignoreUntilNewGesture = false }
                        }

                        guard !self.isDismissingSwipe else { return }
                        guard !self.ignoreUntilNewGesture else { return } // Do not reset if waiting for .began

                        localScrollDelta = 0
                        if self.previewSwipeOffset != 0 {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                self.previewSwipeOffset = 0
                            }
                        }
                    }
                }
            }

            return event
        }
    }

    private func setupPreviewRightClickMonitor() {
        if let monitor = rightClickMonitor {
            NSEvent.removeMonitor(monitor)
            rightClickMonitor = nil
        }
        rightClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown, .rightMouseUp, .otherMouseUp]) { event in
            let enable = UserDefaults.standard.object(forKey: "enableThreeFingerClickToDismiss") as? Bool ?? (UserDefaults.standard.object(forKey: "enableTwoFingerClickToDismiss") as? Bool ?? true)
            guard enable else { return event }
            guard self.isHoveringPreview else { return event }

            if event.type == .rightMouseDown || event.type == .otherMouseDown {
                if !self.isDismissingRightClick {
                    self.isDismissingRightClick = true
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDismissTriggered"), object: nil)
                    return nil
                }
            } else if event.type == .rightMouseUp || event.type == .otherMouseUp {
                if self.isDismissingRightClick {
                    self.isDismissingRightClick = false
                    return nil
                }
            }
            return event
        }
    }
}
