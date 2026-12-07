// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

#if VORSSAINT_DEVELOPMENT
import ApplicationServices
import CoreGraphics
import Foundation

/// Developer builds only: writes what WindowManager publishes while an
/// overview is open, so a new macOS release can be checked against the
/// rules in `MissionControlLabelsSupport`. Structure, frames and timings
/// only; window titles and app names never reach the file.
enum MissionControlLabelsProbe {
    private static var sessionStart: TimeInterval = 0
    private static var readingIndex = 0
    private static let recordedReadings: Set<Int> = [0, 1, 2, 3, 5, 8, 12, 20]
    private static let maximumFileSize = 512 * 1024

    /// Runs on the service's queue only.
    static func record(windowManagerPID: pid_t,
                       windows: [MissionControlLabelsWindow],
                       readings: [MissionControlLabelsService.DisplayReading],
                       firstReading: Bool,
                       readDuration: TimeInterval) {
        let now = ProcessInfo.processInfo.systemUptime
        if firstReading {
            sessionStart = now
            readingIndex = 0
        } else {
            readingIndex += 1
        }
        guard recordedReadings.contains(readingIndex) else { return }
        var lines: [String] = []
        let elapsed = String(format: "%.3f", now - sessionStart)
        let duration = String(format: "%.1f ms", readDuration * 1000)
        if readingIndex == 0 {
            lines.append("=== overview opened \(ISO8601DateFormatter().string(from: Date())) "
                + "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
            for window in windows where window.ownerPID == windowManagerPID {
                lines.append("  wm window layer=\(window.layer) alpha=\(window.alpha) \(describe(window.bounds))")
            }
            lines.append("  ax tree:")
            let root = AXUIElementCreateApplication(windowManagerPID)
            AXUIElementSetMessagingTimeout(root, 0.1)
            let titles = Dictionary(readings.flatMap { $0.entries.map { ($0.tile.windowID, $0.title) } },
                                    uniquingKeysWith: { first, _ in first })
            var nodes = 0
            dump(root, depth: 0, nodes: &nodes, titles: titles, into: &lines)
        }
        lines.append("  reading \(readingIndex) at +\(elapsed)s took \(duration)")
        for reading in readings {
            let display = reading.display
            let owners = Set(reading.entries.map(\.ownerPID)).count
            lines.append("    display \(describe(display.frame)) tiles=\(display.tiles.count) "
                + "labeled=\(reading.entries.count) owners=\(owners) "
                + "spacesBar=\(display.spacesBar.map(describe) ?? "none")")
            for entry in reading.entries {
                lines.append("      wid=\(entry.tile.windowID) pid=\(entry.ownerPID) \(describe(entry.tile.frame)) "
                    + "title=\(entry.title?.isEmpty == false ? "yes" : "no")")
            }
        }
        append(lines)
    }

    private static func dump(_ element: AXUIElement, depth: Int, nodes: inout Int,
                             titles: [CGWindowID: String?], into lines: inout [String]) {
        guard depth <= 7, nodes < 400 else { return }
        nodes += 1
        let role = MissionControlLabelsAX.string(element, kAXRoleAttribute) ?? "-"
        let subrole = MissionControlLabelsAX.string(element, kAXSubroleAttribute) ?? "-"
        let identifier = MissionControlLabelsAX.string(element, kAXIdentifierAttribute) ?? "-"
        let children = MissionControlLabelsAX.children(element)
        let axTitle = MissionControlLabelsAX.string(element, kAXTitleAttribute) ?? ""
        let axDescription = MissionControlLabelsAX.string(element, kAXDescriptionAttribute) ?? ""
        var line = String(repeating: "  ", count: depth + 2)
            + "\(role) sub=\(subrole) id=\(identifier) children=\(children.count) "
            + "\(MissionControlLabelsAX.frame(element).map(describe) ?? "no frame") "
            + "title=\(axTitle.isEmpty ? "no" : "yes") desc=\(axDescription.isEmpty ? "no" : "yes")"
        if let windowID = MissionControlLabelsAX.windowID(element) {
            let resolved = titles[windowID] ?? nil
            line += " wid=\(windowID) titleMatchesWindow=\(!axTitle.isEmpty && axTitle == resolved)"
                + " descMatchesWindow=\(!axDescription.isEmpty && axDescription == resolved)"
            var names: CFArray?
            if AXUIElementCopyAttributeNames(element, &names) == .success, let names = names as? [String] {
                line += " attributes=\(names.joined(separator: ","))"
            }
        }
        lines.append(line)
        for child in children { dump(child, depth: depth + 1, nodes: &nodes, titles: titles, into: &lines) }
    }

    private static func describe(_ rect: CGRect) -> String {
        "(\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height)))"
    }

    private static func append(_ lines: [String]) {
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
              let bundle = Bundle.main.bundleIdentifier else { return }
        let folder = support.appendingPathComponent(bundle, isDirectory: true)
        let file = folder.appendingPathComponent("mission-control-labels-probe.log")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let size = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? Int,
           size > maximumFileSize {
            try? FileManager.default.removeItem(at: file)
        }
        let data = Data((lines.joined(separator: "\n") + "\n").utf8)
        if let handle = try? FileHandle(forWritingTo: file) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: file)
        }
    }
}
#endif
