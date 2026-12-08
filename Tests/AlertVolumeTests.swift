// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The alert volume's rules, its shortcut and backup place, its words in
/// every language, and the wiring the app builds around them. No AppleScript
/// runs and the Mac's alert volume is never touched.
enum AlertVolumeTests {
    static func run(_ suite: TestSuite) {
        levels(suite)
        mute(suite)
        shortcut(suite)
        backup(suite)
        strings(suite)
        wiring(suite)
    }

    private static func levels(_ suite: TestSuite) {
        suite.expect(AlertVolumeSupport.setScript(percent: 40) == "set volume alert volume 40",
                     "the level is set with Standard Additions' own command")
        suite.expect(AlertVolumeSupport.setScript(percent: 150) == "set volume alert volume 100"
                        && AlertVolumeSupport.setScript(percent: -5) == "set volume alert volume 0",
                     "a level outside 0...100 is clamped before it reaches AppleScript")
        suite.expect(AlertVolumeSupport.readScript.contains("alert volume of (get volume settings)"),
                     "the level is read from the same settings record macOS reports")
        suite.expect(AlertVolumeSupport.parsePercent("40") == 40
                        && AlertVolumeSupport.parsePercent(" 0\n") == 0
                        && AlertVolumeSupport.parsePercent("100") == 100,
                     "AppleScript's whole-number answer reads as the level")
        suite.expect(AlertVolumeSupport.parsePercent("missing value") == nil
                        && AlertVolumeSupport.parsePercent("") == nil
                        && AlertVolumeSupport.parsePercent("101") == nil
                        && AlertVolumeSupport.parsePercent("-1") == nil,
                     "no answer, or one out of range, leaves the level unknown")
        suite.expect(AlertVolumeSupport.percent(forFraction: 0.404) == 40
                        && AlertVolumeSupport.percent(forFraction: 0.406) == 41
                        && AlertVolumeSupport.percent(forFraction: 1.7) == 100
                        && AlertVolumeSupport.percent(forFraction: -0.2) == 0
                        && AlertVolumeSupport.percent(forFraction: .nan) == 0
                        && AlertVolumeSupport.percent(forFraction: .infinity) == 0,
                     "the slider's fraction rounds to a whole level and never leaves 0...100")
        suite.expectClose(AlertVolumeSupport.fraction(forPercent: 35), 0.35, "a level becomes the slider's fraction")
        suite.expect(AlertVolumeSupport.symbol(percent: 0) == "bell.slash.fill"
                        && AlertVolumeSupport.symbol(percent: 1) == "bell.fill",
                     "the bell is struck through only at zero")
        suite.expect(AlertVolumeSupport.menuBarSymbol(muted: true) == "bell.slash"
                        && AlertVolumeSupport.menuBarSymbol(muted: false) == "bell",
                     "the menu bar bell is an outline that is struck through while muted")
    }

    private static func mute(_ suite: TestSuite) {
        suite.expect(AlertVolumeSupport.toggle(current: 60, remembered: 20)
                        == .init(target: 0, remember: 60),
                     "muting keeps the level it is muting for the next unmute")
        suite.expect(AlertVolumeSupport.toggle(current: 0, remembered: 35)
                        == .init(target: 35, remember: nil),
                     "unmuting puts back the remembered level")
        suite.expect(AlertVolumeSupport.toggle(current: 0, remembered: nil).target
                        == AlertVolumeSupport.fallbackRestorePercent
                        && AlertVolumeSupport.toggle(current: 0, remembered: 0).target
                        == AlertVolumeSupport.fallbackRestorePercent
                        && AlertVolumeSupport.toggle(current: 0, remembered: 400).target
                        == AlertVolumeSupport.fallbackRestorePercent,
                     "with no audible level to put back, unmuting picks a moderate one")
        suite.expect((1...99).contains(AlertVolumeSupport.fallbackRestorePercent),
                     "the fallback is audible but not macOS's full level")
        suite.expect(AlertVolumeSupport.restorePercent(NSNumber(value: 40)) == 40
                        && AlertVolumeSupport.restorePercent(NSNumber(value: 0)) == nil
                        && AlertVolumeSupport.restorePercent(NSNumber(value: 101)) == nil
                        && AlertVolumeSupport.restorePercent(NSNumber(value: true)) == nil
                        && AlertVolumeSupport.restorePercent("40") == nil
                        && AlertVolumeSupport.restorePercent(nil) == nil,
                     "only a stored audible whole level counts as the one to put back")
        suite.expect(AlertVolumeSupport.settleDelay >= 0.5,
                     "a level must hold for a moment before a drag's steps are remembered")
    }

    private static func shortcut(_ suite: TestSuite) {
        let role = GlobalShortcutRole.alertMute
        suite.expect(role.feature == .mixer && role.group == .sound,
                     "the alert mute shortcut follows the mixer's availability")
        suite.expect(role.storageKey == DefaultsKey.alertMuteShortcut
                        && role.requiredEnableKeys == [DefaultsKey.alertMuteShortcutEnabled],
                     "the shortcut has its own key and its own switch")
        suite.expect(role.defaultShortcut == GlobalShortcut.alertMuteDefault
                        && GlobalShortcut.alertMuteDefault.modifiers == [.control, .option, .command],
                     "the default sits on the control-option-command layer")
        suite.expect(!GlobalShortcutRole.allCases.contains { $0 != role && $0.defaultShortcut == role.defaultShortcut },
                     "no other shortcut starts on the alert mute's combination")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.alertMuteShortcutEnabled] as? Bool == false
                        && Defaults.registeredDefaults[DefaultsKey.alertMuteShortcut] as? String
                        == GlobalShortcut.alertMuteDefault.storageValue,
                     "the shortcut stays off after an update until it is turned on")
        suite.expect(!GlobalShortcutRole.activeRoles(isOn: { _ in false }).contains(role)
                        && GlobalShortcutRole.activeRoles(isOn: { _ in true },
                                                          storedValue: { _ in nil }).contains(role),
                     "the shortcut is live only while its switch is on")
        suite.expect(GlobalShortcutRole.featuresToSilenceWhileRecording.contains(.mixer),
                     "recording another shortcut silences the alert mute key too")
    }

    private static func backup(_ suite: TestSuite) {
        let keys = SettingsBackupSupport.exportKeys()
        suite.expect(keys.contains(DefaultsKey.alertMuteShortcut)
                        && keys.contains(DefaultsKey.alertMuteShortcutEnabled),
                     "the alert mute shortcut travels with a settings backup")
        suite.expect(!keys.contains(DefaultsKey.alertVolumeRestorePercent)
                        && SettingsBackupSupport.machineStateKeys.contains(DefaultsKey.alertVolumeRestorePercent),
                     "the level to put back after a mute stays on this Mac")
        suite.expect(keys.contains(DefaultsKey.alertVolumeMenuBarIcon)
                        && Defaults.registeredDefaults[DefaultsKey.alertVolumeMenuBarIcon] as? Bool == false,
                     "the menu bar bell is off until asked for and travels with a settings backup")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.alertVolumeRestorePercent] == nil,
                     "no level to put back is assumed before one is seen")
    }

    private static func strings(_ suite: TestSuite) {
        let english = AlertVolumeStrings.localized(.enUS)
        for language in AppLanguage.allCases {
            let text = AlertVolumeStrings.localized(language)
            let fields = [text.title, text.mute, text.unmute, text.tooltip, text.mutedHUD, text.unmutedHUD,
                          text.shortcutToggle, text.shortcutCaption, text.keywords, text.unavailable,
                          text.menuBarToggle, text.menuBarCaption]
            suite.expect(!fields.contains { $0.trimmingCharacters(in: .whitespaces).isEmpty },
                         "every alert volume string is written in \(language.rawValue)")
            suite.expect(Set([text.mute, text.unmute, text.mutedHUD, text.unmutedHUD]).count == 4,
                         "mute and unmute read differently in \(language.rawValue)")
            suite.expect(text.tooltip.contains("Slack") && text.tooltip.contains("Discord"),
                         "the tooltip names the apps with their own sounds in \(language.rawValue)")
            if language != .enUS {
                suite.expect(text.title != english.title && text.mute != english.mute
                                && text.tooltip != english.tooltip
                                && text.menuBarToggle != english.menuBarToggle
                                && text.menuBarCaption != english.menuBarCaption,
                             "\(language.rawValue) has its own alert volume words")
            }
        }
    }

    private static func wiring(_ suite: TestSuite) {
        func source(_ path: String) -> String {
            (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
        }
        let service = source("Sources/Vorssaint/Services/Audio/AlertVolumeService.swift")
        suite.expect(service.contains("AppleScriptRunner.run(AlertVolumeSupport.setScript(")
                        && !service.contains("com.apple.sound.beep.volume")
                        && !service.contains("AudioServicesSetProperty"),
                     "the level is changed only through the documented command, never the raw preference")
        suite.expect(service.contains("queue.async") && service.contains("AppFeature.mixer.isAvailable"),
                     "AppleScript runs off the main thread and the shortcut follows the mixer")
        let runtime = source("Sources/Vorssaint/App/FeatureRuntime.swift")
        let mixerBinding = runtime.components(separatedBy: "        .mixer: {").dropFirst().first?
            .components(separatedBy: "        },").first ?? ""
        suite.expect(mixerBinding.contains("AlertVolumeService.shared.syncWithPreferences()"),
                     "installing or removing the mixer registers or drops the alert mute key")
        suite.expect(mixerBinding.contains("AlertVolumeStatusItem.shared.syncWithPreferences()"),
                     "installing or removing the mixer shows or drops the menu bar bell")
        let statusItem = source("Sources/Vorssaint/App/AlertVolumeStatusItem.swift")
        suite.expect(statusItem.contains("AppFeature.mixer.isAvailable")
                        && statusItem.contains("DefaultsKey.alertVolumeMenuBarIcon")
                        && statusItem.contains("removeStatusItem")
                        && statusItem.contains("toggleMute()"),
                     "the bell appears only with the mixer and its switch, leaves cleanly and mutes on a click")
        suite.expect(source("Sources/Vorssaint/UI/MenuPanel/AlertMuteShortcutControls.swift")
                        .contains("AlertVolumeStatusItem.shared.syncWithPreferences()"),
                     "the bell's switch shows or hides it at once")
        suite.expect(source("Sources/Vorssaint/UI/MenuPanel/MixerSection.swift").contains("AlertVolumeRow(")
                        && source("Sources/Vorssaint/UI/MenuPanel/MixerSection.swift").contains("AlertMuteShortcutControls()")
                        && source("Sources/Vorssaint/UI/Notch/NotchMixerView.swift").contains("NotchAlertFader("),
                     "the panel, the island and the options all show the alert volume")
        let catalog = source("Sources/Vorssaint/Services/CommandBar/CommandBarCatalog.swift")
        suite.expect(catalog.contains("id: \"action.alertVolume\"") && catalog.contains("id: \"action.alertMute\"")
                        && catalog.contains("roleShortcut(.alertMute)"),
                     "the Command Bar offers the level and the mute, with the mute's shortcut")
    }
}
