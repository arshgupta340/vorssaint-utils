// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

#if VORSSAINT_DEVELOPMENT
import AppKit
import SwiftUI

/// The AI apps switch at the end of the Command Bar page: whether AI apps
/// may run the bar's rows, how to connect one, and which ones were allowed.
struct AgentBridgeSettingsSection: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.agentBridgeEnabled) private var enabled = false
    @AppStorage(DefaultsKey.agentBridgeApprovedClients) private var approvedRaw = ""

    private var text: AgentBridgeStrings { FeatureStrings.agentBridge(l10n.language) }
    private var bar: CommandBarFeatureStrings { FeatureStrings.commandBar(l10n.language) }

    private var enabledBinding: Binding<Bool> {
        Binding(get: { enabled }, set: { wanted in
            enabled = wanted
            AgentBridgeService.shared.syncWithPreference()
        })
    }

    private var approved: [(id: String, name: String)] {
        AgentBridgeSupport.decodeClients(approvedRaw).map { id in
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return (id, id) }
            var name = FileManager.default.displayName(atPath: url.path)
            if name.hasSuffix(".app") { name = String(name.dropLast(4)) }
            return (id, name)
        }
    }

    var body: some View {
        Section {
            Toggle(text.toggle, isOn: enabledBinding)
            Text(text.caption)
                .font(.caption)
                .foregroundStyle(.secondary)
            if enabled {
                HStack(alignment: .firstTextBaseline) {
                    Text(text.setupCaption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(text.copySetupButton) { copySetup() }
                }
            }
        } header: {
            Text(text.sectionTitle)
        }
        if enabled {
            Section {
                if approved.isEmpty {
                    Text(text.allowedAppsEmpty)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach(approved, id: \.id) { app in
                    HStack {
                        Text(app.name)
                            .font(.system(size: 12))
                            .lineLimit(1)
                        Spacer()
                        Button(bar.removeButton) { remove(app.id) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                    }
                }
            } header: {
                Text(text.allowedAppsTitle)
            }
        }
    }

    private func copySetup() {
        guard let path = Bundle.main.executableURL?.path else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(AgentBridgeSupport.setupJSON(executablePath: path), forType: .string)
    }

    private func remove(_ id: String) {
        approvedRaw = AgentBridgeSupport.encodeClients(AgentBridgeSupport.decodeClients(approvedRaw).filter { $0 != id })
    }
}
#endif
