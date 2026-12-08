// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// An optional bell in the menu bar for the alert volume. A click mutes alert
/// sounds or puts the earlier level back, the bell is struck through while
/// they are muted, and its tooltip reads the level. It belongs to the mixer
/// like the slider, so it goes away while the mixer is uninstalled or its
/// switch is off.
final class AlertVolumeStatusItem: NSObject {
    static let shared = AlertVolumeStatusItem()
    private static let autosaveName = "VorssaintAlertVolume"
    private static let systemSettingsBundleID = "com.apple.systempreferences"

    private var item: NSStatusItem?
    private var levelChanges: AnyCancellable?
    private var languageChanges: AnyCancellable?
    private var settingsObserver: NSObjectProtocol?

    func syncWithPreferences() {
        let wanted = AppFeature.mixer.isAvailable
            && UserDefaults.standard.bool(forKey: DefaultsKey.alertVolumeMenuBarIcon)
        if wanted { install() } else { remove() }
    }

    private func install() {
        guard item == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = Self.autosaveName
        item.behavior = []
        self.item = item
        item.isVisible = true
        if let button = item.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp])
        }
        let service = AlertVolumeService.shared
        // The publisher hands over the new value before the property holds it.
        levelChanges = service.$percent.sink { [weak self] percent in self?.render(percent) }
        languageChanges = L10n.shared.$language.dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.render(AlertVolumeService.shared.percent) }
        }
        // System Settings changes the level without telling anyone, so it is
        // read again as the person leaves it.
        settingsObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didDeactivateApplicationNotification, object: nil, queue: .main
        ) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard app?.bundleIdentifier == Self.systemSettingsBundleID else { return }
            AlertVolumeService.shared.refresh()
        }
        service.refresh()
    }

    private func remove() {
        levelChanges = nil
        languageChanges = nil
        if let settingsObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(settingsObserver)
        }
        settingsObserver = nil
        guard let item else { return }
        self.item = nil
        NSStatusBar.system.removeStatusItem(item)
    }

    private func render(_ percent: Int?) {
        guard let button = item?.button else { return }
        let text = AlertVolumeStrings.localized(L10n.shared.language)
        let muted = percent == 0
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        let image = NSImage(systemSymbolName: AlertVolumeSupport.menuBarSymbol(muted: muted),
                            accessibilityDescription: text.title)?
            .withSymbolConfiguration(configuration)
        image?.isTemplate = true
        button.image = image
        let action = muted ? text.unmute : text.mute
        button.toolTip = percent.map { "\(text.title): \($0)%\n\(action)" } ?? action
        button.setAccessibilityLabel(action)
    }

    @objc private func clicked() {
        AlertVolumeService.shared.toggleMute()
    }
}
