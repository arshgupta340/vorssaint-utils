// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Darwin
import Foundation

/// The rules of the local connection that lets an AI app (Claude, through
/// Vorssaint's own `--mcp` command) list and run Command Bar rows. Pure, so
/// `./build.sh --test` pins them; the service and the command only move
/// bytes and show prompts.
enum AgentBridgeSupport {
    static let mcpFlag = "--mcp"
    static let socketName = "agent-bridge.sock"
    /// A request or a reply longer than this is refused, never buffered.
    static let maximumMessageBytes = 512 * 1024
    /// How long a prompt in Vorssaint waits for the person. Shorter than the
    /// command's own wait, so an answer can never land after the AI app was
    /// told there was none, and shorter than an MCP client's usual minute.
    static let approvalTimeout: TimeInterval = 45
    static let replyTimeout: TimeInterval = 55
    /// How long the app waits for a connected command to send its request.
    static let requestTimeout: TimeInterval = 5
    /// The most rows one listing returns; a query narrows the rest.
    static let listLimit = 150

    // MARK: - Which rows an assistant may see and run

    enum Exposure: Equatable {
        case hidden
        case runs
        /// Runs only after the person allows it in Vorssaint, every time.
        case asksFirst
    }

    /// Kinds of row an assistant never sees: what is on screen or copied
    /// (windows, the menus of the app in front, the selection, clipboard
    /// history, files found by name), what types for the person (emoji,
    /// snippets), what they wrote themselves (links and scripts), and what
    /// cannot be taken back at all (uninstalling, killing a process).
    static let hiddenRowPrefixes = [
        "window.", "menu.", "selection.", "clipboard.", "file.", "emoji.",
        "snippet.", "link.", "uninstall.", "kill.",
    ]

    /// Single rows kept out for the same reasons: one pastes the clipboard
    /// into whatever app is in front, one opens the uninstaller.
    static let hiddenRowIDs: Set<String> = ["action.pastePlain", "action.uninstaller"]

    /// Rows that are hard to undo ask the person even when the bar itself
    /// would not: power, quitting apps, the Trash, ejecting disks.
    static let askingRowPrefixes = ["quit.", "action.power."]
    static let askingRowIDs: Set<String> = [
        "action.quitAllApps", "action.quitAllExceptFront", "action.emptyTrash",
        "action.clipboardClearRecent", "action.ejectDisks", "action.restartApp",
    ]

    static func exposure(rowID: String, confirms: Bool, keepsBarOpen: Bool,
                         takesArgument: Bool, uninstalls: Bool) -> Exposure {
        if hiddenRowIDs.contains(rowID) || hiddenRowPrefixes.contains(where: { rowID.hasPrefix($0) })
            || keepsBarOpen || takesArgument || uninstalls {
            return .hidden
        }
        if confirms || askingRowIDs.contains(rowID)
            || askingRowPrefixes.contains(where: { rowID.hasPrefix($0) }) {
            return .asksFirst
        }
        return .runs
    }

    /// The groups a listing can ask for. Apps, running apps, the Mac's
    /// Settings panes and Vorssaint's own Settings pages are long lists, so a
    /// listing with no query leaves them out unless asked.
    enum Kind: String, CaseIterable {
        case actions, apps, runningApps, macSettings, settingsPages

        init(rowID: String) {
            if rowID.hasPrefix("app.") {
                self = .apps
            } else if rowID.hasPrefix("quit.") {
                self = .runningApps
            } else if rowID.hasPrefix("macsettings.") {
                self = .macSettings
            } else if rowID.hasPrefix("settings.") {
                self = .settingsPages
            } else {
                self = .actions
            }
        }
    }

    /// nil for an unknown kind. "all", or no kind, with a query searches
    /// every group; no kind and no query lists only Vorssaint's own actions.
    static func kinds(named name: String?, hasQuery: Bool) -> Set<Kind>? {
        guard let name, !name.isEmpty else { return hasQuery ? Set(Kind.allCases) : [.actions] }
        if name == "all" { return Set(Kind.allCases) }
        return Kind(rawValue: name).map { [$0] }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// Every word of the query must appear somewhere in the row's names.
    static func matches(_ query: String, in fields: [String]) -> Bool {
        let words = fold(query).split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return true }
        let haystack = fields.map(fold).joined(separator: " ")
        return words.allSatisfy { haystack.contains($0) }
    }

    // MARK: - Numbers

    enum Argument: Equatable {
        case absent
        case integer(Int)
        case invalid
    }

    /// JSON numbers arrive as NSNumber; 40 and 40.0 are both forty, 40.5 is
    /// not a whole number and a string is not a number at all.
    static func argument(_ value: Any?) -> Argument {
        guard let value, !(value is NSNull) else { return .absent }
        guard let number = value as? NSNumber,
              CFGetTypeID(number) != CFBooleanGetTypeID() else { return .invalid }
        let double = number.doubleValue
        guard double.isFinite, double.rounded() == double,
              double >= Double(Int.min), double <= Double(Int.max) else { return .invalid }
        return .integer(Int(double))
    }

    enum NumberDecision: Equatable {
        case none
        case value(Int)
        case missing(ClosedRange<Int>)
        case notTaken
        case invalid
    }

    /// What a row gets for the number an assistant sent. A number past the
    /// row's range is clamped, as the bar does for a typed one.
    static func number(_ argument: Argument, range: ClosedRange<Int>?, optional: Bool) -> NumberDecision {
        switch (argument, range) {
        case (.invalid, _):
            return .invalid
        case (.integer, nil):
            return .notTaken
        case (.absent, nil):
            return .none
        case (.integer(let value), let range?):
            return .value(min(max(value, range.lowerBound), range.upperBound))
        case (.absent, let range?):
            return optional ? .none : .missing(range)
        }
    }

    // MARK: - Allowed apps

    /// The app a path belongs to: the outermost `.app` in it, so a helper
    /// deep inside `Claude.app/Contents/Frameworks/` counts as Claude.
    static func outermostAppPath(_ executablePath: String) -> String? {
        let components = executablePath.split(separator: "/", omittingEmptySubsequences: false)
        guard let index = components.firstIndex(where: { $0.count > 4 && $0.hasSuffix(".app") }),
              index < components.count - 1 else { return nil }
        return components[...index].joined(separator: "/")
    }

    static func decodeClients(_ raw: String) -> [String] {
        var seen = Set<String>()
        return raw.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    static func encodeClients(_ ids: [String]) -> String {
        decodeClients(ids.joined(separator: "\n")).joined(separator: "\n")
    }

    /// The prompt names the app, and the MCP client's own name when it adds
    /// something ("Terminal (claude-code)"), cut short so a client cannot
    /// fill the alert with text of its own.
    static func clientLabel(appName: String, mcpName: String?) -> String {
        guard let mcpName else { return appName }
        let cleaned = String(mcpName.filter { !$0.isNewline && !$0.isASCIIControl }.prefix(40))
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty, fold(cleaned) != fold(appName) else { return appName }
        return "\(appName) (\(cleaned))"
    }

    /// The server entry an MCP client needs: Claude Desktop takes it under
    /// `mcpServers`, Claude Code with `claude mcp add-json`.
    static func setupJSON(executablePath: String) -> String {
        let entry: [String: Any] = ["command": executablePath, "args": [mcpFlag]]
        guard let data = try? JSONSerialization.data(
            withJSONObject: entry, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    // MARK: - The socket

    /// Under the app's own Application Support folder. nil when the path
    /// would not fit a socket address (104 bytes on macOS).
    static func socketPath(applicationSupport: URL, bundleID: String) -> String? {
        let path = applicationSupport.appendingPathComponent(bundleID, isDirectory: true)
            .appendingPathComponent(socketName).path
        return path.utf8.count < MemoryLayout.size(ofValue: sockaddr_un().sun_path) ? path : nil
    }

    static func withSocketAddress<T>(_ path: String,
                                     _ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T? {
        var address = sockaddr_un()
        let bytes = Array(path.utf8)
        guard !bytes.isEmpty, bytes.count < MemoryLayout.size(ofValue: address.sun_path) else { return nil }
        address.sun_family = sa_family_t(AF_UNIX)
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        return withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                body($0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
    }

    static func setTimeout(_ seconds: TimeInterval, on fd: Int32) {
        var value = timeval(tv_sec: Int(seconds), tv_usec: Int32((seconds - seconds.rounded(.down)) * 1_000_000))
        let size = socklen_t(MemoryLayout<timeval>.size)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &value, size)
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &value, size)
    }

    static func disableSigPipe(on fd: Int32) {
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
    }

    /// One JSON object per line. JSON never holds a raw newline, so the line
    /// break is an unambiguous end.
    static func line(_ object: [String: Any]) -> Data? {
        guard JSONSerialization.isValidJSONObject(object),
              var data = try? JSONSerialization.data(withJSONObject: object,
                                                     options: [.sortedKeys, .withoutEscapingSlashes])
        else { return nil }
        data.append(0x0A)
        return data
    }

    static func object(from data: Data) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// The bytes before the first newline. nil on a timeout, on an end
    /// before the newline, or past the size limit.
    static func readLine(from fd: Int32, limit: Int = maximumMessageBytes) -> Data? {
        var buffer = Data()
        var chunk = [UInt8](repeating: 0, count: 16 * 1024)
        while buffer.count <= limit {
            let count = chunk.withUnsafeMutableBytes { read(fd, $0.baseAddress, $0.count) }
            if count < 0, errno == EINTR { continue }
            guard count > 0 else { return nil }
            if let newline = chunk[0..<count].firstIndex(of: 0x0A) {
                buffer.append(contentsOf: chunk[0..<newline])
                return buffer.count <= limit ? buffer : nil
            }
            buffer.append(contentsOf: chunk[0..<count])
        }
        return nil
    }

    static func writeAll(_ data: Data, to fd: Int32) -> Bool {
        data.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return true }
            var offset = 0
            while offset < raw.count {
                let written = write(fd, base + offset, raw.count - offset)
                if written < 0, errno == EINTR { continue }
                guard written > 0 else { return false }
                offset += written
            }
            return true
        }
    }

    enum ClientFailure: Error, Equatable {
        /// No socket, or nobody listening: the app is not running, or its
        /// connection is switched off.
        case notRunning
        /// Connected, but no complete reply in time.
        case noAnswer
    }

    /// One request, one reply, one connection. A fresh connection each time
    /// keeps a relaunched app reachable without any reconnect logic.
    static func request(_ message: [String: Any], socketPath: String,
                        timeout: TimeInterval = replyTimeout) -> Result<[String: Any], ClientFailure> {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return .failure(.notRunning) }
        defer { close(fd) }
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        disableSigPipe(on: fd)
        setTimeout(timeout, on: fd)
        guard withSocketAddress(socketPath, { connect(fd, $0, $1) }) == 0 else { return .failure(.notRunning) }
        guard let data = line(message), writeAll(data, to: fd) else { return .failure(.noAnswer) }
        guard let reply = readLine(from: fd), let object = object(from: reply) else { return .failure(.noAnswer) }
        return .success(object)
    }

    /// Whether a running copy already answers at this path, so a second one
    /// leaves its socket alone instead of taking it over.
    static func isListening(at socketPath: String) -> Bool {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        return withSocketAddress(socketPath, { connect(fd, $0, $1) }) == 0
    }
}

private extension Character {
    var isASCIIControl: Bool { asciiValue.map { $0 < 0x20 || $0 == 0x7F } ?? false }
}

/// The MCP side of `--mcp`: JSON-RPC 2.0, one message per line on stdin and
/// stdout. It knows the tools and their wording; the app does the work.
struct AgentMCPServer {
    static let protocolVersions = ["2025-06-18", "2025-03-26", "2024-11-05"]

    static let instructions = """
        Vorssaint is a macOS menu bar toolkit. These tools run the same actions as its Command Bar: \
        switches such as Keep Awake, Dark Mode or the mic mute, screenshots and screen recording, \
        window layouts, sound output and volume, opening apps, folders and System Settings panes, \
        and quitting apps. Call list_actions to find an action's id, then run_action with that id. \
        Actions that are hard to undo show the person a prompt in Vorssaint first; if they decline, \
        the call fails, so do not retry it. Window titles, the clipboard, selected text and files \
        are never shared.
        """

    static let tools: [[String: Any]] = [
        [
            "name": "list_actions",
            "title": "List Vorssaint actions",
            "description": """
                Lists Vorssaint actions with their id, name and current state. With no arguments it \
                lists Vorssaint's own actions and switches. Use query to search every group by name, \
                or kind to list apps (to open), runningApps (to quit), macSettings (System \
                Settings panes) or settingsPages (Vorssaint's own Settings pages). Rows marked \
                asksFirst show the person a prompt before they run.
                """,
            "inputSchema": [
                "type": "object",
                "properties": [
                    "query": ["type": "string",
                              "description": "Words to look for in the action's name, for example \"dark mode\" or \"safari\"."],
                    "kind": ["type": "string",
                             "enum": ["actions", "apps", "runningApps", "macSettings", "settingsPages", "all"],
                             "description": "Which group to list. Defaults to actions, or to all when a query is given."]
                        as [String: Any],
                ] as [String: Any],
                "additionalProperties": false,
            ] as [String: Any],
            "annotations": ["readOnlyHint": true, "openWorldHint": false],
        ],
        [
            "name": "run_action",
            "title": "Run a Vorssaint action",
            "description": """
                Runs one action by the id list_actions returned and reports its state afterwards. \
                Actions with a number range (brightness, volume) take number; it is required when \
                the listing says so. Actions marked asksFirst wait for the person to allow them in \
                Vorssaint.
                """,
            "inputSchema": [
                "type": "object",
                "properties": [
                    "id": ["type": "string", "description": "The action's id from list_actions."],
                    "number": ["type": "integer", "description": "The value for actions that take one."],
                ] as [String: Any],
                "required": ["id"],
                "additionalProperties": false,
            ] as [String: Any],
            "annotations": ["destructiveHint": true, "openWorldHint": false],
        ],
        [
            "name": "get_status",
            "title": "Vorssaint status",
            "description": "Reports Vorssaint's version and which of its features are installed.",
            "inputSchema": ["type": "object", "properties": [String: Any](), "additionalProperties": false] as [String: Any],
            "annotations": ["readOnlyHint": true, "openWorldHint": false],
        ],
    ]

    static let methodsByTool = ["list_actions": "list", "run_action": "run", "get_status": "status"]

    let serverVersion: String
    /// Sends one request to the app and returns its reply.
    let send: ([String: Any]) -> Result<[String: Any], AgentBridgeSupport.ClientFailure>
    private(set) var clientName: String?

    init(serverVersion: String,
         send: @escaping ([String: Any]) -> Result<[String: Any], AgentBridgeSupport.ClientFailure>) {
        self.serverVersion = serverVersion
        self.send = send
    }

    /// The line to write back, or nil when the message needs no answer.
    mutating func reply(toLine line: String) -> Data? {
        guard let parsed = try? JSONSerialization.jsonObject(with: Data(line.utf8)) else {
            return Self.encode(Self.error(id: NSNull(), code: -32700, message: "Parse error"))
        }
        if let batch = parsed as? [Any] {
            guard !batch.isEmpty else {
                return Self.encode(Self.error(id: NSNull(), code: -32600, message: "Invalid Request"))
            }
            let replies = batch.compactMap { reply(to: $0) }
            return replies.isEmpty ? nil : Self.encode(replies)
        }
        return reply(to: parsed).flatMap { Self.encode($0) }
    }

    mutating func reply(to message: Any) -> [String: Any]? {
        guard let message = message as? [String: Any] else {
            return Self.error(id: NSNull(), code: -32600, message: "Invalid Request")
        }
        let id = message["id"]
        guard message["jsonrpc"] as? String == "2.0", let method = message["method"] as? String else {
            // The client answering something: this server never asks.
            if message["result"] != nil || message["error"] != nil { return nil }
            return Self.error(id: id ?? NSNull(), code: -32600, message: "Invalid Request")
        }
        // A notification (initialized, cancelled) needs no answer.
        guard let id, !(id is NSNull) else { return nil }
        let params = message["params"] as? [String: Any] ?? [:]
        switch method {
        case "initialize":
            if let info = params["clientInfo"] as? [String: Any], let name = info["name"] as? String {
                clientName = String(name.prefix(80))
            }
            let requested = params["protocolVersion"] as? String
            let version = requested.flatMap { Self.protocolVersions.contains($0) ? $0 : nil }
                ?? Self.protocolVersions[0]
            return Self.result(id: id, [
                "protocolVersion": version,
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": ["name": "vorssaint", "title": "Vorssaint", "version": serverVersion],
                "instructions": Self.instructions,
            ])
        case "ping":
            return Self.result(id: id, [:])
        case "tools/list":
            return Self.result(id: id, ["tools": Self.tools])
        case "tools/call":
            return callTool(id: id, params: params)
        default:
            return Self.error(id: id, code: -32601, message: "Method not found: \(method)")
        }
    }

    private func callTool(id: Any, params: [String: Any]) -> [String: Any] {
        guard let name = params["name"] as? String, let method = Self.methodsByTool[name] else {
            return Self.error(id: id, code: -32602, message: "Unknown tool: \(params["name"] as? String ?? "")")
        }
        var request: [String: Any] = ["method": method, "params": params["arguments"] as? [String: Any] ?? [:]]
        if let clientName { request["client"] = clientName }
        switch send(request) {
        case .success(let reply):
            if reply["ok"] as? Bool == true {
                return Self.result(id: id, Self.toolResult(Self.text(reply["result"] ?? [:]), isError: false))
            }
            let message = reply["error"] as? String ?? "Vorssaint refused the request."
            return Self.result(id: id, Self.toolResult(message, isError: true))
        case .failure(let failure):
            return Self.result(id: id, Self.toolResult(Self.message(for: failure), isError: true))
        }
    }

    static func message(for failure: AgentBridgeSupport.ClientFailure) -> String {
        switch failure {
        case .notRunning:
            return "Vorssaint (Developer) is not running, or its AI connection is off. Ask the person to "
                + "open Vorssaint Settings, go to Command Bar and turn on \"Let AI apps run actions\"."
        case .noAnswer:
            return "Vorssaint did not answer in time. If it asked the person something, they did not answer."
        }
    }

    static func toolResult(_ text: String, isError: Bool) -> [String: Any] {
        ["content": [["type": "text", "text": text]], "isError": isError]
    }

    static func text(_ value: Any) -> String {
        guard JSONSerialization.isValidJSONObject(value),
              let data = try? JSONSerialization.data(withJSONObject: value,
                                                     options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        else { return "\(value)" }
        return String(decoding: data, as: UTF8.self)
    }

    static func result(id: Any, _ result: [String: Any]) -> [String: Any] {
        ["jsonrpc": "2.0", "id": id, "result": result]
    }

    static func error(id: Any, code: Int, message: String) -> [String: Any] {
        ["jsonrpc": "2.0", "id": id, "error": ["code": code, "message": message]]
    }

    static func encode(_ value: Any) -> Data? {
        guard JSONSerialization.isValidJSONObject(value),
              var data = try? JSONSerialization.data(withJSONObject: value, options: [.withoutEscapingSlashes])
        else { return nil }
        data.append(0x0A)
        return data
    }
}
