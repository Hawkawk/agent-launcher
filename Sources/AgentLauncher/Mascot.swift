import AppKit
import ImageIO
import SwiftUI

/// 解码后的 GIF 动画帧
final class MascotAnimation {
    let frames: [CGImage]
    private let starts: [Double]
    private let duration: Double

    init?(url: URL) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        var frames: [CGImage] = []
        var starts: [Double] = []
        var t = 0.0
        for i in 0..<CGImageSourceGetCount(source) {
            guard let image = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            var delay = 0.1
            if let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any],
               let gif = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] {
                let d = (gif[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                    ?? (gif[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
                delay = d < 0.02 ? 0.1 : d
            }
            frames.append(image)
            starts.append(t)
            t += delay
        }
        guard !frames.isEmpty else { return nil }
        self.frames = frames
        self.starts = starts
        self.duration = t
    }

    func frame(at time: TimeInterval) -> CGImage {
        let t = time.truncatingRemainder(dividingBy: duration)
        var index = 0
        for (i, start) in starts.enumerated() where start <= t { index = i }
        return frames[index]
    }
}

enum Mascots {
    private static var cache: [String: MascotAnimation] = [:]
    private static var firstFrameCache: [String: CGImage] = [:]

    /// App 里打包的全部 mascot 名
    static let available: [String] = (Bundle.main.urls(forResourcesWithExtension: "gif", subdirectory: nil) ?? [])
        .map { $0.deletingPathExtension().lastPathComponent }
        .sorted()

    static func animation(_ name: String?) -> MascotAnimation? {
        guard let name, !name.isEmpty else { return nil }
        if let cached = cache[name] { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "gif"),
              let animation = MascotAnimation(url: url) else { return nil }
        cache[name] = animation
        return animation
    }

    /// 菜单项用的静态小图
    static func menuImage(_ name: String?, points: CGFloat = 18) -> NSImage? {
        guard let name, !name.isEmpty else {
            return NSImage(systemSymbolName: "terminal", accessibilityDescription: nil)
        }
        let first: CGImage
        if let cached = cache[name]?.frames.first ?? firstFrameCache[name] {
            first = cached
        } else {
            guard let url = Bundle.main.url(forResource: name, withExtension: "gif"),
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                return NSImage(systemSymbolName: "terminal", accessibilityDescription: nil)
            }
            firstFrameCache[name] = image
            first = image
        }
        let px = Int(points * 2)
        guard let ctx = CGContext(
            data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(first, in: CGRect(x: 0, y: 0, width: px, height: px))
        guard let scaled = ctx.makeImage() else { return nil }
        return NSImage(cgImage: scaled, size: NSSize(width: points, height: points))
    }
}

/// 会动的 mascot
struct MascotView: View {
    let name: String?
    let size: CGFloat

    var body: some View {
        if let animation = Mascots.animation(name) {
            TimelineView(.animation(minimumInterval: 1.0 / 24)) { context in
                Image(decorative: animation.frame(at: context.date.timeIntervalSinceReferenceDate), scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: size, height: size)
            }
        } else {
            Image(systemName: "terminal")
                .font(.system(size: size * 0.42, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: size, height: size)
        }
    }
}
