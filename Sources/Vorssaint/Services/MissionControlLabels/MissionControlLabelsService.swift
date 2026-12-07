// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import ApplicationServices
import CoreGraphics

/// Puts a banner with the app icon, app name and window title across the
/// top of every window thumbnail in Mission Control, and a red close button
/// in the banner of the thumbnail under the pointer.
///
/// Mission Control belongs to WindowManager, so nothing is drawn into it.
/// A cheap window-list check notices the overview; WindowManager's
/// Accessibility tree then gives each thumbnail's frame and window id, and a
/// transparent, click-through panel per display draws the banners above.
/// Mission Control animates any window frame change made while it is open,
/// so a panel only changes its frame while ordered out and moves banners
/// inside itself.
final class MissionControlLabelsService {
    static let shared = MissionControlLabelsService()

    struct Entry {
        let tile: MissionControlLabelsTile
        let ownerPID: pid_t
        let title: String?
    }

    struct DisplayReading {
        let display: MissionControlLabelsDisplay
        let entries: [Entry]
    }

    private static let idleInterval: TimeInterval = 0.25
    private static let openInterval: TimeInterval = 0.1
    /// Mission Control zooms in for about a third of a second; banners wait
    /// for the thumbnails to land instead of hanging in the air before them.
    private static let settleDelay: TimeInterval = 0.2
    private static let axMessagingTimeout: Float = 0.1
    private static let titleBudget: TimeInterval = 0.15

    private let queue = DispatchQueue(label: "com.vorssaint.mission-control-labels", qos: .userInitiated)
    private var timer: Timer?
    private var timerInterval: TimeInterval = 0
    private var readingInFlight = false
    private var generation = 0
    private var openedAt: TimeInterval?
    private var previousTiles: [MissionControlLabelsTile]?
    private var bannersVisible = false
    /// Set by a click or Escape/Return: Mission Control is about to close or
    /// a thumbnail is being dragged, and stale banners must not linger.
    private var suppressedUntilMouseUp = false
    private var suppressedForSession = false
    private var overlays: [MissionControlLabelsOverlay] = []
    private var closeButton: MissionControlCloseButton?
    /// The banners on screen, for the close button to find the thumbnail
    /// under the pointer between readings.
    private var shownReading: [DisplayReading] = []
    /// After a close, the thumbnails rearrange under a still pointer; the
    /// button waits for the pointer to move so a second click cannot close a
    /// window that only slid under it.
    private var closeWaitsForPointerMove = false
    private var hoveredWindowID: CGWindowID?
    /// Where each banner sits, in global top-left coordinates.
    private var bannerFrames: [CGWindowID: CGRect] = [:]
    private var eventMonitors: [Any] = []
    private var screenObserver: NSObjectProtocol?
    /// Window titles for the open session, touched only on `queue`.
    private var titleCache: [CGWindowID: String] = [:]

    private init() {
        SessionActivity.shared.onChange { [weak self] _ in
            DispatchQueue.main.async { self?.syncWithPreferences() }
        }
    }

    static var isWanted: Bool {
        AppFeature.missionControlLabels.isAvailable
            && UserDefaults.standard.bool(forKey: DefaultsKey.missionControlLabelsEnabled)
    }

    func syncWithPreferences() {
        let run = Self.isWanted && AXIsProcessTrusted() && SessionActivity.shared.isActive
        if run { start() } else { stop() }
    }

    func suspend() { stop() }

    // MARK: - Lifecycle

    private func start() {
        if screenObserver == nil {
            screenObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
            ) { [weak self] _ in self?.dropOverlays() }
        }
        schedule(interval: openedAt == nil ? Self.idleInterval : Self.openInterval)
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        timerInterval = 0
        generation += 1
        readingInFlight = false
        endSession()
        dropOverlays()
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
    }

    private func schedule(interval: TimeInterval) {
        guard timer == nil || timerInterval != interval else { return }
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.tick() }
        timer.tolerance = interval / 4
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        timerInterval = interval
    }

    // MARK: - Reading

    private func tick() {
        guard !readingInFlight,
              let windowManager = NSRunningApplication.runningApplications(
                withBundleIdentifier: MissionControlLabelsSupport.windowManagerBundleIdentifier
              ).first(where: { !$0.isTerminated }) else { return }
        readingInFlight = true
        let generation = generation
        let pid = windowManager.processIdentifier
        let sessionOpen = openedAt != nil
        queue.async { [weak self] in
            guard let self else { return }
            let reading = self.read(windowManagerPID: pid, sessionOpen: sessionOpen)
            DispatchQueue.main.async {
                guard generation == self.generation else { return }
                self.readingInFlight = false
                self.apply(reading)
            }
        }
    }

    /// Nil when no overview is open. Runs on `queue`.
    private func read(windowManagerPID: pid_t, sessionOpen: Bool) -> [DisplayReading]? {
        let displays = Self.activeDisplayFrames()
        let windows = Self.onScreenWindows()
        guard MissionControlLabelsSupport.overviewIsOpen(
            windows: windows.map(\.window), windowManagerPID: windowManagerPID, displays: displays
        ) else {
            titleCache.removeAll()
            return nil
        }
        // Stage Manager lays the overview out differently, and nothing about
        // it has been measured; the banners stay out of it.
        if !sessionOpen, Self.stageManagerEnabled() { return [] }
        let axDisplays = Self.copyDisplays(windowManagerPID: windowManagerPID)
        let owners = Dictionary(windows.map { ($0.window.windowID, $0.window.ownerPID) },
                                uniquingKeysWith: { first, _ in first })
        let names = Dictionary(windows.compactMap { item in item.name.map { (item.window.windowID, $0) } },
                               uniquingKeysWith: { first, _ in first })
        let deadline = ProcessInfo.processInfo.systemUptime + Self.titleBudget
        let readings = axDisplays.map { display -> DisplayReading in
            guard MissionControlLabelsSupport.isMissionControl(display, ownerPIDs: owners) else {
                return DisplayReading(display: display, entries: [])
            }
            let entries = display.tiles.compactMap { tile -> Entry? in
                guard let pid = owners[tile.windowID] else { return nil }
                return Entry(tile: tile, ownerPID: pid,
                             title: title(for: tile, pid: pid, listedName: names[tile.windowID],
                                          deadline: deadline))
            }
            return DisplayReading(display: display, entries: entries)
        }
        return readings
    }

    /// WindowManager names each thumbnail after its window. Failing that, the
    /// window list's name (it needs Screen Recording), then the owning app
    /// through Accessibility, once per window and session and within a budget
    /// so one slow app cannot hold every banner back.
    private func title(for tile: MissionControlLabelsTile, pid: pid_t, listedName: String?,
                       deadline: TimeInterval) -> String? {
        if let title = tile.title, !title.isEmpty { return title }
        if let listedName, !listedName.isEmpty { return listedName }
        let windowID = tile.windowID
        if let cached = titleCache[windowID] { return cached }
        guard pid != getpid(), ProcessInfo.processInfo.systemUptime < deadline else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, Self.axMessagingTimeout)
        guard let window = AXWindowResolver.element(for: windowID, in: app, pid: pid) else { return nil }
        AXUIElementSetMessagingTimeout(window, Self.axMessagingTimeout)
        var value: CFTypeRef?
        let title = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &value) == .success
            ? value as? String : nil
        titleCache[windowID] = title ?? ""
        return title
    }

    // MARK: - Presenting

    private func apply(_ reading: [DisplayReading]?) {
        guard let reading else {
            endSession()
            schedule(interval: Self.idleInterval)
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        if openedAt == nil {
            openedAt = now
            installEventMonitors()
            schedule(interval: Self.openInterval)
        }
        let tiles = reading.flatMap { $0.entries.map(\.tile) }
        let settled = MissionControlLabelsSupport.tilesAreSettled(previousTiles, tiles)
        previousTiles = tiles
        guard !suppressedForSession, !suppressedUntilMouseUp, !tiles.isEmpty else {
            hideBanners()
            return
        }
        if bannersVisible {
            layout(reading, animated: true)
        } else if settled, let openedAt, now - openedAt >= Self.settleDelay {
            layout(reading, animated: false)
            showBanners(for: reading)
        }
        if bannersVisible { shownReading = reading }
        updateCloseButton()
    }

    private func layout(_ reading: [DisplayReading], animated: Bool) {
        let shown = reading.filter { !$0.entries.isEmpty }.map(\.display.frame)
        for overlay in overlays where !shown.contains(overlay.displayFrame) { overlay.hide() }
        var frames: [CGWindowID: CGRect] = [:]
        for display in reading where !display.entries.isEmpty {
            guard let overlay = overlay(for: display.display.frame) else { continue }
            frames.merge(overlay.update(display, hovered: hoveredWindowID, animated: animated)) { first, _ in first }
        }
        bannerFrames = frames
    }

    private func showBanners(for reading: [DisplayReading]) {
        bannersVisible = true
        for display in reading where !display.entries.isEmpty {
            overlays.first { $0.displayFrame == display.display.frame }?.show()
        }
    }

    private func hideBanners() {
        bannersVisible = false
        shownReading = []
        hoveredWindowID = nil
        bannerFrames = [:]
        for overlay in overlays { overlay.hide() }
        closeButton?.hide()
    }

    private func endSession() {
        openedAt = nil
        previousTiles = nil
        suppressedUntilMouseUp = false
        suppressedForSession = false
        closeWaitsForPointerMove = false
        hideBanners()
        removeEventMonitors()
    }

    private func overlay(for displayFrame: CGRect) -> MissionControlLabelsOverlay? {
        if let existing = overlays.first(where: { $0.displayFrame == displayFrame }) { return existing }
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first
        else { return nil }
        let frame = MissionControlLabelsSupport.appKitFrame(fromGlobal: displayFrame,
                                                             primaryHeight: primary.frame.height)
        let overlay = MissionControlLabelsOverlay(displayFrame: displayFrame, appKitFrame: frame)
        overlays.append(overlay)
        return overlay
    }

    private func dropOverlays() {
        for overlay in overlays { overlay.close() }
        overlays.removeAll()
        closeButton?.close()
        closeButton = nil
        bannersVisible = false
        shownReading = []
    }

    private static var primaryHeight: CGFloat? {
        (NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first)?.frame.height
    }

    // MARK: - Close button

    /// Follows the pointer: the thumbnail under it gets the close button in
    /// its banner's left end. The banner itself counts as part of its
    /// thumbnail, since on a narrow one it can stick out at the sides.
    private func updateCloseButton() {
        var hovered: CGWindowID?
        if bannersVisible, !closeWaitsForPointerMove,
           UserDefaults.standard.bool(forKey: DefaultsKey.missionControlCloseButtonEnabled),
           let pointer = CGEvent(source: nil)?.location {
            if let current = hoveredWindowID, bannerFrames[current]?.contains(pointer) == true {
                hovered = current
            } else {
                hovered = MissionControlLabelsSupport.hoveredTile(
                    at: pointer, in: shownReading.flatMap { $0.entries.map(\.tile) })?.windowID
            }
        }
        if hovered != hoveredWindowID {
            hoveredWindowID = hovered
            if bannersVisible { layout(shownReading, animated: true) }
        }
        guard let hovered, let banner = bannerFrames[hovered], let primaryHeight = Self.primaryHeight else {
            closeButton?.hide()
            return
        }
        let button = closeButton ?? MissionControlCloseButton { [weak self] windowID in
            self?.closeWindow(windowID)
        }
        closeButton = button
        button.show(for: hovered, at: MissionControlLabelsSupport.closeButtonFrame(inBanner: banner),
                    primaryHeight: primaryHeight,
                    label: MissionControlLabelsStrings.localized(L10n.shared.language).closeWindow)
    }

    /// Presses the window's own close button, the same as clicking it, so an
    /// app with unsaved changes still asks before anything is lost.
    private func closeWindow(_ windowID: CGWindowID) {
        guard let entry = shownReading.lazy.flatMap(\.entries).first(where: { $0.tile.windowID == windowID })
        else { return }
        closeWaitsForPointerMove = true
        updateCloseButton()
        let pid = entry.ownerPID
        if pid == getpid() {
            NSApp.window(withWindowNumber: Int(windowID))?.performClose(nil)
            return
        }
        queue.async {
            let closed = Self.pressCloseButton(windowID: windowID, pid: pid)
            if !closed { DispatchQueue.main.async { NSSound.beep() } }
        }
    }

    private static func pressCloseButton(windowID: CGWindowID, pid: pid_t) -> Bool {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, axMessagingTimeout)
        guard let window = AXWindowResolver.element(for: windowID, in: app, pid: pid) else { return false }
        AXUIElementSetMessagingTimeout(window, axMessagingTimeout)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXCloseButtonAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return false }
        return AXUIElementPerformAction(unsafeDowncast(value, to: AXUIElement.self),
                                        kAXPressAction as CFString) == .success
    }

    // MARK: - Clicks and keys

    /// A click picks a window (Mission Control closes) or starts a drag (the
    /// thumbnail moves); Escape and Return close it. Banners leave at once
    /// instead of trailing the closing animation.
    private func installEventMonitors() {
        guard eventMonitors.isEmpty else { return }
        if let down = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown],
                                                        handler: { [weak self] _ in
            self?.suppressedUntilMouseUp = true
            self?.previousTiles = nil
            self?.hideBanners()
        }) { eventMonitors.append(down) }
        if let up = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp, .rightMouseUp, .otherMouseUp],
                                                      handler: { [weak self] _ in
            self?.suppressedUntilMouseUp = false
        }) { eventMonitors.append(up) }
        // Clicks on the close button reach this app, so none of these see them.
        if let moves = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved, handler: { [weak self] _ in
            self?.closeWaitsForPointerMove = false
            self?.updateCloseButton()
        }) { eventMonitors.append(moves) }
        if let keys = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            guard MissionControlLabelsService.closesOverview(keyCode: event.keyCode) else { return }
            self?.suppressedForSession = true
            self?.hideBanners()
        }) { eventMonitors.append(keys) }
    }

    private func removeEventMonitors() {
        for monitor in eventMonitors { NSEvent.removeMonitor(monitor) }
        eventMonitors.removeAll()
    }

    /// Escape, Return and Enter leave Mission Control.
    static func closesOverview(keyCode: UInt16) -> Bool {
        keyCode == 53 || keyCode == 36 || keyCode == 76
    }

    // MARK: - System reads (off the main thread)

    private struct ListedWindow {
        let window: MissionControlLabelsWindow
        let name: String?
    }

    private static func onScreenWindows() -> [ListedWindow] {
        guard let raw = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return [] }
        return raw.compactMap { info in
            guard let number = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let pid = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value,
                  let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue,
                  let bounds = WindowServerSupport.bounds(from: info) else { return nil }
            let alpha = (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            return ListedWindow(
                window: MissionControlLabelsWindow(windowID: number, ownerPID: pid, layer: layer,
                                                   bounds: bounds, alpha: alpha),
                name: info[kCGWindowName as String] as? String)
        }
    }

    private static func activeDisplayFrames() -> [CGRect] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &displays, &count) == .success else { return [] }
        return displays.prefix(Int(count)).map(CGDisplayBounds)
    }

    private static func stageManagerEnabled() -> Bool {
        UserDefaults(suiteName: MissionControlLabelsSupport.windowManagerBundleIdentifier)?
            .bool(forKey: "GloballyEnabled") == true
    }

    /// Every `mc.display` group, its thumbnails and its Desktops bar. Bounded
    /// in depth and size, and each request times out, so a busy WindowManager
    /// costs a skipped reading rather than a stall.
    static func copyDisplays(windowManagerPID: pid_t) -> [MissionControlLabelsDisplay] {
        let root = AXUIElementCreateApplication(windowManagerPID)
        AXUIElementSetMessagingTimeout(root, axMessagingTimeout)
        var displays: [MissionControlLabelsDisplay] = []
        var nodes = 0

        func collect(in display: AXUIElement) -> MissionControlLabelsDisplay? {
            guard let frame = MissionControlLabelsAX.frame(display) else { return nil }
            var tiles: [MissionControlLabelsTile] = []
            var spacesBar: CGRect?
            var seen = Set<CGWindowID>()
            func visit(_ element: AXUIElement, depth: Int) {
                guard depth <= 4, nodes < 800 else { return }
                nodes += 1
                if MissionControlLabelsAX.string(element, kAXRoleAttribute) == kAXButtonRole as String,
                   let windowID = MissionControlLabelsAX.windowID(element),
                   let tileFrame = MissionControlLabelsAX.frame(element),
                   seen.insert(windowID).inserted {
                    tiles.append(MissionControlLabelsTile(
                        windowID: windowID, frame: tileFrame,
                        title: MissionControlLabelsAX.string(element, kAXTitleAttribute)))
                    return
                }
                if spacesBar == nil,
                   let identifier = MissionControlLabelsAX.string(element, kAXIdentifierAttribute),
                   identifier.localizedCaseInsensitiveContains("spaces") {
                    spacesBar = MissionControlLabelsAX.frame(element)
                }
                for child in MissionControlLabelsAX.children(element) { visit(child, depth: depth + 1) }
            }
            for child in MissionControlLabelsAX.children(display) { visit(child, depth: 0) }
            return MissionControlLabelsDisplay(frame: frame, tiles: tiles, spacesBar: spacesBar)
        }

        func walk(_ element: AXUIElement, depth: Int) {
            guard depth <= 5, nodes < 800 else { return }
            nodes += 1
            AXUIElementSetMessagingTimeout(element, axMessagingTimeout)
            if MissionControlLabelsAX.string(element, kAXIdentifierAttribute)
                == MissionControlLabelsSupport.displayIdentifier {
                if let display = collect(in: element) { displays.append(display) }
                return
            }
            for child in MissionControlLabelsAX.children(element) { walk(child, depth: depth + 1) }
        }
        walk(root, depth: 0)
        return displays
    }
}

/// Small Accessibility readers.
enum MissionControlLabelsAX {
    static func children(_ element: AXUIElement) -> [AXUIElement] {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value) == .success
        else { return [] }
        return value as? [AXUIElement] ?? []
    }

    static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }

    static func frame(_ element: AXUIElement) -> CGRect? {
        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeValue) == .success,
              let positionValue, let sizeValue,
              CFGetTypeID(positionValue) == AXValueGetTypeID(),
              CFGetTypeID(sizeValue) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(unsafeDowncast(positionValue, to: AXValue.self), .cgPoint, &point),
              AXValueGetValue(unsafeDowncast(sizeValue, to: AXValue.self), .cgSize, &size),
              size.width > 0, size.height > 0 else { return nil }
        return CGRect(origin: point, size: size)
    }

    /// WindowManager's private `wid` attribute: the real window's id.
    static func windowID(_ element: AXUIElement) -> CGWindowID? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "wid" as CFString, &value) == .success,
              let value, CFGetTypeID(value) == CFNumberGetTypeID() else { return nil }
        var number: Int64 = 0
        guard CFNumberGetValue(unsafeDowncast(value, to: CFNumber.self), .sInt64Type, &number), number > 0
        else { return nil }
        return CGWindowID(exactly: number)
    }
}
