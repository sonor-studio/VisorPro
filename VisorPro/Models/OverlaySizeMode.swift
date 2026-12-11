import SwiftUI

enum OverlaySizeMode: String, CaseIterable, Identifiable {
    case big = "big"
    case normal = "normal"
    case mini = "mini"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .big: return "Big"
        case .normal: return "Normal"
        case .mini: return "Mini"
        }
    }

    var iconName: String {
        switch self {
        case .big: return "arrow.up.left.and.arrow.down.right"
        case .normal: return "rectangle.inset.filled"
        case .mini: return "capsule.fill"
        }
    }

    static let userDefaultsKey = "overlaySizeMode"
    static let legacyMinimalKey = "enableMinimalMode"

    /// Resolves the persisted size mode, migrating legacy `enableMinimalMode` if `overlaySizeMode` is unset.
    static var current: OverlaySizeMode {
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: userDefaultsKey), let mode = OverlaySizeMode(rawValue: raw) {
            return mode
        }
        return defaults.bool(forKey: legacyMinimalKey) ? .mini : .normal
    }

    /// Persists the selected size mode and keeps the legacy `enableMinimalMode` key in sync.
    static func save(_ mode: OverlaySizeMode) {
        let defaults = UserDefaults.standard
        defaults.set(mode.rawValue, forKey: userDefaultsKey)
        defaults.set(mode == .mini, forKey: legacyMinimalKey)
    }

    static func effectiveMode(for style: String, mode: OverlaySizeMode = current) -> OverlaySizeMode {
        let effectiveStyle = OverlayStyle.effectiveStyle(for: style)
        guard effectiveStyle == "default" || effectiveStyle == "capsule" else {
            return .normal
        }
        return mode
    }

    /// Width delta added to standard overlays when Big mode is active.
    static let bigWidthBonus: CGFloat = 60
    /// Height delta added to standard overlays when Big mode is active.
    static let bigHeightBonus: CGFloat = 16
}

private struct OverlaySizeModeKey: EnvironmentKey {
    static let defaultValue: OverlaySizeMode = .normal
}

extension EnvironmentValues {
    var overlaySizeMode: OverlaySizeMode {
        get { self[OverlaySizeModeKey.self] }
        set { self[OverlaySizeModeKey.self] = newValue }
    }
}
