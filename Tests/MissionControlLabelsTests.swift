// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

enum MissionControlLabelsTests {
    static func run(_ suite: TestSuite) {
        detection(suite)
        text(suite)
        placement(suite)
        settling(suite)
        catalog(suite)
    }

    // MARK: Detection

    private static func detection(_ suite: TestSuite) {
        let display = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let second = CGRect(x: 1728, y: 0, width: 2560, height: 1440)
        let wm: pid_t = 400
        func window(_ pid: pid_t, layer: Int, _ bounds: CGRect, alpha: Double = 1) -> MissionControlLabelsWindow {
            MissionControlLabelsWindow(windowID: 9, ownerPID: pid, layer: layer, bounds: bounds, alpha: alpha)
        }
        suite.expect(MissionControlLabelsSupport.overviewIsOpen(
                        windows: [window(wm, layer: 19, display)], windowManagerPID: wm, displays: [display]),
                     "a WindowManager window at layer 19 covering a display is an open overview")
        suite.expect(MissionControlLabelsSupport.overviewIsOpen(
                        windows: [window(wm, layer: 19, second)], windowManagerPID: wm, displays: [display, second]),
                     "an overview on the second display counts too")
        suite.expect(!MissionControlLabelsSupport.overviewIsOpen(
                        windows: [window(77, layer: 19, display)], windowManagerPID: wm, displays: [display]),
                     "another app's window at the overview layer is not Mission Control")
        suite.expect(!MissionControlLabelsSupport.overviewIsOpen(
                        windows: [window(wm, layer: 18, display), window(wm, layer: 19, CGRect(x: 0, y: 900, width: 200, height: 217))],
                        windowManagerPID: wm, displays: [display]),
                     "Show Desktop's layer and Stage Manager's strip do not count as an overview")
        suite.expect(!MissionControlLabelsSupport.overviewIsOpen(
                        windows: [window(wm, layer: 19, display, alpha: 0)], windowManagerPID: wm, displays: [display]),
                     "a transparent leftover overview window is not an open overview")
        suite.expect(!MissionControlLabelsSupport.overviewIsOpen(windows: [], windowManagerPID: wm, displays: [display]),
                     "nothing on screen means no overview")

        let tiles = [MissionControlLabelsTile(windowID: 1, frame: CGRect(x: 100, y: 300, width: 400, height: 250)),
                     MissionControlLabelsTile(windowID: 2, frame: CGRect(x: 600, y: 300, width: 400, height: 250))]
        let bar = CGRect(x: 0, y: 0, width: 1728, height: 90)
        let twoApps: [CGWindowID: pid_t] = [1: 501, 2: 502]
        let oneApp: [CGWindowID: pid_t] = [1: 501, 2: 501]
        suite.expect(MissionControlLabelsSupport.isMissionControl(
                        MissionControlLabelsDisplay(frame: display, tiles: tiles, spacesBar: bar), ownerPIDs: oneApp),
                     "the Desktops bar marks Mission Control even when every window belongs to one app")
        suite.expect(MissionControlLabelsSupport.isMissionControl(
                        MissionControlLabelsDisplay(frame: display, tiles: tiles, spacesBar: nil), ownerPIDs: twoApps),
                     "windows of two apps can only be Mission Control")
        suite.expect(!MissionControlLabelsSupport.isMissionControl(
                        MissionControlLabelsDisplay(frame: display, tiles: tiles, spacesBar: nil), ownerPIDs: oneApp),
                     "one app's windows without a Desktops bar are App Exposé and stay unlabeled")
        suite.expect(!MissionControlLabelsSupport.isMissionControl(
                        MissionControlLabelsDisplay(frame: display, tiles: tiles, spacesBar: nil), ownerPIDs: [:]),
                     "thumbnails whose windows cannot be found are not labeled")
    }

    // MARK: Text

    private static func text(_ suite: TestSuite) {
        suite.expect(MissionControlLabelsSupport.text(appName: "Preview", title: "A201-Renewing.pdf")
                        == MissionControlLabelsText(appName: "Preview", title: "A201-Renewing.pdf"),
                     "a banner shows the app name, then the window title")
        suite.expect(MissionControlLabelsSupport.text(appName: "Finder", title: "finder")
                        == MissionControlLabelsText(appName: "Finder", title: nil),
                     "a title that only repeats the app name is left out")
        suite.expect(MissionControlLabelsSupport.text(appName: " Notes ", title: "  ")
                        == MissionControlLabelsText(appName: "Notes", title: nil),
                     "an empty title leaves the app name alone, trimmed")
        suite.expect(MissionControlLabelsSupport.text(appName: nil, title: "Untitled")
                        == MissionControlLabelsText(appName: "Untitled", title: nil),
                     "a window whose app has no name still shows its title")
        suite.expect(MissionControlLabelsSupport.text(appName: "", title: nil) == nil,
                     "nothing to say means no banner")
    }

    // MARK: Placement

    private static func placement(_ suite: TestSuite) {
        let display = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let size = CGSize(width: 200, height: MissionControlLabelsSupport.bannerHeight)
        let tile = CGRect(x: 400, y: 400, width: 500, height: 300)
        let above = MissionControlLabelsSupport.bannerFrame(for: tile, size: size, display: display,
                                                            spacesBar: nil, otherTiles: [])
        suite.expect(above == CGRect(x: 550, y: 400 - MissionControlLabelsSupport.bannerGap - size.height,
                                     width: 200, height: size.height),
                     "a banner sits centered just above its thumbnail")

        let bar = CGRect(x: 0, y: 0, width: 1728, height: 110)
        let topTile = CGRect(x: 400, y: 120, width: 500, height: 300)
        let underBar = MissionControlLabelsSupport.bannerFrame(for: topTile, size: size, display: display,
                                                               spacesBar: bar, otherTiles: [])
        suite.expect(underBar.minY == topTile.minY + MissionControlLabelsSupport.bannerGap,
                     "a thumbnail right under the Desktops bar gets its banner inside its top edge")

        // Measured on macOS 27.2.1 with two Desktops: the bar ends at 72 pt
        // and the top row of thumbnails starts at about 111 pt.
        let measuredBar = CGRect(x: 0, y: 0, width: 1728, height: 72)
        let topRow = CGRect(x: 18, y: 111, width: 555, height: 320)
        let measured = MissionControlLabelsSupport.bannerFrame(for: topRow, size: size, display: display,
                                                               spacesBar: measuredBar, otherTiles: [])
        suite.expect(measured.maxY == topRow.minY - MissionControlLabelsSupport.bannerGap
                     && measured.minY >= measuredBar.maxY,
                     "the top row's banners fit between the Desktops bar and their thumbnails")

        let atTop = CGRect(x: 400, y: 10, width: 500, height: 300)
        let noRoom = MissionControlLabelsSupport.bannerFrame(for: atTop, size: size, display: display,
                                                             spacesBar: nil, otherTiles: [])
        suite.expect(noRoom.minY == atTop.minY + MissionControlLabelsSupport.bannerGap,
                     "a banner never leaves the display above a thumbnail at the top")

        let neighbor = CGRect(x: 450, y: 100, width: 400, height: 290)
        let covered = MissionControlLabelsSupport.bannerFrame(for: tile, size: size, display: display,
                                                              spacesBar: nil, otherTiles: [neighbor])
        suite.expect(covered.minY == tile.minY + MissionControlLabelsSupport.bannerGap,
                     "a banner moves inside its thumbnail rather than cover the one above")

        let edge = CGRect(x: 0, y: 400, width: 120, height: 200)
        let clamped = MissionControlLabelsSupport.bannerFrame(for: edge, size: size, display: display,
                                                              spacesBar: nil, otherTiles: [])
        suite.expect(clamped.minX == display.minX + MissionControlLabelsSupport.displayInset,
                     "a banner wider than a thumbnail at the display's edge stays on the display")
        let secondDisplay = CGRect(x: 1728, y: -200, width: 1440, height: 900)
        let rightEdge = CGRect(x: 1728 + 1440 - 100, y: 300, width: 100, height: 100)
        let right = MissionControlLabelsSupport.bannerFrame(for: rightEdge, size: size, display: secondDisplay,
                                                            spacesBar: nil, otherTiles: [])
        suite.expect(right.maxX <= secondDisplay.maxX - MissionControlLabelsSupport.displayInset + 1,
                     "on a second display a banner stays inside that display's right edge")

        suite.expect(MissionControlLabelsSupport.maximumBannerWidth(tile: CGRect(x: 0, y: 0, width: 60, height: 40),
                                                                    display: display)
                        == MissionControlLabelsSupport.bannerMinimumWidth
                     && MissionControlLabelsSupport.maximumBannerWidth(tile: CGRect(x: 0, y: 0, width: 900, height: 600),
                                                                       display: display)
                        == MissionControlLabelsSupport.bannerMaximumWidth
                     && MissionControlLabelsSupport.maximumBannerWidth(tile: CGRect(x: 0, y: 0, width: 300, height: 200),
                                                                       display: display) == 300,
                     "a banner grows about as wide as its thumbnail, within readable limits")

        suite.expect(MissionControlLabelsSupport.appKitFrame(fromGlobal: CGRect(x: 10, y: 20, width: 100, height: 50),
                                                             primaryHeight: 1117)
                        == CGRect(x: 10, y: 1117 - 70, width: 100, height: 50),
                     "top-left Accessibility frames flip into AppKit's bottom-left space")
    }

    // MARK: Settling

    private static func settling(_ suite: TestSuite) {
        let first = [MissionControlLabelsTile(windowID: 1, frame: CGRect(x: 100, y: 100, width: 300, height: 200)),
                     MissionControlLabelsTile(windowID: 2, frame: CGRect(x: 500, y: 100, width: 300, height: 200))]
        let nudged = [MissionControlLabelsTile(windowID: 2, frame: CGRect(x: 500.5, y: 100, width: 300, height: 200)),
                      MissionControlLabelsTile(windowID: 1, frame: CGRect(x: 100, y: 100.5, width: 300, height: 200))]
        let moving = [MissionControlLabelsTile(windowID: 1, frame: CGRect(x: 140, y: 120, width: 280, height: 190)),
                      first[1]]
        suite.expect(!MissionControlLabelsSupport.tilesAreSettled(nil, first),
                     "the first reading of an overview is never settled")
        suite.expect(MissionControlLabelsSupport.tilesAreSettled(first, nudged),
                     "readings within a point of each other, in any order, are settled")
        suite.expect(!MissionControlLabelsSupport.tilesAreSettled(first, moving),
                     "a thumbnail still zooming or being dragged is not settled")
        suite.expect(!MissionControlLabelsSupport.tilesAreSettled(first, Array(first.prefix(1))),
                     "a window that appeared or left is not settled")
        suite.expect(!MissionControlLabelsSupport.tilesAreSettled([], []),
                     "an overview without thumbnails has nothing to settle")
    }

    // MARK: Catalog, defaults and strings

    private static func catalog(_ suite: TestSuite) {
        let feature = AppFeature.missionControlLabels
        suite.expect(feature.group == .windowsDock
                     && feature.enabledKeys == [DefaultsKey.missionControlLabelsEnabled]
                     && feature.permissions == [.accessibility]
                     && feature.energyProfile == .periodic && !feature.installedByDefault && !feature.isBeta,
                     "Mission Control labels are an opt-in window feature that needs Accessibility")
        suite.expect(AppFeature.activeFeatures(using: .accessibility, isAvailable: { $0 == feature },
                                               boolFor: { $0 == DefaultsKey.missionControlLabelsEnabled },
                                               stringFor: { _ in nil }) == [feature]
                     && AppFeature.activeFeatures(using: .accessibility, isAvailable: { $0 == feature },
                                                  boolFor: { _ in false }, stringFor: { _ in nil }).isEmpty,
                     "Accessibility is reported in use only while the labels are switched on")
        suite.expect(feature.settingsDestination == FeatureSettingsDestination(.dock, sectionAnchor: .missionControlLabels)
                     && SettingsSectionAnchor.missionControlLabels.page == .dock
                     && FeatureVisibilitySupport.features(for: .dock).contains(feature),
                     "Mission Control labels have their own card on the Dock page")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.missionControlLabelsEnabled] as? Bool == false,
                     "the labels start off until switched on")
        suite.expect(SettingsBackupSupport.exportKeys().contains(DefaultsKey.missionControlLabelsEnabled),
                     "the labels switch travels with the settings backup")
        suite.expect(!WhatsNewInfo.featuresBeforeTracking.contains(feature.rawValue),
                     "Mission Control labels count as new to people updating")

        let english = MissionControlLabelsStrings.localized(.enUS)
        for language in AppLanguage.allCases {
            let strings = MissionControlLabelsStrings.localized(language)
            let all = [strings.title, strings.hubDescription, strings.enable, strings.caption, strings.stageManagerNote]
            suite.expect(all.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
                         "Mission Control labels have every string in \(language.rawValue)")
            if language != .enUS {
                suite.expect(strings.hubDescription != english.hubDescription && strings.caption != english.caption
                             && strings.stageManagerNote != english.stageManagerNote,
                             "Mission Control labels are translated in \(language.rawValue)")
            }
        }
    }
}
