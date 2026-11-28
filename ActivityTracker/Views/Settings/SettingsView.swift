import SwiftUI

struct SettingsView: View {
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    private var codes: [String] {
        let preferred = [AppSettings.defaultCurrency, "INR", "USD", "GBP", "EUR", "AUD", "CAD", "SGD", "AED", "NPR", "BDT", "PKR", "LKR"]
        var seen = Set<String>()
        let all = preferred + Locale.commonISOCurrencyCodes.sorted()
        return all.filter { seen.insert($0).inserted }
    }

    var body: some View {
        Form {
            Section {
                Picker("Currency", selection: $currency) {
                    ForEach(codes, id: \.self) { code in
                        Text(label(for: code)).tag(code)
                    }
                }
                .pickerStyle(.navigationLink)
                LabeledContent("Example", value: Decimal(1500).money(currency))
            } header: {
                Text("Money")
            } footer: {
                Text("Used for rates and earnings everywhere in the app.")
            }

            Section("Your data") {
                Text("Your tuitions and classes are stored only on this iPhone. There is no account and nothing is uploaded.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Settings")
    }

    private func label(for code: String) -> String {
        let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
        return "\(code) – \(name)"
    }
}
