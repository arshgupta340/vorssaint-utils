// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

enum NotchAgentStatusColor {
    /// A session waiting on the person, wherever it shows.
    static let amber = Color(red: 1.0, green: 0.70, blue: 0.14)
    static let amberText = Color(red: 1.0, green: 0.81, blue: 0.48)
    static let onAmber = Color(red: 0.10, green: 0.07, blue: 0.0)
    static let done = Color(red: 0.20, green: 0.84, blue: 0.29)
    static let doneText = Color(red: 0.36, green: 0.89, blue: 0.45)
    static let muted = Color(red: 0.56, green: 0.56, blue: 0.58)

    static func tint(_ app: AgentStatusApp) -> Color {
        app.provider?.tint ?? Color(red: 0.78, green: 0.78, blue: 0.80)
    }
}

/// The AI page as a list: each agent app with what it is doing, and Claude
/// Code's sessions beneath Claude, waiting ones first.
struct NotchAgentStatusView: View {
    let size: CGSize
    @ObservedObject private var usage = AgentUsageService.shared
    @ObservedObject private var status = AgentStatusService.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview
    @AppStorage(DefaultsKey.notchAgentsLimitDisplay) private var display = NotchAgentLimitDisplay.remaining.rawValue
    @AppStorage(DefaultsKey.notchAgentsLimitFocus) private var focus = NotchAgentLimitFocus.mostUsed.rawValue
    @AppStorage(DefaultsKey.notchAgentsClaude) private var claude = true
    @AppStorage(DefaultsKey.notchAgentsCodex) private var codex = true
    @AppStorage(DefaultsKey.notchAgentsOpenCode) private var opencode = true
    @AppStorage(DefaultsKey.notchAgentsAntigravity) private var antigravity = true

    private var text: NotchAgentStrings { FeatureStrings.notchAgents(l10n.language) }
    private var strings: NotchAgentStatusStrings { FeatureStrings.notchAgentStatus(l10n.language) }
    private var locale: Locale { l10n.language.formattingLocale() }

    private var runs: [AgentRun] { AgentStatusSupport.runs(book: status.book, live: usage.snapshot.live) }

    private var groups: [[NotchAgentStatusRow]] {
        // Read here so a change in Settings redraws the page.
        _ = (claude, codex, opencode, antigravity)
        return NotchAgentStatusLayout.groups(apps: AgentStatusApp.shown(), runs: runs, live: usage.snapshot.live)
    }

    var body: some View {
        let groups = groups
        let waiting = NotchAgentStatusLayout.waitingCount(runs)
        // Working clocks tick on their own; the rest reads the time twice a minute.
        TimelineView(.periodic(from: .now, by: 30)) { context in
            if NotchAgentStatusLayout.contentHeight(groups) > size.height + 0.5 {
                ScrollView { list(groups, now: context.date) }
                    .scrollIndicators(.automatic)
            } else {
                list(groups, now: context.date)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .notchBand(trailing: {
            if waiting > 0 {
                HStack(spacing: 6) {
                    Text(strings.waiting(AgentFormat.count(waiting, locale: locale)))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Circle().fill(NotchAgentStatusColor.amber).frame(width: 6, height: 6)
                }
                .accessibilityElement(children: .combine)
            }
        })
        .environment(\.locale, locale)
        .onAppear { usage.pageDidAppear(preview: preview) }
        .onDisappear {
            guard !preview else { return }
            usage.pageDidDisappear()
        }
    }

    private func list(_ groups: [[NotchAgentStatusRow]], now: Date) -> some View {
        VStack(alignment: .leading, spacing: NotchAgentStatusLayout.groupSpacing) {
            ForEach(groups, id: \.first?.id) { group in
                VStack(alignment: .leading, spacing: NotchAgentStatusLayout.rowSpacing) {
                    ForEach(group) { row in
                        self.row(row, now: now).frame(height: row.height)
                    }
                }
            }
        }
        .padding(.top, NotchAgentStatusLayout.topInset)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private func row(_ row: NotchAgentStatusRow, now: Date) -> some View {
        switch row {
        case .app(let app): appRow(app, now: now)
        case .run(let run): runRow(run, now: now)
        case .turn(let turn): turnRow(turn)
        case .more(_, let count):
            Text(strings.more(AgentFormat.count(count, locale: locale)))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.leading, 34)
        }
    }

    // MARK: Apps

    private func appRow(_ app: AgentStatusApp, now: Date) -> some View {
        Button { status.open(app) } label: {
            HStack(spacing: 10) {
                NotchAgentAppIcon(app: app, installed: status.installedApps.contains(app))
                Text(app.displayName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .layoutPriority(1)
                Text(summary(app, now: now))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                appTrailing(app, now: now)
            }
            .padding(.trailing, 8)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func summary(_ app: AgentStatusApp, now: Date) -> String {
        let last = app.provider.flatMap { usage.snapshot.lastActivity[$0] }
        let words: String
        switch NotchAgentAppSummary.of(app, running: status.runningApps.contains(app),
                                       installed: status.installedApps.contains(app), lastActivity: last) {
        case .open: return strings.appOpen
        case .lastRun(let date): words = strings.lastRun(AgentFormat.lastDay(date, locale: locale, now: now))
        case .noSessions: words = strings.noSessions
        case .installed: return strings.installed
        case .notInstalled: return strings.notInstalled
        }
        // ChatGPT's row reads Codex's logs, and says so.
        return app == .chatgpt ? "Codex · " + words : words
    }

    @ViewBuilder private func appTrailing(_ app: AgentStatusApp, now: Date) -> some View {
        let shownAs = NotchAgentLimitDisplay(rawValue: display) ?? .remaining
        if let provider = app.provider,
           let window = NotchAgentSupport.focusedLimit(usage.snapshot.limits[provider],
                                                       focus: NotchAgentLimitFocus(rawValue: focus) ?? .mostUsed, now: now) {
            HStack(spacing: 6) {
                NotchAgentRing(value: shownAs == .used ? window.usedFraction : window.remainingFraction,
                               tint: agentLimitTint(provider, usedFraction: window.usedFraction), lineWidth: 2)
                    .frame(width: 12, height: 12)
                Text(NotchAgentSupport.limitShare(window, display: shownAs, text: text))
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("· " + windowName(window))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
        } else if !status.runningApps.contains(app) {
            Text(strings.notRunning)
                .font(.system(size: 11))
                .foregroundStyle(NotchAgentStatusColor.muted)
                .lineLimit(1)
        }
    }

    private func windowName(_ window: AgentLimitWindow) -> String {
        switch window.kind {
        case .session: return text.session.lowercased(with: locale)
        case .weekly: return text.weekly.lowercased(with: locale)
        case .other: return window.minutes.map { AgentFormat.duration(TimeInterval($0) * 60, locale: locale, units: 1) }
            ?? text.readoutLimit.lowercased(with: locale)
        }
    }

    // MARK: Sessions

    private func runRow(_ run: AgentRun, now: Date) -> some View {
        Button { status.open(host: run.host) } label: {
            HStack(spacing: 10) {
                runMark(run)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(run.name.isEmpty ? strings.untitled : run.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .layoutPriority(1)
                        let place = [run.place, run.isOver ? run.duration.map { AgentFormat.duration($0, locale: locale) } ?? "" : ""]
                            .filter { !$0.isEmpty }.joined(separator: " · ")
                        if !place.isEmpty {
                            Text(place).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    if let attention = run.attention {
                        Text([strings.attention(attention, tool: run.tool),
                              AgentFormat.duration(max(60, now.timeIntervalSince(run.since)), locale: locale, units: 1)]
                                .joined(separator: " · "))
                            .font(.system(size: 11))
                            .foregroundStyle(NotchAgentStatusColor.amberText)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                runChip(run, now: now)
            }
            .padding(.trailing, 8)
            .frame(maxHeight: .infinity)
            .background {
                if run.needsYou {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(NotchAgentStatusColor.amber.opacity(0.09))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private func runMark(_ run: AgentRun) -> some View {
        switch run.state {
        case .working:
            Circle().fill(AgentProvider.claude.tint).frame(width: 6, height: 6)
                .background(Circle().fill(AgentProvider.claude.tint.opacity(0.22)).frame(width: 12, height: 12))
        case .needsYou:
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(NotchAgentStatusColor.amber)
        case .finished:
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(NotchAgentStatusColor.done)
        case .failed:
            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.orange)
        }
    }

    @ViewBuilder private func runChip(_ run: AgentRun, now: Date) -> some View {
        switch run.state {
        case .working:
            workingChip(since: run.started ?? run.since, tint: AgentProvider.claude.tint)
        case .needsYou:
            Text(strings.needsYouChip)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(NotchAgentStatusColor.onAmber)
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background(Capsule().fill(NotchAgentStatusColor.amber))
                .lineLimit(1)
        case .finished:
            chip(strings.done(AgentFormat.ago(run.since, now: now, locale: locale)),
                 text: NotchAgentStatusColor.doneText, fill: NotchAgentStatusColor.done.opacity(0.13))
        case .failed:
            chip(strings.stoppedChip, text: .orange, fill: Color.orange.opacity(0.14))
        }
    }

    private func turnRow(_ turn: AgentLiveSession) -> some View {
        HStack(spacing: 10) {
            Circle().fill(turn.provider.tint).frame(width: 6, height: 6)
                .background(Circle().fill(turn.provider.tint.opacity(0.22)).frame(width: 12, height: 12))
                .frame(width: 24)
            Text(turn.project.isEmpty ? turn.provider.displayName : turn.project)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 8)
            workingChip(since: turn.started, tint: turn.provider.tint)
        }
        .padding(.trailing, 8)
        .accessibilityElement(children: .combine)
    }

    private func workingChip(since start: Date, tint: Color) -> some View {
        HStack(spacing: 6) {
            Text(strings.working).font(.system(size: 11, weight: .medium))
            // A stopwatch the system advances, without redrawing the page.
            Text(timerInterval: start...Date.distantFuture, countsDown: false)
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(Color(nsColor: NSColor(tint).blended(withFraction: 0.25, of: .white) ?? NSColor(tint)))
        .padding(.horizontal, 8)
        .frame(height: 20)
        .background(Capsule().fill(tint.opacity(0.14)))
        .lineLimit(1)
        .fixedSize()
    }

    private func chip(_ title: String, text: Color, fill: Color) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(text)
            .padding(.horizontal, 8)
            .frame(height: 20)
            .background(Capsule().fill(fill))
            .lineLimit(1)
            .fixedSize()
    }
}

/// An app's mark in its tinted tile: the agent's own where the island has
/// one, otherwise the installed app's icon.
struct NotchAgentAppIcon: View {
    let app: AgentStatusApp
    let installed: Bool
    var side: CGFloat = 24

    var body: some View {
        Group {
            if let provider = app.provider {
                NotchAgentMark(provider: provider, size: 13)
            } else if installed, let icon = Self.icon(for: app) {
                Image(nsImage: icon).resizable().interpolation(.high).scaledToFit().frame(width: 18, height: 18)
            } else {
                Image(systemName: "app.dashed").font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NotchAgentStatusColor.tint(app))
            }
        }
        .frame(width: side, height: side)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(app.provider == nil ? Color.white.opacity(0.08) : NotchAgentStatusColor.tint(app).opacity(0.16)))
        .accessibilityHidden(true)
    }

    private static var icons: [AgentStatusApp: NSImage] = [:]

    private static func icon(for app: AgentStatusApp) -> NSImage? {
        if let icon = icons[app] { return icon }
        guard let url = app.bundleIdentifiers.lazy.compactMap({
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)
        }).first else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icons[app] = icon
        return icon
    }
}

// MARK: Alert

/// A Claude Code session waiting on the person, as a banner dropped from the
/// island: a pulsing amber mark, what waits and why, and a way to it.
struct NotchAgentAlertView: View {
    let notice: NotchNotice
    let alert: NotchAgentAlert
    @ObservedObject var service: NotchService
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    private var strings: NotchAgentStatusStrings { FeatureStrings.notchAgentStatus(l10n.language) }

    var body: some View {
        HStack(spacing: 14) {
            mark
            VStack(alignment: .leading, spacing: 3) {
                Text(notice.title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if !notice.detail.isEmpty {
                    Text(notice.detail)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text(strings.attention(alert.run.attention ?? .input, tool: alert.run.tool))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(NotchAgentStatusColor.amberText)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { service.activateNotice(notice) }
            Button { service.openAgentAlert(notice) } label: {
                Text(strings.open)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(NotchAgentStatusColor.onAmber)
                    .padding(.horizontal, 16)
                    .frame(height: 30)
                    .background(Capsule().fill(NotchAgentStatusColor.amber))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint(AgentStatusApp.claude.displayName)
        }
        .frame(height: NotchAgentAlertLayout.contentHeight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(notice.accessibilityText)
        .accessibilityAction(named: strings.dismiss) { service.dismissAgentAlert(notice) }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.9).repeatCount(NotchAgentAlertLayout.pulses, autoreverses: false)) {
                pulsing = true
            }
        }
    }

    private var mark: some View {
        ZStack {
            Circle()
                .stroke(NotchAgentStatusColor.amber.opacity(0.35), lineWidth: 2)
                .frame(width: 54, height: 54)
            // The ring that pulses outward as the banner arrives.
            Circle()
                .stroke(NotchAgentStatusColor.amber, lineWidth: 2)
                .frame(width: 54, height: 54)
                .scaleEffect(pulsing ? 1.3 : 1)
                .opacity(pulsing ? 0 : (reduceMotion ? 0 : 0.8))
            Circle()
                .fill(NotchAgentStatusColor.amber)
                .frame(width: 40, height: 40)
                .shadow(color: NotchAgentStatusColor.amber.opacity(0.7), radius: 9)
            Image(systemName: "exclamationmark")
                .font(.system(size: 19, weight: .heavy))
                .foregroundStyle(NotchAgentStatusColor.onAmber)
        }
        .frame(width: 54, height: 54)
        .accessibilityHidden(true)
    }
}

/// The amber edge and inner glow the island wears while the banner shows,
/// fading in below the menu bar, where the island meets the screen's edge.
struct NotchAgentAlertOutline: View {
    let shape: NotchShape
    let fade: CGFloat

    var body: some View {
        ZStack {
            shape.stroke(NotchAgentStatusColor.amber.opacity(0.55), lineWidth: 10)
                .blur(radius: 9)
                .clipShape(shape)
            shape.stroke(NotchAgentStatusColor.amber, lineWidth: 1.5)
        }
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .white], startPoint: .top, endPoint: .bottom).frame(height: fade)
                Color.white
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
