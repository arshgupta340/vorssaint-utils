// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

#if VORSSAINT_DEVELOPMENT
import AppKit
import Darwin
import os.log

/// Lets AI apps list and run Command Bar rows, in the Developer build only.
///
/// An AI app starts this same executable with `--mcp`; that process speaks
/// MCP on its stdio and passes each tool call here, one request per
/// connection, over a Unix socket only this user can open. A connection is
/// answered only when it comes from this user and from this very
/// executable. The app behind it is asked about once, and a row that is hard
/// to undo asks the person every time it runs.
final class AgentBridgeService {
    static let shared = AgentBridgeService()

    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "vorssaint",
                                    category: "agent-bridge")

    private let ioQueue = DispatchQueue(label: "com.vorssaint.agent-bridge")
    private var listenSource: DispatchSourceRead?
    private var socketPath: String?
    /// One prompt at a time; a request that needs another meanwhile is refused.
    private var isPrompting = false
    /// Apps the person declined since launch. They are asked again after a
    /// relaunch, so one wrong click is never permanent.
    private var declinedClients: Set<String> = []

    private init() {}

    private var text: AgentBridgeStrings { FeatureStrings.agentBridge(L10n.shared.language) }

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: DefaultsKey.agentBridgeEnabled) }

    /// Starts or stops listening to match the switch.
    func syncWithPreference() {
        if Self.isEnabled { start() } else { stop() }
    }

    // MARK: - Listening

    private func start() {
        guard listenSource == nil else { return }
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
              let bundleID = Bundle.main.bundleIdentifier,
              let path = AgentBridgeSupport.socketPath(applicationSupport: support, bundleID: bundleID) else {
            Self.log.error("no socket path fits this home folder")
            return
        }
        let directory = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
        // A socket that answers belongs to a copy that is already running;
        // one that does not is left over from a crash and only blocks bind.
        if AgentBridgeSupport.isListening(at: path) {
            Self.log.error("another copy already answers at the bridge socket")
            return
        }
        unlink(path)
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return }
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        let bound = AgentBridgeSupport.withSocketAddress(path) { bind(fd, $0, $1) }
        guard bound == 0, chmod(path, 0o600) == 0, listen(fd, 16) == 0 else {
            Self.log.error("could not listen at the bridge socket: \(errno)")
            close(fd)
            unlink(path)
            return
        }
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: ioQueue)
        source.setEventHandler { [weak self] in self?.acceptPending(on: fd) }
        source.setCancelHandler { close(fd) }
        source.resume()
        listenSource = source
        socketPath = path
    }

    func stop() {
        guard let source = listenSource else { return }
        listenSource = nil
        source.cancel()
        if let socketPath { unlink(socketPath) }
        socketPath = nil
    }

    private func acceptPending(on listener: Int32) {
        while true {
            let client = accept(listener, nil, nil)
            if client < 0 {
                if errno == EINTR { continue }
                return
            }
            _ = fcntl(client, F_SETFD, FD_CLOEXEC)
            _ = fcntl(client, F_SETFL, fcntl(client, F_GETFL) & ~O_NONBLOCK)
            AgentBridgeSupport.disableSigPipe(on: client)
            AgentBridgeSupport.setTimeout(AgentBridgeSupport.requestTimeout, on: client)
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self else {
                    close(client)
                    return
                }
                self.serve(client)
            }
        }
    }

    private func serve(_ client: Int32) {
        guard let peer = Self.verifiedPeer(of: client) else {
            Self.send(Self.failure("Only Vorssaint's own MCP command can use this connection."), to: client)
            return
        }
        guard let line = AgentBridgeSupport.readLine(from: client),
              let request = AgentBridgeSupport.object(from: line) else {
            Self.send(Self.failure("The request could not be read."), to: client)
            return
        }
        DispatchQueue.main.async { [weak self] in
            guard let self else {
                close(client)
                return
            }
            self.handle(request, from: peer) { reply in
                DispatchQueue.global(qos: .userInitiated).async { Self.send(reply, to: client) }
            }
        }
    }

    private static func send(_ reply: [String: Any], to client: Int32) {
        AgentBridgeSupport.setTimeout(AgentBridgeSupport.requestTimeout, on: client)
        if let data = AgentBridgeSupport.line(reply) ?? AgentBridgeSupport.line(failure("The reply could not be encoded.")) {
            _ = AgentBridgeSupport.writeAll(data, to: client)
        }
        close(client)
    }

    // MARK: - Who is asking

    /// The process at the other end, when it belongs to this user and runs
    /// this same executable.
    private static func verifiedPeer(of fd: Int32) -> pid_t? {
        var credentials = xucred()
        var length = socklen_t(MemoryLayout<xucred>.size)
        guard getsockopt(fd, SOL_LOCAL, LOCAL_PEERCRED, &credentials, &length) == 0,
              credentials.cr_version == XUCRED_VERSION,
              credentials.cr_uid == getuid() else { return nil }
        var pid: pid_t = 0
        length = socklen_t(MemoryLayout<pid_t>.size)
        guard getsockopt(fd, SOL_LOCAL, LOCAL_PEERPID, &pid, &length) == 0, pid > 0,
              let path = executablePath(of: pid),
              let own = Bundle.main.executableURL?.resolvingSymlinksInPath().path,
              URL(fileURLWithPath: path).resolvingSymlinksInPath().path == own else { return nil }
        return pid
    }

    private static func executablePath(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return String(cString: buffer)
    }

    private static func parent(of pid: pid_t) -> pid_t {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return 0 }
        return pid_t(info.pbi_ppid)
    }

    private struct Client {
        /// The app's bundle id: what an approval is remembered by.
        let id: String
        let label: String
    }

    /// The app that started the MCP command: the one macOS holds
    /// responsible for it, else the nearest app among its parents. Claude
    /// for a server Claude started, Terminal for one run in Terminal.
    private func client(behind pid: pid_t, mcpName: String?) -> Client? {
        var candidates: [pid_t] = []
        let responsible = ResponsibleProcess.owner(of: pid)
        if responsible != pid { candidates.append(responsible) }
        var current = pid
        for _ in 0..<16 {
            let parent = Self.parent(of: current)
            guard parent > 1, !candidates.contains(parent) else { break }
            candidates.append(parent)
            current = parent
        }
        for candidate in candidates where candidate != getpid() {
            guard let path = Self.executablePath(of: candidate),
                  let appPath = AgentBridgeSupport.outermostAppPath(path),
                  let id = Bundle(path: appPath)?.bundleIdentifier,
                  id != Bundle.main.bundleIdentifier else { continue }
            var name = FileManager.default.displayName(atPath: appPath)
            if name.hasSuffix(".app") { name = String(name.dropLast(4)) }
            return Client(id: id, label: AgentBridgeSupport.clientLabel(appName: name, mcpName: mcpName))
        }
        return nil
    }

    private var approvedClients: [String] {
        get {
            AgentBridgeSupport.decodeClients(
                UserDefaults.standard.string(forKey: DefaultsKey.agentBridgeApprovedClients) ?? "")
        }
        set {
            UserDefaults.standard.set(AgentBridgeSupport.encodeClients(newValue),
                                      forKey: DefaultsKey.agentBridgeApprovedClients)
        }
    }

    // MARK: - Requests

    private typealias Reply = ([String: Any]) -> Void

    private func handle(_ request: [String: Any], from peer: pid_t, reply: @escaping Reply) {
        // The switch can go off between the connection and this turn.
        guard Self.isEnabled else {
            reply(Self.failure(AgentMCPServer.message(for: .notRunning)))
            return
        }
        guard let client = client(behind: peer, mcpName: request["client"] as? String) else {
            reply(Self.failure("Vorssaint could not tell which app is asking, so it did not answer."))
            return
        }
        authorize(client) { [weak self] refusal in
            guard let self else { return }
            if let refusal {
                reply(Self.failure(refusal))
                return
            }
            self.perform(request["method"] as? String ?? "",
                         params: request["params"] as? [String: Any] ?? [:],
                         client: client, reply: reply)
        }
    }

    /// nil when the app may go on, otherwise why it may not.
    private func authorize(_ client: Client, completion: @escaping (String?) -> Void) {
        if approvedClients.contains(client.id) {
            completion(nil)
            return
        }
        if declinedClients.contains(client.id) {
            completion("The person did not allow \(client.label) to use Vorssaint. They can allow it after relaunching Vorssaint.")
            return
        }
        ask(title: String(format: text.clientPromptTitleFormat, client.label),
            message: text.clientPromptMessage) { [weak self] answer in
            guard let self else { return }
            switch answer {
            case .allowed:
                self.approvedClients += [client.id]
                completion(nil)
            case .declined:
                self.declinedClients.insert(client.id)
                completion("The person did not allow \(client.label) to use Vorssaint.")
            case .timedOut:
                completion("Vorssaint asked the person whether to allow \(client.label), and they did not answer.")
            case .busy:
                completion("Vorssaint is already waiting for the person to answer another prompt. Try again once they have.")
            }
        }
    }

    private func perform(_ method: String, params: [String: Any], client: Client, reply: @escaping Reply) {
        switch method {
        case "status":
            reply(Self.success(status()))
        case "list":
            guard AppFeature.commandBar.isAvailable else {
                reply(Self.failure(Self.commandBarMissing))
                return
            }
            reply(list(params))
        case "run":
            guard AppFeature.commandBar.isAvailable else {
                reply(Self.failure(Self.commandBarMissing))
                return
            }
            run(params, client: client, reply: reply)
        default:
            reply(Self.failure("Unknown request \"\(method)\"."))
        }
    }

    private static let commandBarMissing =
        "The Command Bar is not installed in Vorssaint, and its actions are what these tools run. "
        + "The person can add it back in Vorssaint Settings."

    private func status() -> [String: Any] {
        var status: [String: Any] = [
            "app": Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Vorssaint",
            "version": AppInfo.version,
            "installedFeatures": AppFeature.allCases.filter(\.isAvailable).map(\.rawValue),
        ]
        if let build = AppInfo.buildCommit { status["build"] = build }
        return status
    }

    private static func exposure(of entry: CommandBarEntry) -> AgentBridgeSupport.Exposure {
        AgentBridgeSupport.exposure(rowID: entry.stableKey, confirms: entry.confirmationPrompt != nil,
                                    keepsBarOpen: entry.keepsBarOpen, takesArgument: entry.takesArgument,
                                    uninstalls: entry.uninstallAppURL != nil)
    }

    private func list(_ params: [String: Any]) -> [String: Any] {
        let query = (params["query"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let kinds = AgentBridgeSupport.kinds(named: params["kind"] as? String, hasQuery: !query.isEmpty) else {
            return Self.failure("kind must be one of actions, apps, runningApps, macSettings, settingsPages or all.")
        }
        let (rows, loading) = CommandBarService.shared.agentRows()
        var seen = Set<String>()
        let matches = rows.reversed().filter { entry in
            // The last row with a key is the one a run finds, as for shortcuts.
            seen.insert(entry.stableKey).inserted
                && kinds.contains(AgentBridgeSupport.Kind(rowID: entry.stableKey))
                && Self.exposure(of: entry) != .hidden
                && AgentBridgeSupport.matches(query, in: [entry.title, entry.englishTitle ?? "", entry.keywords,
                                                          entry.subtitle, entry.stableKey])
        }.reversed()
        var result: [String: Any] = [
            "actions": matches.prefix(AgentBridgeSupport.listLimit).map { Self.describe($0) },
            "count": matches.count,
        ]
        var notes: [String] = []
        if matches.count > AgentBridgeSupport.listLimit {
            notes.append("Only the first \(AgentBridgeSupport.listLimit) are listed; a query narrows the rest.")
        }
        if loading, !kinds.isDisjoint(with: [.apps, .macSettings]) {
            notes.append("Vorssaint is still loading apps and Settings panes; list again in a moment for the rest.")
        }
        if query.isEmpty, params["kind"] == nil {
            notes.append("Apps to open, running apps to quit, System Settings panes and Vorssaint's Settings pages are listed with kind, or found with query.")
        }
        if !notes.isEmpty { result["note"] = notes.joined(separator: " ") }
        return Self.success(result)
    }

    private static func describe(_ entry: CommandBarEntry) -> [String: Any] {
        var row: [String: Any] = [
            "id": entry.stableKey,
            "name": entry.title,
            "kind": AgentBridgeSupport.Kind(rowID: entry.stableKey).rawValue,
        ]
        if let english = entry.englishTitle, english != entry.title { row["englishName"] = english }
        if !entry.subtitle.isEmpty { row["area"] = entry.subtitle }
        if entry.isActive { row["on"] = true }
        if let value = entry.answerValue { row["value"] = value }
        if let range = entry.numericRange {
            row["number"] = ["min": range.lowerBound, "max": range.upperBound, "required": !entry.numericIsOptional]
        }
        if exposure(of: entry) == .asksFirst { row["asksFirst"] = true }
        switch entry.trouble {
        case .needsSetup(let feature, _): row["needsSetup"] = "\(feature) is switched off in Vorssaint Settings."
        case .needsPermission: row["needsPermission"] = true
        case .warning(let warning): row["warning"] = warning
        case nil: break
        }
        return row
    }

    private func run(_ params: [String: Any], client: Client, reply: @escaping Reply) {
        guard let id = params["id"] as? String, !id.isEmpty else {
            reply(Self.failure("Give the id of an action from list_actions."))
            return
        }
        let (rows, loading) = CommandBarService.shared.agentRows()
        guard let entry = rows.last(where: { $0.stableKey == id }) else {
            reply(Self.failure(loading
                ? "No action has the id \"\(id)\" yet. Vorssaint is still loading apps; try again in a moment."
                : "No action has the id \"\(id)\". Call list_actions for the current ids."))
            return
        }
        let exposure = Self.exposure(of: entry)
        guard exposure != .hidden else {
            reply(Self.failure("Vorssaint does not let AI apps run \"\(entry.title)\"."))
            return
        }
        if case .needsSetup(let feature, _) = entry.trouble {
            reply(Self.failure("\"\(entry.title)\" needs \(feature), which is switched off. The person can turn it on in Vorssaint Settings."))
            return
        }
        let value: Int?
        switch AgentBridgeSupport.number(AgentBridgeSupport.argument(params["number"]),
                                         range: entry.numericRange, optional: entry.numericIsOptional) {
        case .none:
            value = nil
        case .value(let number):
            value = number
        case .missing(let range):
            reply(Self.failure("\"\(entry.title)\" needs a number from \(range.lowerBound) to \(range.upperBound)."))
            return
        case .notTaken:
            reply(Self.failure("\"\(entry.title)\" does not take a number."))
            return
        case .invalid:
            reply(Self.failure("number must be a whole number."))
            return
        }
        let go = {
            CommandBarService.shared.runAgentRow(entry, value: value)
            // Read the row back once what it started has had a moment to
            // land, so the reply says what is true now (Wi-Fi off, dark on).
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                var result: [String: Any] = ["ran": entry.title]
                if let now = CommandBarService.shared.agentRows().rows.last(where: { $0.stableKey == id }) {
                    result["now"] = Self.describe(now)
                }
                reply(Self.success(result))
            }
        }
        guard exposure == .asksFirst else {
            go()
            return
        }
        ask(title: String(format: text.actionPromptTitleFormat, client.label, entry.title),
            message: entry.confirmationPrompt ?? text.actionPromptMessage) { answer in
            switch answer {
            case .allowed:
                go()
            case .declined:
                reply(Self.failure("The person declined \"\(entry.title)\". Do not try it again unless they ask."))
            case .timedOut:
                reply(Self.failure("Vorssaint asked the person about \"\(entry.title)\", and they did not answer, so it did not run."))
            case .busy:
                reply(Self.failure("Vorssaint is already waiting for the person to answer another prompt. Try again once they have."))
            }
        }
    }

    // MARK: - Asking the person

    private enum Answer {
        case allowed, declined, timedOut, busy
    }

    /// A modal alert in front of everything, given up after a while so a
    /// late click can never run something the AI app was told did not run.
    private func ask(title: String, message: String, completion: @escaping (Answer) -> Void) {
        guard !isPrompting else {
            completion(.busy)
            return
        }
        isPrompting = true
        // Its own turn: the alert's modal loop must not hold up the reply
        // to whichever request is being answered right now.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = title
            alert.informativeText = message
            alert.addButton(withTitle: self.text.allowButton)
            alert.addButton(withTitle: self.text.denyButton)
            let deadline = Timer(timeInterval: AgentBridgeSupport.approvalTimeout, repeats: false) { _ in
                MainActor.assumeIsolated { NSApp.abortModal() }
            }
            RunLoop.main.add(deadline, forMode: .modalPanel)
            let response = NotchIslandAlert.run(alert, above: nil)
            deadline.invalidate()
            self.isPrompting = false
            switch response {
            case .alertFirstButtonReturn: completion(.allowed)
            case .abort: completion(.timedOut)
            default: completion(.declined)
            }
        }
    }

    private static func success(_ result: [String: Any]) -> [String: Any] {
        ["ok": true, "result": result]
    }

    private static func failure(_ message: String) -> [String: Any] {
        ["ok": false, "error": message]
    }
}

/// `--mcp`: the MCP server an AI app runs. It never starts the app; it only
/// forwards tool calls to the copy that is already running.
enum AgentMCPCommand {
    static func runAndExit() -> Never {
        signal(SIGPIPE, SIG_IGN)
        let socketPath = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            .flatMap { support in
                Bundle.main.bundleIdentifier.flatMap {
                    AgentBridgeSupport.socketPath(applicationSupport: support, bundleID: $0)
                }
            }
        var server = AgentMCPServer(serverVersion: AppInfo.version) { request in
            guard let socketPath else { return .failure(.notRunning) }
            return AgentBridgeSupport.request(request, socketPath: socketPath)
        }
        while let line = readLine() {
            guard !line.allSatisfy(\.isWhitespace), let reply = server.reply(toLine: line) else { continue }
            do {
                try FileHandle.standardOutput.write(contentsOf: reply)
            } catch {
                exit(0)
            }
        }
        exit(0)
    }
}
#endif
