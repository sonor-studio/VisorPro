import Combine
import SwiftUI

struct CircleGlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct InteractiveCircleGlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        if #available(macOS 26.0, *) {
            configuration.label
                .background(Color.accentColor.opacity(0.8), in: .circle)
                .glassEffect(.regular, in: .circle)
                .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
                .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
        } else {
            configuration.label
                .background(Color.accentColor, in: Circle())
                .background(.regularMaterial, in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
                .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
        }
    }
}

class PreviewAnimationState: ObservableObject {
    @Published var tokenId = UUID()
}

/// A wrapper that mimics `SingleOverlayContainer` and `VisorProWindowManager` animations
/// for preview mode, ensuring 1:1 parity with real window transitions.
struct PreviewAnimationWrapper<Content: View>: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    var animType: String
    var playTrigger: Bool
    var dismissTrigger: Bool
    @Binding var isPlaying: Bool
    @Binding var skipExitAnimation: Bool
    @Binding var forceStopTrigger: Bool
    @ViewBuilder var content: Content

    private var targetCornerRadius: CGFloat {
        if mediaKeyManager.effectiveOverlayStyle == "system" {
            return 32.0
        } else if mediaKeyManager.effectiveOverlayStyle == "classic" {
            return 18.0
        }
        let baseRadius: CGFloat = mediaKeyManager.effectiveOverlayStyle == "capsule" ? (56.0 / 2.0) : (52.0 / 2.0)
        return baseRadius * CGFloat(mediaKeyManager.cornerRoundingMultiplier)
    }

    @State private var appearScaleX: CGFloat = 1.0
    @State private var appearScaleY: CGFloat = 1.0
    @State private var appearBlur: CGFloat = 0.0
    @State private var appearOffset: CGFloat = 0.0
    @State private var appearAngle: Double = 0.0
    @State private var appearOpacity: Double = 1.0
    @State private var appearCornerRadius: CGFloat = 26.0
    @StateObject private var animState = PreviewAnimationState()

    var body: some View {
        content
            .rotation3DEffect(
                .degrees(appearAngle),
                axis: (x: 1, y: 0, z: 0),
                anchor: .top,
                perspective: 0.08
            )
            .scaleEffect(x: appearScaleX, y: appearScaleY, anchor: .top)
            .blur(radius: appearBlur)
            .offset(y: appearOffset)
            .opacity(appearOpacity)
            .onChange(of: playTrigger) { _, _ in
                playCycle()
            }
            .onChange(of: dismissTrigger) { _, _ in
                runExitAnimation(thenEnter: true)
            }
            .onChange(of: mediaKeyManager.cornerRoundingMultiplier) { _, _ in
                if !isPlaying {
                    appearCornerRadius = targetCornerRadius
                }
            }
            .onChange(of: mediaKeyManager.overlayStyle) { _, _ in
                if !isPlaying {
                    appearCornerRadius = targetCornerRadius
                }
            }
            .onChange(of: forceStopTrigger) { _, _ in
                animState.tokenId = UUID()
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    appearScaleX = 1.0
                    appearScaleY = 1.0
                    appearBlur = 0.0
                    appearOffset = 0.0
                    appearAngle = 0.0
                    appearOpacity = 1.0
                    appearCornerRadius = targetCornerRadius
                    isPlaying = false
                }
            }
            .onAppear {
                appearScaleX = 1.0
                appearScaleY = 1.0
                appearBlur = 0.0
                appearOffset = 0.0
                appearAngle = 0.0
                appearOpacity = 1.0
                appearCornerRadius = targetCornerRadius
            }
    }

    private func playCycle() {
        isPlaying = true
        runExitAnimation(thenEnter: true)
    }

    private func runExitAnimation(thenEnter: Bool = false) {
        let stateRef = self.animState
        let currentToken = UUID()
        stateRef.tokenId = currentToken

        NotificationCenter.default.post(name: NSNotification.Name("PreviewWillExit"), object: nil)
        if !thenEnter {
            isPlaying = false
        }

        if skipExitAnimation {
            appearOpacity = 0.0
            if thenEnter {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    guard stateRef.tokenId == currentToken else { return }
                    self.runEntryAnimation()
                }
            }
            return
        }

        switch animType {
        case "system":
            withAnimation(.easeIn(duration: 0.16)) {
                appearScaleX = 0.92
                appearScaleY = 0.92
                appearBlur = 0.0
                appearOffset = 0.0
                appearOpacity = 0.0
            }
        case "scale":
            withAnimation(.easeIn(duration: 0.20)) {
                appearScaleX = 0.6
                appearScaleY = 0.6
                appearBlur = 0.0
                appearOpacity = 0.0
            }
        case "fluid_bounce":
            withAnimation(.easeIn(duration: 0.20)) {
                appearScaleX = 0.3
                appearScaleY = 0.3
                appearBlur = 0.0
                appearOffset = -24
                appearOpacity = 0.0
            }
        case "fluid_drop":
            withAnimation(.spring(response: 0.26, dampingFraction: 0.75)) {
                appearScaleX = 0.0846
                appearScaleY = 0.4231
                appearBlur = 0.0
                appearCornerRadius = 26.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                guard stateRef.tokenId == currentToken else { return }
                withAnimation(.easeIn(duration: 0.20)) {
                    appearOffset = -24
                    appearOpacity = 0.0
                }
            }
        case "ripple":
            // Squeezes horizontally into thin vertical glass beam - strictly zero vertical movement
            withAnimation(.easeIn(duration: 0.22)) {
                appearScaleX = 0.08
                appearScaleY = 1.0
                appearBlur = 0.0
                appearOffset = 0.0
                appearOpacity = 0.0
            }
        case "flip":
            // 3D visor flip up into bezel
            withAnimation(.easeIn(duration: 0.22)) {
                appearAngle = -50.0
                appearBlur = 0.0
                appearOffset = 0.0
                appearOpacity = 0.0
            }
        case "unfold":
            // Aperture folds flat horizontally into a razor-thin slit
            withAnimation(.easeIn(duration: 0.20)) {
                appearScaleX = 1.0
                appearScaleY = 0.03
                appearBlur = 0.0
                appearOffset = 0.0
                appearOpacity = 0.0
            }
        case "pop":
            // Elastic pull back into top bezel
            withAnimation(.easeIn(duration: 0.20)) {
                appearScaleX = 0.75
                appearScaleY = 0.35
                appearOffset = -20.0
                appearBlur = 0.0
                appearOpacity = 0.0
            }
        default: // Fade (Slide in from top with fade in & out)
            withAnimation(.easeIn(duration: 0.18)) {
                appearOffset = -20.0
                appearOpacity = 0.0
            }
        }

        let exitDelay: Double
        switch animType {
        case "fade", "slide": exitDelay = 0.22
        case "system": exitDelay = 0.22
        case "fluid_drop": exitDelay = 0.38
        case "ripple", "flip": exitDelay = 0.30
        case "unfold", "pop": exitDelay = 0.28
        default: exitDelay = 0.30
        }

        if thenEnter {
            DispatchQueue.main.asyncAfter(deadline: .now() + exitDelay) {
                guard stateRef.tokenId == currentToken else { return }
                self.runEntryAnimation()
            }
        }
    }

    private func runEntryAnimation() {
        let stateRef = self.animState
        let currentToken = stateRef.tokenId

        var initTransaction = Transaction()
        initTransaction.disablesAnimations = true
        withTransaction(initTransaction) {
            appearOffset = 0.0
            appearAngle = 0.0
            appearScaleX = 1.0
            appearScaleY = 1.0
            appearBlur = 0.0
            appearOpacity = 0.0

            if animType == "system" {
                appearScaleX = 0.90
                appearScaleY = 0.90
                appearBlur = 0.0
                appearOffset = 0.0
                appearAngle = 0.0
                appearOpacity = 0.0
            } else if animType == "scale" {
                appearScaleX = 0.6
                appearScaleY = 0.6
                appearBlur = 0.0
            } else if animType == "fluid_bounce" {
                appearScaleX = 0.3
                appearScaleY = 0.3
                appearOffset = -20
            } else if animType == "fluid_drop" {
                appearScaleX = 0.0846
                appearScaleY = 0.4231
                appearBlur = 0.0
                appearCornerRadius = 26.0
                appearOffset = -24
            } else if animType == "ripple" {
                // Pure horizontal liquid emergence - zero vertical offset
                appearScaleX = 0.08
                appearScaleY = 1.0
                appearBlur = 0.0
                appearOffset = 0.0
            } else if animType == "flip" {
                // 3D perspective flip from top edge
                appearAngle = -50.0
                appearBlur = 0.0
                appearOffset = 0.0
            } else if animType == "unfold" {
                // Razor-thin horizontal glass slit
                appearScaleX = 1.0
                appearScaleY = 0.03
                appearBlur = 0.0
                appearOffset = 0.0
            } else if animType == "pop" {
                // Elastic pop from top bezel
                appearScaleX = 0.75
                appearScaleY = 0.35
                appearBlur = 0.0
                appearOffset = -20.0
            } else {
                // Default Fade (Slide in from top with fade)
                appearOffset = -20.0
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            guard stateRef.tokenId == currentToken else { return }

            switch animType {
            case "system":
                withAnimation(.easeOut(duration: 0.22)) {
                    appearScaleX = 1.0
                    appearScaleY = 1.0
                    appearOpacity = 1.0
                    appearBlur = 0.0
                    appearOffset = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }

            case "ripple":
                withAnimation(.easeOut(duration: 0.12)) {
                    appearOpacity = 1.0
                }
                withAnimation(.spring(response: 0.42, dampingFraction: 0.60)) {
                    appearScaleX = 1.0
                    appearBlur = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }

            case "flip":
                withAnimation(.easeOut(duration: 0.10)) {
                    appearOpacity = 1.0
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                    appearAngle = 0.0
                    appearBlur = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }

            case "unfold":
                withAnimation(.easeOut(duration: 0.10)) {
                    appearOpacity = 1.0
                }
                withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) {
                    appearScaleY = 1.0
                    appearBlur = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }

            case "fluid_bounce":
                withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                    appearOffset = 0.0
                    appearOpacity = 1.0
                    appearScaleX = 1.0
                    appearScaleY = 1.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }

            default: // Fade
                withAnimation(.easeOut(duration: 0.20)) {
                    appearOffset = 0.0
                    appearOpacity = 1.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                    guard stateRef.tokenId == currentToken else { return }
                    NotificationCenter.default.post(name: NSNotification.Name("PreviewDidEnter"), object: nil)
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                guard stateRef.tokenId == currentToken else { return }
                isPlaying = false
            }
        }
    }
}
