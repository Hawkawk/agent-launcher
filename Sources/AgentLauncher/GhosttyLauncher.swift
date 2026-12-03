import AppKit

/// 通过 Ghostty 的 AppleScript 接口开新窗口/新标签页并运行命令
enum GhosttyLauncher {
    static let bundleID = "com.mitchellh.ghostty"

    /// 成功返回 nil，失败返回给用户看的错误信息
    static func launch(_ agent: Agent, mode: LaunchMode) -> String? {
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil else {
            return "没有找到 Ghostty。"
        }
        let dir = agent.expandedDirectory
        if !FileManager.default.fileExists(atPath: dir) {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        }

        var error: NSDictionary?
        NSAppleScript(source: script(dir: dir, command: agent.command, tab: mode == .tab))?
            .executeAndReturnError(&error)
        guard let error else { return nil }
        if (error[NSAppleScript.errorNumber] as? Int) == -1743 {
            return "没有控制 Ghostty 的权限。\n请到「系统设置 › 隐私与安全性 › 自动化」里允许 Agent Launcher 控制 Ghostty。"
        }
        return "启动失败：\(error[NSAppleScript.errorMessage] as? String ?? "\(error)")"
    }

    private static func quoted(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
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
                -- 冷启动时 Ghostty 自动开的那个空窗口：恰好 1 个才关，避免误关恢复的窗口
                if (count of autoIds) = 1 then
                    repeat with wid in autoIds
                        try
                            close window (window id (contents of wid))
                        end try
                    end repeat
                end if
            end if
            activate
        end tell
        """
    }
}
