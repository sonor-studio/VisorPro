import SwiftUI
import AppKit

struct CachedAppIconView: View {
    let path: String
    let fallbackSystemName: String
    let fallbackColor: Color
    var size: CGFloat = 28

    @State private var icon: NSImage? = nil

    var body: some View {
        Group {
            if let icon = icon {
                Image(nsImage: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            } else {
                Image(systemName: fallbackSystemName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .foregroundColor(fallbackColor)
            }
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .stroke(Color.primary.opacity(0.15), lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(0.15), radius: 1, x: 0, y: 1)
        .onAppear { loadIcon() }
        .onChange(of: path) { _, _ in loadIcon() }
    }

    private func loadIcon() {
        guard !path.isEmpty else {
            self.icon = nil
            return
        }
        self.icon = NSWorkspace.shared.icon(forFile: path)
    }
}
