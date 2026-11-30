import SwiftUI

struct PreviewBackgroundView: View {
    @AppStorage("previewBackgroundStyle") private var previewBackgroundStyle = "gradient"
    @State private var wallpaperImage: NSImage? = WallpaperHelper.cachedWallpaper
    @State private var wallpaperColor: NSColor? = WallpaperHelper.cachedColor
    @Environment(\.colorScheme) var colorScheme
    
    var minHeight: CGFloat = 180
    var fullBleed: Bool = false
    var updateRelayLuminance: Bool = true
    
    var body: some View {
        Group {
            if previewBackgroundStyle.starts(with: "builtin:") {
                let path = String(previewBackgroundStyle.dropFirst(8))
                Rectangle()
                    .fill(Color.clear)
                    .frame(minHeight: minHeight)
                    .background(AsyncWallpaperImage(path: path))
                    .clipped()
                    .modifier(OptionalCornerRadius(apply: !fullBleed, radius: 16))
            } else if previewBackgroundStyle == "wallpaper" {
                Rectangle()
                    .fill(Color.clear)
                    .frame(minHeight: minHeight)
                    .background(
                        Group {
                            if let img = wallpaperImage {
                                Image(nsImage: img)
                                    .resizable()
                                    .scaledToFill()
                            } else if let color = wallpaperColor {
                                Color(nsColor: color)
                            } else {
                                Color.black
                            }
                        }
                    )
                    .clipped()
                    .modifier(OptionalCornerRadius(apply: !fullBleed, radius: 16))
            } else {
                Color.clear
                    .background(.ultraThinMaterial)
                    .modifier(OptionalClipShape(apply: !fullBleed, shape: RoundedRectangle(cornerRadius: 16)))
                    .frame(minHeight: minHeight)
            }
        }
        .overlay(
            Group {
                if !fullBleed {
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            (previewBackgroundStyle == "gradient" && colorScheme == .dark) 
                                ? Color.white.opacity(0.04) 
                                : Color.white.opacity(0.15), 
                            lineWidth: 1
                        )
                }
            }
        )
        .onAppear {
            loadWallpaper()
            updateLuminance(for: previewBackgroundStyle)
        }
        .onChange(of: previewBackgroundStyle) { _, newStyle in
            updateLuminance(for: newStyle)
        }
        .onChange(of: colorScheme) { _, _ in
            updateLuminance(for: previewBackgroundStyle)
        }
        .onDisappear {
            wallpaperImage = nil
            wallpaperColor = nil
        }
    }
    
    private func updateLuminance(for style: String) {
        guard updateRelayLuminance else { return }
        if style.starts(with: "builtin:") {
            let path = String(style.dropFirst(8))
            Task.detached(priority: .userInitiated) {
                if let img = NSImage(contentsOfFile: path) {
                    let stats = await WallpaperHelper.calculateLuminanceAndSaturation(from: img)
                    await MainActor.run {
                        OverlayStateRelay.shared.updateLuminance(stats.luminance, saturation: stats.saturation)
                    }
                }
            }
        } else if style == "wallpaper" {
            Task { @MainActor in
                if let img = self.wallpaperImage ?? WallpaperHelper.cachedWallpaper {
                    let stats = WallpaperHelper.calculateLuminanceAndSaturation(from: img)
                    OverlayStateRelay.shared.updateLuminance(stats.luminance, saturation: stats.saturation)
                } else if let color = self.wallpaperColor ?? WallpaperHelper.cachedColor, let rgb = color.usingColorSpace(.deviceRGB) {
                    let r = Double(rgb.redComponent)
                    let g = Double(rgb.greenComponent)
                    let b = Double(rgb.blueComponent)
                    let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
                    let maxC = max(r, max(g, b))
                    let minC = min(r, min(g, b))
                    let sat = maxC > 0 ? (maxC - minC) / maxC : 0.0
                    OverlayStateRelay.shared.updateLuminance(lum, saturation: sat)
                }
            }
        } else {
            // "gradient" / no background: in light mode it's pure neutral bright (lum: 0.98, sat: 0.0)
            OverlayStateRelay.shared.updateLuminance(colorScheme == .light ? 0.98 : 0.12, saturation: 0.0)
        }
    }
    
    private func loadWallpaper() {
        if let cached = WallpaperHelper.cachedWallpaper {
            self.wallpaperImage = cached
            self.updateLuminance(for: self.previewBackgroundStyle)
            return
        } else if let cachedCol = WallpaperHelper.cachedColor {
            self.wallpaperColor = cachedCol
            self.updateLuminance(for: self.previewBackgroundStyle)
            return
        }

        Task { @MainActor in
            if let cached = WallpaperHelper.cachedWallpaper {
                self.wallpaperImage = cached
                self.updateLuminance(for: self.previewBackgroundStyle)
                return
            } else if let cachedCol = WallpaperHelper.cachedColor {
                self.wallpaperColor = cachedCol
                self.updateLuminance(for: self.previewBackgroundStyle)
                return
            }
            
            var loadedImage: NSImage? = nil
            var loadedColor: NSColor? = nil
            
            if let wallpaperURL = await WallpaperHelper.getActiveDynamicWallpaperURL() {
                if wallpaperURL.pathExtension.lowercased() == "mov" {
                    if let image = await WallpaperHelper.generateImageFromVideoWallpaper(videoURL: wallpaperURL, targetSize: 800) {
                        loadedImage = image
                    }
                } else if let image = await WallpaperHelper.loadThumbnail(from: wallpaperURL, targetSize: 800) {
                    loadedImage = image
                }
            }
            
            if loadedImage == nil, let screen = NSScreen.screens.first, let url = NSWorkspace.shared.desktopImageURL(for: screen) {
                if let image = await WallpaperHelper.loadThumbnail(from: url, targetSize: 800) {
                    loadedImage = image
                }
            }
            
            if loadedImage == nil, let screen = NSScreen.screens.first, let color = NSWorkspace.shared.desktopImageOptions(for: screen)?[.fillColor] as? NSColor {
                loadedColor = color
            }
            
            if let finalImage = loadedImage {
                WallpaperHelper.cachedWallpaper = finalImage
                self.wallpaperImage = finalImage
            } else if let finalColor = loadedColor {
                WallpaperHelper.cachedColor = finalColor
                self.wallpaperColor = finalColor
            }
            
            self.updateLuminance(for: self.previewBackgroundStyle)
        }
    }
}

struct OptionalCornerRadius: ViewModifier {
    var apply: Bool
    var radius: CGFloat
    
    func body(content: Content) -> some View {
        if apply {
            content.cornerRadius(radius)
        } else {
            content
        }
    }
}

struct OptionalClipShape<S: Shape>: ViewModifier {
    var apply: Bool
    var shape: S
    
    func body(content: Content) -> some View {
        if apply {
            content.clipShape(shape)
        } else {
            content
        }
    }
}
