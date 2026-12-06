import AppKit
import SwiftUI

/// 调试 / 出图用：把界面离屏渲染成 2 倍分辨率的透明底 PNG
///   AgentLauncher --snapshot <out.png> [--compact]
///   AgentLauncher --snapshot <out.png> --settings general|cli|about
enum Snapshot {
    @MainActor
    static func runIfRequested() -> Int32? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--snapshot") else { return nil }
        guard i + 1 < args.count else {
            fputs("--snapshot 需要指定输出路径。\n", stderr)
            return 1
        }
        _ = NSApplication.shared
        let compact = args.contains("--compact")
        let store = AgentStore()
        if let j = args.firstIndex(of: "--settings"), j + 1 < args.count {
            let model = SettingsModel(store: store, prefs: .shared)
            let view: AnyView
            switch args[j + 1] {
            case "cli": view = AnyView(CLISettingsView(model: model))
            case "about": view = AnyView(AboutSettingsView())
            default: view = AnyView(GeneralSettingsView(model: model, prefs: .shared))
            }
            return render(view.background(Color(red: 0.12, green: 0.12, blue: 0.14))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)), to: args[i + 1])
        }
        let model = LauncherModel(store: store)
        let actions = LauncherActions(launch: { _, _ in }, openMain: {}, openSettings: {}, quit: {})
        let content = LauncherView(model: model, compact: compact, actions: actions)
            .background(Color(red: 0.13, green: 0.13, blue: 0.16))
            .clipShape(RoundedRectangle(cornerRadius: compact ? 16 : 28, style: .continuous))
        return render(content, to: args[i + 1])
    }

    @MainActor
    private static func render<V: View>(_ content: V, to path: String) -> Int32 {
        let host = NSHostingView(rootView: content)
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame.size = host.fittingSize
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.backgroundColor = .clear
        window.isOpaque = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let scale = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(host.bounds.width) * scale, pixelsHigh: Int(host.bounds.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else {
            fputs("无法为快照创建位图：\(path)\n", stderr)
            return 1
        }
        rep.size = host.bounds.size
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            fputs("无法编码快照 PNG：\(path)\n", stderr)
            return 1
        }
        do {
            try png.write(to: URL(fileURLWithPath: path))
            return 0
        } catch {
            fputs("无法写入快照：\(path)：\(error.localizedDescription)\n", stderr)
            return 1
        }
    }
}
