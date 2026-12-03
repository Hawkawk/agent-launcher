import AppKit
import Observation
import SwiftUI

/// 一个可启动的 CLI。配置保存在 ~/Library/Application Support/AgentLauncher/agents.json
struct Agent: Codable, Hashable, Identifiable {
    /// 仅在内存中区分条目（编辑名称时选中状态不丢），不写入文件
    var uid = UUID()
    var name: String
    var command: String
    /// 工作目录，支持 ~
    var directory: String
    /// 内置 mascot 名（见 Mascots.available），没有就显示终端图标
    var mascot: String?
    /// 选中时的强调色，如 "#E08A6A"
    var tint: String?

    enum CodingKeys: String, CodingKey { case name, command, directory, mascot, tint }

    var id: UUID { uid }

    var expandedDirectory: String { (directory as NSString).expandingTildeInPath }

    var displayDirectory: String {
        let home = NSHomeDirectory()
        let path = expandedDirectory
        return path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
    }

    var tintColor: Color { Color(hex: tint) ?? .accentColor }
}

extension Color {
    init?(hex: String?) {
        guard var s = hex?.trimmingCharacters(in: .whitespaces) else { return nil }
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }

    var hexString: String? {
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        func b(_ x: CGFloat) -> Int { max(0, min(255, Int((x * 255).rounded()))) }
        return String(format: "#%02X%02X%02X", b(c.redComponent), b(c.greenComponent), b(c.blueComponent))
    }
}

@Observable
final class AgentStore {
    /// 改动会自动写回 agents.json（设置窗口直接绑定这里）
    var agents: [Agent] = [] {
        didSet { if !loading { save() } }
    }
    private(set) var loadError: String?
    @ObservationIgnored private var lastModified: Date?
    @ObservationIgnored private var loading = false

    static let configURL = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Application Support/AgentLauncher/agents.json")

    static let defaults: [Agent] = [
        Agent(name: "Claude", command: "claude", directory: "~/workspace/claude", mascot: "claude", tint: "#E08A6A"),
        Agent(name: "Codex", command: "codex", directory: "~/workspace/codex_cli", mascot: "codex", tint: "#D6DAE2"),
        Agent(name: "OpenCode", command: "opencode", directory: "~/workspace/opencode", mascot: "opencode", tint: "#A9B1BC"),
        Agent(name: "Pi", command: "pi", directory: "~/workspace/Pi", mascot: "pi", tint: "#5CC2C7"),
        Agent(name: "Antigravity", command: "agy", directory: "~/workspace/agy", mascot: "antigravity", tint: "#B98AF2"),
    ]

    init() {
        ensureConfig()
        reload(force: true)
    }

    /// 配置文件不存在时写入默认列表
    func ensureConfig() {
        guard !FileManager.default.fileExists(atPath: Self.configURL.path) else { return }
        write(Self.defaults)
    }

    func restoreDefaults() {
        agents = Self.defaults.map { var a = $0; a.uid = UUID(); return a }
    }

    /// 文件有改动才重新读取
    func reload(force: Bool = false) {
        let modified = Self.modificationDate()
        if !force, modified == lastModified { return }
        lastModified = modified
        loading = true
        defer { loading = false }
        do {
            let data = try Data(contentsOf: Self.configURL)
            agents = try JSONDecoder().decode([Agent].self, from: data)
            loadError = nil
        } catch {
            loadError = "agents.json 格式有误，暂用上次的列表"
            if agents.isEmpty { agents = Self.defaults }
        }
    }

    private func save() {
        write(agents)
        lastModified = Self.modificationDate()
        loadError = nil
    }

    /// 手写 JSON：一行一个，字段顺序固定，方便手动编辑
    private func write(_ list: [Agent]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        func q(_ s: String) -> String { String(decoding: (try? encoder.encode(s)) ?? Data("\"\"".utf8), as: UTF8.self) }
        let lines = list.map { a in
            var fields = ["\"name\": \(q(a.name))", "\"command\": \(q(a.command))", "\"directory\": \(q(a.directory))"]
            if let m = a.mascot, !m.isEmpty { fields.append("\"mascot\": \(q(m))") }
            if let t = a.tint, !t.isEmpty { fields.append("\"tint\": \(q(t))") }
            return "  {" + fields.joined(separator: ", ") + "}"
        }
        let json = "[\n" + lines.joined(separator: ",\n") + "\n]\n"
        try? FileManager.default.createDirectory(at: Self.configURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? json.write(to: Self.configURL, atomically: true, encoding: .utf8)
    }

    private static func modificationDate() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: configURL.path))?[.modificationDate] as? Date
    }
}
