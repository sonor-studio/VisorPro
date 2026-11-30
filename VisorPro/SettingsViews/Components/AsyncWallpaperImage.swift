import SwiftUI

struct AsyncWallpaperImage: View {
    let path: String
    @State private var image: NSImage?
    static var cache: [String: NSImage] = [:]

    init(path: String) {
        self.path = path
        _image = State(initialValue: Self.cache[path])
    }

    var body: some View {
        Rectangle()
            .fill(Color.clear)
            .background(
                Group {
                    if let img = image {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color.gray.opacity(0.2)
                            .overlay(ProgressView().scaleEffect(0.5))
                    }
                }
            )
            .clipped()
            .onAppear {
                load()
            }
            .onDisappear {
                image = nil
            }
    }
    
    private func load() {
        if let cached = AsyncWallpaperImage.cache[path] { self.image = cached; return }
        Task.detached(priority: .background) {
            let fileURL = URL(fileURLWithPath: path)
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                kCGImageSourceThumbnailMaxPixelSize: 320,
                kCGImageSourceShouldCacheImmediately: true
            ]
            
            guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
                  let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                return
            }
            
            let newImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
            
            await MainActor.run {
                self.image = newImage
                AsyncWallpaperImage.cache[self.path] = newImage
            }
        }
    }
}
