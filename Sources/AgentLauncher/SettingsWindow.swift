import AppKit
import SwiftUI

enum SettingsTab: Int { case general, agents, about }

/// 系统风格的设置窗口：顶部工具栏图标切换「通用 / CLI 列表 / 关于」，切换时窗口按内容伸缩
@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    let model: SettingsModel
    private let tabs = SettingsTabController()

    init(model: SettingsModel) {
        self.model = model
        tabs.tabStyle = .toolbar
        tabs.addTab(GeneralSettingsView(model: model, prefs: model.prefs), size: GeneralSettingsView.size,
                    title: "通用", symbol: "gearshape")
        tabs.addTab(CLISettingsView(model: model), size: CLISettingsView.size,
                    title: "CLI 列表", symbol: "terminal")
        tabs.addTab(AboutSettingsView(), size: AboutSettingsView.size,
                    title: "关于", symbol: "info.circle")

        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .preference
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.setContentSize(GeneralSettingsView.size)
        super.init(window: window)
        window.delegate = self
        model.recordingWindow = window
        tabs.onSelectionChange = { [weak self] in
            if let self, self.model.recording { self.model.stopRecording() }
        }
        window.center()
        window.setFrameAutosaveName("AgentLauncherSettings")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ tab: SettingsTab?) {
        reloadAgents()
        model.refreshLogin()
        if let tab { tabs.selectedTabViewItemIndex = tab.rawValue }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if model.recording { model.stopRecording() }
    }

    func windowDidResignKey(_ notification: Notification) {
        if model.recording { model.stopRecording() }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        reloadAgents()
    }

    private func reloadAgents() {
        model.store.reload()
        if !model.store.agents.contains(where: { $0.id == model.selectedID }) {
            model.selectedID = model.store.agents.first?.id
        }
    }
}

final class SettingsTabController: NSTabViewController {
    var onSelectionChange: (() -> Void)?

    func addTab<Content: View>(_ view: Content, size: CGSize, title: String, symbol: String) {
        let host = NSHostingController(rootView: view)
        host.sizingOptions = []
        host.preferredContentSize = size
        host.view.frame.size = size
        host.title = title
        let item = NSTabViewItem(viewController: host)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        addTabViewItem(item)
    }

    override func tabView(_ tabView: NSTabView, didSelect item: NSTabViewItem?) {
        super.tabView(tabView, didSelect: item)
        onSelectionChange?()
        guard let size = item?.viewController?.preferredContentSize, let window = view.window else { return }
        // 保持左上角不动，按新页面的大小伸缩
        var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: size))
        frame.origin.x = window.frame.minX
        frame.origin.y = window.frame.maxY - frame.height
        window.setFrame(frame, display: true, animate: window.isVisible)
    }
}
