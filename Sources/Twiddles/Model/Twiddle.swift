import Foundation

/// The sections of the window, in display order.
enum Category: String, CaseIterable, Identifiable {
    case keyboard = "Keyboard & Text Input"
    case pointer = "Trackpad"
    case appearance = "Appearance"
    case dock = "Dock & Hot Corners"
    case finder = "Finder"
    case windows = "Desktop & Windows"
    case shell = "Shell & Homebrew"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .keyboard: "keyboard"
        case .pointer: "rectangle.and.hand.point.up.left"
        case .appearance: "circle.lefthalf.filled"
        case .dock: "dock.rectangle"
        case .finder: "folder"
        case .windows: "macwindow.on.rectangle"
        case .shell: "terminal"
        }
    }
}

/// What has to happen after a twiddle is applied before the change is visible.
enum Effect: Hashable {
    /// Quit a system process so it relaunches with the new setting ("Dock", "Finder").
    case restart(String)
    /// Ask the system to reload the user's settings.
    case reloadSettings
    /// The change is only certain to show after logging out and back in.
    case relogin

    var footnote: String? {
        switch self {
        case .restart(let process): "Restarts \(process == "Dock" ? "the Dock" : process)"
        case .reloadSettings: nil
        case .relogin: "May need a logout to take effect"
        }
    }
}

/// One change this app can make to a Mac.
///
/// Most twiddles are preferences; build those with `Twiddle.preference`.
/// Anything else supplies its own `isApplied` and `apply`.
struct Twiddle: Identifiable {
    let id: String
    let category: Category
    let title: String
    let detail: String
    var needsAdmin = false
    var effects: [Effect] = []
    let isApplied: @MainActor () -> Bool
    let apply: @MainActor (ActivityLog) async throws -> Void
    /// Restores the macOS default. Nil when there is nothing sensible to undo.
    var revert: (@MainActor (ActivityLog) async throws -> Void)?

    var footnotes: [String] {
        (needsAdmin ? ["Asks for an administrator password"] : []) + effects.compactMap(\.footnote)
    }
}

/// One preference key and the value this app wants it to have.
struct PrefSetting {
    let key: PrefKey
    let value: PrefValue

    init(_ key: PrefKey, _ value: PrefValue) {
        self.key = key
        self.value = value
    }
}

extension Twiddle {
    /// A twiddle that sets one or more preference keys.
    /// Reverting removes the keys, which is how macOS ships.
    static func preference(
        _ id: String,
        _ category: Category,
        title: String,
        detail: String,
        effects: [Effect] = [],
        _ settings: PrefSetting...,
        then followUp: (@MainActor (_ applied: Bool) async throws -> Void)? = nil
    ) -> Twiddle {
        Twiddle(
            id: id,
            category: category,
            title: title,
            detail: detail,
            effects: effects,
            isApplied: { settings.allSatisfy { Preferences.matches($0.key, $0.value) } },
            apply: { _ in
                for setting in settings {
                    try Preferences.write(setting.value.object, to: setting.key)
                }
                try await followUp?(true)
            },
            revert: { _ in
                for setting in settings {
                    try Preferences.write(nil, to: setting.key)
                }
                try await followUp?(false)
            })
    }
}
