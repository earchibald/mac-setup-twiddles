import Foundation

/// Where a preference lives: a domain, a key, and whether it is per-host.
struct PrefKey {
    enum Host { case any, current }

    let domain: String
    let key: String
    var host: Host = .any

    /// A key in the global domain (`defaults write -g`).
    static func global(_ key: String, host: Host = .any) -> PrefKey {
        PrefKey(domain: Preferences.globalDomain, key: key, host: host)
    }
}

/// A value to store under a preference key.
enum PrefValue {
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    /// Any other property list (array, dictionary).
    case plist(NSObject)

    var object: NSObject {
        switch self {
        case .bool(let value): value as NSNumber
        case .int(let value): value as NSNumber
        case .double(let value): value as NSNumber
        case .string(let value): value as NSString
        case .plist(let value): value
        }
    }
}

/// Reads and writes the current user's preferences through CFPreferences,
/// the same store `defaults` and System Settings use.
enum Preferences {
    static let globalDomain = kCFPreferencesAnyApplication as String

    static func read(_ key: PrefKey) -> NSObject? {
        let domain = key.domain as CFString
        // Pick up changes other processes (System Settings) made since the last read.
        CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, key.host.cfHost)
        return CFPreferencesCopyValue(key.key as CFString, domain, kCFPreferencesCurrentUser, key.host.cfHost)
            as? NSObject
    }

    /// Stores `value`, or removes the key when `value` is nil, which restores the macOS default.
    static func write(_ value: NSObject?, to key: PrefKey) throws {
        let domain = key.domain as CFString
        CFPreferencesSetValue(key.key as CFString, value, domain, kCFPreferencesCurrentUser, key.host.cfHost)
        guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, key.host.cfHost) else {
            throw TwiddleError("Couldn't save \(key.key) in \(key.domain).")
        }
    }

    static func matches(_ key: PrefKey, _ value: PrefValue) -> Bool {
        read(key)?.isEqual(value.object) ?? false
    }
}

private extension PrefKey.Host {
    var cfHost: CFString {
        switch self {
        case .any: kCFPreferencesAnyHost
        case .current: kCFPreferencesCurrentHost
        }
    }
}
