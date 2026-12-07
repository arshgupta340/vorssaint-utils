// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// A window on screen as the window list reports it, in global top-left
/// coordinates (the space Accessibility frames use too).
struct MissionControlLabelsWindow: Equatable {
    let windowID: CGWindowID
    let ownerPID: pid_t
    let layer: Int
    let bounds: CGRect
    let alpha: Double
}

/// One Mission Control thumbnail: an `AXButton` WindowManager publishes with
/// the `wid` of the real window it shows, and that window's title.
struct MissionControlLabelsTile: Equatable {
    let windowID: CGWindowID
    let frame: CGRect
    var title: String? = nil
}

/// One display's overview as WindowManager's Accessibility tree describes it.
struct MissionControlLabelsDisplay: Equatable {
    let frame: CGRect
    let tiles: [MissionControlLabelsTile]
    /// The Desktops bar along the top. Only Mission Control has one; App
    /// Exposé shows a single app's windows without it.
    let spacesBar: CGRect?
}

/// What a banner says about one window.
struct MissionControlLabelsText: Equatable {
    let appName: String
    let title: String?
}

/// Rules behind the Mission Control banners, free of AppKit and of any live
/// system state so the tests can drive them.
///
/// macOS 27 draws Mission Control in WindowManager, not in the Dock: it covers
/// each display with a WindowManager window at layer 19 and publishes one
/// `mc.display` group per display, holding an `AXButton` for every thumbnail
/// whose `wid` is the real window's id (measured for upstream PR #4009) and
/// whose title is the window's, plus an `mc.spaces` group for the Desktops
/// bar. The thumbnails report their final frames from the first reading
/// (checked on macOS 27.2.1).
enum MissionControlLabelsSupport {
    static let windowManagerBundleIdentifier = "com.apple.WindowManager"
    static let displayIdentifier = "mc.display"
    static let overviewLayer = 19

    /// Banner geometry, in points.
    static let bannerHeight: CGFloat = 30
    /// From the thumbnail's top edge to the banner, and from its sides.
    static let bannerInset: CGFloat = 8
    static let bannerMinimumWidth: CGFloat = 140
    static let bannerMaximumWidth: CGFloat = 560
    static let displayInset: CGFloat = 4
    /// The red close button sits in the banner's left end while the pointer
    /// is on that thumbnail.
    static let closeButtonSize: CGFloat = 22
    static var closeButtonInset: CGFloat { (bannerHeight - closeButtonSize) / 2 }

    /// The cheap gate, read from the window list before Accessibility is
    /// asked anything: a WindowManager window at the overview layer covering
    /// a whole display. Stage Manager's strip and Show Desktop never do.
    static func overviewIsOpen(windows: [MissionControlLabelsWindow],
                               windowManagerPID: pid_t,
                               displays: [CGRect]) -> Bool {
        windows.contains { window in
            window.ownerPID == windowManagerPID && window.layer == overviewLayer && window.alpha > 0
                && displays.contains { covers(window.bounds, $0) }
        }
    }

    /// Mission Control, not App Exposé. The Desktops bar is the direct mark;
    /// without it, windows of two apps or more can only be Mission Control,
    /// because App Exposé always shows one app. Anything else stays unlabeled.
    static func isMissionControl(_ display: MissionControlLabelsDisplay,
                                 ownerPIDs: [CGWindowID: pid_t]) -> Bool {
        if display.spacesBar != nil { return true }
        let owners = Set(display.tiles.compactMap { ownerPIDs[$0.windowID] })
        return owners.count >= 2
    }

    /// The app name first, then the window title when it adds something.
    static func text(appName: String?, title: String?) -> MissionControlLabelsText? {
        let name = appName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if name.isEmpty {
            return trimmedTitle.isEmpty ? nil : MissionControlLabelsText(appName: trimmedTitle, title: nil)
        }
        let addsSomething = !trimmedTitle.isEmpty
            && trimmedTitle.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) != .orderedSame
        return MissionControlLabelsText(appName: name, title: addsSomething ? trimmedTitle : nil)
    }

    /// Widest a banner may grow for a thumbnail: the thumbnail's width less
    /// a margin, never too narrow to read nor wider than its display.
    static func maximumBannerWidth(tile: CGRect, display: CGRect) -> CGFloat {
        let available = max(0, display.width - displayInset * 2)
        return min(available, min(bannerMaximumWidth, max(bannerMinimumWidth, tile.width - bannerInset * 2)))
    }

    /// Where a banner of `size` goes for `tile`, in the same global top-left
    /// coordinates: across the thumbnail's top edge, like a title bar,
    /// centered and kept on the display.
    static func bannerFrame(for tile: CGRect, size: CGSize, display: CGRect) -> CGRect {
        let width = min(size.width, max(0, display.width - displayInset * 2))
        let minX = display.minX + displayInset
        let maxX = display.maxX - displayInset - width
        let x = min(max(tile.midX - width / 2, minX), max(minX, maxX))
        let y = min(tile.minY + bannerInset, display.maxY - displayInset - size.height)
        return CGRect(x: x.rounded(), y: y.rounded(), width: width.rounded(.up), height: size.height)
    }

    /// The red close button in the left end of a banner.
    static func closeButtonFrame(inBanner banner: CGRect) -> CGRect {
        CGRect(x: banner.minX + closeButtonInset, y: banner.minY + closeButtonInset,
               width: closeButtonSize, height: closeButtonSize)
    }

    /// The thumbnail under the pointer. Where thumbnails overlap, the smaller
    /// one is the one in front.
    static func hoveredTile(at point: CGPoint, in tiles: [MissionControlLabelsTile]) -> MissionControlLabelsTile? {
        tiles.filter { $0.frame.contains(point) }
            .min { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

    /// Thumbnails settle once two readings agree; Mission Control's opening
    /// zoom and a dragged window both move them in between.
    static func tilesAreSettled(_ previous: [MissionControlLabelsTile]?,
                                _ current: [MissionControlLabelsTile],
                                tolerance: CGFloat = 1) -> Bool {
        guard let previous, previous.count == current.count, !current.isEmpty else { return false }
        let earlier = Dictionary(previous.map { ($0.windowID, $0.frame) }, uniquingKeysWith: { first, _ in first })
        return current.allSatisfy { tile in
            guard let frame = earlier[tile.windowID] else { return false }
            return abs(frame.minX - tile.frame.minX) <= tolerance && abs(frame.minY - tile.frame.minY) <= tolerance
                && abs(frame.width - tile.frame.width) <= tolerance
                && abs(frame.height - tile.frame.height) <= tolerance
        }
    }

    /// Accessibility frames are top-left based on the primary display;
    /// AppKit's are bottom-left based on it.
    static func appKitFrame(fromGlobal rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    private static func covers(_ bounds: CGRect, _ display: CGRect) -> Bool {
        bounds.minX <= display.minX + 1 && bounds.minY <= display.minY + 1
            && bounds.maxX >= display.maxX - 1 && bounds.maxY >= display.maxY - 1
    }
}
