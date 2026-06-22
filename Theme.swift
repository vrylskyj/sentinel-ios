import SwiftUI

extension Color {
    static let bgTop = Color(hex: 0xEEF2F9)
    static let card = Color.white
    static let card2 = Color(hex: 0xF7F9FD)
    static let border = Color(hex: 0xE6EAF2)
    static let ink = Color(hex: 0x1F2733)
    static let muted = Color(hex: 0x6B7688)
    static let safe = Color(hex: 0x16A34A)
    static let safeBg = Color(hex: 0xE7F6EC)
    static let attention = Color(hex: 0xF59E0B)
    static let attentionBg = Color(hex: 0xFEF3E2)
    static let alert = Color(hex: 0xEF4444)
    static let alertBg = Color(hex: 0xFDEAEA)
    static let info = Color(hex: 0x3B82F6)
    static let infoBg = Color(hex: 0xE8F0FE)

    init(hex: UInt) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

extension View {
    /// Friendly rounded card.
    func cardStyle(_ padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(Color.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.border, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.05), radius: 12, y: 4)
    }
}

func severityColor(_ sev: String) -> Color {
    switch sev { case "CRITICAL": return .alert; case "HIGH": return .attention; default: return .info }
}
