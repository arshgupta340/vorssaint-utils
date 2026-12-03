// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The AI page's status: what Claude Code's hooks hand the island, how each
/// session stands, and how the page lays it out.
enum AgentStatusTests {
    static func run(_ suite: TestSuite) {
        parsing(suite)
        relayedFields(suite)
        book(suite)
        answers(suite)
        pruning(suite)
        merging(suite)
        hooks(suite)
        layout(suite)
        summaries(suite)
        strings(suite)
    }

    private static func hook(_ fields: [String: Any]) -> Data {
        var object: [String: Any] = ["session_id": "1f0c2a4e-7b8d-4e21-9a55-3c6d8e0f1a2b",
                                     "cwd": "/Users/someone/Projects/island-app",
                                     "transcript_path": "/Users/someone/.claude/projects/x/1f0c2a4e.jsonl"]
        fields.forEach { object[$0.key] = $0.value }
        return (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }

    private static func parsing(_ suite: TestSuite) {
        let prompt = AgentHookMessage.parse(hook(["hook_event_name": "UserPromptSubmit", "prompt": "secret plan",
                                                  "session_title": "Fix the login page"]), host: "com.apple.Terminal")
        suite.expect(prompt?.moment == .prompt && prompt?.project == "island-app" && prompt?.title == "Fix the login page"
                        && prompt?.host == "com.apple.Terminal" && prompt?.attention == nil,
                     "a prompt keeps the folder's name, the title and the host app")
        suite.expect(!(prompt?.userInfo.values.contains { $0.contains("secret") } ?? true),
                     "the prompt's text never leaves the relay")

        let permission = AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "permission_prompt",
                                                      "message": "Claude needs your permission to use Bash"]))
        suite.expect(permission?.attention == .permission && permission?.tool == "Bash",
                     "a permission prompt names the tool it is for")
        let mcp = AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "permission_prompt",
                                               "message": "Claude needs your permission to use mcp__vorssaint__run_action."]))
        suite.expect(mcp?.tool == "run_action", "an MCP tool keeps only its own name")
        let odd = AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "permission_prompt",
                                               "message": "Claude needs your permission to use rm -rf /"]))
        suite.expect(odd?.attention == .permission && odd?.tool == "", "anything but a plain tool name is dropped")
        suite.expect(AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "elicitation_dialog"]))?
                        .attention == .input,
                     "a form counts as input")
        suite.expect(AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "idle_prompt"])) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "Notification", "notification_type": "auth_success"])) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "Notification"])) == nil,
                     "an idle reminder or any other notification is not a wait")

        let question = AgentHookMessage.parse(hook(["hook_event_name": "PreToolUse", "tool_name": "AskUserQuestion",
                                                    "tool_input": ["questions": ["Which one?"]]]))
        suite.expect(question?.moment == .question && question?.attention == .question,
                     "Claude asking a question is a wait")
        suite.expect(AgentHookMessage.parse(hook(["hook_event_name": "PreToolUse", "tool_name": "Bash"])) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "PostToolUse", "tool_name": "Edit"])) == nil,
                     "other tools are not the island's business")
        let answered = AgentHookMessage.parse(hook(["hook_event_name": "PostToolUse", "tool_name": "AskUserQuestion"]))
        suite.expect(answered?.moment == .answered && answered?.attention == nil, "an answered question ends the wait")
        suite.expect(AgentHookMessage.parse(hook(["hook_event_name": "Stop"]))?.moment == .stop
                        && AgentHookMessage.parse(hook(["hook_event_name": "StopFailure"]))?.moment == .stopFailure
                        && AgentHookMessage.parse(hook(["hook_event_name": "SessionEnd", "reason": "exit"]))?.moment == .sessionEnd,
                     "the end of a turn and of a session arrive")

        suite.expect(AgentHookMessage.parse(Data()) == nil && AgentHookMessage.parse(Data("not json".utf8)) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "PreCompact"])) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "Stop", "session_id": "../../etc"])) == nil
                        && AgentHookMessage.parse(hook(["hook_event_name": "Stop", "session_id": 42])) == nil,
                     "anything else, or a session id that is not one, is ignored")
        suite.expect(AgentHookMessage.parse(Data(count: AgentHookMessage.maximumInput + 1)) == nil,
                     "oversized input is not read")
        let noFolder = AgentHookMessage.parse(hook(["hook_event_name": "Stop", "cwd": ""]))
        suite.expect(noFolder?.project == "", "a session without a folder has no project")
    }

    private static func relayedFields(_ suite: TestSuite) {
        let message = AgentHookMessage(moment: .notification, session: "abc-123", project: "island-app", title: "Fix it",
                                       attention: .permission, tool: "Bash", host: "com.anthropic.claudefordesktop")
        suite.expect(AgentHookMessage(userInfo: message.userInfo) == message, "what the relay posts arrives the same")

        var hostile: [String: String] = message.userInfo
        hostile["title"] = "Line one\nline two\u{7}" + String(repeating: "x", count: 200)
        hostile["project"] = "\t" + String(repeating: "p", count: 100)
        hostile["tool"] = "Bash; rm -rf ~"
        hostile["host"] = "not a bundle id"
        let cleaned = AgentHookMessage(userInfo: hostile)
        suite.expect(cleaned?.title.hasPrefix("Line one line two") == true && cleaned?.title.count == 80
                        && cleaned?.title.hasSuffix("…") == true && cleaned?.project.count == 80
                        && cleaned?.tool == "" && cleaned?.host == "",
                     "text from another process becomes one short line, and odd names are dropped")
        suite.expect(AgentHookMessage(userInfo: ["moment": "Notification", "session": "abc"]) == nil
                        && AgentHookMessage(userInfo: ["moment": "PreToolUse", "session": "abc", "attention": "nonsense"]) == nil,
                     "a wait without its reason is not one")
        suite.expect(AgentHookMessage(userInfo: ["moment": "Stop", "session": "abc", "attention": "permission"])?.attention == nil,
                     "only a wait carries a reason")
        suite.expect(AgentHookMessage(userInfo: nil) == nil && AgentHookMessage(userInfo: ["moment": "Stop"]) == nil
                        && AgentHookMessage(userInfo: ["moment": "Stop", "session": 7]) == nil
                        && AgentHookMessage(userInfo: ["moment": "Finish", "session": "abc"]) == nil,
                     "a post without a moment or a session is dropped")
        suite.expect(AgentHookMessage.clean("  short  ", limit: 10) == "short"
                        && AgentHookMessage.clean("abcdefghijk", limit: 5) == "abcd…",
                     "cleaning trims and shortens")
    }

    private static func book(_ suite: TestSuite) {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var book = AgentStatusBook()
        let session = "s1"
        suite.expect(book.apply(AgentHookMessage(moment: .prompt, session: session, project: "app"), at: start) == nil
                        && book.runs[session]?.state == .working && book.runs[session]?.started == start,
                     "a prompt starts a working run without an alert")
        book.apply(AgentHookMessage(moment: .prompt, session: session), at: start.addingTimeInterval(20))
        suite.expect(book.runs[session]?.started == start && book.runs[session]?.project == "app",
                     "a prompt typed during a turn joins it")

        let wait = AgentHookMessage(moment: .notification, session: session, attention: .permission, tool: "Bash")
        let first = book.apply(wait, at: start.addingTimeInterval(60))
        let second = book.apply(AgentHookMessage(moment: .question, session: session, attention: .question),
                                at: start.addingTimeInterval(61))
        if case .needsYou(let run) = first {
            suite.expect(run.attention == .permission && run.tool == "Bash" && run.project == "app",
                         "the first wait alerts with its reason and tool")
        } else {
            suite.expect(false, "the first wait alerts")
        }
        suite.expect(second == nil && book.runs[session]?.attention == .question && book.runs[session]?.tool == "",
                     "a second wait in a row updates the reason without a second alert")
        suite.expect(book.waiting.map(\.id) == [session], "the waiting run is listed as waiting")

        book.apply(AgentHookMessage(moment: .answered, session: session), at: start.addingTimeInterval(90))
        suite.expect(book.runs[session]?.state == .working && book.waiting.isEmpty, "an answer puts the run back to work")
        let finished = book.apply(AgentHookMessage(moment: .stop, session: session), at: start.addingTimeInterval(125))
        if case .finished(let run) = finished {
            suite.expect(run.duration == 125 && run.state == .finished && run.started == nil,
                         "a finished turn reports how long it ran from its first prompt")
        } else {
            suite.expect(false, "a finished turn alerts")
        }
        suite.expect(book.apply(AgentHookMessage(moment: .answered, session: session), at: start.addingTimeInterval(130)) == nil
                        && book.runs[session]?.state == .finished,
                     "a stray answer does not reopen a finished run")

        var unseen = AgentStatusBook()
        let failure = unseen.apply(AgentHookMessage(moment: .stopFailure, session: "s2", project: "api"), at: start)
        if case .finished(let run) = failure {
            suite.expect(run.state == .failed && run.duration == nil, "a failed turn whose start was missed has no length")
        } else {
            suite.expect(false, "a failed turn alerts")
        }
        unseen.apply(AgentHookMessage(moment: .prompt, session: "s2"), at: start.addingTimeInterval(10))
        suite.expect(unseen.runs["s2"]?.state == .working && unseen.runs["s2"]?.started == start.addingTimeInterval(10)
                        && unseen.runs["s2"]?.since == start.addingTimeInterval(10),
                     "a new prompt after a finished turn starts the clock again")
        unseen.apply(AgentHookMessage(moment: .sessionEnd, session: "s2"), at: start.addingTimeInterval(20))
        suite.expect(unseen.isEmpty, "a session that ends leaves the page")

        var titled = AgentRun(id: "t", project: "app", title: "Fix login", since: start)
        suite.expect(titled.name == "Fix login" && titled.place == "app", "a titled run names its folder beside it")
        titled.title = "app"
        suite.expect(titled.name == "app" && titled.place == "", "a title equal to the folder is not repeated")
        titled.title = ""
        suite.expect(titled.name == "app" && titled.place == "", "an untitled run is named after its folder")

        // Ordering: waiting newest first, then working longest first, then over newest first.
        var mixed = AgentStatusBook()
        mixed.apply(AgentHookMessage(moment: .prompt, session: "late"), at: start.addingTimeInterval(50))
        mixed.apply(AgentHookMessage(moment: .prompt, session: "early"), at: start)
        mixed.apply(AgentHookMessage(moment: .stop, session: "doneOld"), at: start.addingTimeInterval(5))
        mixed.apply(AgentHookMessage(moment: .stop, session: "doneNew"), at: start.addingTimeInterval(55))
        mixed.apply(AgentHookMessage(moment: .question, session: "askOld", attention: .question), at: start.addingTimeInterval(10))
        mixed.apply(AgentHookMessage(moment: .question, session: "askNew", attention: .question), at: start.addingTimeInterval(60))
        suite.expect(mixed.ordered.map(\.id) == ["askNew", "askOld", "early", "late", "doneNew", "doneOld"],
                     "waiting runs come first, then working ones, then finished ones")

        var full = AgentStatusBook()
        for index in 0..<AgentStatusBook.capacity {
            full.apply(AgentHookMessage(moment: .stop, session: "done\(index)"), at: start.addingTimeInterval(Double(index)))
        }
        full.apply(AgentHookMessage(moment: .prompt, session: "fresh"), at: start.addingTimeInterval(100))
        suite.expect(full.runs.count == AgentStatusBook.capacity && full.runs["fresh"] != nil && full.runs["done0"] == nil,
                     "a full page lets the oldest finished run go")
    }

    private static func answers(_ suite: TestSuite) {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var book = AgentStatusBook()
        book.apply(AgentHookMessage(moment: .notification, session: "s", attention: .permission), at: start)
        suite.expect(!book.observeActivity(session: "s", at: start.addingTimeInterval(AgentStatusBook.grace))
                        && book.runs["s"]?.needsYou == true,
                     "the transcript catching up with the wait itself is not an answer")
        suite.expect(book.observeActivity(session: "s", at: start.addingTimeInterval(AgentStatusBook.grace + 1))
                        && book.runs["s"]?.state == .working,
                     "the transcript moving on later means the person answered")
        suite.expect(!book.observeActivity(session: "other", at: start.addingTimeInterval(60)),
                     "activity of a session the hooks never named changes nothing")

        book.touch(session: "s", at: start.addingTimeInterval(30))
        suite.expect(book.runs["s"]?.since == start.addingTimeInterval(30), "transcript activity keeps a working run fresh")
        book.touch(session: "s", at: start.addingTimeInterval(10))
        suite.expect(book.runs["s"]?.since == start.addingTimeInterval(30), "older activity never moves a run back")
    }

    private static func pruning(_ suite: TestSuite) {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var book = AgentStatusBook()
        book.apply(AgentHookMessage(moment: .stop, session: "done"), at: start)
        book.apply(AgentHookMessage(moment: .prompt, session: "quiet"), at: start)
        book.apply(AgentHookMessage(moment: .prompt, session: "busy"), at: start)
        book.apply(AgentHookMessage(moment: .question, session: "asking", attention: .question), at: start)
        suite.expect(!book.prune(now: start.addingTimeInterval(60), live: []), "nothing goes within the first minute")
        suite.expect(book.prune(now: start.addingTimeInterval(AgentStatusBook.quietKept + 1), live: ["busy"])
                        && book.runs["quiet"] == nil && book.runs["busy"] != nil && book.runs["done"] != nil,
                     "a working run that went quiet goes, unless its transcript is in a turn")
        book.prune(now: start.addingTimeInterval(AgentStatusBook.finishedKept + 1), live: ["busy"])
        suite.expect(book.runs["done"] == nil && book.runs["asking"] != nil, "a finished run goes after half an hour")
        book.prune(now: start.addingTimeInterval(AgentStatusBook.waitingKept + 1), live: ["busy"])
        suite.expect(book.runs["asking"] == nil && book.runs["busy"] != nil, "an unanswered wait goes after six hours")
    }

    private static func live(_ path: String, provider: AgentProvider = .claude, project: String = "app",
                             started: Date, lastActivity: Date? = nil) -> AgentLiveSession {
        AgentLiveSession(id: path, provider: provider, started: started, lastActivity: lastActivity ?? started,
                         model: "", project: project, tokens: AgentTokens(), cost: 0)
    }

    private static func merging(_ suite: TestSuite) {
        suite.expect(AgentStatusSupport.sessionID(transcript: "/Users/x/.claude/projects/-Users-x-app/abc-123.jsonl") == "abc-123"
                        && AgentStatusSupport.sessionID(transcript: "/Users/x/.claude/projects/p/abc-123.jsonl#agent-7") == "abc-123",
                     "a transcript and its subagents belong to the session named after the file")

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var book = AgentStatusBook()
        book.apply(AgentHookMessage(moment: .stop, session: "known", project: "app"), at: start)
        book.apply(AgentHookMessage(moment: .question, session: "asking", attention: .question), at: start)
        let runs = AgentStatusSupport.runs(book: book, live: [
            live("/p/known.jsonl", started: start.addingTimeInterval(60)),
            live("/p/asking.jsonl", project: "web", started: start.addingTimeInterval(1)),
            live("/p/unhooked.jsonl", project: "cli", started: start.addingTimeInterval(30)),
            live("/p/bad id!.jsonl", started: start),
            live("rollout-1", provider: .codex, started: start),
        ])
        suite.expect(runs.map(\.id) == ["asking", "unhooked", "known"], "the merged list keeps the page's order")
        let byID = Dictionary(uniqueKeysWithValues: runs.map { ($0.id, $0) })
        suite.expect(byID["known"]?.state == .working && byID["known"]?.started == start.addingTimeInterval(60),
                     "a turn Claude began after the last one ended shows as working")
        suite.expect(byID["asking"]?.needsYou == true && byID["asking"]?.project == "web",
                     "a waiting run stays waiting and borrows the transcript's folder")
        suite.expect(byID["unhooked"]?.state == .working && byID["unhooked"]?.project == "cli",
                     "a turn no hook announced still shows, as before hooks are set up")
        suite.expect(byID["bad id!"] == nil && byID["rollout-1"] == nil,
                     "other agents and odd file names are left out")

        let early = AgentStatusSupport.runs(book: book, live: [live("/p/known.jsonl", started: start.addingTimeInterval(2))])
        suite.expect(early.first { $0.id == "known" }?.state == .finished,
                     "the transcript of the turn that just ended does not reopen it")
    }

    private static func hooks(_ suite: TestSuite) {
        let executable = "/Applications/Vorssaint (Developer).app/Contents/MacOS/VorssaintDeveloper"
        suite.expect(AgentStatusSupport.hookCommand(executable: executable)
                        == "'/Applications/Vorssaint (Developer).app/Contents/MacOS/VorssaintDeveloper' --agent-hook claude"
                        && AgentStatusSupport.hookCommand(executable: "/tmp/it's/App") == "'/tmp/it'\\''s/App' --agent-hook claude",
                     "the hook command quotes the path for the shell")

        let json = AgentStatusSupport.hookSettings(executable: executable)
        let object = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any]
        let hooks = object?["hooks"] as? [String: Any] ?? [:]
        suite.expect(Set(hooks.keys) == Set(AgentStatusSupport.hookEvents.map(\.event)), "every event the page needs is in the snippet")
        let notification = (hooks["Notification"] as? [[String: Any]])?.first
        let command = (notification?["hooks"] as? [[String: Any]])?.first
        suite.expect(notification?["matcher"] as? String == "permission_prompt|elicitation_dialog|elicitation_url_dialog|agent_needs_input"
                        && command?["async"] as? Bool == true && command?["timeout"] as? Int == 10
                        && command?["type"] as? String == "command",
                     "hooks run in the background and never hold Claude Code up")
        suite.expect(((hooks["Stop"] as? [[String: Any]])?.first?["matcher"]) == nil
                        && (hooks["PreToolUse"] as? [[String: Any]])?.first?["matcher"] as? String == "AskUserQuestion",
                     "only events that take a matcher get one")
        suite.expect(!json.contains("\\/"), "paths in the snippet read as typed")

        suite.expect(AgentStatusSupport.installedHooks(settings: Data(json.utf8), executable: executable)
                        == Set(AgentStatusSupport.hookEvents.map(\.event)),
                     "the snippet, once in Claude Code's settings, reads as set up")
        let partial = #"{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "afplay x.aiff"}, {"type": "command", "command": "'/Applications/Vorssaint (Developer).app/Contents/MacOS/VorssaintDeveloper' --agent-hook claude"}]}], "Notification": [{"hooks": [{"type": "command", "command": "'/Applications/Vorssaint.app/Contents/MacOS/Vorssaint' --agent-hook claude"}]}]}}"#
        suite.expect(AgentStatusSupport.installedHooks(settings: Data(partial.utf8), executable: executable) == ["Stop"],
                     "only hooks that reach this build count, beside the person's own")
        suite.expect(AgentStatusSupport.installedHooks(settings: nil, executable: executable).isEmpty
                        && AgentStatusSupport.installedHooks(settings: Data("{".utf8), executable: executable).isEmpty
                        && AgentStatusSupport.installedHooks(settings: Data(#"{"hooks": []}"#.utf8), executable: executable).isEmpty,
                     "missing or odd settings mean no hooks")
    }

    private static func layout(_ suite: TestSuite) {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        func run(_ id: String, waiting: Bool = false) -> AgentRun {
            AgentRun(id: id, state: waiting ? .needsYou(.question) : .working, started: start, since: start)
        }
        let apps: [AgentStatusApp] = [.claude, .chatgpt, .opencode, .antigravity]
        let small = NotchAgentStatusLayout.groups(apps: apps, runs: [run("a", waiting: true), run("b")],
                                                  live: [live("r1", provider: .codex, started: start),
                                                         live("o1", provider: .opencode, started: start),
                                                         live("c1", started: start)])
        suite.expect(small.map(\.count) == [3, 2, 2, 1], "each app lists its own sessions under it")
        suite.expect(small[0] == [.app(.claude), .run(run("a", waiting: true)), .run(run("b"))]
                        && small[3] == [.app(.antigravity)],
                     "Claude lists its runs; Antigravity has none to list")
        let expected = NotchAgentStatusLayout.topInset
            + (32 + 44 + 30 + 2 * 2) + (32 + 30 + 2) + (32 + 30 + 2) + 32
            + NotchAgentStatusLayout.groupSpacing * 3
        suite.expect(NotchAgentStatusLayout.contentHeight(small) == expected, "the page's height adds rows, gaps and a waiting row's extra line")
        suite.expect(NotchAgentStatusLayout.contentHeight([]) == 0, "an empty page has no height")

        let crowd = (0..<6).map { run("w\($0)") } + [run("late", waiting: true)]
        let crowded = NotchAgentStatusLayout.groups(apps: [.claude], runs: crowd, live: [])[0]
        suite.expect(crowded.count == 1 + NotchAgentStatusLayout.sessionsPerApp + 1
                        && crowded[1] == .run(run("late", waiting: true)) && crowded.last == .more(.claude, 3),
                     "a long list keeps its waiting run and says how many more there are")
        let waitingCrowd = (0..<6).map { run("q\($0)", waiting: true) }
        let allWaiting = NotchAgentStatusLayout.groups(apps: [.claude], runs: waitingCrowd + [run("x")], live: [])[0]
        suite.expect(allWaiting.count == 1 + 6 + 1 && allWaiting.last == .more(.claude, 1),
                     "no waiting run is ever cut, however many there are")
        suite.expect(NotchAgentStatusLayout.waitingCount(crowd) == 1, "the band counts the waiting runs")
        let ids = Set(crowded.map(\.id))
        suite.expect(ids.count == crowded.count, "each row has its own id")

        let codex = live("r", provider: .codex, started: start)
        suite.expect(NotchAgentSupport.stripProviders(live: [], waiting: false).isEmpty
                        && NotchAgentSupport.stripProviders(live: [], waiting: true) == [.claude]
                        && NotchAgentSupport.stripProviders(live: [codex], waiting: false) == [.codex]
                        && NotchAgentSupport.stripProviders(live: [codex], waiting: true) == [.claude, .codex]
                        && NotchAgentSupport.stripProviders(live: [live("c", started: start)], waiting: true) == [.claude],
                     "a waiting session keeps Claude's mark in the closed island after its log goes quiet")
    }

    private static func summaries(_ suite: TestSuite) {
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        suite.expect(NotchAgentAppSummary.of(.claude, running: true, installed: true, lastActivity: day) == .open
                        && NotchAgentAppSummary.of(.claude, running: false, installed: false, lastActivity: day) == .lastRun(day)
                        && NotchAgentAppSummary.of(.claude, running: false, installed: false, lastActivity: nil) == .noSessions
                        && NotchAgentAppSummary.of(.chatgpt, running: false, installed: true, lastActivity: nil) == .noSessions
                        && NotchAgentAppSummary.of(.chatgpt, running: false, installed: false, lastActivity: nil) == .notInstalled
                        && NotchAgentAppSummary.of(.antigravity, running: false, installed: true, lastActivity: nil) == .installed
                        && NotchAgentAppSummary.of(.antigravity, running: false, installed: false, lastActivity: nil) == .notInstalled,
                     "an app's row says it is open, when it last worked, or whether it is there")
        suite.expect(AgentStatusApp.app(bundleIdentifier: "com.openai.codex") == .chatgpt
                        && AgentStatusApp.app(bundleIdentifier: "com.openai.chat") == .chatgpt
                        && AgentStatusApp.app(bundleIdentifier: "com.anthropic.claudefordesktop") == .claude
                        && AgentStatusApp.app(bundleIdentifier: "com.apple.Terminal") == nil,
                     "each app is known by its bundle identifiers")
        suite.expect(AgentStatusApp.chatgpt.provider == .codex && AgentStatusApp.antigravity.provider == nil
                        && AgentStatusApp.chatgpt.preferenceKey == DefaultsKey.notchAgentsCodex,
                     "ChatGPT reads Codex's logs and shares its switch")

        let english = Locale(identifier: "en_US")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        suite.expect(!AgentFormat.lastDay(now.addingTimeInterval(-60), locale: english, now: now).isEmpty
                        && AgentFormat.lastDay(Date(timeIntervalSince1970: 1_700_000_000), locale: english, now: now).contains("2023"),
                     "a day from another year shows its year")
        suite.expect(AgentFormat.ago(now.addingTimeInterval(5), now: now, locale: english)
                        == AgentFormat.ago(now, now: now, locale: english),
                     "a moment in the future reads as now")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchAgentStatus(language)
            let values = Mirror(reflecting: text).children.compactMap { $0.value as? String }
            suite.expect(values.count == 36 && values.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                         "every status string is there in \(language.rawValue)")
            let formats = [text.waitingFormat, text.moreFormat, text.lastRunFormat, text.permissionToolFormat,
                           text.doneFormat, text.needsYouFormat, text.stoppedFormat]
            suite.expect(formats.allSatisfy { $0.components(separatedBy: "%@").count == 2 },
                         "each format takes one value in \(language.rawValue)")
            suite.expect(text.needsYou("Claude").contains("Claude") && text.attention(.permission, tool: "Bash").contains("Bash")
                            && text.attention(.permission, tool: "") == text.permission,
                         "formats fill in the agent and the tool in \(language.rawValue)")
            suite.expect(values.allSatisfy { !$0.contains("—") && !$0.contains("...") },
                         "status strings keep the house punctuation in \(language.rawValue)")
        }
    }
}
