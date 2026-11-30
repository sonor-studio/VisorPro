import SwiftUI
import AppKit
import AVFoundation

// MARK: - Supported AirPods Models with Dedicated 3D Animation Sets
enum AirPodsModel: Int, CaseIterable, Identifiable {
    case pro3 = 0
    case pro2 = 1
    case pro1 = 2
    case gen4 = 3
    case gen3 = 4
    case gen1_2 = 5
    case max = 6

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .pro3: return "AirPods Pro (3rd gen)"
        case .pro2: return "AirPods Pro (2nd gen)"
        case .pro1: return "AirPods Pro (1st gen)"
        case .gen4: return "AirPods 4"
        case .gen3: return "AirPods (3rd gen)"
        case .gen1_2: return "AirPods"
        case .max: return "AirPods Max"
        }
    }

    var systemPID: String {
        switch self {
        case .pro3: return "8231"
        case .pro2: return "8212"
        case .pro1: return "8206"
        case .gen4: return "8217"
        case .gen3: return "8211"
        case .gen1_2: return "8207"
        case .max: return "8202"
        }
    }

    var budsVideoURL: URL? {
        let pid = systemPID
        let sysPath = "/System/Library/CoreServices/BluetoothUIService.app/Contents/Resources/Banner-PID-\(pid)-mov/Banner-PID-\(pid)-Loop.mov"
        if FileManager.default.fileExists(atPath: sysPath) {
            return URL(fileURLWithPath: sysPath)
        }
        if let bundleURL = Bundle.main.url(forResource: "Banner-PID-\(pid)-Loop", withExtension: "mov", subdirectory: "AirPodsVideos") {
            return bundleURL
        }
        return Bundle.main.url(forResource: "Banner-PID-\(pid)-Loop", withExtension: "mov")
    }

    var caseVideoURL: URL? {
        if self == .max { return nil }
        let pid = systemPID
        let sysPath = "/System/Library/CoreServices/BluetoothUIService.app/Contents/Resources/Banner-PID-\(pid)-Case-mov/Banner-PID-\(pid)-Case-Loop.mov"
        if FileManager.default.fileExists(atPath: sysPath) {
            return URL(fileURLWithPath: sysPath)
        }
        if let bundleURL = Bundle.main.url(forResource: "Banner-PID-\(pid)-Case-Loop", withExtension: "mov", subdirectory: "AirPodsVideos") {
            return bundleURL
        }
        return Bundle.main.url(forResource: "Banner-PID-\(pid)-Case-Loop", withExtension: "mov")
    }

    var splitPrefix: String {
        switch self {
        case .pro3: return "AirPodsPro3"
        case .pro2: return "AirPodsPro2"
        case .pro1: return "AirPodsPro1"
        case .gen4: return "AirPods4"
        case .gen3: return "AirPods3"
        case .gen1_2: return "AirPods1"
        case .max: return "AirPodsPro3"
        }
    }

    var isMax: Bool {
        self == .max
    }

    static func detect(name: String) -> AirPodsModel {
        let lower = name.lowercased()
        if lower.contains("max") {
            return .max
        }
        if lower.contains("pro") {
            if lower.contains("3") || lower.contains("third") {
                return .pro3
            }
            if lower.contains("1") || lower.contains("first") {
                return .pro1
            }
            return .pro2
        }
        if lower.contains("4") {
            return .gen4
        }
        if lower.contains("3") || lower.contains("third") {
            return .gen3
        }
        return .gen1_2
    }
}

// MARK: - Hardware-Accelerated Looping Video Player (HEVC with Alpha)
struct AirPodsVideoPlayerView: NSViewRepresentable {
    let url: URL?

    func makeNSView(context: Context) -> LoopingVideoPlayerNSView {
        let view = LoopingVideoPlayerNSView()
        if let url = url {
            view.loadVideo(url: url)
        }
        return view
    }

    func updateNSView(_ nsView: LoopingVideoPlayerNSView, context: Context) {
        if let url = url {
            if nsView.currentURL != url {
                nsView.loadVideo(url: url)
            }
        } else {
            nsView.cleanup()
        }
    }

    static func dismantleNSView(_ nsView: LoopingVideoPlayerNSView, coordinator: ()) {
        nsView.cleanup()
    }
}

final class LoopingVideoPlayerNSView: NSView {
    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private let playerLayer = AVPlayerLayer()
    private(set) var currentURL: URL?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupLayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayer()
    }

    private func setupLayer() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        playerLayer.backgroundColor = NSColor.clear.cgColor
        playerLayer.videoGravity = .resizeAspect
        layer?.addSublayer(playerLayer)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }

    func loadVideo(url: URL) {
        guard currentURL != url else { return }
        cleanup()
        currentURL = url

        guard FileManager.default.fileExists(atPath: url.path) else { return }

        let playerItem = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: playerItem)
        newPlayer.isMuted = true
        newPlayer.actionAtItemEnd = .none

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak newPlayer] _ in
            newPlayer?.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
            newPlayer?.play()
        }

        playerLayer.player = newPlayer
        player = newPlayer
        newPlayer.play()
    }

    func cleanup() {
        if let obs = endObserver {
            NotificationCenter.default.removeObserver(obs)
            endObserver = nil
        }
        player?.pause()
        playerLayer.player = nil
        player = nil
        currentURL = nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            cleanup()
        }
    }

    deinit {
        cleanup()
    }
}

struct CircularBatteryGaugeView: View {
    let percentage: Int
    var isCharging: Bool = false
    var diameter: CGFloat = 30
    var strokeWidth: CGFloat = 3.0

    private var strokeColor: Color {
        if percentage <= 20 {
            return Color(nsColor: .systemRed)
        }
        return Color(nsColor: .systemGreen)
    }

    var body: some View {
        let progress = max(0.03, min(1.0, Double(percentage) / 100.0))

        ZStack {
            // Background track
            Circle()
                .stroke(Color.primary.opacity(0.12), lineWidth: strokeWidth)
                .frame(width: diameter, height: diameter)

            // Progress ring
            Circle()
                .trim(from: 0.0, to: CGFloat(progress))
                .stroke(strokeColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                .frame(width: diameter, height: diameter)
                .rotationEffect(.degrees(-90))

            // Charging bolt inside center
            if isCharging {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(strokeColor)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}
