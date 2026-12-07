// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// One display's transparent layer of banners above Mission Control. It
/// ignores the mouse, so every click reaches Mission Control, and it is
/// stationary, so Mission Control never shrinks it into a thumbnail of its own.
final class MissionControlLabelsOverlay {
    let displayFrame: CGRect
    private let panel: MissionControlLabelsPanel
    private let canvas: MissionControlLabelsCanvas
    private var banners: [CGWindowID: MissionControlLabelsBannerView] = [:]
    private var visible = false

    init(displayFrame: CGRect, appKitFrame: CGRect) {
        self.displayFrame = displayFrame
        panel = MissionControlLabelsPanel(contentRect: appKitFrame,
                                          styleMask: [.borderless, .nonactivatingPanel],
                                          backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        // Above WindowManager's overview (layer 19) and the Dock (20), below
        // the Dynamic Island and menus.
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.alphaValue = 0
        canvas = MissionControlLabelsCanvas(frame: CGRect(origin: .zero, size: appKitFrame.size))
        canvas.wantsLayer = true
        panel.contentView = canvas
    }

    /// Lays out every banner and returns their frames in global top-left
    /// coordinates. The hovered window's banner opens a slot at its left end
    /// for the close button, which is a panel of its own.
    @discardableResult
    func update(_ reading: MissionControlLabelsService.DisplayReading, hovered: CGWindowID?,
                animated: Bool) -> [CGWindowID: CGRect] {
        var frames: [CGWindowID: CGRect] = [:]
        for entry in reading.entries {
            let app = NSRunningApplication(processIdentifier: entry.ownerPID)
            guard let text = MissionControlLabelsSupport.text(appName: app?.localizedName, title: entry.title)
            else { continue }
            let banner = banners[entry.tile.windowID] ?? {
                let view = MissionControlLabelsBannerView()
                canvas.addSubview(view)
                banners[entry.tile.windowID] = view
                return view
            }()
            banner.configure(text: text, icon: app?.icon, closeSlot: entry.tile.windowID == hovered)
            let maximum = MissionControlLabelsSupport.maximumBannerWidth(tile: entry.tile.frame,
                                                                         display: displayFrame)
            let global = MissionControlLabelsSupport.bannerFrame(
                for: entry.tile.frame, size: banner.fittingSize(maximumWidth: maximum), display: displayFrame)
            frames[entry.tile.windowID] = global
            let local = global.offsetBy(dx: -displayFrame.minX, dy: -displayFrame.minY)
            if animated, visible, banner.frame != .zero, banner.frame != local {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.12
                    context.allowsImplicitAnimation = true
                    banner.animator().frame = local
                }
            } else {
                banner.frame = local
            }
        }
        for (windowID, banner) in banners where frames[windowID] == nil {
            banner.removeFromSuperview()
            banners[windowID] = nil
        }
        return frames
    }

    /// Frames change only while the panel is ordered out: inside Mission
    /// Control the window server animates any on-screen frame change.
    func show() {
        guard !visible else { return }
        visible = true
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.12
            panel.animator().alphaValue = 1
        }
    }

    func hide() {
        guard visible || panel.isVisible else { return }
        visible = false
        panel.alphaValue = 0
        panel.orderOut(nil)
    }

    func close() {
        hide()
        panel.close()
    }
}

final class MissionControlLabelsPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // Undescribed, like the other overlays, so window managers and the
    // switcher leave it alone.
    override func accessibilitySubrole() -> NSAccessibility.Subrole? { .unknown }
}

/// Top-left origin, matching the Accessibility frames the banners come from.
final class MissionControlLabelsCanvas: NSView {
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// A dark pill: app icon, app name in bold, window title after it.
final class MissionControlLabelsBannerView: NSView {
    private static let padding: CGFloat = 11
    private static let iconSize: CGFloat = 20
    private static let spacing: CGFloat = 7
    private static let fontSize: CGFloat = 14

    private let background = NSVisualEffectView()
    /// Darkens the blur so white text stays readable over bright windows.
    private let tint = NSView()
    private let iconView = NSImageView()
    private let label = NSTextField(labelWithString: "")
    private var text: MissionControlLabelsText?
    /// Room at the left end for the close button panel laid over it.
    private var closeSlot = false
    private var leadingInset: CGFloat {
        closeSlot ? MissionControlLabelsSupport.closeButtonInset + MissionControlLabelsSupport.closeButtonSize
            + Self.spacing : Self.padding
    }

    override var isFlipped: Bool { true }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.appearance = NSAppearance(named: .darkAqua)
        background.wantsLayer = true
        background.layer?.cornerRadius = MissionControlLabelsSupport.bannerHeight / 2
        background.layer?.cornerCurve = .continuous
        background.layer?.masksToBounds = true
        background.layer?.borderWidth = 0.5
        background.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        addSubview(background)
        tint.wantsLayer = true
        tint.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.38).cgColor
        tint.layer?.cornerRadius = MissionControlLabelsSupport.bannerHeight / 2
        tint.layer?.cornerCurve = .continuous
        addSubview(tint)
        iconView.imageScaling = .scaleProportionallyUpOrDown
        addSubview(iconView)
        label.lineBreakMode = .byTruncatingTail
        label.maximumNumberOfLines = 1
        label.cell?.truncatesLastVisibleLine = true
        addSubview(label)
        layer?.shadowOpacity = 0.35
        layer?.shadowRadius = 6
        layer?.shadowOffset = CGSize(width: 0, height: -1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func configure(text: MissionControlLabelsText, icon: NSImage?, closeSlot: Bool) {
        iconView.image = icon
        iconView.isHidden = icon == nil
        if closeSlot != self.closeSlot {
            self.closeSlot = closeSlot
            needsLayout = true
        }
        guard text != self.text else { return }
        self.text = text
        let content = NSMutableAttributedString(string: text.appName, attributes: [
            .font: NSFont.systemFont(ofSize: Self.fontSize, weight: .bold),
            .foregroundColor: NSColor.white,
        ])
        if let title = text.title {
            content.append(NSAttributedString(string: "  " + title, attributes: [
                .font: NSFont.systemFont(ofSize: Self.fontSize, weight: .medium),
                .foregroundColor: NSColor.white.withAlphaComponent(0.88),
            ]))
        }
        label.attributedStringValue = content
        needsLayout = true
    }

    func fittingSize(maximumWidth: CGFloat) -> CGSize {
        let iconWidth = iconView.isHidden ? 0 : Self.iconSize + Self.spacing
        let textWidth = ceil(label.attributedStringValue.size().width) + 2
        let width = min(maximumWidth, leadingInset + Self.padding + iconWidth + textWidth)
        return CGSize(width: width, height: MissionControlLabelsSupport.bannerHeight)
    }

    override func layout() {
        super.layout()
        background.frame = bounds
        tint.frame = bounds
        var x = leadingInset
        if !iconView.isHidden {
            iconView.frame = CGRect(x: x, y: (bounds.height - Self.iconSize) / 2,
                                    width: Self.iconSize, height: Self.iconSize)
            x += Self.iconSize + Self.spacing
        }
        let labelHeight = ceil(label.intrinsicContentSize.height)
        label.frame = CGRect(x: x, y: (bounds.height - labelHeight) / 2,
                             width: max(0, bounds.width - x - Self.padding), height: labelHeight)
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }
}
