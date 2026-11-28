import SwiftUI

/// A full-width row: one tap anywhere marks the activity done (or undoes it).
struct ActivityRow: View {
    let activity: Activity
    let isCompleted: Bool
    var subtitle: String?
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 14) {
                ActivityIcon(symbol: activity.symbol, color: activity.color.color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(activity.name)
                        .font(.headline)
                        .strikethrough(isCompleted, color: .secondary)
                        .foregroundStyle(isCompleted ? .secondary : .primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30))
                    .foregroundStyle(isCompleted ? activity.color.color : Color.secondary.opacity(0.4))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isCompleted ? activity.color.color.opacity(0.12) : Color(.secondarySystemGroupedBackground))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isCompleted ? "Done" : "Not done")
        .accessibilityHint(isCompleted ? "Double tap to undo" : "Double tap to mark as done")
    }
}
