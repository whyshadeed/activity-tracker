import SwiftData
import SwiftUI

/// First-launch screen: pick starter activities or create your own.
struct StarterView: View {
    var onAddCustom: () -> Void

    @Environment(\.modelContext) private var context
    @State private var selected: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "checklist")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.accentColor)
                Text("Build your daily routine")
                    .font(.title.bold())
                Text("Pick a few to start with. You can change names, days and times later.")
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 10) {
                ForEach(ActivityTemplate.starters) { template in
                    let isOn = selected.contains(template.id)
                    Button {
                        if isOn { selected.remove(template.id) } else { selected.insert(template.id) }
                    } label: {
                        HStack(spacing: 14) {
                            ActivityIcon(symbol: template.symbol, color: template.color.color)
                            VStack(alignment: .leading) {
                                Text(template.name).font(.headline)
                                Text(Schedule.describe(template.weekdays))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .font(.title2)
                                .foregroundStyle(isOn ? Color.accentColor : Color.secondary.opacity(0.4))
                        }
                        .padding(14)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                addSelected()
            } label: {
                Text(selected.isEmpty ? "Select activities above" : "Add \(selected.count) activities")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selected.isEmpty)

            Button("Create my own activity", systemImage: "plus", action: onAddCustom)
                .frame(maxWidth: .infinity)
        }
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func addSelected() {
        let templates = ActivityTemplate.starters.filter { selected.contains($0.id) }
        for (index, template) in templates.enumerated() {
            context.insert(template.makeActivity(sortOrder: index))
        }
        try? context.save()
    }
}
