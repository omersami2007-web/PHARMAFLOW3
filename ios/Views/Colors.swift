import SwiftUI

extension Color {
    // Approved Design System Colors
    static let pharmaPrimary = Color(hex: "091426")
    static let pharmaPrimaryContainer = Color(hex: "1e293b")
    static let pharmaSecondary = Color(hex: "505f76")
    static let pharmaSecondaryContainer = Color(hex: "d0e1fb")
    
    static let pharmaBackground = Color(hex: "fbf8fa")
    static let pharmaBackgroundDark = Color(hex: "0B0E14")
    
    static let pharmaSurface = Color(hex: "fbf8fa")
    static let pharmaSurfaceDark = Color(hex: "0B0E14")
    static let pharmaSurfaceContainerDark = Color(hex: "161B22") // Level 1 Card
    static let pharmaSurfaceContainerLowestDark = Color(hex: "090B0F")
    
    static let pharmaOnSurface = Color(hex: "1b1b1d")
    static let pharmaOnSurfaceDark = Color(hex: "E2E2EC")
    static let pharmaOnSurfaceVariant = Color(hex: "45474c")
    static let pharmaOnSurfaceVariantDark = Color(hex: "A2A6B6")
    
    static let pharmaOutline = Color(hex: "75777d")
    static let pharmaOutlineVariant = Color(hex: "c5c6cd")
    
    static let pharmaError = Color(hex: "ba1a1a")
    static let pharmaOnError = Color(hex: "FFFFFF")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, ((int >> 8) & 0xf) * 17, ((int >> 4) & 0xf) * 17, (int & 0xf) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, (int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = ((int >> 24) & 0xff, (int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
