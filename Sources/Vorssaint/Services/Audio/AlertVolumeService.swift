// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Foundation

/// Reads and sets the macOS alert volume, the level notification banners and
/// alert beeps play at, and mutes it with a toggle that puts the earlier level
/// back. It belongs to the mixer: the slider sits beside the system volume,
/// and the shortcut follows the mixer's availability. No permission is used:
/// `set volume` is a Standard Additions command this app runs on itself.
///
/// The level is macOS's own setting and is never stored here; only the level
/// to put back after a mute is. AppleScript runs on one serial queue, never on
/// the main thread, and a change made here always wins over a reading that
/// started before it.
final class AlertVolumeService: ObservableObject {
    static let shared = AlertVolumeService()

    /// The current level, 0...100. Nil until the first reading lands, or when
    /// macOS gave no answer.
    @Published private(set) var percent: Int?
    @Published private(set) var shortcutRegistrationFailed = false

    var isMuted: Bool { percent == 0 }

    private let queue = DispatchQueue(label: "com.vorssaint.utils.alertvolume", qos: .userInitiated)
    private let hotkey = QuickToolHotkey(id: 90)
    /// Bumped on the main thread by every change made here.
    private var changeGeneration = 0
    /// The latest level a drag asked for. A drag sends many; the queue writes
    /// only the newest one still waiting.
    private let pendingLock = NSLock()
    private var pendingTarget: Int?
    private var settleWork: DispatchWorkItem?

    private init() {
        hotkey.onPress = { [weak self] in self?.toggleMute(announce: true) }
    }

    // MARK: - Lifecycle

    func syncWithPreferences() {
        let enabled = AppFeature.mixer.isAvailable
            && UserDefaults.standard.bool(forKey: DefaultsKey.alertMuteShortcutEnabled)
        let shortcut = GlobalShortcut.saved(for: DefaultsKey.alertMuteShortcut,
                                            fallback: .alertMuteDefault)
        shortcutRegistrationFailed = !hotkey.sync(enabled: enabled, shortcut: shortcut,
                                                  storageKey: DefaultsKey.alertMuteShortcut)
    }

    // MARK: - Level

    /// Reads the level again. System Settings and other apps can change it at
    /// any time without telling anyone, so every surface asks when it appears.
    func refresh() {
        let generation = changeGeneration
        queue.async { [weak self] in
            let value = Self.read()
            DispatchQueue.main.async {
                guard let self, generation == self.changeGeneration else { return }
                self.publish(value)
            }
        }
    }

    /// Sets the level, 0...100, for the slider, the typed percent and the
    /// Command Bar. Only an audible level that holds is kept for an unmute.
    func setPercent(_ value: Int, announce: Bool = false) {
        let target = AlertVolumeSupport.clamped(value)
        changeGeneration += 1
        percent = target
        pendingLock.withLock { pendingTarget = target }
        queue.async { [weak self] in
            self?.writePendingTarget(announce: announce)
        }
        scheduleRemember(target)
    }

    /// Mutes, or puts back the level from before the mute. It starts from the
    /// live level, since macOS may have changed it since the last reading.
    func toggleMute(announce: Bool = false) {
        changeGeneration += 1
        let generation = changeGeneration
        settleWork?.cancel()
        queue.async { [weak self] in
            guard let current = Self.read() else {
                DispatchQueue.main.async { self?.reportFailure() }
                return
            }
            let step = AlertVolumeSupport.toggle(current: current, remembered: Self.rememberedPercent)
            if let remember = step.remember { Self.rememberedPercent = remember }
            let written = Self.write(step.target)
            DispatchQueue.main.async {
                guard let self else { return }
                guard written else {
                    self.reportFailure()
                    return
                }
                if generation == self.changeGeneration { self.percent = step.target }
                if announce { Self.announce(muted: step.target == 0) }
            }
        }
    }

    // MARK: - Queue work

    private func writePendingTarget(announce: Bool) {
        let target: Int? = pendingLock.withLock {
            defer { pendingTarget = nil }
            return pendingTarget
        }
        guard let target else { return }
        let written = Self.write(target)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard written else {
                self.reportFailure()
                return
            }
            if announce { Self.announceLevel(target) }
        }
    }

    private static func read() -> Int? {
        let result = AppleScriptRunner.run(AlertVolumeSupport.readScript)
        return result.ok ? AlertVolumeSupport.parsePercent(result.output) : nil
    }

    private static func write(_ percent: Int) -> Bool {
        AppleScriptRunner.run(AlertVolumeSupport.setScript(percent: percent)).ok
    }

    // MARK: - State

    private func publish(_ value: Int?) {
        percent = value
        if let value, value > 0 { Self.rememberedPercent = value }
    }

    /// A level becomes the one to put back once it has held for a moment, so
    /// the steps of a drag down to zero are never kept.
    private func scheduleRemember(_ target: Int) {
        settleWork?.cancel()
        settleWork = nil
        guard target > 0 else { return }
        let work = DispatchWorkItem { Self.rememberedPercent = target }
        settleWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + AlertVolumeSupport.settleDelay, execute: work)
    }

    private static var rememberedPercent: Int? {
        get {
            AlertVolumeSupport.restorePercent(
                UserDefaults.standard.object(forKey: DefaultsKey.alertVolumeRestorePercent))
        }
        set {
            UserDefaults.standard.set(newValue, forKey: DefaultsKey.alertVolumeRestorePercent)
        }
    }

    private func reportFailure() {
        QuickToolHUD.show(icon: "exclamationmark.triangle",
                          message: AlertVolumeStrings.localized(L10n.shared.language).unavailable)
        refresh()
    }

    private static func announce(muted: Bool) {
        let text = AlertVolumeStrings.localized(L10n.shared.language)
        QuickToolHUD.show(icon: AlertVolumeSupport.symbol(percent: muted ? 0 : 1),
                          message: muted ? text.mutedHUD : text.unmutedHUD)
    }

    private static func announceLevel(_ percent: Int) {
        let text = AlertVolumeStrings.localized(L10n.shared.language)
        QuickToolHUD.show(icon: AlertVolumeSupport.symbol(percent: percent),
                          message: "\(text.title) \(percent)%")
    }
}
