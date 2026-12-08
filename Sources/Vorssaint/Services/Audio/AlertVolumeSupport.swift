// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The rules behind the alert volume control, apart from AppleScript and the
/// UI so the harness can check them.
///
/// macOS has one alert volume. Notification Center hands every banner sound
/// to the system sound server, which plays it at that level, the same as an
/// alert beep; music and other app audio never pass through it, and apps that
/// play their own sounds (Slack, Discord) are not affected either. The
/// documented way to set it is Standard Additions' `set volume alert volume`,
/// which takes effect at once. Writing the global preference directly does
/// not: the sound server keeps the old level until something tells it.
enum AlertVolumeSupport {
    /// Where an unmute goes when no audible level was ever seen on this Mac.
    static let fallbackRestorePercent = 50

    /// How long a level set here has to hold before it becomes the one an
    /// unmute puts back, so dragging the slider down to zero is not
    /// remembered as 3%.
    static let settleDelay: TimeInterval = 1

    /// Asked for as text so the answer reads the same on every macOS.
    static let readScript = "(alert volume of (get volume settings)) as text"

    static func setScript(percent: Int) -> String {
        "set volume alert volume \(clamped(percent))"
    }

    static func clamped(_ percent: Int) -> Int {
        min(100, max(0, percent))
    }

    static func percent(forFraction value: Double) -> Int {
        guard value.isFinite else { return 0 }
        return clamped(Int((min(max(value, 0), 1) * 100).rounded()))
    }

    static func fraction(forPercent percent: Int) -> Double {
        Double(clamped(percent)) / 100
    }

    /// AppleScript answers with a whole number, or "missing value" when no
    /// alert level can be read.
    static func parsePercent(_ output: String) -> Int? {
        guard let value = Int(output.trimmingCharacters(in: .whitespacesAndNewlines)),
              (0...100).contains(value) else { return nil }
        return value
    }

    /// A saved level to put back: only an audible one counts.
    static func restorePercent(_ stored: Any?) -> Int? {
        guard let number = stored as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        let value = number.intValue
        return (1...100).contains(value) ? value : nil
    }

    struct Toggle: Equatable {
        /// The level to set.
        let target: Int
        /// The level to keep for the next unmute, when it changes.
        let remember: Int?
    }

    /// Muting keeps the current level for later; unmuting puts back the
    /// remembered one, or a moderate level when none is known.
    static func toggle(current: Int, remembered: Int?) -> Toggle {
        let current = clamped(current)
        if current > 0 { return Toggle(target: 0, remember: current) }
        let remembered = remembered.flatMap { (1...100).contains($0) ? $0 : nil }
        return Toggle(target: remembered ?? fallbackRestorePercent, remember: nil)
    }

    static func symbol(percent: Int) -> String {
        percent > 0 ? "bell.fill" : "bell.slash.fill"
    }

    /// The menu bar draws outlines, like the system's own items.
    static func menuBarSymbol(muted: Bool) -> String {
        muted ? "bell.slash" : "bell"
    }
}
