import SwiftUI

struct ActivityLogView: View {
    let log: ActivityLog

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    if log.entries.isEmpty {
                        Text("Nothing has been changed yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(log.entries) { entry in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(entry.date, format: .dateTime.hour().minute().second())
                                .foregroundStyle(.tertiary)
                            Text(entry.text)
                                .foregroundStyle(color(for: entry.kind))
                                .textSelection(.enabled)
                        }
                        .id(entry.id)
                    }
                }
                .font(.callout.monospaced())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .onChange(of: log.entries.count) {
                if let last = log.entries.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
        .background(.background.secondary)
        .accessibilityLabel("Activity log")
    }

    private func color(for kind: LogEntry.Kind) -> Color {
        switch kind {
        case .info: .primary
        case .success: .green
        case .failure: .red
        case .output: .secondary
        }
    }
}
