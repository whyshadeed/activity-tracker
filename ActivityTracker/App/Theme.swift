import SwiftUI
import UIKit

/// Cool rose pink as the main colour, white as the second, on a faintly cool background.
enum Theme {
    static let pink = Color(light: 0xC94F86, dark: 0xF07EAE)
    static let pinkDeep = Color(light: 0x9C3A6E, dark: 0xC9578E)
    static let pinkSoft = Color(light: 0xF7E4EE, dark: 0x3A2331)
    static let background = Color(light: 0xF6F4F8, dark: 0x111014)
    static let card = Color(light: 0xFFFFFF, dark: 0x1E1A22)
    static let ink = Color(light: 0x241B2B, dark: 0xF5EFF5)
    static let muted = Color(light: 0x77707E, dark: 0xA8A0AE)
    static let line = Color(light: 0xEAE5EE, dark: 0x302A35)
    /// Text and icons drawn on pink.
    static let onPink = Color.white

    static let done = pink
    static let postponed = Color(light: 0x6577D6, dark: 0x93A0F0)
    static let cancelled = Color(light: 0x9A93A0, dark: 0x7D7683)

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [pink, pinkDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func color(for status: SessionStatus) -> Color {
        switch status {
        case .pending: muted
        case .completed: done
        case .postponed: postponed
        case .cancelled: cancelled
        }
    }

    static func symbol(for status: SessionStatus) -> String {
        switch status {
        case .pending: "circle"
        case .completed: "checkmark.circle.fill"
        case .postponed: "arrow.uturn.right.circle.fill"
        case .cancelled: "xmark.circle.fill"
        }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// White rounded card used across the app.
struct CardBackground: ViewModifier {
    var radius: CGFloat = 18

    func body(content: Content) -> some View {
        content.background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension View {
    func card(radius: CGFloat = 18) -> some View { modifier(CardBackground(radius: radius)) }
}
