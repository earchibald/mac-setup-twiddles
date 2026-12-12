import Foundation

extension Catalog {
    static let keyboard: [Twiddle] = [
        .preference(
            "keyboard.autocorrect", .keyboard,
            title: "Turn off autocorrect",
            detail: "Stop macOS from correcting spelling as you type.",
            PrefSetting(.global("NSAutomaticSpellingCorrectionEnabled"), .bool(false)),
            PrefSetting(.global("WebAutomaticSpellingCorrectionEnabled"), .bool(false))),
        .preference(
            "keyboard.capitalization", .keyboard,
            title: "Turn off automatic capitalization",
            detail: "Leave the first word of a sentence the way you typed it.",
            PrefSetting(.global("NSAutomaticCapitalizationEnabled"), .bool(false))),
        .preference(
            "keyboard.inline-prediction", .keyboard,
            title: "Turn off inline predictive text",
            detail: "Don't suggest the rest of the word or sentence in grey.",
            PrefSetting(.global("NSAutomaticInlinePredictionEnabled"), .bool(false))),
        .preference(
            "keyboard.suggested-replies", .keyboard,
            title: "Turn off suggested replies",
            detail: "Don't offer ready-made replies while you type.",
            PrefSetting(.global("NSSmartReplyEnabled"), .bool(false))),
        .preference(
            "keyboard.period", .keyboard,
            title: "Turn off double-space period",
            detail: "Two spaces stay two spaces.",
            PrefSetting(.global("NSAutomaticPeriodSubstitutionEnabled"), .bool(false))),
        .preference(
            "keyboard.quotes", .keyboard,
            title: "Turn off smart quotes",
            detail: "Keep straight quotes, which code and shells need.",
            PrefSetting(.global("NSAutomaticQuoteSubstitutionEnabled"), .bool(false))),
        .preference(
            "keyboard.dashes", .keyboard,
            title: "Turn off smart dashes",
            detail: "Keep double hyphens as typed.",
            PrefSetting(.global("NSAutomaticDashSubstitutionEnabled"), .bool(false))),
        .preference(
            "keyboard.caps-lock-escape", .keyboard,
            title: "Make Caps Lock an Escape key",
            detail: "Remaps the built-in keyboard. Other keyboards are set per keyboard in System Settings.",
            PrefSetting(
                .global("com.apple.keyboard.modifiermapping.0-0-0", host: .current),
                .plist(KeyRemap.capsLockToEscape as NSArray)),
            then: { applied in
                // The preference is read at login; this makes the change live right away.
                try await KeyRemap.activate(applied ? KeyRemap.capsLockToEscape : [])
            }),
        inputSourceShortcuts,
    ]

    /// Control-Space and Control-Option-Space switch input sources on a new Mac,
    /// which takes those keys away from editors and terminals.
    private static let inputSourceShortcuts: Twiddle = {
        let key = PrefKey(domain: "com.apple.symbolichotkeys", key: "AppleSymbolicHotKeys")
        // Symbolic hot key IDs with their key (space), key code, and modifier mask.
        let shortcuts: [(id: String, parameters: [Int])] = [
            ("60", [32, 49, 262_144]),
            ("61", [32, 49, 786_432]),
        ]

        @MainActor func isEnabled(_ id: String, in hotKeys: [String: Any]) -> Bool {
            // An entry that was never written is on, as shipped.
            ((hotKeys[id] as? [String: Any])?["enabled"] as? Bool) ?? true
        }

        @MainActor func setEnabled(_ enabled: Bool) throws {
            var hotKeys = Preferences.read(key) as? [String: Any] ?? [:]
            for shortcut in shortcuts {
                hotKeys[shortcut.id] = [
                    "enabled": enabled,
                    "value": ["type": "standard", "parameters": shortcut.parameters],
                ] as [String: Any]
            }
            try Preferences.write(hotKeys as NSDictionary, to: key)
        }

        return Twiddle(
            id: "keyboard.input-source-shortcuts",
            category: .keyboard,
            title: "Free up Control-Space",
            detail: "Turn off the shortcuts that switch input sources, so apps receive ⌃Space and ⌃⌥Space.",
            effects: [.reloadSettings],
            isApplied: {
                let hotKeys = Preferences.read(key) as? [String: Any] ?? [:]
                return shortcuts.allSatisfy { !isEnabled($0.id, in: hotKeys) }
            },
            apply: { _ in try setEnabled(false) },
            revert: { _ in try setEnabled(true) })
    }()
}

/// Key remapping through the HID system, in the format macOS stores it.
enum KeyRemap {
    // HID usage page 7 (keyboard) in the high word, the key's usage in the low word.
    private static let capsLock = 0x7_0000_0039
    private static let escape = 0x7_0000_0029

    static let capsLockToEscape: [[String: Int]] = [
        ["HIDKeyboardModifierMappingSrc": capsLock, "HIDKeyboardModifierMappingDst": escape]
    ]

    /// Applies a mapping to the keyboards connected now, until logout.
    static func activate(_ mapping: [[String: Int]]) async throws {
        let json = try JSONSerialization.data(withJSONObject: ["UserKeyMapping": mapping])
        try await Command.runChecked(
            "/usr/bin/hidutil", ["property", "--set", String(decoding: json, as: UTF8.self)])
    }
}
