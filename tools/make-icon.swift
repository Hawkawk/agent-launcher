// 生成 App 图标（1024×1024 PNG）
// 用法：swift tools/make-icon.swift <variant> <out.png>
//   R1  彩色尾迹：斜向起飞的火箭，拖出五条彩色尾迹（多个 CLI 同时起飞）
//   R2  像素尾迹：同一枚火箭，尾迹是逐渐散开的像素块，呼应 mascot 的像素风
//   R3  火箭编队：一大两小三枚火箭并排起飞
//   E   旧版：像素 >_ + 五色下划线
import AppKit

let args = CommandLine.arguments
let variant = args.count > 2 ? args[1] : "R1"
let outPath = args.count > 2 ? args[2] : args[1]

let canvas: CGFloat = 1024
let inset: CGFloat = 100                    // macOS 图标网格：主体 824，四周留白
let S = canvas - inset * 2
let radius = S * 0.225

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}
func P(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }
/// 主体内的相对坐标（0…1，左下为原点）
func R(_ x: CGFloat, _ y: CGFloat) -> NSPoint { P(inset + x * S, inset + y * S) }

let trailColors: [UInt32] = [0xB98AF2, 0x5CC2C7, 0xF2F2F5, 0xF2C94C, 0xE08A6A]

// MARK: 火箭（局部坐标：机头朝上，原点在机身中部，L = 全长）

enum TrailStyle { case smooth, pixel, none }

func drawRocket(at center: NSPoint, length L: CGFloat, angle: CGFloat, trails: [UInt32], style: TrailStyle,
                trailLength: CGFloat = 1.6) {
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: center.x, yBy: center.y)
    t.rotate(byDegrees: angle)
    t.concat()

    let w = 0.30 * L
    let trailTop = -0.40 * L

    // 尾迹
    let n = trails.count
    let gap = n > 1 ? 0.30 * L / CGFloat(n - 1) : 0
    let lengths: [CGFloat] = [0.78, 1.0, 0.86, 0.94, 0.70]
    let lw = n > 2 ? 0.052 * L : 0.075 * L
    for (i, hex) in trails.enumerated() {
        let x = n > 1 ? -0.15 * L + CGFloat(i) * gap : 0
        let len = trailLength * L * lengths[i % lengths.count]
        switch style {
        case .smooth:
            let capsule = NSBezierPath(roundedRect: NSRect(x: x - lw / 2, y: trailTop - len, width: lw, height: len),
                                       xRadius: lw / 2, yRadius: lw / 2)
            NSGradient(colors: [rgb(hex, 0), rgb(hex, 0.55), rgb(hex, 1)], atLocations: [0, 0.55, 1],
                       colorSpace: .sRGB)!.draw(in: capsule, angle: 90)
        case .pixel:
            let u = lw * 1.05
            var y = trailTop - u
            var k = 0
            while y > trailTop - len {
                let progress = (trailTop - y) / len
                // 越往后越稀疏、越透明
                let skip = (k * 7 + i * 3) % 5 == 0 && progress > 0.35
                if !skip {
                    rgb(hex, max(0.15, 1 - progress * 0.9)).setFill()
                    let jitter: CGFloat = progress > 0.5 && (k + i) % 3 == 0 ? (i % 2 == 0 ? -u : u) * 0.6 : 0
                    NSRect(x: x - u / 2 + jitter, y: y, width: u, height: u).fill()
                }
                y -= u * 1.12
                k += 1
            }
        case .none:
            break
        }
    }

    // 火焰
    let flame = NSBezierPath()
    flame.move(to: P(-0.085 * L, -0.355 * L))
    flame.curve(to: P(0, -0.66 * L), controlPoint1: P(-0.10 * L, -0.46 * L), controlPoint2: P(-0.03 * L, -0.56 * L))
    flame.curve(to: P(0.085 * L, -0.355 * L), controlPoint1: P(0.03 * L, -0.56 * L), controlPoint2: P(0.10 * L, -0.46 * L))
    flame.close()
    NSGradient(colors: [rgb(0xFF6A2B, 0), rgb(0xFF8A3D), rgb(0xFFD36B)], atLocations: [0, 0.45, 1],
               colorSpace: .sRGB)!.draw(in: flame, angle: 90)
    let core = NSBezierPath()
    core.move(to: P(-0.045 * L, -0.355 * L))
    core.curve(to: P(0, -0.53 * L), controlPoint1: P(-0.05 * L, -0.42 * L), controlPoint2: P(-0.015 * L, -0.48 * L))
    core.curve(to: P(0.045 * L, -0.355 * L), controlPoint1: P(0.015 * L, -0.48 * L), controlPoint2: P(0.05 * L, -0.42 * L))
    core.close()
    NSGradient(starting: rgb(0xFFF1B8, 0.2), ending: rgb(0xFFFBEA))!.draw(in: core, angle: 90)

    // 尾翼（在机身后面）
    for s: CGFloat in [-1, 1] {
        let fin = NSBezierPath()
        fin.move(to: P(s * w * 0.40, 0.02 * L))
        fin.curve(to: P(s * (w * 0.5 + 0.15 * L), -0.36 * L),
                  controlPoint1: P(s * (w * 0.5 + 0.13 * L), -0.08 * L),
                  controlPoint2: P(s * (w * 0.5 + 0.16 * L), -0.22 * L))
        fin.curve(to: P(s * w * 0.36, -0.27 * L),
                  controlPoint1: P(s * (w * 0.5 + 0.06 * L), -0.30 * L),
                  controlPoint2: P(s * w * 0.5, -0.27 * L))
        fin.close()
        NSGradient(starting: rgb(0xF0957A), ending: rgb(0xB8503C))!.draw(in: fin, angle: s < 0 ? 0 : 180)
    }

    // 机身
    let body = NSBezierPath()
    body.move(to: P(0, 0.5 * L))
    body.curve(to: P(w / 2, 0), controlPoint1: P(w * 0.44, 0.42 * L), controlPoint2: P(w / 2, 0.20 * L))
    body.curve(to: P(w * 0.36, -0.30 * L), controlPoint1: P(w / 2, -0.14 * L), controlPoint2: P(w * 0.44, -0.24 * L))
    body.line(to: P(-w * 0.36, -0.30 * L))
    body.curve(to: P(-w / 2, 0), controlPoint1: P(-w * 0.44, -0.24 * L), controlPoint2: P(-w / 2, -0.14 * L))
    body.curve(to: P(0, 0.5 * L), controlPoint1: P(-w / 2, 0.20 * L), controlPoint2: P(-w * 0.44, 0.42 * L))
    body.close()
    NSGradient(colors: [rgb(0xFFFFFF), rgb(0xEDEFF4), rgb(0xB4B9C6)], atLocations: [0, 0.42, 1],
               colorSpace: .sRGB)!.draw(in: body, angle: 0)

    // 机头和底部色带
    NSGraphicsContext.saveGraphicsState()
    body.addClip()
    NSGradient(starting: rgb(0xF29A7E), ending: rgb(0xC4573F))!
        .draw(in: NSRect(x: -w, y: 0.30 * L, width: 2 * w, height: 0.3 * L), angle: 0)
    NSGradient(starting: rgb(0xF29A7E), ending: rgb(0xC4573F))!
        .draw(in: NSRect(x: -w, y: -0.31 * L, width: 2 * w, height: 0.07 * L), angle: 0)
    NSGraphicsContext.restoreGraphicsState()

    // 舷窗
    let wc = P(0, 0.11 * L)
    let ring = 0.098 * L, glass = 0.072 * L
    NSGradient(starting: rgb(0xD9DDE6), ending: rgb(0x7D8494))!
        .draw(in: NSBezierPath(ovalIn: NSRect(x: wc.x - ring, y: wc.y - ring, width: ring * 2, height: ring * 2)), angle: -45)
    let glassPath = NSBezierPath(ovalIn: NSRect(x: wc.x - glass, y: wc.y - glass, width: glass * 2, height: glass * 2))
    NSGradient(starting: rgb(0x8FE0FF), ending: rgb(0x2457C9))!
        .draw(in: glassPath, relativeCenterPosition: NSPoint(x: -0.35, y: 0.35))
    rgb(0xFFFFFF, 0.85).setFill()
    NSBezierPath(ovalIn: NSRect(x: wc.x - glass * 0.55, y: wc.y + glass * 0.12, width: glass * 0.55, height: glass * 0.38)).fill()

    // 喷口
    let nozzle = NSBezierPath()
    nozzle.move(to: P(-0.085 * L, -0.30 * L))
    nozzle.line(to: P(0.085 * L, -0.30 * L))
    nozzle.line(to: P(0.10 * L, -0.36 * L))
    nozzle.line(to: P(-0.10 * L, -0.36 * L))
    nozzle.close()
    NSGradient(starting: rgb(0x6B7180), ending: rgb(0x343844))!.draw(in: nozzle, angle: 0)

    NSGraphicsContext.restoreGraphicsState()
}

// MARK: 底板

func drawBase(space: Bool, content: () -> Void) {
    let body = NSRect(x: inset, y: inset, width: S, height: S)
    let shape = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.set()
    rgb(0x15161B).setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    if space {
        NSGradient(starting: rgb(0x0C0E1E), ending: rgb(0x2C2F6B))!.draw(in: body, angle: 90)
        // 火箭后面的光晕
        let ctx = NSGraphicsContext.current!.cgContext
        let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [rgb(0x8C86FF, 0.38).cgColor, rgb(0x8C86FF, 0.12).cgColor, rgb(0x8C86FF, 0).cgColor] as CFArray,
                              locations: [0, 0.45, 1])!
        let c = R(0.60, 0.60)
        ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: S * 0.48, options: [])
        // 星星
        let stars: [(CGFloat, CGFloat, CGFloat)] = [
            (0.16, 0.84, 7), (0.30, 0.70, 4), (0.44, 0.90, 5), (0.82, 0.18, 6), (0.88, 0.42, 4),
            (0.12, 0.56, 4), (0.62, 0.12, 4), (0.92, 0.86, 5), (0.70, 0.94, 3), (0.24, 0.92, 3),
        ]
        for (x, y, r) in stars {
            rgb(0xFFFFFF, r > 5 ? 0.85 : 0.55).setFill()
            NSBezierPath(ovalIn: NSRect(x: R(x, y).x - r, y: R(x, y).y - r, width: r * 2, height: r * 2)).fill()
        }
    } else {
        NSGradient(starting: rgb(0x0F0F13), ending: rgb(0x2A2B34))!.draw(in: body, angle: 90)
    }
    content()
    // 顶部玻璃高光
    NSGradient(starting: NSColor.white.withAlphaComponent(0), ending: NSColor.white.withAlphaComponent(0.14))!
        .draw(in: NSRect(x: body.minX, y: body.midY, width: S, height: S * 0.5), angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    NSColor.white.withAlphaComponent(0.16).setStroke()
    let border = NSBezierPath(roundedRect: body.insetBy(dx: 2, dy: 2), xRadius: radius - 2, yRadius: radius - 2)
    border.lineWidth = 4
    border.stroke()
}

// MARK: 旧版 E

func drawE() {
    drawBase(space: false) {
        let chevron = ["ww    ", " ww   ", "  ww  ", "   ww ", "    ww", "   ww ", "  ww  ", " ww   ", "ww    "]
        let u = S * 0.46 / 16
        let h = u * CGFloat(chevron.count)
        let left = inset + S * 0.185
        let top = inset + (S + h) / 2
        rgb(0xF2F2F5).setFill()
        for (y, row) in chevron.enumerated() {
            for (x, ch) in row.enumerated() where ch == "w" {
                NSRect(x: left + CGFloat(x) * u, y: top - CGFloat(y + 1) * u, width: u + 0.5, height: u + 0.5).fill()
            }
        }
        let block = S / 22 * 1.6
        for (i, hex) in [0xE08A6A, 0xD6DAE2, 0xA9B1BC, 0x5CC2C7, 0xB98AF2].enumerated() {
            rgb(UInt32(hex)).setFill()
            NSRect(x: inset + S * 0.455 + CGFloat(i) * block, y: top - h, width: block + 0.5, height: block).fill()
        }
    }
}

let image = NSImage(size: NSSize(width: canvas, height: canvas), flipped: false) { _ in
    switch variant {
    case "R2":
        drawBase(space: false) {
            drawRocket(at: R(0.57, 0.57), length: S * 0.60, angle: -45, trails: trailColors, style: .pixel, trailLength: 1.25)
        }
    case "R3":
        drawBase(space: true) {
            drawRocket(at: R(0.30, 0.66), length: S * 0.27, angle: -45, trails: [0x5CC2C7], style: .smooth, trailLength: 2.2)
            drawRocket(at: R(0.68, 0.30), length: S * 0.27, angle: -45, trails: [0xB98AF2], style: .smooth, trailLength: 2.2)
            drawRocket(at: R(0.60, 0.60), length: S * 0.46, angle: -45, trails: [0xF2C94C, 0xE08A6A], style: .smooth, trailLength: 1.9)
        }
    case "E":
        drawE()
    default:
        drawBase(space: true) {
            drawRocket(at: R(0.57, 0.57), length: S * 0.60, angle: -45, trails: trailColors, style: .smooth, trailLength: 1.25)
        }
    }
    return true
}

let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outPath))
