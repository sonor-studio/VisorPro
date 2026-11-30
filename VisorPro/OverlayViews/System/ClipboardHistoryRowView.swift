import SwiftUI
import AppKit

struct ClipboardHistoryRowView: View {
    let item: ClipboardItem
    var isActive: Bool = false
    var showPreviewButton: Bool = true
    var isPreview: Bool = false
    var isTextMasked: Bool = false
    var showPasswordToggle: Bool = true
    var onPreview: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    var onToggleMask: (() -> Void)? = nil
    @State private var isHovering = false
    @State private var isHoveringEye = false
    @State private var isHoveringLock = false
    @State private var isHoveringTrash = false
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 6) {
            if showPreviewButton {
                Button(action: {
                    onPreview?()
                }) {
                    Image(systemName: "eye")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(isActive ? .primary : (isHoveringEye ? .primary : .secondary))
                        .frame(width: 20, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .onHover { hovering in
                    isHoveringEye = hovering
                }
                .pointingHandCursor()
            }

            if showPasswordToggle {
                Button(action: {
                    onToggleMask?()
                }) {
                    Image(systemName: isTextMasked ? "lock.fill" : "lock.open.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(isTextMasked ? .primary : (isHoveringLock ? .primary : .secondary))
                        .frame(width: 20, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .onHover { hovering in
                    isHoveringLock = hovering
                }
                .pointingHandCursor()
            }

            if let icon = getAppIcon(appName: item.app) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 14, height: 14)
            } else {
                Image(systemName: "app.fill")
                    .resizable()
                    .frame(width: 14, height: 14)
                    .foregroundColor(.secondary)
            }

            Text((isTextMasked && showPasswordToggle) ? "••••••••" : item.text.replacingOccurrences(of: "\n", with: " "))
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundColor(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.leading, 2)

            Spacer(minLength: 0)

            Text(timeAgo(from: item.timestamp))
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundColor(.secondary)

            Button(action: {
                onDelete?()
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(isHoveringTrash ? .red : .secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .onHover { hovering in
                isHoveringTrash = hovering
            }
            .pointingHandCursor()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isActive ? (colorScheme == .dark ? Color.white.opacity(0.15) : Color.black.opacity(0.1)) : (isHovering ? Color.secondary.opacity(0.1) : Color.clear))
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .pointingHandCursor()
    }

    private static var iconCache: [String: NSImage] = [:]

    private func getAppIcon(appName: String) -> NSImage? {
        if appName.isEmpty || appName == "Unknown" { return nil }

        if let cached = Self.iconCache[appName] {
            return cached
        }

        let workspace = NSWorkspace.shared
        var foundIcon: NSImage? = nil

        if appName == "Xcode", let url = workspace.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode") {
            foundIcon = workspace.icon(forFile: url.path)
        } else if let path = workspace.urlForApplication(withBundleIdentifier: appName) {
            foundIcon = workspace.icon(forFile: path.path)
        } else {
            let pathInApplications = "/Applications/\(appName).app"
            if FileManager.default.fileExists(atPath: pathInApplications) {
                foundIcon = workspace.icon(forFile: pathInApplications)
            } else {
                let pathInSystemApplications = "/System/Applications/\(appName).app"
                if FileManager.default.fileExists(atPath: pathInSystemApplications) {
                    foundIcon = workspace.icon(forFile: pathInSystemApplications)
                }
            }
        }

        if let icon = foundIcon {
            Self.iconCache[appName] = icon
        }
        return foundIcon
    }

    private func timeAgo(from date: Date) -> String {
        if isPreview {
            if item.app == "Safari" { return "now" }
            if item.app == "Google Chrome" { return "5m" }
            if item.app == "Messages" { return "1h" }
            if item.app == "Xcode" { return "2h" }
            return "5m"
        }
        let timeDiff = Date().timeIntervalSince(date)
        let seconds = (timeDiff.isFinite && timeDiff >= Double(Int.min) && timeDiff <= Double(Int.max)) ? Int(timeDiff) : 0
        if seconds < 60 { return "now" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h" }
        return "\(hours / 24)d"
    }
}
