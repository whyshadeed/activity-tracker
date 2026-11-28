import SwiftData
import SwiftUI

/// A list of classes with one-tap marking, a postpone sheet and haptics.
struct SessionList: View {
    let items: [SessionItem]
    var showDate = false

    @Environment(\.modelContext) private var context
    @State private var postponing: SessionItem?
    @State private var tapCount = 0

    var body: some View {
        VStack(spacing: 8) {
            ForEach(items) { item in
                SessionRow(
                    item: item,
                    showDate: showDate,
                    onToggle: {
                        withAnimation(.snappy) { SessionActions.toggleDone(item.occurrence, tuition: item.tuition, in: context) }
                        tapCount += 1
                    },
                    onStatus: { status in
                        withAnimation(.snappy) { SessionActions.setStatus(status, for: item.occurrence, tuition: item.tuition, in: context) }
                        tapCount += 1
                    },
                    onPostpone: { postponing = item },
                    onRemove: {
                        withAnimation(.snappy) { SessionActions.remove(item.occurrence, tuition: item.tuition, in: context) }
                    }
                )
                .transition(.opacity)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: tapCount)
        .sheet(item: $postponing) { PostponeSheet(item: $0) }
    }
}
