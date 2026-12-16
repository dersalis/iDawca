import SwiftUI

// Statyczne światło bez odczytu czujników ruchu.
struct GlassHighlight: View {
    var tint: Color = Color("GlassHighlight")
    var center: UnitPoint = .topLeading
    var intensity: Double = AppTheme.highlightOpacity

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    init(tint: Color = Color("GlassHighlight"), center: UnitPoint = .topLeading, intensity: Double = AppTheme.highlightOpacity) {
        self.tint = tint
        self.center = center
        self.intensity = intensity
    }

    var body: some View {
        GeometryReader { proxy in
            RadialGradient(
                colors: [tint.opacity(reduceTransparency ? 0 : intensity), tint.opacity(0)],
                center: center,
                startRadius: 0,
                endRadius: max(1, max(proxy.size.width, proxy.size.height) * 0.8)
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
