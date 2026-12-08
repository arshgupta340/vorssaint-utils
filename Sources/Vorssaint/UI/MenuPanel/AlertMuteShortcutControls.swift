// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The opt-in menu bar bell and shortcut that mute alert sounds, among the
/// mixer's options in the panel, the island and Settings.
struct AlertMuteShortcutControls: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var alertVolume = AlertVolumeService.shared
    @AppStorage(DefaultsKey.alertMuteShortcutEnabled)
    private var enabled = false
    @AppStorage(DefaultsKey.alertVolumeMenuBarIcon)
    private var menuBarIcon = false

    var body: some View {
        let text = AlertVolumeStrings.localized(l10n.language)
        VStack(alignment: .leading, spacing: 3) {
            Toggle(text.menuBarToggle, isOn: $menuBarIcon)
                .toggleStyle(.checkbox)
                .font(.system(size: 11.5, weight: .medium))
                .onChange(of: menuBarIcon) { _, _ in AlertVolumeStatusItem.shared.syncWithPreferences() }

            Text(text.menuBarCaption)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 4)

            Toggle(text.shortcutToggle, isOn: $enabled)
                .toggleStyle(.checkbox)
                .font(.system(size: 11.5, weight: .medium))
                .onChange(of: enabled) { _, _ in alertVolume.syncWithPreferences() }

            Text(text.shortcutCaption)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if enabled {
                ShortcutPreferenceRow(role: .alertMute, isEnabled: enabled) {
                    alertVolume.syncWithPreferences()
                }
                if alertVolume.shortcutRegistrationFailed {
                    Label(l10n.s.shortcutUnavailable, systemImage: "keyboard.badge.ellipsis")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
