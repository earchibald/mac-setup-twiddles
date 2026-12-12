import SwiftUI

struct TwiddleRow: View {
    @Environment(TwiddleStore.self) private var store
    let twiddle: Twiddle

    private var status: TwiddleStatus { store.status(of: twiddle) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            indicator
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(twiddle.title)
                Text(twiddle.detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                if case .failed(let message) = status {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.red)
                        .textSelection(.enabled)
                } else if status != .applied, !twiddle.footnotes.isEmpty {
                    Text(twiddle.footnotes.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer(minLength: 12)
            if twiddle.needsAdmin, status != .applied {
                Image(systemName: "lock")
                    .foregroundStyle(.secondary)
                    .help("Asks for an administrator password")
                    .accessibilityHidden(true)
            }
            if status == .applied {
                Text("Applied")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityValue)
    }

    @ViewBuilder
    private var indicator: some View {
        switch status {
        case .applied:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .running:
            ProgressView()
                .controlSize(.small)
        case .pending, .failed:
            Toggle(twiddle.title, isOn: isChecked)
                .toggleStyle(.checkbox)
                .labelsHidden()
        }
    }

    private var isChecked: Binding<Bool> {
        Binding {
            store.checked.contains(twiddle.id)
        } set: { newValue in
            if newValue {
                store.checked.insert(twiddle.id)
            } else {
                store.checked.remove(twiddle.id)
            }
        }
    }

    private var accessibilityValue: String {
        switch status {
        case .applied: "Applied"
        case .running: "In progress"
        case .failed: "Failed"
        case .pending: store.checked.contains(twiddle.id) ? "Checked" : "Unchecked"
        }
    }
}
