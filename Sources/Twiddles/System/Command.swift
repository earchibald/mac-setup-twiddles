import Foundation

/// An error with a message that is ready to show to the user.
nonisolated struct TwiddleError: LocalizedError, Sendable {
    let message: String

    init(_ message: String) {
        self.message = message
    }

    var errorDescription: String? { message }
}

nonisolated struct CommandResult: Sendable {
    let status: Int32
    /// Standard output and standard error, interleaved and trimmed.
    let output: String

    var succeeded: Bool { status == 0 }
}

/// Runs command-line tools off the main actor.
nonisolated enum Command {
    @concurrent
    static func run(_ executable: String, _ arguments: [String] = []) async throws -> CommandResult {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let output = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        return CommandResult(status: process.terminationStatus, output: output)
    }

    /// Runs a tool and throws its output as the error when it exits non-zero.
    @discardableResult
    static func runChecked(_ executable: String, _ arguments: [String] = []) async throws -> String {
        let result = try await run(executable, arguments)
        guard result.succeeded else {
            let name = URL(fileURLWithPath: executable).lastPathComponent
            throw TwiddleError(result.output.isEmpty ? "\(name) failed (exit \(result.status))." : result.output)
        }
        return result.output
    }
}

/// Runs a shell command as root after the standard macOS administrator prompt.
nonisolated enum Privileged {
    /// - Parameter reason: completes the sentence "Twiddles wants to …" in the prompt.
    @discardableResult
    static func run(_ shellCommand: String, reason: String) async throws -> String {
        let script = """
            do shell script "\(shellCommand.appleScriptEscaped)" \
            with prompt "Twiddles wants to \(reason.appleScriptEscaped)." \
            with administrator privileges
            """
        let result = try await Command.run("/usr/bin/osascript", ["-e", script])
        guard result.succeeded else {
            if result.output.contains("-128") {
                throw TwiddleError("Cancelled at the administrator prompt.")
            }
            throw TwiddleError(result.output)
        }
        return result.output
    }
}

nonisolated extension String {
    /// Quoted so a shell reads it as one literal word.
    var shellQuoted: String {
        "'" + replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    fileprivate var appleScriptEscaped: String {
        replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }
}
