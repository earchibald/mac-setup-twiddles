import Testing
@testable import Twiddles

@Suite struct CatalogTests {
    @Test func idsAreUnique() {
        let ids = Catalog.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func everyCategoryHasATwiddle() {
        for category in Category.allCases {
            #expect(Catalog.all.contains { $0.category == category })
        }
    }
}

@Suite struct BashProfileTests {
    private let brew = "/opt/homebrew/bin/brew"

    @Test func addsShellenvToAnEmptyProfile() {
        #expect(BashProfile.addingShellenv(to: "", brew: brew) == "# homebrew\neval \"$(/opt/homebrew/bin/brew shellenv bash)\"\n")
    }

    @Test func putsShellenvBeforeExistingLines() {
        let result = BashProfile.addingShellenv(to: "export EDITOR=vi\n", brew: brew)
        #expect(result.hasPrefix("# homebrew\neval"))
        #expect(result.hasSuffix("\nexport EDITOR=vi\n"))
    }

    @Test func leavesAConfiguredProfileAlone() {
        let profile = "export EDITOR=vi\neval \"$(/opt/homebrew/bin/brew shellenv)\"\n"
        #expect(BashProfile.addingShellenv(to: profile, brew: brew) == profile)
    }

    @Test func ignoresACommentedOutLine() {
        #expect(!BashProfile.hasShellenv("# eval \"$(brew shellenv)\"\n"))
    }
}

@Suite struct StoreTests {
    private func twiddle(_ id: String, applied: Bool) -> Twiddle {
        Twiddle(id: id, category: .finder, title: id, detail: "", isApplied: { applied }, apply: { _ in })
    }

    @Test func checksEverythingPendingAtLaunch() {
        let store = TwiddleStore(twiddles: [twiddle("a", applied: true), twiddle("b", applied: false)])
        #expect(store.checked == ["b"])
        #expect(store.appliedCount == 1)
    }

    @Test func toggleSkipsAppliedRows() {
        let store = TwiddleStore(twiddles: [twiddle("a", applied: true), twiddle("b", applied: false)])
        store.toggle(["a", "b"])
        #expect(store.checked.isEmpty)
        store.toggle(["a", "b"])
        #expect(store.checked == ["b"])
    }

    @Test func aFailedApplyIsReportedOnTheRow() async {
        let failing = Twiddle(
            id: "x", category: .finder, title: "x", detail: "",
            isApplied: { false },
            apply: { _ in throw TwiddleError("nope") })
        let store = TwiddleStore(twiddles: [failing])
        await store.applyChecked()
        #expect(store.status(of: failing) == .failed("nope"))
    }
}
