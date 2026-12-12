import Foundation

/// Homebrew and the bash it installs.
enum Homebrew {
    #if arch(arm64)
    static let prefix = "/opt/homebrew"
    #else
    static let prefix = "/usr/local"
    #endif

    static let brew = prefix + "/bin/brew"
    static let bash = prefix + "/bin/bash"

    static var isInstalled: Bool { FileManager.default.isExecutableFile(atPath: brew) }
    static var hasBash: Bool { FileManager.default.isExecutableFile(atPath: bash) }

    private static let installerURL =
        URL(string: "https://github.com/Homebrew/brew/releases/latest/download/Homebrew.pkg")!

    /// Installs Homebrew from its official signed installer package.
    static func install(log: ActivityLog) async throws {
        log.info("Downloading the Homebrew installer…")
        let (download, response) = try await URLSession.shared.download(from: installerURL)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw TwiddleError("Couldn't download the Homebrew installer.")
        }
        let package = FileManager.default.temporaryDirectory.appending(path: "Homebrew-\(UUID().uuidString).pkg")
        try FileManager.default.moveItem(at: download, to: package)
        defer { try? FileManager.default.removeItem(at: package) }

        // Only run an installer that Gatekeeper accepts: Developer ID signed and notarized.
        let assessment = try await Command.run("/usr/sbin/spctl", ["--assess", "--type", "install", package.path])
        guard assessment.succeeded else {
            throw TwiddleError("The Homebrew installer didn't pass Gatekeeper: \(assessment.output)")
        }

        log.info("Installing Homebrew…")
        let output = try await Privileged.run(
            "/usr/sbin/installer -pkg \(package.path.shellQuoted) -target /",
            reason: "install Homebrew")
        log.output(output)
    }

    static func installBash(log: ActivityLog) async throws {
        guard isInstalled else { throw TwiddleError("Install Homebrew first.") }
        log.info("Running brew install bash…")
        log.output(try await Command.runChecked(brew, ["install", "bash"]))
    }
}

/// The line in `~/.bash_profile` that puts Homebrew on the PATH.
nonisolated enum BashProfile {
    static var url: URL { FileManager.default.homeDirectoryForCurrentUser.appending(path: ".bash_profile") }

    static func shellenvLine(brew: String) -> String {
        "eval \"$(\(brew) shellenv bash)\""
    }

    /// True when a line that isn't commented out runs `brew shellenv`.
    static func hasShellenv(_ text: String) -> Bool {
        text.split(whereSeparator: \.isNewline).contains { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return !trimmed.hasPrefix("#") && trimmed.contains("brew shellenv")
        }
    }

    /// Puts the line first, so everything later in the file can rely on Homebrew's PATH.
    static func addingShellenv(to text: String, brew: String) -> String {
        guard !hasShellenv(text) else { return text }
        let block = "# homebrew\n" + shellenvLine(brew: brew) + "\n"
        return text.isEmpty ? block : block + "\n" + text
    }

    static var isConfigured: Bool {
        (try? String(contentsOf: url, encoding: .utf8)).map(hasShellenv) ?? false
    }

    static func configure(brew: String) throws {
        let existing = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        try addingShellenv(to: existing, brew: brew).write(to: url, atomically: true, encoding: .utf8)
    }
}

/// The current user's login shell and the list of shells macOS accepts.
enum LoginShell {
    static let macOSDefault = "/bin/zsh"

    static var current: String? {
        guard let entry = getpwuid(getuid()), let shell = entry.pointee.pw_shell else { return nil }
        return String(cString: shell)
    }

    static func isAllowed(_ shell: String) -> Bool {
        guard let shells = try? String(contentsOfFile: "/etc/shells", encoding: .utf8) else { return false }
        return shells.split(whereSeparator: \.isNewline).contains { $0.trimmingCharacters(in: .whitespaces) == shell }
    }

    static func allow(_ shell: String) async throws {
        let quoted = shell.shellQuoted
        try await Privileged.run(
            "/usr/bin/grep -qxF \(quoted) /etc/shells || echo \(quoted) >> /etc/shells",
            reason: "add \(shell) to the list of allowed shells")
    }

    static func set(_ shell: String) async throws {
        guard FileManager.default.isExecutableFile(atPath: shell) else {
            throw TwiddleError("\(shell) isn't installed yet.")
        }
        guard isAllowed(shell) else {
            throw TwiddleError("Add \(shell) to /etc/shells first.")
        }
        let user = "/Users/" + NSUserName()
        try await Privileged.run(
            "/usr/bin/dscl . -create \(user.shellQuoted) UserShell \(shell.shellQuoted)",
            reason: "change your login shell to \(shell)")
    }
}
