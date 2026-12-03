// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// How each agent stands for the AI page and its alerts: which agent apps
/// are open, and what Claude Code's hooks said about each session. Hooks
/// reach the app through `AgentHookRelay`; everything stays in memory, and
/// nothing is read from Claude Code but the names in its own settings file
/// that say whether the hooks are set up.
final class AgentStatusService: ObservableObject {
    static let shared = AgentStatusService()

    @Published private(set) var book = AgentStatusBook()
    @Published private(set) var runningApps: Set<AgentStatusApp> = []
    @Published private(set) var installedApps: Set<AgentStatusApp> = []
    /// The hook events Claude Code's settings send to this app.
    @Published private(set) var installedHooks: Set<String> = []
    /// When a hook last arrived; nil when none has since the app opened.
    @Published private(set) var lastHook: Date?
    let changes = PassthroughSubject<AgentStatusBook.Change, Never>()

    private var hookObserver: NSObjectProtocol?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var liveSubscription: AnyCancellable?
    private var timer: Timer?
    private var liveSessions: Set<String> = []
    private var settingsModified: Date?

    private init() {}

    var executablePath: String { Bundle.main.executablePath ?? "" }

    /// Claude's own finished-turn notice comes from its hooks once they work,
    /// so the transcript's later one would repeat it.
    var hooksReport: Bool { lastHook != nil || installedHooks.contains("Stop") }
    var hooksComplete: Bool { installedHooks.count == AgentStatusSupport.hookEvents.count }

    func syncWithPreferences() {
        guard NotchAgentSupport.isEnabled() else { stop(); return }
        start()
        if !NotchAgentSupport.providers().contains(.claude), !book.isEmpty { book = AgentStatusBook() }
    }

    private func start() {
        guard hookObserver == nil else { return }
        hookObserver = DistributedNotificationCenter.default().addObserver(
            forName: AgentHookRelay.notificationName(), object: nil, queue: .main) { [weak self] note in
                self?.receive(note.userInfo)
            }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                guard AgentStatusApp.app(bundleIdentifier: app?.bundleIdentifier ?? "") != nil else { return }
                self?.refreshApps()
            })
        }
        refreshApps()
        refreshHooks(force: true)
        liveSubscription = AgentUsageService.shared.$snapshot.map(\.live).removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.observe($0) }
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in self?.tick() }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        if let hookObserver { DistributedNotificationCenter.default().removeObserver(hookObserver) }
        hookObserver = nil
        workspaceObservers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        workspaceObservers.removeAll()
        liveSubscription = nil
        timer?.invalidate()
        timer = nil
        liveSessions = []
        settingsModified = nil
        if !book.isEmpty { book = AgentStatusBook() }
        lastHook = nil
    }

    private func receive(_ userInfo: [AnyHashable: Any]?) {
        guard NotchAgentSupport.providers().contains(.claude), let message = AgentHookMessage(userInfo: userInfo) else { return }
        lastHook = Date()
        var next = book
        let change = next.apply(message, at: Date())
        if next != book { book = next }
        if let change { changes.send(change) }
    }

    /// A transcript that moves on after a wait began means it was answered.
    private func observe(_ live: [AgentLiveSession]) {
        var next = book
        var sessions = Set<String>()
        for session in live where session.provider == .claude {
            let id = AgentStatusSupport.sessionID(transcript: session.id)
            sessions.insert(id)
            next.observeActivity(session: id, at: session.lastActivity)
            next.touch(session: id, at: session.lastActivity)
        }
        liveSessions = sessions
        if next != book { book = next }
    }

    private func tick() {
        var next = book
        if next.prune(now: Date(), live: liveSessions) { book = next }
        refreshHooks()
    }

    private func refreshApps() {
        let running = Set(NSWorkspace.shared.runningApplications.compactMap {
            AgentStatusApp.app(bundleIdentifier: $0.bundleIdentifier ?? "")
        })
        if running != runningApps { runningApps = running }
        let installed = Set(AgentStatusApp.allCases.filter { app in
            app.bundleIdentifiers.contains { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
        })
        if installed != installedApps { installedApps = installed }
    }

    /// Reads Claude Code's settings again when they changed, to say in
    /// Settings whether the hooks are there.
    func refreshHooks(force: Bool = false) {
        let url = AgentStatusSupport.claudeSettings
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        guard force || modified != settingsModified else { return }
        settingsModified = modified
        let hooks = AgentStatusSupport.installedHooks(settings: try? Data(contentsOf: url), executable: executablePath)
        if hooks != installedHooks { installedHooks = hooks }
    }

    // MARK: Apps

    /// Whether the app a session runs in is the one in front.
    func isFrontmost(host: String) -> Bool {
        !host.isEmpty && NSWorkspace.shared.frontmostApplication?.bundleIdentifier == host
    }

    /// Brings forward the app a session runs in, or Claude when that is unknown.
    func open(host: String) {
        let identifiers = host.isEmpty ? AgentStatusApp.claude.bundleIdentifiers : [host]
        open(bundleIdentifiers: identifiers)
    }

    func open(_ app: AgentStatusApp) {
        open(bundleIdentifiers: app.bundleIdentifiers)
    }

    private func open(bundleIdentifiers: [String]) {
        // A running copy first, so the one in use comes forward.
        let running = bundleIdentifiers.lazy.compactMap {
            NSRunningApplication.runningApplications(withBundleIdentifier: $0).first?.bundleURL
        }.first
        guard let url = running ?? bundleIdentifiers.lazy.compactMap({
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)
        }).first else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    }
}
