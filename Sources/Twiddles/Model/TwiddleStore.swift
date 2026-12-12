import Foundation
import Observation

enum TwiddleStatus: Equatable {
    case pending
    case running
    case applied
    case failed(String)
}

struct TwiddleSection: Identifiable {
    let category: Category
    let twiddles: [Twiddle]

    var id: Category { category }
}

/// The window's state: what is applied, what is checked, and the work of applying it.
@Observable
final class TwiddleStore {
    let twiddles: [Twiddle]
    let log = ActivityLog()

    private(set) var status: [Twiddle.ID: TwiddleStatus] = [:]
    /// Twiddles ticked to be applied.
    var checked: Set<Twiddle.ID> = []
    /// Rows selected in the list.
    var highlighted: Set<Twiddle.ID> = []
    var searchText = ""
    var showsLog = false
    private(set) var isWorking = false
    private(set) var mayNeedRelogin = false
    /// Incremented to ask the window to move focus to the search field.
    private(set) var searchFocusRequests = 0

    init(twiddles: [Twiddle] = Catalog.all) {
        self.twiddles = twiddles
        refresh()
        checked = Set(twiddles.filter { status(of: $0) == .pending }.map(\.id))
        highlighted = twiddles.first { status(of: $0) == .pending }.map { [$0.id] } ?? []
    }

    // MARK: Reading state

    func status(of twiddle: Twiddle) -> TwiddleStatus {
        status[twiddle.id] ?? .pending
    }

    var sections: [TwiddleSection] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return Category.allCases.compactMap { category in
            let matches = twiddles.filter { twiddle in
                twiddle.category == category
                    && (query.isEmpty
                        || twiddle.title.localizedCaseInsensitiveContains(query)
                        || twiddle.detail.localizedCaseInsensitiveContains(query)
                        || category.rawValue.localizedCaseInsensitiveContains(query))
            }
            return matches.isEmpty ? nil : TwiddleSection(category: category, twiddles: matches)
        }
    }

    var appliedCount: Int { twiddles.count { status(of: $0) == .applied } }

    private var twiddlesToApply: [Twiddle] {
        twiddles.filter { checked.contains($0.id) && status(of: $0) != .applied }
    }

    private var twiddlesToRevert: [Twiddle] {
        twiddles.filter { highlighted.contains($0.id) && status(of: $0) == .applied && $0.revert != nil }
    }

    var applyCount: Int { twiddlesToApply.count }
    var canApply: Bool { !isWorking && applyCount > 0 }
    var canRevert: Bool { !isWorking && !twiddlesToRevert.isEmpty }

    func canRevert(_ ids: Set<Twiddle.ID>) -> Bool {
        !isWorking && twiddles.contains { ids.contains($0.id) && status(of: $0) == .applied && $0.revert != nil }
    }

    // MARK: Choosing

    /// Ticks the given rows, or unticks them if they are all ticked already.
    func toggle(_ ids: Set<Twiddle.ID>) {
        let eligible = Set(twiddles.filter { ids.contains($0.id) && isCheckable($0) }.map(\.id))
        guard !eligible.isEmpty else { return }
        if eligible.isSubset(of: checked) {
            checked.subtract(eligible)
        } else {
            checked.formUnion(eligible)
        }
    }

    func checkAllPending() {
        checked = Set(twiddles.filter(isCheckable).map(\.id))
    }

    func uncheckAll() {
        checked = []
    }

    func focusSearch() {
        searchFocusRequests += 1
    }

    private func isCheckable(_ twiddle: Twiddle) -> Bool {
        switch status(of: twiddle) {
        case .pending, .failed: true
        case .running, .applied: false
        }
    }

    // MARK: Doing

    /// Re-reads the Mac's current state. Failures stay visible until the next attempt.
    func refresh() {
        guard !isWorking else { return }
        for twiddle in twiddles {
            if twiddle.isApplied() {
                status[twiddle.id] = .applied
                checked.remove(twiddle.id)
            } else if case .failed = status(of: twiddle) {
                continue
            } else {
                status[twiddle.id] = .pending
            }
        }
    }

    func applyChecked() async {
        await perform(twiddlesToApply, verb: "Applied") { twiddle, log in
            try await twiddle.apply(log)
            guard twiddle.isApplied() else { throw TwiddleError("The change didn't take effect.") }
        }
    }

    func revertHighlighted() async {
        await revert(highlighted)
    }

    func revert(_ ids: Set<Twiddle.ID>) async {
        let targets = twiddles.filter { ids.contains($0.id) && status(of: $0) == .applied && $0.revert != nil }
        await perform(targets, verb: "Reverted") { twiddle, log in
            try await twiddle.revert?(log)
            guard !twiddle.isApplied() else { throw TwiddleError("The setting didn't change back.") }
        }
    }

    private func perform(
        _ targets: [Twiddle],
        verb: String,
        _ action: (Twiddle, ActivityLog) async throws -> Void
    ) async {
        guard !isWorking, !targets.isEmpty else { return }
        isWorking = true
        var effects: [Effect] = []
        for twiddle in targets {
            let before = status(of: twiddle)
            status[twiddle.id] = .running
            do {
                try await action(twiddle, log)
                status[twiddle.id] = .pending
                log.success("\(verb): \(twiddle.title)")
                for effect in twiddle.effects where !effects.contains(effect) {
                    effects.append(effect)
                }
            } catch {
                // A failed revert leaves the twiddle applied; a failed apply is shown on the row.
                status[twiddle.id] = before == .applied ? .applied : .failed(error.localizedDescription)
                log.failure("\(twiddle.title): \(error.localizedDescription)")
                showsLog = true
            }
        }
        await run(effects)
        isWorking = false
        refresh()
    }

    private func run(_ effects: [Effect]) async {
        // Reload settings before restarting anything, so relaunched processes see the new values.
        if effects.contains(.reloadSettings) {
            let tool = "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings"
            if FileManager.default.isExecutableFile(atPath: tool) {
                _ = try? await Command.run(tool, ["-u"])
            } else {
                mayNeedRelogin = true
            }
        }
        for effect in effects {
            switch effect {
            case .restart(let process):
                log.info("Restarting \(process)…")
                _ = try? await Command.run("/usr/bin/killall", [process])
            case .relogin:
                mayNeedRelogin = true
            case .reloadSettings:
                break
            }
        }
    }
}
