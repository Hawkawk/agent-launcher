import AppKit
import Observation
import ServiceManagement
import SwiftUI

/// 设置窗口的界面状态（这个工具链用不了 @State，状态都放在这里）
@MainActor
@Observable
final class SettingsModel {
    let store: AgentStore
    let prefs: Preferences
    var selectedID: UUID?

    var recording = false
    var hotKeyError: String?
    @ObservationIgnored private var recordMonitor: Any?
    @ObservationIgnored weak var recordingWindow: NSWindow?

    var loginStatus: SMAppService.Status = .notRegistered
    var loginError: String?

    init(store: AgentStore, prefs: Preferences) {
        self.store = store
        self.prefs = prefs
        selectedID = store.agents.first?.id
        refreshLogin()
    }

    // MARK: CLI 列表

    var selectedAgent: Binding<Agent>? {
        guard let id = selectedID, let current = store.agents.first(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { [store] in store.agents.first(where: { $0.id == id }) ?? current },
            set: { [store] new in
                if let i = store.agents.firstIndex(where: { $0.id == id }), store.agents[i] != new {
                    store.agents[i] = new
                }
            }
        )
    }

    func addAgent() {
        let agent = Agent(name: "新 CLI", command: "", directory: "~/workspace/", mascot: nil, tint: "#8E8E93")
        store.agents.append(agent)
        selectedID = agent.id
    }

    func removeSelected() {
        guard let id = selectedID, let i = store.agents.firstIndex(where: { $0.id == id }) else { return }
        store.agents.remove(at: i)
        selectedID = store.agents.isEmpty ? nil : store.agents[min(i, store.agents.count - 1)].id
    }

    func move(from source: IndexSet, to destination: Int) {
        store.agents.move(fromOffsets: source, toOffset: destination)
    }

    func restoreDefaults() {
        let alert = NSAlert()
        alert.messageText = "恢复默认 CLI 列表？"
        alert.informativeText = "当前列表会被替换成内置的 5 个 CLI。"
        alert.addButton(withTitle: "恢复默认")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        store.restoreDefaults()
        selectedID = store.agents.first?.id
    }

    func revealConfig() {
        store.ensureConfig()
        NSWorkspace.shared.activateFileViewerSelecting([AgentStore.configURL])
    }

    func chooseDirectory(for agent: Binding<Agent>) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "选择"
        let current = URL(fileURLWithPath: agent.wrappedValue.expandedDirectory)
        panel.directoryURL = FileManager.default.fileExists(atPath: current.path)
            ? current : FileManager.default.homeDirectoryForCurrentUser.appending(path: "workspace")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let home = NSHomeDirectory()
        agent.wrappedValue.directory = url.path.hasPrefix(home) ? "~" + url.path.dropFirst(home.count) : url.path
    }

    // MARK: 登录时启动

    func refreshLogin() { loginStatus = LoginItem.status }

    func setLogin(_ enabled: Bool) {
        loginError = nil
        do {
            try LoginItem.set(enabled)
        } catch {
            loginError = "设置失败：\(error.localizedDescription)"
        }
        refreshLogin()
    }

    // MARK: 快捷键录制

    func toggleRecording() { recording ? stopRecording() : startRecording() }

    func startRecording() {
        hotKeyError = nil
        recording = true
        HotKeyCenter.shared.register(nil)  // 录制期间先停用，避免按到旧快捷键直接触发
        recordMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            nonisolated(unsafe) let ev = event
            nonisolated(unsafe) var result: NSEvent? = nil
            MainActor.assumeIsolated { result = self.capture(ev) }
            return result
        }
    }

    func stopRecording() {
        if let recordMonitor { NSEvent.removeMonitor(recordMonitor) }
        recordMonitor = nil
        recording = false
        HotKeyCenter.shared.register(prefs.hotKey)
    }

    func clearHotKey() {
        hotKeyError = nil
        prefs.hotKey = nil
    }

    private func capture(_ event: NSEvent) -> NSEvent? {
        if let recordingWindow, event.window !== recordingWindow { return event }
        let plain = event.modifierFlags.intersection([.control, .option, .shift, .command]).isEmpty
        if plain && event.keyCode == 53 { stopRecording(); return nil }                   // Esc 取消
        if plain && (event.keyCode == 51 || event.keyCode == 117) {                      // ⌫ 清除
            prefs.hotKey = nil
            stopRecording()
            return nil
        }
        guard let hotKey = HotKey(event: event) else {
            hotKeyError = "需要包含 ⌘、⌥ 或 ⌃ 中的至少一个"
            return nil
        }
        if HotKeyCenter.shared.register(hotKey) {
            hotKeyError = nil
            prefs.hotKey = hotKey
        } else {
            hotKeyError = "\(hotKey.display) 已被其他 App 占用，换一个试试"
        }
        stopRecording()
        return nil
    }

    // MARK: Ghostty

    var ghosttyInstalled: Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.mitchellh.ghostty") != nil
    }

    func openAutomationSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
    }
}

// MARK: - 通用

struct GeneralSettingsView: View {
    @Bindable var model: SettingsModel
    @Bindable var prefs: Preferences

    static let size = CGSize(width: 540, height: 600)

    var body: some View {
        Form {
            Section("启动") {
                Toggle("登录时自动启动", isOn: Binding(
                    get: { model.loginStatus == .enabled || model.loginStatus == .requiresApproval },
                    set: { model.setLogin($0) }
                ))
                if model.loginStatus == .requiresApproval {
                    HStack {
                        Text("需要在系统设置里允许后才会生效")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("打开登录项设置…") { SMAppService.openSystemSettingsLoginItems() }
                    }
                }
                if let error = model.loginError {
                    Text(error).foregroundStyle(.red)
                }
            }

            Section {
                Toggle("在 Dock 中显示图标", isOn: $prefs.showDockIcon)
                    .disabled(!prefs.showMenuBarIcon)
                Toggle("在菜单栏显示图标", isOn: $prefs.showMenuBarIcon)
                    .disabled(!prefs.showDockIcon)
            } header: {
                Text("显示")
            } footer: {
                Text("两者至少保留一个。隐藏 Dock 图标后，可以用菜单栏图标或全局快捷键打开。")
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("唤出主面板") {
                    HotKeyRecorder(model: model, prefs: prefs)
                }
                if let error = model.hotKeyError {
                    Text(error).foregroundStyle(.orange)
                }
                Picker("↩ 回车 / 单击时", selection: $prefs.defaultMode) {
                    Text("在新窗口中打开").tag(LaunchMode.window)
                    Text("在当前窗口的新标签页中打开").tag(LaunchMode.tab)
                }
            } header: {
                Text("快捷键与打开方式")
            } footer: {
                Text("按住 ⌘ 时使用另一种方式。Dock 菜单和 ⌘1–9 也按这里的设置打开。")
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("Ghostty") {
                    if model.ghosttyInstalled {
                        Label("已安装", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("没有找到 Ghostty.app", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
                LabeledContent("自动化权限") {
                    Button("打开系统设置…") { model.openAutomationSettings() }
                }
            } header: {
                Text("终端")
            } footer: {
                Text("如果启动时提示没有权限，请在「隐私与安全性 › 自动化」里允许 Agent Launcher 控制 Ghostty。")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

struct HotKeyRecorder: View {
    let model: SettingsModel
    let prefs: Preferences

    var body: some View {
        HStack(spacing: 6) {
            Button {
                model.toggleRecording()
            } label: {
                Text(model.recording ? "请按下快捷键…" : (prefs.hotKey?.display ?? "点击录制"))
                    .font(.system(size: 13, weight: prefs.hotKey == nil || model.recording ? .regular : .medium))
                    .foregroundStyle(model.recording || prefs.hotKey == nil ? .secondary : .primary)
                    .frame(minWidth: 110)
            }
            .help(model.recording ? "Esc 取消，⌫ 清除" : "点击后按下新的快捷键")
            if prefs.hotKey != nil && !model.recording {
                Button {
                    model.clearHotKey()
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("清除快捷键")
            }
        }
    }
}

// MARK: - CLI 列表

struct CLISettingsView: View {
    @Bindable var model: SettingsModel

    static let size = CGSize(width: 780, height: 640)

    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 230)
            Divider()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(selection: $model.selectedID) {
                ForEach(model.store.agents) { agent in
                    HStack(spacing: 10) {
                        if let image = Mascots.menuImage(agent.mascot, points: 26) {
                            Image(nsImage: image)
                                .frame(width: 30, height: 30)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(agent.tintColor.opacity(0.18))
                                )
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(agent.name.isEmpty ? "未命名" : agent.name)
                                .font(.system(size: 13, weight: .medium))
                            Text(agent.command.isEmpty ? "未填写命令" : "$ " + agent.command)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 3)
                    .tag(agent.id)
                }
                .onMove { model.move(from: $0, to: $1) }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)

            Divider()
            HStack(spacing: 2) {
                Button { model.addAgent() } label: {
                    Image(systemName: "plus").frame(width: 24, height: 20)
                }
                .help("添加 CLI")
                Button { model.removeSelected() } label: {
                    Image(systemName: "minus").frame(width: 24, height: 20)
                }
                .help("删除选中的 CLI")
                .disabled(model.selectedID == nil)
                Spacer()
                Menu {
                    Button("在 Finder 中显示 agents.json") { model.revealConfig() }
                    Divider()
                    Button("恢复默认列表…") { model.restoreDefaults() }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            Text("拖动可调整顺序，前 9 个对应 ⌘1–9")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.bottom, 8)
        }
    }

    @ViewBuilder private var detail: some View {
        if let agent = model.selectedAgent {
            AgentEditor(agent: agent, model: model)
        } else {
            ContentUnavailableView(
                "没有选中的 CLI",
                systemImage: "terminal",
                description: Text("在左侧选择一个，或点 + 添加")
            )
        }
    }
}

struct AgentEditor: View {
    @Binding var agent: Agent
    let model: SettingsModel

    static let swatches = [
        "#E08A6A", "#D6DAE2", "#A9B1BC", "#5CC2C7", "#B98AF2",
        "#6FCF97", "#F2C94C", "#EB5757", "#5B9CF2", "#F28AB2",
    ]

    var body: some View {
        Form {
            Section("预览") {
                AgentRow(
                    agent: agent,
                    shortcut: model.store.agents.firstIndex(where: { $0.id == agent.id }).flatMap { $0 < 9 ? $0 + 1 : nil },
                    selected: true,
                    compact: false
                )
                .allowsHitTesting(false)
            }

            Section {
                TextField("名称", text: $agent.name, prompt: Text("例如 Claude"))
                TextField("命令", text: $agent.command, prompt: Text("例如 claude"))
                    .font(.system(.body, design: .monospaced))
                LabeledContent("工作目录") {
                    HStack(spacing: 6) {
                        TextField("工作目录", text: $agent.directory, prompt: Text("~/workspace/…"))
                            .labelsHidden()
                            .font(.system(.body, design: .monospaced))
                        Button("选择…") { model.chooseDirectory(for: $agent) }
                    }
                }
            } header: {
                Text("启动")
            } footer: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("会在 Ghostty 里执行：cd \(agent.directory.isEmpty ? "~" : agent.directory) && \(agent.command)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                    if agent.command.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text("命令不能为空").foregroundStyle(.red)
                    } else if !FileManager.default.fileExists(atPath: agent.expandedDirectory) {
                        Text("目录还不存在，第一次启动时会自动创建").foregroundStyle(.orange)
                    }
                }
                .font(.system(size: 11))
            }

            Section("图标") {
                MascotPicker(selection: $agent.mascot, tint: agent.tintColor)
            }

            Section("颜色") {
                HStack(spacing: 8) {
                    ForEach(Self.swatches, id: \.self) { hex in
                        let selected = agent.tint?.uppercased() == hex
                        Circle()
                            .fill(Color(hex: hex) ?? .gray)
                            .frame(width: 20, height: 20)
                            .overlay(Circle().strokeBorder(.white.opacity(selected ? 0.95 : 0.12), lineWidth: selected ? 2 : 1))
                            .padding(2)
                            .contentShape(Circle())
                            .onTapGesture { agent.tint = hex }
                            .help(hex)
                    }
                    Spacer(minLength: 4)
                    ColorPicker("自定义", selection: Binding(
                        get: { Color(hex: agent.tint) ?? .gray },
                        set: { agent.tint = $0.hexString }
                    ), supportsOpacity: false)
                    .labelsHidden()
                    .help("自定义颜色")
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct MascotPicker: View {
    @Binding var selection: String?
    let tint: Color

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 44), spacing: 6)], spacing: 6) {
            cell(nil)
            ForEach(Mascots.available, id: \.self) { cell($0) }
        }
        .padding(.vertical, 2)
    }

    private func cell(_ name: String?) -> some View {
        let selected = (selection ?? "") == (name ?? "")
        return ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(selected ? tint.opacity(0.25) : .white.opacity(0.05))
            if let name, let image = Mascots.menuImage(name, points: 32) {
                Image(nsImage: image)
            } else {
                Image(systemName: "terminal")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 42, height: 42)
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(selected ? tint : .white.opacity(0.08), lineWidth: selected ? 2 : 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { selection = name }
        .help(name ?? "不用 mascot（终端图标）")
    }
}

// MARK: - 关于

struct AboutSettingsView: View {
    static let size = CGSize(width: 540, height: 380)

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "版本 \(short)（\(build)）"
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
            Text("Agent Launcher")
                .font(.system(size: 22, weight: .semibold))
            Text(version)
                .foregroundStyle(.secondary)
            Text("一键在 Ghostty 里打开常用的 AI CLI")
                .padding(.top, 2)
            Divider().frame(width: 320).padding(.vertical, 10)
            HStack(spacing: 4) {
                Text("Mascot 像素动画来自")
                Link("CodeIsland", destination: URL(string: "https://github.com/wxtsky/CodeIsland")!)
            }
            Text("MIT License © 2026 wxtsky")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
