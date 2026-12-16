import SwiftUI

// Tło umieszczane pod zawartością ekranu, nie nad nią.
struct AtmosphericBackground: View {
    var showsAccentGlow = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    init(showsAccentGlow: Bool = false) {
        self.showsAccentGlow = showsAccentGlow
    }

    var body: some View {
        ZStack {
            Color("BackgroundPrimary")
            if showsAccentGlow && !reduceTransparency && contrast != .increased {
                GlassHighlight(tint: Color("BloodRedGlow"), center: .topTrailing, intensity: 0.07)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
