import SwiftUI

// Wspólne parametry optyczne; kolory pochodzą z Assets.
enum AppTheme {
    static let cardRadius: CGFloat = 24
    static let compactRadius: CGFloat = 22
    // Cienka krawędź ogranicza efekt obrysowanego panelu.
    static let borderWidth: CGFloat = 0.35
    // Rozproszony refleks satynowego szkła.
    static let highlightOpacity = 0.16
    // Stonowany refleks koloru marki.
    static let accentGlowOpacity = 0.10
    static let standardAnimation = Animation.easeInOut(duration: 0.25)
}
