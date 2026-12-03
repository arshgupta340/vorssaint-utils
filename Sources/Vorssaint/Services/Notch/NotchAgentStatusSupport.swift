// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// The apps the status page lists, each with the agent whose logs it reads.
/// Their names are product names and stay untranslated.
enum AgentStatusApp: String, CaseIterable, Identifiable {
    case claude, chatgpt, opencode, antigravity

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .chatgpt: return "ChatGPT"
        case .opencode: return "OpenCode"
        case .antigravity: return "Antigravity"
        }
    }

    /// The agent whose sessions and limits the row shows. ChatGPT's coding
    /// agent is Codex; Antigravity keeps no log the island can read.
    var provider: AgentProvider? {
        switch self {
        case .claude: return .claude
        case .chatgpt: return .codex
        case .opencode: return .opencode
        case .antigravity: return nil
        }
    }

    var bundleIdentifiers: [String] {
        switch self {
        case .claude: return ["com.anthropic.claudefordesktop"]
        // The ChatGPT app that carries Codex, and the chat-only one before it.
        case .chatgpt: return ["com.openai.codex", "com.openai.chat"]
        case .opencode: return ["ai.opencode.desktop"]
        case .antigravity: return ["com.google.antigravity"]
        }
    }

    var preferenceKey: String {
        switch self {
        case .claude: return DefaultsKey.notchAgentsClaude
        case .chatgpt: return DefaultsKey.notchAgentsCodex
        case .opencode: return DefaultsKey.notchAgentsOpenCode
        case .antigravity: return DefaultsKey.notchAgentsAntigravity
        }
    }

    static func shown(in defaults: UserDefaults = .standard) -> [AgentStatusApp] {
        allCases.filter { defaults.object(forKey: $0.preferenceKey) as? Bool ?? true }
    }

    static func app(bundleIdentifier: String) -> AgentStatusApp? {
        allCases.first { $0.bundleIdentifiers.contains(bundleIdentifier) }
    }
}

/// What an app's row says beside its name.
enum NotchAgentAppSummary: Equatable {
    case open
    case lastRun(Date)
    case noSessions
    case installed
    case notInstalled

    static func of(_ app: AgentStatusApp, running: Bool, installed: Bool, lastActivity: Date?) -> Self {
        if running { return .open }
        if let lastActivity { return .lastRun(lastActivity) }
        if app.provider != nil, installed || app == .claude || app == .opencode { return .noSessions }
        return installed ? .installed : .notInstalled
    }
}

/// One row of the status page.
enum NotchAgentStatusRow: Equatable, Identifiable {
    case app(AgentStatusApp)
    /// A Claude Code session, as its hooks and transcript tell it.
    case run(AgentRun)
    /// Another agent's turn under way, from its log.
    case turn(AgentLiveSession)
    /// Sessions past the ones the page has room for.
    case more(AgentStatusApp, Int)

    var id: String {
        switch self {
        case .app(let app): return "app." + app.rawValue
        case .run(let run): return "run." + run.id
        case .turn(let turn): return "turn." + turn.id
        case .more(let app, _): return "more." + app.rawValue
        }
    }

    var height: CGFloat {
        switch self {
        case .app: return NotchAgentStatusLayout.appHeight
        case .run(let run): return run.needsYou ? NotchAgentStatusLayout.waitingHeight : NotchAgentStatusLayout.sessionHeight
        case .turn: return NotchAgentStatusLayout.sessionHeight
        case .more: return NotchAgentStatusLayout.moreHeight
        }
    }
}

enum NotchAgentStatusLayout {
    static let appHeight: CGFloat = 32
    static let sessionHeight: CGFloat = 30
    static let waitingHeight: CGFloat = 44
    static let moreHeight: CGFloat = 22
    static let rowSpacing: CGFloat = 2
    static let groupSpacing: CGFloat = 12
    static let topInset: CGFloat = 4
    /// Sessions listed under one app; waiting ones come first, so none is cut.
    static let sessionsPerApp = 4

    /// Each app with its sessions beneath it.
    static func groups(apps: [AgentStatusApp], runs: [AgentRun], live: [AgentLiveSession]) -> [[NotchAgentStatusRow]] {
        apps.map { app in
            var sessions: [NotchAgentStatusRow]
            switch app {
            case .claude: sessions = runs.map { .run($0) }
            case .chatgpt, .opencode:
                sessions = live.filter { $0.provider == app.provider }
                    .sorted { $0.started != $1.started ? $0.started < $1.started : $0.id < $1.id }
                    .map { .turn($0) }
            case .antigravity: sessions = []
            }
            if sessions.count > sessionsPerApp {
                // A waiting session is never the one left out.
                let waiting = sessions.filter { if case .run(let run) = $0 { return run.needsYou } else { return false } }
                let rest = sessions.filter { !waiting.contains($0) }
                let shown = Array((waiting + rest).prefix(max(sessionsPerApp, waiting.count)))
                let left = sessions.count - shown.count
                sessions = shown
                if left > 0 { sessions.append(.more(app, left)) }
            }
            return [.app(app)] + sessions
        }
    }

    static func contentHeight(_ groups: [[NotchAgentStatusRow]]) -> CGFloat {
        guard !groups.isEmpty else { return 0 }
        let rows = groups.reduce(CGFloat(0)) { total, group in
            total + group.reduce(0) { $0 + $1.height } + rowSpacing * CGFloat(max(0, group.count - 1))
        }
        return topInset + rows + groupSpacing * CGFloat(groups.count - 1)
    }

    /// How many sessions wait on the person, for the page's top row.
    static func waitingCount(_ runs: [AgentRun]) -> Int { runs.filter(\.needsYou).count }
}

/// A waiting session's banner.
struct NotchAgentAlert: Equatable {
    let run: AgentRun
}

enum NotchAgentAlertLayout {
    /// The banner's row: a 54 pt ring beside a title and two lines.
    static let contentHeight: CGFloat = 60
    /// How long the banner stays on its own.
    static let hold: TimeInterval = 10
    /// The longest it stays under a pointer that never seems to leave.
    static let heldLimit: TimeInterval = 60
    /// How long it stays once the pointer leaves it.
    static let linger: TimeInterval = 4
    /// How many times its ring pulses as it arrives.
    static let pulses = 3
}

extension AgentFormat {
    static func count(_ value: Int, locale: Locale) -> String {
        value.formatted(.number.locale(locale))
    }

    /// When an agent last worked: the time today, otherwise the day.
    static func lastDay(_ date: Date, locale: Locale, now: Date) -> String {
        var calendar = Calendar.current
        calendar.locale = locale
        if calendar.isDate(date, inSameDayAs: now) {
            return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
        }
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        return date.formatted(sameYear ? .dateTime.month(.abbreviated).day().locale(locale)
                                       : .dateTime.year().month(.abbreviated).day().locale(locale))
    }

    /// "2 min. ago", in the app's language.
    static func ago(_ date: Date, now: Date, locale: Locale) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .abbreviated
        formatter.dateTimeStyle = .named
        // A moment ago reads as now, never as a few seconds in the future.
        return formatter.localizedString(for: min(date, now), relativeTo: now)
    }
}
