import Foundation
import Observation

struct LogEntry: Identifiable {
    enum Kind { case info, success, failure, output }

    let id = UUID()
    let date = Date.now
    let kind: Kind
    let text: String
}

/// What the app did, newest last. Shown in the activity log panel.
@Observable
final class ActivityLog {
    private(set) var entries: [LogEntry] = []

    func info(_ text: String) { add(.info, text) }
    func success(_ text: String) { add(.success, text) }
    func failure(_ text: String) { add(.failure, text) }

    /// Output from a command-line tool. Empty output is skipped.
    func output(_ text: String) { add(.output, text) }

    private func add(_ kind: LogEntry.Kind, _ text: String) {
        guard !text.isEmpty else { return }
        entries.append(LogEntry(kind: kind, text: text))
    }
}
