import SwiftUI

// Tło umieszczane pod zawartością ekranu, nie nad nią.
struct AtmosphericBackground: View {
    var showsAccentGlow = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    @Environment(\.colorScheme) private var scheme

    init(showsAccentGlow: Bool = false) {
        self.showsAccentGlow = showsAccentGlow
    }

    var body: some View {
        ZStack {
            Color("BackgroundPrimary")
            if !reduceTransparency && contrast != .increased {
                // Wspólne światło otoczenia widoczne przez powierzchnie szkła.
                LinearGradient(colors: [Color("BackgroundSecondary").opacity(0.65), Color("BackgroundPrimary").opacity(0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                GlassHighlight(center: UnitPoint(x: -0.15, y: 0.25), intensity: scheme == .dark ? 0.18 : 0.10)
                if showsAccentGlow {
                    GlassHighlight(tint: Color("BloodRedGlow"), center: .topTrailing, intensity: AppTheme.accentGlowOpacity)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
