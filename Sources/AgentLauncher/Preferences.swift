import AppKit
import Carbon.HIToolbox
import Observation
import ServiceManagement

enum LaunchMode: String, Hashable { case window, tab }

/// 偏好设置，存在 UserDefaults（local.hawk.agent-launcher）
@MainActor
@Observable
final class Preferences {
    static let shared = Preferences()

    /// 任一设置改变后调用（AppDelegate 用来应用 Dock / 菜单栏 / 快捷键）
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults = UserDefaults.standard

    var showDockIcon: Bool {
        didSet { defaults.set(showDockIcon, forKey: "showDockIcon"); onChange?() }
    }
    var showMenuBarIcon: Bool {
        didSet { defaults.set(showMenuBarIcon, forKey: "showMenuBarIcon"); onChange?() }
    }
    /// 回车 / 单击 / Dock 菜单 / ⌘1–9 的打开方式，按住 ⌘ 用另一种
    var defaultMode: LaunchMode {
        didSet { defaults.set(defaultMode.rawValue, forKey: "defaultMode"); onChange?() }
    }
    /// 唤出主面板的全局快捷键
    var hotKey: HotKey? {
        didSet {
            defaults.set(hotKey.flatMap { try? JSONEncoder().encode($0) }, forKey: "hotKey")
            onChange?()
        }
    }

    private init() {
        defaults.register(defaults: ["showDockIcon": true, "showMenuBarIcon": true, "defaultMode": "window"])
        showDockIcon = defaults.bool(forKey: "showDockIcon")
        showMenuBarIcon = defaults.bool(forKey: "showMenuBarIcon")
        defaultMode = LaunchMode(rawValue: defaults.string(forKey: "defaultMode") ?? "") ?? .window
        hotKey = defaults.data(forKey: "hotKey").flatMap { try? JSONDecoder().decode(HotKey.self, from: $0) }
        // 两个入口都关掉就没法打开了，兜底恢复菜单栏图标
        if !showDockIcon && !showMenuBarIcon { showMenuBarIcon = true }
    }

    func mode(alternate: Bool) -> LaunchMode {
        guard alternate else { return defaultMode }
        return defaultMode == .window ? .tab : .window
    }
}

// MARK: - 全局快捷键

struct HotKey: Codable, Equatable {
    var keyCode: UInt32
    /// NSEvent.ModifierFlags 原始值（只含 ⌃⌥⇧⌘）
    var modifiers: UInt
    var display: String

    private static let names: [UInt16: String] = [
        49: "Space", 36: "↩", 48: "⇥", 51: "⌫", 117: "⌦", 53: "Esc",
        123: "←", 124: "→", 125: "↓", 126: "↑", 115: "Home", 119: "End", 116: "PgUp", 121: "PgDn",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
    ]
    private static let functionKeys: Set<UInt16> = [122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111]

    /// 从按键事件生成；没有 ⌘⌥⌃（F 键除外）返回 nil
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection([.control, .option, .shift, .command])
        guard !flags.intersection([.control, .option, .command]).isEmpty
            || Self.functionKeys.contains(event.keyCode) else { return nil }
        var text = ""
        if flags.contains(.control) { text += "⌃" }
        if flags.contains(.option) { text += "⌥" }
        if flags.contains(.shift) { text += "⇧" }
        if flags.contains(.command) { text += "⌘" }
        let key = Self.names[event.keyCode]
            ?? event.charactersIgnoringModifiers?.uppercased().trimmingCharacters(in: .whitespaces)
        guard let key, !key.isEmpty else { return nil }
        keyCode = UInt32(event.keyCode)
        modifiers = flags.rawValue
        display = text + (key.count > 1 && !text.isEmpty ? " " + key : key)
    }

    var carbonModifiers: UInt32 {
        let flags = NSEvent.ModifierFlags(rawValue: modifiers)
        var m: UInt32 = 0
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        return m
    }
}

/// 用 Carbon RegisterEventHotKey 注册，不需要辅助功能权限
@MainActor
final class HotKeyCenter {
    static let shared = HotKeyCenter()
    var action: (() -> Void)?
    private var ref: EventHotKeyRef?
    private var handlerInstalled = false

    /// 注册（nil = 取消）。被别的 App 占用时返回 false
    @discardableResult
    func register(_ hotKey: HotKey?) -> Bool {
        if let ref {
            UnregisterEventHotKey(ref)
            self.ref = nil
        }
        guard let hotKey else { return true }
        guard installHandler() else { return false }
        var newRef: EventHotKeyRef?
        let status = RegisterEventHotKey(
            hotKey.keyCode, hotKey.carbonModifiers,
            EventHotKeyID(signature: OSType(0x4147_4C4E), id: 1),  // 'AGLN'
            GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &newRef
        )
        ref = newRef
        return status == noErr
    }

    private func installHandler() -> Bool {
        if handlerInstalled { return true }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            MainActor.assumeIsolated { HotKeyCenter.shared.action?() }
            return noErr
        }, 1, &spec, nil, nil)
        handlerInstalled = status == noErr
        return handlerInstalled
    }
}

// MARK: - 登录时启动

enum LoginItem {
    static var status: SMAppService.Status { SMAppService.mainApp.status }

    static func set(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }

    /// 本次是不是作为登录项被系统启动的
    @MainActor
    static var launchedAtLogin: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
