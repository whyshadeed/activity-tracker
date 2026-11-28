import SwiftUI

struct StatTile: View {
    let title: String
    let value: String
    var symbol: String?
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(tint)
                }
                Text(title)
                    .foregroundStyle(.secondary)
            }
            .font(.footnote.weight(.medium))
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

extension Optional where Wrapped == Double {
    /// "72%" or an em dash when there is nothing to measure.
    var percentText: String {
        guard let value = self else { return "—" }
        return value.formatted(.percent.precision(.fractionLength(0)))
    }
}
