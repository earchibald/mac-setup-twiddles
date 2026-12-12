import SwiftUI

struct ContentView: View {
    @Environment(TwiddleStore.self) private var store
    @FocusState private var listFocused: Bool
    @FocusState private var searchFocused: Bool

    var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            list
            if store.showsLog {
                Divider()
                ActivityLogView(log: store.log)
                    .frame(height: 170)
            }
            Divider()
            StatusBar()
        }
        .frame(minWidth: 540, minHeight: 420)
        .navigationSubtitle("\(store.appliedCount) of \(store.twiddles.count) applied")
        .searchable(text: $store.searchText, prompt: "Filter")
        .searchFocused($searchFocused)
        .toolbar {
            ToolbarItemGroup {
                Button("Refresh", systemImage: "arrow.clockwise") { store.refresh() }
                    .help("Re-read this Mac's settings (⌘R)")
                Toggle("Activity Log", systemImage: "text.alignleft", isOn: $store.showsLog)
                    .help("Show or hide the activity log (⌘L)")
            }
        }
        .onAppear { listFocused = true }
        .onChange(of: store.searchFocusRequests) { searchFocused = true }
        // Settings may have changed in System Settings while the app was in the background.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.refresh()
        }
    }

    private var list: some View {
        @Bindable var store = store

        return List(selection: $store.highlighted) {
            ForEach(store.sections) { section in
                Section {
                    ForEach(section.twiddles) { twiddle in
                        TwiddleRow(twiddle: twiddle)
                    }
                } header: {
                    Label(section.category.rawValue, systemImage: section.category.symbol)
                }
            }
        }
        .listStyle(.inset)
        .focused($listFocused)
        .onKeyPress(.space) {
            store.toggle(store.highlighted)
            return .handled
        }
        .contextMenu(forSelectionType: Twiddle.ID.self) { ids in
            if !ids.isEmpty {
                Button("Check or Uncheck") { store.toggle(ids) }
                Button("Revert to macOS Default") { Task { await store.revert(ids) } }
                    .disabled(!store.canRevert(ids))
            }
        } primaryAction: { ids in
            // Return or a double-click.
            store.toggle(ids)
        }
        .overlay {
            if store.sections.isEmpty {
                ContentUnavailableView.search(text: store.searchText)
            }
        }
    }
}

/// The bar under the list: what will happen, and the button that does it.
private struct StatusBar: View {
    @Environment(TwiddleStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            if store.isWorking {
                ProgressView()
                    .controlSize(.small)
                Text("Working…")
            } else if store.mayNeedRelogin {
                Label("Log out and back in to finish applying some changes.", systemImage: "info.circle")
            } else {
                Text("Space checks a row. ⌘Return applies.")
            }
            Spacer()
            Button(applyTitle) {
                Task { await store.applyChecked() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!store.canApply)
            .help("Apply the checked changes (⌘Return)")
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var applyTitle: String {
        switch store.applyCount {
        case 0: "Apply"
        case 1: "Apply 1 Change"
        default: "Apply \(store.applyCount) Changes"
        }
    }
}
