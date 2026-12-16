import NebulaUI

// The demo's colors. Each has a light and a dark value, and the page follows the
// system's appearance (`.preferredColorScheme(nil)` on the document).
extension Color {
    static let pageBackground = Color(light: Color("#f8fafc"), dark: Color("#0f172a"))
    static let pageText = Color(light: Color("#0f172a"), dark: Color("#f1f5f9"))
    static let mutedText = Color(light: Color("#475569"), dark: Color("#94a3b8"))
    static let cardBackground = Color(light: .white, dark: Color("#1e293b"))
    static let cardBorder = Color(light: Color("#e2e8f0"), dark: Color("#334155"))
    /// Indigo, lighter in dark mode so it stands out on the dark background.
    static let brand = Color(light: Color("#4f46e5"), dark: Color("#818cf8"))
}

extension AttributedHTML {
    /// The demo's cards.
    func card() -> Self {
        padding(24)
            .background(.cardBackground)
            .cornerRadius(12)
            .border(.cardBorder)
            .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
    }
}
