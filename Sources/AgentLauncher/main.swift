import AppKit

/// 如果 launcher 是从某个 Claude Code 会话里启动的（比如构建后让 Claude 直接 open），
/// 会继承那个会话的 CLAUDECODE / CLAUDE_CODE_CHILD_SESSION 等变量，再经冷启动的 Ghostty
/// 传给新开的 claude，导致它被当成子会话、不保存 transcript。启动时先把这些变量清掉。
private func scrubInheritedAgentEnvironment() {
    let exact: Set<String> = ["CLAUDECODE", "CLAUDE_PID", "CLAUDE_EFFORT", "AI_AGENT"]
    for key in ProcessInfo.processInfo.environment.keys
    where exact.contains(key) || key.hasPrefix("CLAUDE_CODE_") {
        unsetenv(key)
    }
}

MainActor.assumeIsolated {
    scrubInheritedAgentEnvironment()
    if let code = Snapshot.runIfRequested() { exit(code) }
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(Preferences.shared.showDockIcon ? .regular : .accessory)
    app.run()
}
