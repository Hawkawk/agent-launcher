import AppKit

/// 通过 Ghostty 的 AppleScript 接口开新窗口/新标签页并运行命令
enum GhosttyLauncher {
    static let bundleID = "com.mitchellh.ghostty"
    static let sessionMarkers = [
        "CLAUDECODE", "CLAUDE_CODE_CHILD_SESSION", "CLAUDE_CODE_ENTRYPOINT",
        "CLAUDE_CODE_SSE_PORT", "CLAUDE_CODE_SESSION_ID", "CLAUDE_CODE_PARENT_SESSION_ID",
        "CLAUDE_PID", "CLAUDE_EFFORT", "AI_AGENT",
    ]
    private static let scriptLock = NSLock()

    /// 成功返回 nil，失败返回给用户看的错误信息
    static func launch(_ agent: Agent, mode: LaunchMode) -> String? {
        let command = agent.command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !command.isEmpty else { return "命令不能为空。" }
        let dir = (agent.directory.trimmingCharacters(in: .newlines) as NSString).expandingTildeInPath
        guard !dir.trimmingCharacters(in: .whitespaces).isEmpty else { return "工作目录不能为空。" }
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil else {
            return "没有找到 Ghostty。"
        }
        let fileManager = FileManager.default
        var isDir: ObjCBool = false
        if fileManager.fileExists(atPath: dir, isDirectory: &isDir) {
            guard isDir.boolValue else { return "工作目录不是文件夹：\(dir)" }
        } else {
            do {
                try fileManager.createDirectory(atPath: dir, withIntermediateDirectories: true)
            } catch {
                return "无法创建工作目录：\(error.localizedDescription)"
            }
        }

        let input = "unset \(sessionMarkers.joined(separator: " ")) 2>/dev/null; \(command)"
        var error: NSDictionary?
        scriptLock.withLock {
            _ = NSAppleScript(source: script(dir: dir, command: input, tab: mode == .tab))?
                .executeAndReturnError(&error)
        }
        guard let error else { return nil }
        if (error[NSAppleScript.errorNumber] as? Int) == -1743 {
            return "没有控制 Ghostty 的权限。\n请到「系统设置 › 隐私与安全性 › 自动化」里允许 Agent Launcher 控制 Ghostty。"
        }
        return "启动失败：\(error[NSAppleScript.errorMessage] as? String ?? "\(error)")"
    }

    private static func quoted(_ s: String) -> String {
        let escaped = s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\r", with: "\" & return & \"", options: .literal)
            .replacingOccurrences(of: "\n", with: "\" & linefeed & \"", options: .literal)
        return "(\"\(escaped)\")"
    }

    private static func script(dir: String, command: String, tab: Bool) -> String {
        """
        set wasRunning to application id "\(bundleID)" is running
        tell application id "\(bundleID)"
            set autoIds to {}
            if not wasRunning then
                launch
                repeat 60 times
                    try
                        if (count of windows) > 0 then exit repeat
                    end try
                    delay 0.05
                end repeat
                try
                    set autoIds to id of every window
                end try
            end if

            set cfg to new surface configuration
            set initial working directory of cfg to \(quoted(dir))
            set initial input of cfg to \(quoted(command)) & return

            if \(tab ? "true" : "false") and wasRunning and (count of windows) > 0 then
                new tab in front window with configuration cfg
            else
                new window with configuration cfg
                if (count of autoIds) = 1 then
                    repeat with wid in autoIds
                        try
                            set w to window id (contents of wid)
                            if (count of tabs of w) = 1 and (count of terminals of w) = 1 then
                                close window w
                            end if
                        end try
                    end repeat
                end if
            end if
            activate
        end tell
        """
    }
}
