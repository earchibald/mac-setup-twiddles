/// Homebrew and a current bash as the login shell. Listed in the order they depend on each other.
extension Catalog {
    static let shell: [Twiddle] = [
        Twiddle(
            id: "shell.homebrew",
            category: .shell,
            title: "Install Homebrew",
            detail: "Downloads Homebrew's signed installer and installs to \(Homebrew.prefix).",
            needsAdmin: true,
            isApplied: { Homebrew.isInstalled },
            apply: { log in try await Homebrew.install(log: log) }),
        Twiddle(
            id: "shell.bash-profile",
            category: .shell,
            title: "Add Homebrew to ~/.bash_profile",
            detail: "Puts brew shellenv at the top of the file, so bash finds Homebrew's tools.",
            isApplied: { BashProfile.isConfigured },
            apply: { _ in try BashProfile.configure(brew: Homebrew.brew) }),
        Twiddle(
            id: "shell.bash",
            category: .shell,
            title: "Install bash from Homebrew",
            detail: "macOS ships bash 3.2 from 2007. This installs the current release.",
            isApplied: { Homebrew.hasBash },
            apply: { log in try await Homebrew.installBash(log: log) }),
        Twiddle(
            id: "shell.allow-bash",
            category: .shell,
            title: "Allow Homebrew bash as a login shell",
            detail: "Adds \(Homebrew.bash) to /etc/shells.",
            needsAdmin: true,
            isApplied: { LoginShell.isAllowed(Homebrew.bash) },
            apply: { _ in try await LoginShell.allow(Homebrew.bash) }),
        Twiddle(
            id: "shell.login-shell",
            category: .shell,
            title: "Use Homebrew bash as your login shell",
            detail: "New terminal windows start \(Homebrew.bash) instead of zsh.",
            needsAdmin: true,
            isApplied: { LoginShell.current == Homebrew.bash },
            apply: { _ in try await LoginShell.set(Homebrew.bash) },
            revert: { _ in try await LoginShell.set(LoginShell.macOSDefault) }),
    ]
}
