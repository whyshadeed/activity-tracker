import SwiftUI

/// One class. Tap the row to mark it done (tap again to undo); the ⋯ menu has the other statuses.
struct SessionRow: View {
    let item: SessionItem
    var showDate = false
    let onToggle: () -> Void
    let onStatus: (SessionStatus) -> Void
    let onPostpone: () -> Void
    let onRemove: () -> Void

    private var occurrence: Occurrence { item.occurrence }
    private var tuition: Tuition { item.tuition }
    private var status: SessionStatus { occurrence.status }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onToggle) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(tuition.color.color)
                        .frame(width: 5, height: 42)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(tuition.name)
                            .font(.headline)
                            .foregroundStyle(status == .cancelled ? Theme.muted : Theme.ink)
                            .strikethrough(status == .cancelled, color: Theme.muted)
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    if status != .pending {
                        Text(statusText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.color(for: status))
                            .lineLimit(1)
                    }

                    Image(systemName: Theme.symbol(for: status))
                        .font(.system(size: 28))
                        .foregroundStyle(status == .pending ? Theme.line : Theme.color(for: status))
                        .contentTransition(.symbolEffect(.replace))
                }
                .padding(.vertical, 12)
                .padding(.leading, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(tuition.name), \(subtitle)")
            .accessibilityValue(status.label)
            .accessibilityHint(status == .completed ? "Double tap to undo" : "Double tap to mark as done")

            Menu {
                menuItems
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 40, height: 52)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("More options for \(tuition.name)")
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(status == .completed ? Theme.pinkSoft : Theme.card)
        )
        .contextMenu { menuItems }
    }

    @ViewBuilder
    private var menuItems: some View {
        if status != .completed {
            Button("Mark as done", systemImage: "checkmark.circle") { onStatus(.completed) }
        }
        Button("Postpone…", systemImage: "arrow.uturn.right") { onPostpone() }
        if status != .cancelled {
            Button("Cancelled", systemImage: "xmark.circle") { onStatus(.cancelled) }
        }
        if status != .pending {
            Button("Clear status", systemImage: "arrow.counterclockwise") { onStatus(.pending) }
        }
        if occurrence.isExtra {
            Button("Remove this class", systemImage: "trash", role: .destructive) { onRemove() }
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if showDate { parts.append(occurrence.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))) }
        parts.append(TimeText.format(occurrence.minuteOfDay))
        if !tuition.detail.isEmpty { parts.append(tuition.detail) }
        if let from = occurrence.movedFrom {
            parts.append("Make-up for \(from.formatted(.dateTime.day().month(.abbreviated)))")
        } else if occurrence.isExtra {
            parts.append("Extra class")
        }
        return parts.joined(separator: " · ")
    }

    private var statusText: String {
        if status == .postponed, let to = occurrence.rescheduledTo {
            return "→ \(to.formatted(.dateTime.weekday(.abbreviated).day()))"
        }
        return status.label
    }
}
