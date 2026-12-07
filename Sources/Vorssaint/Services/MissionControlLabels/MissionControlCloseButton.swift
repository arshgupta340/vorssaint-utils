// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// The red ✕ on the thumbnail under the pointer. Unlike the banners it takes
/// clicks, so it is a tiny panel of its own: a click on it reaches this app,
/// never Mission Control, and it does not activate the app either.
final class MissionControlCloseButton {
    private let panel: MissionControlLabelsPanel
    private let button: MissionControlCloseButtonView
    private(set) var windowID: CGWindowID?
    private var globalFrame: CGRect = .null

    init(onPress: @escaping (CGWindowID) -> Void) {
        let size = MissionControlLabelsSupport.closeButtonSize
        panel = MissionControlLabelsPanel(contentRect: CGRect(x: 0, y: 0, width: size, height: size),
                                          styleMask: [.borderless, .nonactivatingPanel],
                                          backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.becomesKeyOnlyIfNeeded = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        button = MissionControlCloseButtonView(frame: CGRect(x: 0, y: 0, width: size, height: size))
        panel.contentView = button
        button.onPress = { [weak self] in
            guard let windowID = self?.windowID else { return }
            onPress(windowID)
        }
    }

    /// Moves to `frame` (global, top-left based) for `windowID`. Inside
    /// Mission Control a frame change on screen is animated by the window
    /// server, so the panel leaves the screen, moves, and comes back.
    func show(for windowID: CGWindowID, at frame: CGRect, primaryHeight: CGFloat, label: String) {
        button.setAccessibilityLabel(label)
        self.windowID = windowID
        if panel.isVisible, frame == globalFrame { return }
        globalFrame = frame
        panel.orderOut(nil)
        panel.setFrame(MissionControlLabelsSupport.appKitFrame(fromGlobal: frame, primaryHeight: primaryHeight),
                       display: false)
        button.isPressed = false
        panel.orderFrontRegardless()
    }

    func hide() {
        windowID = nil
        guard panel.isVisible else { return }
        panel.orderOut(nil)
    }

    func close() {
        hide()
        panel.close()
    }
}

final class MissionControlCloseButtonView: NSView {
    var onPress: (() -> Void)?
    var isPressed = false { didSet { needsDisplay = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isOpaque: Bool { false }
    // The first click must close the window; the panel never becomes key.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func accessibilityPerformPress() -> Bool {
        onPress?()
        return true
    }

    override func mouseDown(with event: NSEvent) { isPressed = true }

    override func mouseDragged(with event: NSEvent) {
        isPressed = bounds.contains(convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        isPressed = false
        if inside { onPress?() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let circle = bounds.insetBy(dx: 1.5, dy: 1.5)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.set()
        let red = NSColor(srgbRed: 1, green: 0.27, blue: 0.23, alpha: 1)
        (isPressed ? red.blended(withFraction: 0.25, of: .black) ?? red : red).setFill()
        NSBezierPath(ovalIn: circle).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.withAlphaComponent(0.55).setStroke()
        let ring = NSBezierPath(ovalIn: circle.insetBy(dx: 0.5, dy: 0.5))
        ring.lineWidth = 1
        ring.stroke()
        // The cross, drawn rather than taken from a font so it stays centered.
        let arm = circle.width * 0.2
        let cross = NSBezierPath()
        cross.move(to: CGPoint(x: circle.midX - arm, y: circle.midY - arm))
        cross.line(to: CGPoint(x: circle.midX + arm, y: circle.midY + arm))
        cross.move(to: CGPoint(x: circle.midX - arm, y: circle.midY + arm))
        cross.line(to: CGPoint(x: circle.midX + arm, y: circle.midY - arm))
        cross.lineWidth = 2.4
        cross.lineCapStyle = .round
        NSColor.white.setStroke()
        cross.stroke()
    }
}
