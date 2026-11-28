import Foundation

enum AppSettings {
    static let currencyKey = "currencyCode"
    static var defaultCurrency: String { Locale.current.currency?.identifier ?? "USD" }
}

extension Decimal {
    func money(_ code: String) -> String {
        formatted(.currency(code: code).precision(.fractionLength(0...2)))
    }
}
