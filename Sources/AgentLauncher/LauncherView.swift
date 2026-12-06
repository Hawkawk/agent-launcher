import AppKit
import Observation
import SwiftUI

/// 一个列表实例（主面板、托盘各一个）的搜索与选中状态
@Observable
final class LauncherModel {
    let store: AgentStore
    var query = "" {
        didSet { if oldValue != query { selection = 0 } }
    }
    var selection = 0
    /// 托盘底部按钮的悬停项
    var hoveredFooter: String?
    /// 每次弹出时 +1，用来重新聚焦搜索框
    var showToken = 0

    init(store: AgentStore) { self.store = store }

    var results: [Agent] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.agents }
        return store.agents.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.command.localizedCaseInsensitiveContains(q)
                || $0.directory.localizedCaseInsensitiveContains(q)
        }
    }

    var selected: Agent? {
        let r = results
        return r.indices.contains(selection) ? r[selection] : nil
    }

    func move(_ delta: Int) {
        let n = results.count
        guard n > 0 else { return }
        selection = (selection + delta + n) % n
    }

    func reset() {
        query = ""
        selection = 0
        showToken += 1
    }

    func shortcut(for agent: Agent) -> Int? {
        guard let i = store.agents.firstIndex(of: agent), i < 9 else { return nil }
        return i + 1
    }
}

struct LauncherActions {
    var launch: (Agent, LaunchMode) -> Void
    var openMain: () -> Void
    var openSettings: () -> Void
    var quit: () -> Void
}

/// 列表本体：compact = 托盘弹出的紧凑版
struct LauncherView: View {
    @Bindable var model: LauncherModel
    let compact: Bool
    let actions: LauncherActions
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            if !compact { Divider().opacity(0.6) }
            list
            if let error = model.store.loadError {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }
            if compact { compactFooter } else { panelFooter }
        }
        .frame(width: compact ? 340 : 560)
        .onAppear { searchFocused = true }
        .onChange(of: model.showToken) { searchFocused = true }
    }

    // MARK: 搜索框

    private var searchBar: some View {
        HStack(spacing: compact ? 9 : 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: compact ? 13 : 18, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("搜索 Agent…", text: $model.query)
                .textFieldStyle(.plain)
                .font(.system(size: compact ? 13 : 20))
                .focused($searchFocused)
            if !compact {
                Text("Ghostty")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.18)))
            }
        }
        .padding(.horizontal, compact ? 11 : 20)
        .padding(.vertical, compact ? 7 : 16)
        .background {
            if compact {
                RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.white.opacity(0.08))
            }
        }
        .padding(compact ? EdgeInsets(top: 10, leading: 10, bottom: 4, trailing: 10) : EdgeInsets())
    }

    // MARK: 列表

    @ViewBuilder private var list: some View {
        let results = model.results
        if results.isEmpty {
            Text("没有匹配的 Agent")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 20 : 32)
        } else {
            let rows = VStack(spacing: compact ? 1 : 2) {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, agent in
                    AgentRow(
                        agent: agent,
                        shortcut: model.shortcut(for: agent),
                        selected: index == model.selection,
                        compact: compact
                    )
                    .onTapGesture {
                        actions.launch(agent, Preferences.shared.mode(alternate: NSEvent.modifierFlags.contains(.command)))
                    }
                    .onHover { inside in
                        if inside { model.selection = index }
                    }
                }
            }
            .padding(compact ? 6 : 8)
            .animation(.easeOut(duration: 0.12), value: model.selection)
            if results.count > 7 {
                ScrollViewReader { proxy in
                    ScrollView { rows }
                        .frame(maxHeight: compact ? 330 : 490)
                        .onChange(of: model.selection) {
                            if let selected = model.selected { proxy.scrollTo(selected.id) }
                        }
                }
            } else {
                rows
            }
        }
    }

    // MARK: 底栏

    private var panelFooter: some View {
        HStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 18, height: 18)
                Text("Agent Launcher")
            }
            Spacer()
            Text(Preferences.shared.defaultMode == .window ? "↩ 新窗口" : "↩ 新标签页")
            Text(Preferences.shared.defaultMode == .window ? "⌘↩ 新标签页" : "⌘↩ 新窗口")
            Text("Esc 关闭")
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(.black.opacity(0.12))
        .overlay(alignment: .top) { Divider().opacity(0.6) }
    }

    private var compactFooter: some View {
        VStack(spacing: 0) {
            Divider().padding(.horizontal, 12).padding(.bottom, 4)
            FooterButton(title: "打开主窗口", shortcut: "⌘O", model: model, action: actions.openMain)
            FooterButton(title: "设置…", shortcut: "⌘,", model: model, action: actions.openSettings)
            FooterButton(title: "退出", shortcut: "⌘Q", model: model, action: actions.quit)
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 7)
    }
}

struct AgentRow: View {
    let agent: Agent
    let shortcut: Int?
    let selected: Bool
    let compact: Bool

    var body: some View {
        let tint = agent.tintColor
        let radius: CGFloat = compact ? 11 : 16
        HStack(spacing: compact ? 10 : 14) {
            MascotView(name: agent.mascot, size: compact ? 30 : 46)
                .frame(width: compact ? 36 : 54, height: compact ? 36 : 54)
                .background(
                    RoundedRectangle(cornerRadius: compact ? 9 : 14, style: .continuous)
                        .fill(tint.opacity(0.15))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: compact ? 9 : 14, style: .continuous)
                        .strokeBorder(.white.opacity(0.08))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(agent.name)
                    .font(.system(size: compact ? 13 : 15, weight: .semibold))
                Text(compact ? agent.displayDirectory : "\(agent.displayDirectory)  ·  $ \(agent.command)")
                    .font(.system(size: compact ? 11 : 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 8)
            if let shortcut {
                Text("⌘\(shortcut)")
                    .font(.system(size: compact ? 11 : 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, compact ? 0 : 7)
                    .padding(.vertical, 3)
                    .background {
                        if !compact {
                            RoundedRectangle(cornerRadius: 6).fill(.white.opacity(0.07))
                        }
                    }
            }
        }
        .padding(.leading, compact ? 6 : 8)
        .padding(.trailing, compact ? 8 : 12)
        .padding(.vertical, compact ? 4 : 8)
        .background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(selected ? tint.opacity(0.22) : .clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(selected ? tint.opacity(0.55) : .clear, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}

struct FooterButton: View {
    let title: String
    let shortcut: String
    let model: LauncherModel
    let action: () -> Void
    private var hovering: Bool { model.hoveredFooter == title }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Text(shortcut).foregroundStyle(.secondary).font(.system(size: 12))
            }
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(hovering ? .white.opacity(0.1) : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside { model.hoveredFooter = title } else if hovering { model.hoveredFooter = nil }
        }
    }
}

/// 主面板：Liquid Glass 背景，内容贴顶，四周留出阴影空间
struct PanelRoot: View {
    let model: LauncherModel
    let actions: LauncherActions

    var body: some View {
        LauncherView(model: model, compact: false, actions: actions)
            .glassEffect(.regular.tint(.black.opacity(0.18)), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
