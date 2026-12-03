// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Darwin
import Foundation

enum AgentBridgeTests {
    static func run(_ suite: TestSuite) {
        suite.run("agent bridge exposure") { exposure(suite) }
        suite.run("agent bridge listing") { listing(suite) }
        suite.run("agent bridge numbers") { numbers(suite) }
        suite.run("agent bridge clients") { clients(suite) }
        suite.run("agent bridge MCP protocol") { protocolHandling(suite) }
        suite.run("agent bridge socket") { socket(suite) }
    }

    private static func exposure(_ suite: TestSuite) {
        func exposure(_ id: String, confirms: Bool = false, keepsBarOpen: Bool = false,
                      takesArgument: Bool = false, uninstalls: Bool = false) -> AgentBridgeSupport.Exposure {
            AgentBridgeSupport.exposure(rowID: id, confirms: confirms, keepsBarOpen: keepsBarOpen,
                                        takesArgument: takesArgument, uninstalls: uninstalls)
        }
        for id in ["window.42", "menu.File.New", "selection.translate", "clipboard.7", "file./Users/a/b.txt",
                   "emoji.fire", "snippet.sig", "link.1234", "uninstall.com.example", "kill.99"] {
            suite.expect(exposure(id) == .hidden, "\(id) carries private content or cannot be undone, so it is hidden")
        }
        suite.expect(exposure("action.pastePlain") == .hidden, "pasting the clipboard into the front app is hidden")
        suite.expect(exposure("action.uninstaller") == .hidden, "the uninstaller is hidden")
        suite.expect(exposure("action.darkMode", keepsBarOpen: true) == .hidden,
                     "a row that only fills the bar's field is hidden")
        suite.expect(exposure("action.search", takesArgument: true) == .hidden,
                     "a row that reads typed words is hidden: an app cannot type them")
        suite.expect(exposure("app.com.apple.Safari", uninstalls: true) == .hidden, "an uninstall row is hidden")
        suite.expect(exposure("action.darkMode") == .runs, "a plain switch runs at once")
        suite.expect(exposure("app.com.apple.Safari") == .runs, "opening an app runs at once")
        suite.expect(exposure("macsettings.wifi") == .runs, "opening a Settings pane runs at once")
        suite.expect(exposure("action.power.sleep") == .asksFirst, "every power action asks, sleep included")
        suite.expect(exposure("action.power.restart", confirms: true) == .asksFirst, "restart asks")
        suite.expect(exposure("quit.com.apple.Safari", confirms: true) == .asksFirst, "quitting an app asks")
        suite.expect(exposure("quit.com.apple.Safari") == .asksFirst,
                     "quitting asks even if the row stopped confirming")
        for id in AgentBridgeSupport.askingRowIDs {
            suite.expect(exposure(id) == .asksFirst, "\(id) asks first")
        }
        suite.expect(exposure("action.anything", confirms: true) == .asksFirst,
                     "any row the bar confirms also asks an AI app's person")
        suite.expect(exposure("actionwindow.1") == .runs, "prefixes match whole segments only")
    }

    private static func listing(_ suite: TestSuite) {
        typealias Kind = AgentBridgeSupport.Kind
        suite.expect(Kind(rowID: "app.com.apple.Safari") == .apps, "app rows are apps")
        suite.expect(Kind(rowID: "action.darkMode") == .actions, "an action is not an app despite its prefix")
        suite.expect(Kind(rowID: "answer.battery") == .actions, "answers list with actions")
        suite.expect(Kind(rowID: "quit.com.apple.Safari") == .runningApps, "quit rows are running apps")
        suite.expect(Kind(rowID: "macsettings.wifi") == .macSettings, "Settings panes have their own kind")
        suite.expect(Kind(rowID: "settings.keepAwake") == .settingsPages,
                     "Vorssaint's own Settings pages are a group, not actions")
        suite.expect(AgentBridgeSupport.kinds(named: nil, hasQuery: false) == [.actions],
                     "no kind and no query lists only Vorssaint's own actions")
        suite.expect(AgentBridgeSupport.kinds(named: nil, hasQuery: true) == Set(Kind.allCases),
                     "a query with no kind searches every group")
        suite.expect(AgentBridgeSupport.kinds(named: "", hasQuery: false) == [.actions], "an empty kind is no kind")
        suite.expect(AgentBridgeSupport.kinds(named: "all", hasQuery: false) == Set(Kind.allCases), "all is every group")
        suite.expect(AgentBridgeSupport.kinds(named: "apps", hasQuery: true) == [.apps], "a kind narrows a query")
        suite.expect(AgentBridgeSupport.kinds(named: "windows", hasQuery: false) == nil, "an unknown kind is refused")

        let fields = ["Modo escuro", "Dark Mode", "appearance theme", "Ajustes rápidos", "action.darkMode"]
        suite.expect(AgentBridgeSupport.matches("dark", in: fields), "the English name matches")
        suite.expect(AgentBridgeSupport.matches("ESCURO", in: fields), "matching ignores case")
        suite.expect(AgentBridgeSupport.matches("rapidos", in: fields), "matching ignores accents")
        suite.expect(AgentBridgeSupport.matches("dark theme", in: fields), "every word may come from a different field")
        suite.expect(!AgentBridgeSupport.matches("dark volume", in: fields), "every word must match")
        suite.expect(AgentBridgeSupport.matches("  ", in: fields), "a blank query matches everything")
        suite.expect(AgentBridgeSupport.matches("ｄａｒｋ", in: fields), "full-width letters fold to plain ones")
    }

    private static func numbers(_ suite: TestSuite) {
        typealias Argument = AgentBridgeSupport.Argument
        suite.expect(AgentBridgeSupport.argument(nil) == .absent, "no number is absent")
        suite.expect(AgentBridgeSupport.argument(NSNull()) == .absent, "null is absent")
        suite.expect(AgentBridgeSupport.argument(NSNumber(value: 40)) == .integer(40), "an integer is taken")
        suite.expect(AgentBridgeSupport.argument(NSNumber(value: 40.0)) == .integer(40), "40.0 is forty")
        suite.expect(AgentBridgeSupport.argument(NSNumber(value: -5)) == .integer(-5), "negative numbers pass through")
        suite.expect(AgentBridgeSupport.argument(NSNumber(value: 40.5)) == .invalid, "a fraction is refused")
        suite.expect(AgentBridgeSupport.argument(NSNumber(value: Double.infinity)) == .invalid, "infinity is refused")
        suite.expect(AgentBridgeSupport.argument(kCFBooleanTrue as Any) == .invalid, "true is not a number")
        suite.expect(AgentBridgeSupport.argument("40") == .invalid, "a string is not a number")
        let parsed = try? JSONSerialization.jsonObject(with: Data(#"{"a":40,"b":true,"c":1e400}"#.utf8))
        if let json = parsed as? [String: Any] {
            suite.expect(AgentBridgeSupport.argument(json["a"]) == .integer(40), "a JSON integer is taken")
            suite.expect(AgentBridgeSupport.argument(json["b"]) == .invalid, "a JSON boolean is refused")
        } else {
            // Foundation refuses 1e400 outright on some versions; the rest
            // must still parse without it.
            let fallback = try? JSONSerialization.jsonObject(with: Data(#"{"a":40,"b":true}"#.utf8)) as? [String: Any]
            suite.expect(AgentBridgeSupport.argument(fallback?["a"]) == .integer(40), "a JSON integer is taken")
            suite.expect(AgentBridgeSupport.argument(fallback?["b"]) == .invalid, "a JSON boolean is refused")
        }

        let range = 0...100
        suite.expect(AgentBridgeSupport.number(.integer(40), range: range, optional: false) == .value(40),
                     "a number in range is used")
        suite.expect(AgentBridgeSupport.number(.integer(140), range: range, optional: false) == .value(100),
                     "a number past the top is clamped, as the bar does")
        suite.expect(AgentBridgeSupport.number(.integer(-3), range: range, optional: true) == .value(0),
                     "a number below the bottom is clamped")
        suite.expect(AgentBridgeSupport.number(.absent, range: range, optional: false) == .missing(range),
                     "a required number that is missing is reported with its range")
        suite.expect(AgentBridgeSupport.number(.absent, range: range, optional: true) == .none,
                     "an optional number may be left out")
        suite.expect(AgentBridgeSupport.number(.integer(3), range: nil, optional: false) == .notTaken,
                     "a row without a range refuses a number instead of ignoring it")
        suite.expect(AgentBridgeSupport.number(.absent, range: nil, optional: false) == .none, "no range, no number")
        suite.expect(AgentBridgeSupport.number(.invalid, range: range, optional: true) == .invalid,
                     "an invalid number is refused even when optional")
        _ = Argument.absent
    }

    private static func clients(_ suite: TestSuite) {
        suite.expect(AgentBridgeSupport.outermostAppPath(
            "/Applications/Claude.app/Contents/Frameworks/Claude Helper.app/Contents/MacOS/Claude Helper")
            == "/Applications/Claude.app", "a helper inside an app belongs to the outer app")
        suite.expect(AgentBridgeSupport.outermostAppPath("/System/Applications/Utilities/Terminal.app/Contents/MacOS/Terminal")
            == "/System/Applications/Utilities/Terminal.app", "Terminal is found by its bundle")
        suite.expect(AgentBridgeSupport.outermostAppPath("/opt/homebrew/bin/node") == nil, "a bare tool has no app")
        suite.expect(AgentBridgeSupport.outermostAppPath("/Applications/Odd.app") == nil,
                     "a path that ends at the bundle is not an executable inside it")
        suite.expect(AgentBridgeSupport.outermostAppPath("/Users/a/.app/bin/tool") == nil,
                     "a folder named only .app is not a bundle")

        suite.expect(AgentBridgeSupport.decodeClients("a.b\n\n c.d \na.b\r\ne.f") == ["a.b", "c.d", "e.f"],
                     "allowed apps decode in order, trimmed and without repeats")
        suite.expect(AgentBridgeSupport.encodeClients(["a.b", "a.b", " ", "c.d"]) == "a.b\nc.d",
                     "allowed apps encode one per line")
        suite.expect(AgentBridgeSupport.decodeClients("") == [], "nothing allowed decodes to an empty list")

        suite.expect(AgentBridgeSupport.clientLabel(appName: "Claude", mcpName: "claude-ai") == "Claude (claude-ai)",
                     "the MCP client's name follows the app's")
        suite.expect(AgentBridgeSupport.clientLabel(appName: "Claude", mcpName: "claude") == "Claude",
                     "a client name that only repeats the app's is dropped")
        suite.expect(AgentBridgeSupport.clientLabel(appName: "Terminal", mcpName: nil) == "Terminal",
                     "no client name leaves the app's")
        suite.expect(AgentBridgeSupport.clientLabel(appName: "Terminal", mcpName: "a\nb\u{7}c") == "Terminal (abc)",
                     "line breaks and control characters cannot shape the prompt")
        let long = AgentBridgeSupport.clientLabel(appName: "X", mcpName: String(repeating: "y", count: 200))
        suite.expect(long == "X (\(String(repeating: "y", count: 40)))", "a client name is cut short")
        suite.expect(AgentBridgeSupport.clientLabel(appName: "X", mcpName: " \n ") == "X", "a blank client name is dropped")

        let setup = AgentBridgeSupport.setupJSON(executablePath: "/Applications/Vorssaint (Developer).app/Contents/MacOS/VorssaintDeveloper")
        let entry = (try? JSONSerialization.jsonObject(with: Data(setup.utf8))) as? [String: Any]
        suite.expect(entry?["command"] as? String == "/Applications/Vorssaint (Developer).app/Contents/MacOS/VorssaintDeveloper"
                        && entry?["args"] as? [String] == ["--mcp"],
                     "the copied setup is the server entry Claude expects")
        suite.expect(!setup.contains("\\/"), "the copied setup keeps its slashes readable")

        let support = URL(fileURLWithPath: "/Users/someone/Library/Application Support")
        suite.expect(AgentBridgeSupport.socketPath(applicationSupport: support, bundleID: "com.vorssaint.utils.dev")
            == "/Users/someone/Library/Application Support/com.vorssaint.utils.dev/agent-bridge.sock",
                     "the socket lives in the app's own support folder")
        let deep = URL(fileURLWithPath: "/Users/" + String(repeating: "n", count: 80) + "/Library/Application Support")
        suite.expect(AgentBridgeSupport.socketPath(applicationSupport: deep, bundleID: "com.vorssaint.utils.dev") == nil,
                     "a path too long for a socket address is refused instead of cut")
    }

    private static func protocolHandling(_ suite: TestSuite) {
        var sent: [[String: Any]] = []
        var answer: Result<[String: Any], AgentBridgeSupport.ClientFailure> = .success(["ok": true, "result": ["count": 2]])
        var server = AgentMCPServer(serverVersion: "1.2.3") { request in
            sent.append(request)
            return answer
        }
        func object(_ data: Data?) -> [String: Any]? {
            data.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
        }
        func result(_ reply: [String: Any]?) -> [String: Any]? { reply?["result"] as? [String: Any] }
        func errorCode(_ reply: [String: Any]?) -> Int? { (reply?["error"] as? [String: Any])?["code"] as? Int }

        let initialized = server.reply(to: ["jsonrpc": "2.0", "id": 1, "method": "initialize",
                                            "params": ["protocolVersion": "2025-03-26",
                                                       "clientInfo": ["name": "claude-ai", "version": "1"]]])
        suite.expect(result(initialized)?["protocolVersion"] as? String == "2025-03-26",
                     "a supported protocol version is echoed")
        suite.expect((result(initialized)?["serverInfo"] as? [String: Any])?["version"] as? String == "1.2.3",
                     "the server reports the app's version")
        suite.expect(((result(initialized)?["capabilities"] as? [String: Any])?["tools"]) != nil,
                     "the server offers tools")
        suite.expect(initialized?["id"] as? Int == 1, "a reply keeps the request's id")
        suite.expect(server.clientName == "claude-ai", "the client's name is kept for prompts")
        let future = server.reply(to: ["jsonrpc": "2.0", "id": "x", "method": "initialize",
                                       "params": ["protocolVersion": "2099-01-01"]])
        suite.expect(result(future)?["protocolVersion"] as? String == AgentMCPServer.protocolVersions[0],
                     "an unknown version gets the newest this server speaks")
        suite.expect(future?["id"] as? String == "x", "string ids are kept")

        suite.expect(server.reply(to: ["jsonrpc": "2.0", "method": "notifications/initialized"]) == nil,
                     "a notification gets no reply")
        suite.expect(server.reply(to: ["jsonrpc": "2.0", "id": NSNull(), "method": "ping"]) == nil,
                     "a null id is a notification")
        suite.expect(result(server.reply(to: ["jsonrpc": "2.0", "id": 2, "method": "ping"]))?.isEmpty == true,
                     "ping answers with an empty result")
        let tools = result(server.reply(to: ["jsonrpc": "2.0", "id": 3, "method": "tools/list"]))?["tools"]
            as? [[String: Any]] ?? []
        suite.expect(tools.compactMap { $0["name"] as? String } == ["list_actions", "run_action", "get_status"],
                     "the three tools are listed")
        suite.expect(tools.allSatisfy { ($0["inputSchema"] as? [String: Any])?["type"] as? String == "object" },
                     "every tool has an object schema")
        suite.expect(Set(AgentMCPServer.methodsByTool.keys) == Set(tools.compactMap { $0["name"] as? String }),
                     "every listed tool maps to a bridge request")
        suite.expect(JSONSerialization.isValidJSONObject(["tools": AgentMCPServer.tools]), "the tool list encodes")

        let called = server.reply(to: ["jsonrpc": "2.0", "id": 4, "method": "tools/call",
                                       "params": ["name": "run_action", "arguments": ["id": "action.darkMode"]]])
        suite.expect(sent.last?["method"] as? String == "run"
                        && (sent.last?["params"] as? [String: Any])?["id"] as? String == "action.darkMode"
                        && sent.last?["client"] as? String == "claude-ai",
                     "a tool call becomes a bridge request with its arguments and the client's name")
        suite.expect(result(called)?["isError"] as? Bool == false, "a bridge success is not an error")
        let content = (result(called)?["content"] as? [[String: Any]])?.first
        suite.expect(content?["type"] as? String == "text"
                        && (content?["text"] as? String)?.contains("\"count\" : 2") == true,
                     "the bridge's result reaches the client as JSON text")

        answer = .success(["ok": false, "error": "The person declined."])
        let declined = result(server.reply(to: ["jsonrpc": "2.0", "id": 5, "method": "tools/call",
                                                "params": ["name": "list_actions"]]))
        suite.expect(declined?["isError"] as? Bool == true
                        && ((declined?["content"] as? [[String: Any]])?.first?["text"] as? String) == "The person declined.",
                     "a refusal is a tool error carrying the app's words")
        suite.expect((sent.last?["params"] as? [String: Any])?.isEmpty == true, "missing arguments send an empty object")

        answer = .failure(.notRunning)
        let offline = result(server.reply(to: ["jsonrpc": "2.0", "id": 6, "method": "tools/call",
                                               "params": ["name": "get_status", "arguments": [:]]]))
        suite.expect(((offline?["content"] as? [[String: Any]])?.first?["text"] as? String)?.contains("Let AI apps run actions") == true,
                     "an unreachable app says how to turn the connection on")
        answer = .failure(.noAnswer)
        let silent = result(server.reply(to: ["jsonrpc": "2.0", "id": 7, "method": "tools/call",
                                              "params": ["name": "get_status"]]))
        suite.expect(silent?["isError"] as? Bool == true, "no answer in time is a tool error")

        let before = sent.count
        suite.expect(errorCode(server.reply(to: ["jsonrpc": "2.0", "id": 8, "method": "tools/call",
                                                 "params": ["name": "rm_rf"]])) == -32602,
                     "an unknown tool is an invalid-params error")
        suite.expect(sent.count == before, "an unknown tool never reaches the app")
        suite.expect(errorCode(server.reply(to: ["jsonrpc": "2.0", "id": 9, "method": "resources/list"])) == -32601,
                     "an unknown method is reported")
        suite.expect(errorCode(server.reply(to: ["id": 10, "method": "ping"])) == -32600,
                     "a message without jsonrpc 2.0 is invalid")
        suite.expect(server.reply(to: ["jsonrpc": "2.0", "id": 11, "result": [:]]) == nil,
                     "a response from the client gets no reply")

        suite.expect(errorCode(object(server.reply(toLine: "{nope"))) == -32700, "a line that is not JSON is a parse error")
        let batch = server.reply(toLine: #"[{"jsonrpc":"2.0","id":12,"method":"ping"},{"jsonrpc":"2.0","method":"x"}]"#)
        let batchReplies = batch.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [[String: Any]] }
        suite.expect(batchReplies?.count == 1 && batchReplies?.first?["id"] as? Int == 12,
                     "a batch answers its requests and skips its notifications")
        suite.expect(server.reply(toLine: #"[{"jsonrpc":"2.0","method":"x"}]"#) == nil,
                     "a batch of notifications gets no reply")
        suite.expect(errorCode(object(server.reply(toLine: "[]"))) == -32600, "an empty batch is invalid")
        let line = server.reply(toLine: #"{"jsonrpc":"2.0","id":13,"method":"ping"}"#)
        suite.expect(line?.last == 0x0A && line?.dropLast().contains(0x0A) == false,
                     "each reply is exactly one line")
    }

    private static func socket(_ suite: TestSuite) {
        // A short folder of our own: a socket path must fit in 104 bytes.
        let directory = "/tmp/vorss-bridge-\(getpid())"
        mkdir(directory, 0o700)
        defer { rmdir(directory) }
        let path = directory + "/s.sock"
        unlink(path)
        defer { unlink(path) }

        suite.expect(AgentBridgeSupport.request(["method": "status"], socketPath: path, timeout: 1)
                        .failureValue == .notRunning,
                     "no socket means the app is not running")
        suite.expect(!AgentBridgeSupport.isListening(at: path), "nothing listens at a missing socket")

        let listener = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
        defer { close(listener) }
        let bound = AgentBridgeSupport.withSocketAddress(path) { bind(listener, $0, $1) }
        suite.expect(bound == 0 && listen(listener, 4) == 0, "a test socket listens")
        suite.expect(AgentBridgeSupport.withSocketAddress(String(repeating: "x", count: 200)) { _, _ in true } == nil,
                     "an address that does not fit is refused")

        let served = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var received: [String: Any]?
        DispatchQueue.global().async {
            defer { served.signal() }
            let client = accept(listener, nil, nil)
            guard client >= 0 else { return }
            defer { close(client) }
            AgentBridgeSupport.setTimeout(2, on: client)
            received = AgentBridgeSupport.readLine(from: client).flatMap(AgentBridgeSupport.object(from:))
            if let reply = AgentBridgeSupport.line(["ok": true, "result": ["echo": received?["method"] ?? ""]]) {
                _ = AgentBridgeSupport.writeAll(reply, to: client)
            }
        }
        let reply = AgentBridgeSupport.request(["method": "list", "params": ["query": "dark\nmode"]],
                                               socketPath: path, timeout: 2)
        served.wait()
        suite.expect((received?["params"] as? [String: Any])?["query"] as? String == "dark\nmode",
                     "a request crosses the socket intact, newlines in strings included")
        suite.expect(((try? reply.get())?["result"] as? [String: Any])?["echo"] as? String == "list",
                     "the reply comes back on the same connection")

        let silent = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            defer { silent.signal() }
            let client = accept(listener, nil, nil)
            guard client >= 0 else { return }
            AgentBridgeSupport.setTimeout(2, on: client)
            _ = AgentBridgeSupport.readLine(from: client)
            close(client)
        }
        suite.expect(AgentBridgeSupport.request(["method": "status"], socketPath: path, timeout: 2)
                        .failureValue == .noAnswer,
                     "a connection closed without a reply is no answer")
        silent.wait()

        var pipeEnds: [Int32] = [0, 0]
        suite.expect(pipe(&pipeEnds) == 0, "a pipe opens")
        _ = AgentBridgeSupport.writeAll(Data("0123\nrest".utf8), to: pipeEnds[1])
        suite.expect(AgentBridgeSupport.readLine(from: pipeEnds[0], limit: 8) == Data("0123".utf8),
                     "a line ends at its newline")
        close(pipeEnds[0])
        close(pipeEnds[1])
        suite.expect(pipe(&pipeEnds) == 0, "a second pipe opens")
        _ = AgentBridgeSupport.writeAll(Data("0123456789abcdef\n".utf8), to: pipeEnds[1])
        close(pipeEnds[1])
        suite.expect(AgentBridgeSupport.readLine(from: pipeEnds[0], limit: 8) == nil, "a line past the limit is refused")
        close(pipeEnds[0])
        suite.expect(pipe(&pipeEnds) == 0, "a third pipe opens")
        _ = AgentBridgeSupport.writeAll(Data("no newline".utf8), to: pipeEnds[1])
        close(pipeEnds[1])
        suite.expect(AgentBridgeSupport.readLine(from: pipeEnds[0]) == nil, "an end before the newline is refused")
        close(pipeEnds[0])
    }
}

private extension Result {
    var failureValue: Failure? {
        if case .failure(let failure) = self { return failure }
        return nil
    }
}
