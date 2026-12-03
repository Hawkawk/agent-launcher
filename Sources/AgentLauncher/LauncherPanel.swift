import AppKit
import SwiftUI

/// 类 Spotlight 的无边框浮动面板。窗口本身透明，玻璃卡片贴顶绘制，透明区域点击穿透。
final class LauncherPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    init<Content: View>(rootView: Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 760),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isMovableByWindowBackground = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: rootView)
        host.sizingOptions = []
        contentView = host
    }

    /// 在鼠标所在屏幕的上部居中弹出
    func present() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        if let visible = screen?.visibleFrame {
            let height = min(760, visible.height * 0.85)
            setFrame(
                NSRect(
                    x: visible.midX - frame.width / 2,
                    y: visible.maxY - visible.height * 0.14 - height,
                    width: frame.width,
                    height: height
                ),
                display: false
            )
        }
        NSApp.activate()
        makeKeyAndOrderFront(nil)
    }

    // Esc 交给 AppDelegate 的按键监听处理
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}
