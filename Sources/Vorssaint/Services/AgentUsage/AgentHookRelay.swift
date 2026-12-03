// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Darwin

/// Claude Code runs this app's executable as a hook, with `--agent-hook
/// claude`: it reads the hook's input, keeps the few fields the island shows,
/// hands them to the running copy of the app and quits. It never answers the
/// hook, so it can neither block nor change what Claude Code does, and it
/// writes nothing to disk.
enum AgentHookRelay {
    static let argument = AgentStatusSupport.hookArgument

    /// Each build hears only its own relay, so the Developer build and the
    /// official app can both be set up without telling each other.
    static func notificationName(bundleIdentifier: String? = Bundle.main.bundleIdentifier) -> Notification.Name {
        Notification.Name((bundleIdentifier ?? "com.vorssaint.utils") + ".agent-hook")
    }

    /// Runs the relay when the app was started as one, before anything else.
    static func runIfRequested(_ arguments: [String] = CommandLine.arguments) {
        guard arguments.count >= 2, arguments[1] == argument else { return }
        // Only Claude Code is understood for now; another agent's input is ignored.
        if arguments.count >= 3, arguments[2] == "claude",
           let message = AgentHookMessage.parse(readInput(), host: hostApplication()) {
            DistributedNotificationCenter.default().postNotificationName(
                notificationName(), object: nil, userInfo: message.userInfo, deliverImmediately: true)
        }
        exit(0)
    }

    private static func readInput() -> Data {
        var data = Data()
        let input = FileHandle.standardInput
        while let chunk = try? input.read(upToCount: 1 << 16), !chunk.isEmpty {
            data.append(chunk)
            if data.count > AgentHookMessage.maximumInput { return Data() }
        }
        return data
    }

    /// The app the session runs in: the first ordinary app up the chain of
    /// parent processes, such as Claude, Terminal or an editor.
    static func hostApplication() -> String {
        var pid = getppid()
        for _ in 0..<16 {
            guard pid > 1 else { break }
            if let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular,
               let identifier = app.bundleIdentifier {
                return identifier
            }
            pid = parent(of: pid)
        }
        return ""
    }

    private static func parent(of pid: pid_t) -> pid_t {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&name, 4, &info, &size, nil, 0) == 0, size > 0 else { return 0 }
        return info.kp_eproc.e_ppid
    }
}
