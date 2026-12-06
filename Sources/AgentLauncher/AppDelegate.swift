import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let store = AgentStore()
    private let prefs = Preferences.shared
    private lazy var panelModel = LauncherModel(store: store)
    private lazy var trayModel = LauncherModel(store: store)
    private var panel: LauncherPanel!
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private var keyMonitor: Any?
    private var settingsWindow: SettingsWindowController?
    private var launchedAtLogin = false

    // MARK: 生命周期

    func applicationWillFinishLaunching(_ notification: Notification) {
        launchedAtLogin = LoginItem.launchedAtLogin
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMainMenu()

        panel = LauncherPanel(rootView: PanelRoot(model: panelModel, actions: actions))
        panel.delegate = self

        setupStatusItem()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            nonisolated(unsafe) let ev = event
            nonisolated(unsafe) var result: NSEvent? = nil
            MainActor.assumeIsolated { result = self.handleKey(ev) }
            return result
        }

        HotKeyCenter.shared.action = { [weak self] in self?.toggleMainPanel() }
        prefs.onChange = { [weak self] in self?.applyPreferences() }
        applyPreferences()

        // 开机自启时安静地待在后台
        if !launchedAtLogin { showPanel() }
    }

    /// 把偏好设置应用到 Dock 图标、菜单栏图标和全局快捷键
    private func applyPreferences() {
        statusItem.isVisible = prefs.showMenuBarIcon
        HotKeyCenter.shared.register(prefs.hotKey)
        let policy: NSApplication.ActivationPolicy = prefs.showDockIcon ? .regular : .accessory
        if NSApp.activationPolicy() != policy {
            NSApp.setActivationPolicy(policy)
            // 切换后系统会把 App 放到后台，把设置窗口拉回前面
            DispatchQueue.main.async { [weak self] in
                NSApp.activate()
                self?.settingsWindow?.window?.makeKeyAndOrderFront(nil)
            }
        }
    }

    /// 点 Dock 图标
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanel()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// 面板失去焦点就收起
    func windowDidResignKey(_ notification: Notification) {
        if (notification.object as? NSWindow) === panel { panel.orderOut(nil) }
    }

    private var actions: LauncherActions {
        LauncherActions(
            launch: { [weak self] agent, mode in self?.launch(agent, mode) },
            openMain: { [weak self] in self?.showPanel() },
            openSettings: { [weak self] in self?.showSettings(nil) },
            quit: { NSApp.terminate(nil) }
        )
    }

    // MARK: 主面板

    func showPanel() {
        popover.performClose(nil)
        store.reload()
        panelModel.reset()
        panel.present()
    }

    @objc private func showPanelAction(_ sender: Any?) { showPanel() }

    /// 全局快捷键：面板在前台就收起，否则打开
    private func toggleMainPanel() {
        if panel.isVisible && panel.isKeyWindow {
            panel.orderOut(nil)
        } else {
            showPanel()
        }
    }

    // MARK: 启动

    func launch(_ agent: Agent, _ mode: LaunchMode) {
        panel.orderOut(nil)
        popover.performClose(nil)
        DispatchQueue.global(qos: .userInitiated).async {
            guard let message = GhosttyLauncher.launch(agent, mode: mode) else { return }
            DispatchQueue.main.async {
                NSApp.activate()
                let alert = NSAlert()
                alert.messageText = "无法启动 \(agent.name)"
                alert.informativeText = message
                alert.runModal()
            }
        }
    }

    // MARK: 键盘

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        let model: LauncherModel
        let inTray: Bool
        if event.window === panel {
            model = panelModel
            inTray = false
        } else if let w = popover.contentViewController?.view.window, event.window === w {
            model = trayModel
            inTray = true
        } else {
            return event
        }
        // 输入法正在拼写时，按键交给输入法
        if let editor = event.window?.firstResponder as? NSTextView, editor.hasMarkedText() { return event }

        let cmd = event.modifierFlags.contains(.command)
        switch event.keyCode {
        case 126: model.move(-1); return nil                       // ↑
        case 125: model.move(1); return nil                        // ↓
        case 36, 76:                                               // ↩
            if let agent = model.selected { launch(agent, prefs.mode(alternate: cmd)) }
            return nil
        case 53:                                                   // Esc
            if inTray { popover.performClose(nil) } else { panel.orderOut(nil) }
            return nil
        default:
            break
        }
        if cmd, let ch = event.charactersIgnoringModifiers, let n = Int(ch),
           n >= 1, n <= min(9, store.agents.count) {
            launch(store.agents[n - 1], prefs.defaultMode)
            return nil
        }
        return event
    }

    // MARK: 托盘

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = StatusIcon.make()
        statusItem.button?.target = self
        statusItem.button?.action = #selector(toggleTray(_:))

        let host = NSHostingController(rootView: LauncherView(model: trayModel, compact: true, actions: actions))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.appearance = NSAppearance(named: .darkAqua)
    }

    @objc private func toggleTray(_ sender: Any?) {
        if popover.isShown {
            popover.performClose(sender)
            return
        }
        guard let button = statusItem.button else { return }
        panel.orderOut(nil)
        store.reload()
        trayModel.reset()
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    // MARK: Dock 右键菜单（系统会自动在下面加上「选项」和「退出」）

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        store.reload()
        let menu = NSMenu()
        menu.addItem(.sectionHeader(title: prefs.defaultMode == .window ? "在 Ghostty 新窗口中打开" : "在 Ghostty 新标签页中打开"))
        for (index, agent) in store.agents.enumerated() {
            let item = NSMenuItem(title: agent.name, action: #selector(dockLaunch(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.image = Mascots.menuImage(agent.mascot)
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let open = NSMenuItem(title: "打开 Agent Launcher", action: #selector(showPanelAction(_:)), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
        let settings = NSMenuItem(title: "设置…", action: #selector(showSettingsAction(_:)), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        return menu
    }

    @objc private func dockLaunch(_ sender: NSMenuItem) {
        guard store.agents.indices.contains(sender.tag) else { return }
        launch(store.agents[sender.tag], prefs.defaultMode)
    }

    // MARK: 设置

    func showSettings(_ tab: SettingsTab?) {
        panel.orderOut(nil)
        popover.performClose(nil)
        if settingsWindow == nil {
            settingsWindow = SettingsWindowController(model: SettingsModel(store: store, prefs: prefs))
        }
        settingsWindow?.show(tab)
    }

    @objc private func showSettingsAction(_ sender: Any?) { showSettings(nil) }
    @objc private func showAgentsSettings(_ sender: Any?) { showSettings(.agents) }
    @objc private func showAbout(_ sender: Any?) { showSettings(.about) }

    // MARK: 主菜单（⌘Q、⌘, 以及搜索框的复制粘贴）

    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "关于 Agent Launcher", action: #selector(showAbout(_:)), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "设置…", action: #selector(showSettingsAction(_:)), keyEquivalent: ",").target = self
        appMenu.addItem(withTitle: "编辑 CLI 列表…", action: #selector(showAgentsSettings(_:)), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "打开主窗口", action: #selector(showPanelAction(_:)), keyEquivalent: "o").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 Agent Launcher", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "隐藏其他", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
            .keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "全部显示", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 Agent Launcher", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        main.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "窗口")
        windowMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)
        NSApp.windowsMenu = windowMenu

        return main
    }
}
