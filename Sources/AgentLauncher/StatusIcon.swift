import AppKit

/// 状态栏托盘图标：App 图标 R1 的火箭剪影 + 三道尾迹（单色模板图，自动适配深浅菜单栏）
enum StatusIcon {
    /// 图标边长（pt），和系统菜单栏图标同高
    static let side: CGFloat = 18
    /// 四周留白（pt）
    private static let padding: CGFloat = 0.75

    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            draw(in: rect, color: .black)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Agent Launcher"
        return image
    }

    /// 在 rect 里画火箭：先转 45° 朝右上，再按实际外框撑满 rect
    static func draw(in rect: NSRect, color: NSColor) {
        func P(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }

        // 局部坐标：机头朝上。造型偏粗，小尺寸下和系统的实心图标分量相当
        let body = NSBezierPath()
        body.move(to: P(0, 6.2))
        body.curve(to: P(2.25, 0.8), controlPoint1: P(1.9, 5.1), controlPoint2: P(2.25, 2.8))
        body.line(to: P(1.6, -2.8))
        body.line(to: P(-1.6, -2.8))
        body.line(to: P(-2.25, 0.8))
        body.curve(to: P(0, 6.2), controlPoint1: P(-2.25, 2.8), controlPoint2: P(-1.9, 5.1))
        body.close()
        body.appendOval(in: NSRect(x: -1.05, y: 1.0, width: 2.1, height: 2.1))  // 舷窗镂空
        body.windingRule = .evenOdd

        var solids: [NSBezierPath] = []
        for s: CGFloat in [-1, 1] {
            let fin = NSBezierPath()
            fin.move(to: P(s * 2.0, 0.0))
            fin.line(to: P(s * 3.9, -2.4))
            fin.line(to: P(s * 3.9, -4.1))
            fin.line(to: P(s * 1.7, -2.7))
            fin.close()
            solids.append(fin)
        }
        // 三道尾迹（圆头粗条），中间最长
        let trailWidth: CGFloat = 1.15
        for (x, length) in [(-1.55, 2.1), (0.0, 3.2), (1.55, 1.7)] as [(CGFloat, CGFloat)] {
            let top: CGFloat = -3.7
            solids.append(NSBezierPath(
                roundedRect: NSRect(x: x - trailWidth / 2, y: top - length, width: trailWidth, height: length),
                xRadius: trailWidth / 2, yRadius: trailWidth / 2
            ))
        }

        // 旋转后量外框，等比缩放并居中
        let all = [body] + solids
        var rotate = AffineTransform.identity
        rotate.rotate(byDegrees: -45)
        all.forEach { $0.transform(using: rotate) }
        let bounds = all.map(\.bounds).reduce(NSRect.null) { $0.union($1) }
        let pad = padding * rect.width / side
        let target = rect.insetBy(dx: pad, dy: pad)
        let k = min(target.width / bounds.width, target.height / bounds.height)
        var fit = AffineTransform(translationByX: target.midX, byY: target.midY)
        fit.scale(k)
        fit.translate(x: -bounds.midX, y: -bounds.midY)
        all.forEach { $0.transform(using: fit) }

        color.setFill()
        all.forEach { $0.fill() }
    }
}
