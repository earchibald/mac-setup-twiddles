import SwiftUI

@main
struct TwiddlesApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var store = TwiddleStore()

    var body: some Scene {
        Window("Twiddles", id: "main") {
            ContentView()
                .environment(store)
        }
        .defaultSize(width: 680, height: 780)
        .commands {
            TwiddleCommands(store: store)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// Every action in the window is also a menu command with a keyboard shortcut.
struct TwiddleCommands: Commands {
    let store: TwiddleStore

    var body: some Commands {
        CommandGroup(after: .textEditing) {
            Button("Find") { store.focusSearch() }
                .keyboardShortcut("f")
        }
        CommandGroup(before: .toolbar) {
            Button(store.showsLog ? "Hide Activity Log" : "Show Activity Log") { store.showsLog.toggle() }
                .keyboardShortcut("l")
            Divider()
        }
        CommandMenu("Twiddles") {
            Button("Apply Checked") { Task { await store.applyChecked() } }
                .keyboardShortcut(.return)
                .disabled(!store.canApply)
            Button("Revert to macOS Default") { Task { await store.revertHighlighted() } }
                .keyboardShortcut(.delete)
                .disabled(!store.canRevert)
            Divider()
            Button("Check All") { store.checkAllPending() }
                .keyboardShortcut("a", modifiers: [.command, .shift])
            Button("Uncheck All") { store.uncheckAll() }
                .keyboardShortcut("d", modifiers: [.command, .shift])
            Divider()
            Button("Refresh") { store.refresh() }
                .keyboardShortcut("r")
        }
    }
}
