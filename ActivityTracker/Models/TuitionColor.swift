import SwiftUI

/// Cool-toned colours that sit well next to the app's pink.
enum TuitionColor: String, CaseIterable, Identifiable, Codable {
    case rose, berry, plum, lilac, periwinkle, sky, teal, sage, slate

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .rose: Color(light: 0xD0568C, dark: 0xF07EAE)
        case .berry: Color(light: 0xA8326B, dark: 0xE0679E)
        case .plum: Color(light: 0x7E3F8F, dark: 0xC387D4)
        case .lilac: Color(light: 0x9C7BD6, dark: 0xB9A0EE)
        case .periwinkle: Color(light: 0x6577D6, dark: 0x93A0F0)
        case .sky: Color(light: 0x3E8FCB, dark: 0x6FB6EA)
        case .teal: Color(light: 0x2F978C, dark: 0x5CCAB9)
        case .sage: Color(light: 0x6E9A78, dark: 0x9CC6A3)
        case .slate: Color(light: 0x5F6878, dark: 0x9AA3B4)
        }
    }

    var name: String { rawValue.capitalized }
}
