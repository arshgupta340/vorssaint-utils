// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Why a Claude Code session is waiting on the person.
enum AgentAttention: String, Equatable, CaseIterable {
    /// A tool needs permission to run.
    case permission
    /// Claude asked a question with choices.
    case question
    /// A form or another request for input.
    case input

    /// The kinds of Claude Code notification that mean the person is needed
    /// now. An idle prompt is left out: it comes a minute after a finished
    /// turn, which already has its own notice.
    init?(notificationType: String) {
        switch notificationType {
        case "permission_prompt": self = .permission
        case "elicitation_dialog", "elicitation_url_dialog", "agent_needs_input": self = .input
        default: return nil
        }
    }
}

/// What one Claude Code hook told the island, cut down to what the status
/// page shows. Prompts, replies, tool input and messages never get this far:
/// the relay keeps the session's id, its folder's name, its title when it
/// has one, which moment it was, and the app it runs in.
struct AgentHookMessage: Equatable {
    enum Moment: String, CaseIterable {
        /// The person sent a prompt, or Claude began a turn of its own.
        case prompt = "UserPromptSubmit"
        case stop = "Stop"
        case stopFailure = "StopFailure"
        case notification = "Notification"
        /// Claude is about to ask a question.
        case question = "PreToolUse"
        /// The question was answered.
        case answered = "PostToolUse"
        case sessionEnd = "SessionEnd"
    }

    let moment: Moment
    let session: String
    var project = ""
    var title = ""
    var attention: AgentAttention?
    /// The tool a permission prompt is about, when Claude Code names it.
    var tool = ""
    /// The bundle identifier of the app the session runs in, when known.
    var host = ""

    /// Hook input past this size is not a hook's.
    static let maximumInput = 16 << 20
    static let questionTool = "AskUserQuestion"

    /// Reads a hook's standard input. Nil for anything the page does not show.
    static func parse(_ data: Data, host: String = "") -> AgentHookMessage? {
        guard !data.isEmpty, data.count <= maximumInput,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let name = object["hook_event_name"] as? String, let moment = Moment(rawValue: name),
              let session = object["session_id"] as? String else { return nil }
        var fields = ["moment": moment.rawValue, "session": session, "host": host]
        if let cwd = object["cwd"] as? String, !cwd.isEmpty { fields["project"] = URL(fileURLWithPath: cwd).lastPathComponent }
        if let title = object["session_title"] as? String { fields["title"] = title }
        switch moment {
        case .notification:
            guard let kind = object["notification_type"] as? String,
                  let attention = AgentAttention(notificationType: kind) else { return nil }
            fields["attention"] = attention.rawValue
            if attention == .permission, let text = object["message"] as? String { fields["tool"] = permissionTool(in: text) }
        case .question, .answered:
            guard object["tool_name"] as? String == questionTool else { return nil }
            if moment == .question { fields["attention"] = AgentAttention.question.rawValue }
        case .prompt, .stop, .stopFailure, .sessionEnd:
            break
        }
        return AgentHookMessage(userInfo: fields)
    }

    /// What the relay hands the running app.
    var userInfo: [String: String] {
        ["moment": moment.rawValue, "session": session, "project": project, "title": title,
         "attention": attention?.rawValue ?? "", "tool": tool, "host": host]
    }

    /// Any app on this Mac can post to the island, so what arrives is checked
    /// and trimmed again, and stays text to show.
    init?(userInfo: [AnyHashable: Any]?) {
        func field(_ key: String, limit: Int) -> String {
            AgentHookMessage.clean(userInfo?[key] as? String ?? "", limit: limit)
        }
        guard let moment = Moment(rawValue: field("moment", limit: 40)) else { return nil }
        let session = field("session", limit: 128)
        guard Self.isSessionID(session) else { return nil }
        self.moment = moment
        self.session = session
        project = field("project", limit: 80)
        title = field("title", limit: 80)
        attention = AgentAttention(rawValue: field("attention", limit: 20))
        if (moment == .notification || moment == .question) && attention == nil { return nil }
        if moment != .notification && moment != .question { attention = nil }
        let tool = field("tool", limit: 64)
        self.tool = Self.isToolName(tool) ? tool : ""
        let host = field("host", limit: 255)
        self.host = Self.isBundleIdentifier(host) ? host : ""
    }

    init(moment: Moment, session: String, project: String = "", title: String = "",
         attention: AgentAttention? = nil, tool: String = "", host: String = "") {
        self.moment = moment
        self.session = session
        self.project = project
        self.title = title
        self.attention = attention
        self.tool = tool
        self.host = host
    }

    /// Claude Code says which tool wants permission in its own words; only a
    /// plain tool name is taken from them, and an MCP tool keeps its last part.
    static func permissionTool(in message: String) -> String {
        guard let range = message.range(of: "permission to use ") else { return "" }
        var name = message[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        while name.hasSuffix(".") { name.removeLast() }
        if name.hasPrefix("mcp__"), let last = name.components(separatedBy: "__").last, !last.isEmpty { name = last }
        return isToolName(name) ? name : ""
    }

    static func isSessionID(_ value: String) -> Bool {
        !value.isEmpty && value.count <= 128
            && value.unicodeScalars.allSatisfy { CharacterSet.alphanumerics.contains($0) || $0 == "-" || $0 == "_" }
    }

    static func isToolName(_ value: String) -> Bool {
        !value.isEmpty && value.count <= 64 && value.unicodeScalars.allSatisfy {
            ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "_" || $0 == "-" || $0 == "." || $0 == ":"
        }
    }

    static func isBundleIdentifier(_ value: String) -> Bool {
        !value.isEmpty && value.count <= 255 && value.unicodeScalars.allSatisfy {
            ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "." || $0 == "-"
        }
    }

    /// One line of plain text, never longer than the page can show.
    static func clean(_ text: String, limit: Int) -> String {
        let line = String(String.UnicodeScalarView(text.unicodeScalars.map {
            CharacterSet.controlCharacters.contains($0) || CharacterSet.newlines.contains($0) ? " " : $0
        })).trimmingCharacters(in: .whitespaces)
        guard line.count > limit else { return line }
        return String(line.prefix(max(0, limit - 1))).trimmingCharacters(in: .whitespaces) + "…"
    }
}

/// One Claude Code session as the status page shows it.
struct AgentRun: Equatable, Identifiable {
    enum State: Equatable {
        case working
        case needsYou(AgentAttention)
        case finished
        case failed
    }

    /// Claude Code's session id.
    let id: String
    var project = ""
    var title = ""
    var tool = ""
    var host = ""
    var state = State.working
    /// When the turn under way began; nil when the island did not see it begin.
    var started: Date?
    /// When the session last changed state.
    var since: Date
    /// How long the last finished turn ran, when its start was seen.
    var duration: TimeInterval?

    var needsYou: Bool { if case .needsYou = state { return true } else { return false } }
    var attention: AgentAttention? { if case .needsYou(let attention) = state { return attention } else { return nil } }
    var isOver: Bool { state == .finished || state == .failed }
    /// The session's own title, or its folder's name without one.
    var name: String { title.isEmpty ? project : title }
    /// The folder, beside a title that is not the folder's name.
    var place: String { title.isEmpty || title == project ? "" : project }
}

/// Every Claude Code session the hooks told the island about, and how each
/// one stands. Kept in memory only.
struct AgentStatusBook: Equatable {
    enum Change: Equatable {
        case needsYou(AgentRun)
        case finished(AgentRun)
    }

    private(set) var runs: [String: AgentRun] = [:]

    /// A transcript written this soon after a wait began is the question or
    /// the prompt itself landing, not the person's answer.
    static let grace: TimeInterval = 3
    /// A finished session stays on the page this long.
    static let finishedKept: TimeInterval = 30 * 60
    /// A working session with no news from its hooks or its transcript for
    /// this long has stopped without saying so, as a closed terminal does.
    static let quietKept: TimeInterval = 15 * 60
    /// A wait nobody answered for this long is left behind.
    static let waitingKept: TimeInterval = 6 * 60 * 60
    /// The page lists at most this many sessions; the oldest finished go first.
    static let capacity = 8

    var isEmpty: Bool { runs.isEmpty }
    var waiting: [AgentRun] { ordered.filter(\.needsYou) }

    /// Waiting sessions first, the latest on top; then working ones, the
    /// longest running first; then finished ones, the latest first.
    var ordered: [AgentRun] { Self.ordered(Array(runs.values)) }

    static func ordered(_ runs: [AgentRun]) -> [AgentRun] {
        func rank(_ run: AgentRun) -> Int { run.needsYou ? 0 : run.state == .working ? 1 : 2 }
        return runs.sorted { lhs, rhs in
            if rank(lhs) != rank(rhs) { return rank(lhs) < rank(rhs) }
            if lhs.state == .working, rhs.state == .working {
                let left = lhs.started ?? lhs.since, right = rhs.started ?? rhs.since
                if left != right { return left < right }
            } else if lhs.since != rhs.since {
                return lhs.since > rhs.since
            }
            return lhs.id < rhs.id
        }
    }

    /// Applies one hook and says what deserves an alert: the first moment a
    /// session needs the person, and each finished turn.
    @discardableResult
    mutating func apply(_ message: AgentHookMessage, at now: Date) -> Change? {
        if message.moment == .sessionEnd {
            runs[message.session] = nil
            return nil
        }
        var run = runs[message.session] ?? AgentRun(id: message.session, since: now)
        if !message.project.isEmpty { run.project = message.project }
        if !message.title.isEmpty { run.title = message.title }
        if !message.host.isEmpty { run.host = message.host }
        var change: Change?
        switch message.moment {
        case .prompt:
            // A prompt typed while Claude works joins the turn under way.
            if run.state != .working || run.started == nil { run.started = now }
            if run.state != .working { run.since = now }
            run.state = .working
            run.tool = ""
        case .stop, .stopFailure:
            run.duration = run.started.map { max(0, now.timeIntervalSince($0)) }
            run.state = message.moment == .stop ? .finished : .failed
            run.started = nil
            run.since = now
            run.tool = ""
            change = .finished(run)
        case .notification, .question:
            guard let attention = message.attention else { return nil }
            let alreadyWaiting = run.needsYou
            if run.started == nil, !run.isOver { run.started = now }
            run.state = .needsYou(attention)
            run.since = now
            run.tool = attention == .permission ? message.tool : ""
            if !alreadyWaiting { change = .needsYou(run) }
        case .answered:
            guard run.needsYou else { return nil }
            run.state = .working
            run.since = now
            run.tool = ""
        case .sessionEnd:
            return nil
        }
        runs[message.session] = run
        trim()
        return change
    }

    /// The session's transcript moved on after its wait began, so the person
    /// answered: an approved or denied tool writes its result there.
    @discardableResult
    mutating func observeActivity(session: String, at date: Date) -> Bool {
        guard var run = runs[session], run.needsYou, date > run.since.addingTimeInterval(Self.grace) else { return false }
        run.state = .working
        run.since = date
        run.tool = ""
        runs[session] = run
        return true
    }

    /// Drops what is no longer worth showing. `live` holds the sessions whose
    /// transcripts are in a turn now. True when anything changed.
    @discardableResult
    mutating func prune(now: Date, live: Set<String>) -> Bool {
        let before = runs.count
        runs = runs.filter { _, run in
            let age = now.timeIntervalSince(run.since)
            switch run.state {
            case .finished, .failed: return age < Self.finishedKept
            case .needsYou: return age < Self.waitingKept
            case .working: return live.contains(run.id) || age < Self.quietKept
            }
        }
        return runs.count != before
    }

    /// A working session the transcript reader heard from counts as news.
    mutating func touch(session: String, at date: Date) {
        guard var run = runs[session], run.state == .working, date > run.since else { return }
        run.since = date
        runs[session] = run
    }

    private mutating func trim() {
        guard runs.count > Self.capacity else { return }
        for run in Self.ordered(Array(runs.values)).dropFirst(Self.capacity) { runs[run.id] = nil }
    }
}

enum AgentStatusSupport {
    /// The Claude Code session a transcript belongs to: its file's name. A
    /// subagent's turn is keyed after its parent's file with a `#`.
    static func sessionID(transcript: String) -> String {
        let file = transcript.split(separator: "#", maxSplits: 1).first.map(String.init) ?? transcript
        return URL(fileURLWithPath: file).deletingPathExtension().lastPathComponent
    }

    /// The sessions the page lists: what the hooks said, and turns the
    /// transcripts show that no hook announced, as with hooks not set up.
    static func runs(book: AgentStatusBook, live: [AgentLiveSession]) -> [AgentRun] {
        var runs = book.runs
        for session in live where session.provider == .claude {
            let id = sessionID(transcript: session.id)
            guard AgentHookMessage.isSessionID(id) else { continue }
            if var run = runs[id] {
                // A turn Claude began on its own after the last one ended.
                if run.isOver, session.started > run.since.addingTimeInterval(AgentStatusBook.grace) {
                    run.state = .working
                    run.started = session.started
                    run.since = session.started
                }
                if run.state == .working, run.started == nil { run.started = session.started }
                if run.project.isEmpty { run.project = session.project }
                runs[id] = run
            } else {
                runs[id] = AgentRun(id: id, project: session.project, state: .working,
                                    started: session.started, since: session.started)
            }
        }
        return AgentStatusBook.ordered(Array(runs.values))
    }

    // MARK: Hooks

    /// What starts this app as a hook relay instead of the app.
    static let hookArgument = "--agent-hook"

    /// The command each hook runs: this app's own executable, which hands the
    /// moment to the running copy and quits.
    static func hookCommand(executable: String) -> String {
        "'" + executable.replacingOccurrences(of: "'", with: "'\\''") + "' " + hookArgument + " claude"
    }

    /// The hook events, with the matcher each one needs.
    static let hookEvents: [(event: String, matcher: String?)] = [
        ("UserPromptSubmit", nil),
        ("Stop", nil),
        ("StopFailure", nil),
        ("Notification", "permission_prompt|elicitation_dialog|elicitation_url_dialog|agent_needs_input"),
        ("PreToolUse", AgentHookMessage.questionTool),
        ("PostToolUse", AgentHookMessage.questionTool),
        ("SessionEnd", nil),
    ]

    /// The `hooks` entries to merge into `~/.claude/settings.json`, as JSON.
    static func hookSettings(executable: String) -> String {
        let command = hookCommand(executable: executable)
        var hooks: [String: Any] = [:]
        for entry in hookEvents {
            var group: [String: Any] = ["hooks": [["type": "command", "command": command, "async": true, "timeout": 10]]]
            if let matcher = entry.matcher { group["matcher"] = matcher }
            hooks[entry.event] = [group]
        }
        let data = (try? JSONSerialization.data(withJSONObject: ["hooks": hooks],
                                                options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// Which of the hook events Claude Code's settings already send here.
    static func installedHooks(settings data: Data?, executable: String) -> Set<String> {
        guard let data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let hooks = object["hooks"] as? [String: Any] else { return [] }
        let name = URL(fileURLWithPath: executable).lastPathComponent
        var found = Set<String>()
        for entry in hookEvents {
            let groups = hooks[entry.event] as? [[String: Any]] ?? []
            let sends = groups.contains { group in
                (group["hooks"] as? [[String: Any]] ?? []).contains { hook in
                    guard let command = hook["command"] as? String else { return false }
                    return command.contains(hookArgument) && command.contains(name)
                }
            }
            if sends { found.insert(entry.event) }
        }
        return found
    }

    static var claudeSettings: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json")
    }
}
