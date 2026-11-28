import SwiftData
import SwiftUI

struct TuitionsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Tuition.sortOrder) private var tuitions: [Tuition]
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    @State private var showingNew = false

    private var active: [Tuition] { tuitions.filter { !$0.isArchived } }
    private var archived: [Tuition] { tuitions.filter(\.isArchived) }

    var body: some View {
        NavigationStack {
            List {
                if tuitions.isEmpty {
                    Section {
                        Button {
                            showingNew = true
                        } label: {
                            Label("Add your first tuition", systemImage: "plus.circle.fill")
                        }
                    } footer: {
                        Text("Each tuition has a rate per class and a weekly routine.")
                    }
                }
                if !active.isEmpty {
                    Section {
                        ForEach(active) { row($0) }
                            .onMove(perform: move)
                    } header: {
                        Text("Active")
                    }
                }
                if !archived.isEmpty {
                    Section {
                        ForEach(archived) { row($0) }
                    } header: {
                        Text("Paused or finished")
                    } footer: {
                        Text("These keep their history and earnings but no longer add new classes.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Tuitions")
            .navigationDestination(for: Tuition.self) { TuitionDetailView(tuition: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !active.isEmpty { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNew = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("New tuition")
                }
            }
            .sheet(isPresented: $showingNew) { TuitionEditorView(tuition: nil) }
        }
        .tint(Theme.pink)
    }

    private func row(_ tuition: Tuition) -> some View {
        NavigationLink(value: tuition) {
            HStack(spacing: 12) {
                Circle()
                    .fill(tuition.color.color)
                    .frame(width: 12, height: 12)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tuition.name)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    if !tuition.detail.isEmpty {
                        Text(tuition.detail)
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                    }
                    Text(tuition.routineDescription)
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(tuition.rate.money(currency))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.pink)
                        .monospacedDigit()
                    Text("per class")
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.vertical, 4)
        }
        .listRowBackground(Theme.card)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = active
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, tuition) in ordered.enumerated() { tuition.sortOrder = index }
        try? context.save()
    }
}
