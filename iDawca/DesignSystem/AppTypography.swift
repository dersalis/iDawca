import SwiftUI

// Bazowe style; komponenty skalują rozmiary przez Dynamic Type.
enum AppTypography {
    static let screenTitle = Font.largeTitle.weight(.regular)
    static let sectionTitle = Font.title2.weight(.medium)
    static let cardTitle = Font.subheadline.weight(.regular)
    static let body = Font.body
    static let supporting = Font.footnote
    static let annotation = Font.caption
    static func metric(size: CGFloat) -> Font {
        .system(size: size, weight: .light).monospacedDigit()
    }
}
