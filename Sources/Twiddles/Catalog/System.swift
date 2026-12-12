extension Catalog {
    static let pointer: [Twiddle] = [
        .preference(
            "pointer.scroll-direction", .pointer,
            title: "Turn off natural scrolling",
            detail: "Swiping down scrolls down, like a scroll wheel.",
            effects: [.reloadSettings, .relogin],
            PrefSetting(.global("com.apple.swipescrolldirection"), .bool(false))),
        .preference(
            "pointer.firm-click", .pointer,
            title: "Use a firm click",
            detail: "Require more pressure for a click and a Force click.",
            effects: [.reloadSettings, .relogin],
            PrefSetting(PrefKey(domain: "com.apple.AppleMultitouchTrackpad", key: "FirstClickThreshold"), .int(2)),
            PrefSetting(PrefKey(domain: "com.apple.AppleMultitouchTrackpad", key: "SecondClickThreshold"), .int(2))),
    ]

    static let appearance: [Twiddle] = [
        .preference(
            "appearance.dark", .appearance,
            title: "Use Dark appearance",
            detail: "Dark windows, menus and controls.",
            effects: [.relogin],
            PrefSetting(.global("AppleInterfaceStyle"), .string("Dark")))
    ]

    static let dock: [Twiddle] = [
        .preference(
            "dock.autohide", .dock,
            title: "Hide the Dock automatically",
            detail: "The Dock stays off screen until the pointer reaches the screen edge.",
            effects: [.restart("Dock")],
            PrefSetting(dockKey("autohide"), .bool(true))),
        .preference(
            "dock.autohide-delay", .dock,
            title: "Wait 2 seconds before showing the Dock",
            detail: "Keeps the hidden Dock from appearing when the pointer only brushes the edge.",
            effects: [.restart("Dock")],
            PrefSetting(dockKey("autohide-delay"), .double(2))),
        .preference(
            "dock.size", .dock,
            title: "Make the Dock small",
            detail: "Icons at 33 points instead of 48.",
            effects: [.restart("Dock")],
            PrefSetting(dockKey("tilesize"), .int(33))),
        .preference(
            "dock.corner-top-right", .dock,
            title: "Show the desktop from the top-right corner",
            detail: "Moving the pointer into the top-right corner moves windows aside.",
            effects: [.restart("Dock")],
            PrefSetting(dockKey("wvous-tr-corner"), .int(4)),
            PrefSetting(dockKey("wvous-tr-modifier"), .int(0))),
    ]

    static let finder: [Twiddle] = [
        .preference(
            "finder.list-view", .finder,
            title: "Open folders in list view",
            detail: "New Finder windows use list view instead of icons.",
            effects: [.restart("Finder")],
            PrefSetting(PrefKey(domain: "com.apple.finder", key: "FXPreferredViewStyle"), .string("Nlsv"))),
        .preference(
            "finder.preview-pane", .finder,
            title: "Show the preview pane",
            detail: "Finder windows show a preview of the selected file.",
            effects: [.restart("Finder")],
            PrefSetting(PrefKey(domain: "com.apple.finder", key: "ShowPreviewPane"), .bool(true))),
        .preference(
            "finder.ds-store", .finder,
            title: "Keep .DS_Store files off network and USB drives",
            detail: "Finder stops leaving its view settings behind on shared and removable volumes.",
            effects: [.relogin],
            PrefSetting(PrefKey(domain: "com.apple.desktopservices", key: "DSDontWriteNetworkStores"), .bool(true)),
            PrefSetting(PrefKey(domain: "com.apple.desktopservices", key: "DSDontWriteUSBStores"), .bool(true))),
    ]

    static let windows: [Twiddle] = [
        .preference(
            "windows.tile-margins", .windows,
            title: "Remove gaps between tiled windows",
            detail: "Tiled windows meet edge to edge.",
            PrefSetting(PrefKey(domain: "com.apple.WindowManager", key: "EnableTiledWindowMargins"), .bool(false)))
    ]

    private static func dockKey(_ key: String) -> PrefKey {
        PrefKey(domain: "com.apple.dock", key: key)
    }
}
