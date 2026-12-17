import SwiftUI

// Statyczne światło bez odczytu czujników ruchu.
struct GlassHighlight: View {
    var tint: Color = Color("GlassHighlight")
    var center: UnitPoint = .topLeading
    var intensity: Double = AppTheme.highlightOpacity
    var radius: CGFloat? = nil

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @Environment(\.colorSchemeContrast) private var contrast

    init(tint: Color = Color("GlassHighlight"), center: UnitPoint = .topLeading, intensity: Double = AppTheme.highlightOpacity, radius: CGFloat? = nil) {
        self.tint = tint
        self.center = center
        self.intensity = intensity
        self.radius = radius
    }

    var body: some View {
        GeometryReader { proxy in
            RadialGradient(
                stops: [
                    .init(color: tint.opacity(reduceTransparency || contrast == .increased ? 0 : intensity), location: 0),
                    .init(color: tint.opacity(reduceTransparency || contrast == .increased ? 0 : intensity * 0.42), location: 0.38),
                    .init(color: tint.opacity(0), location: 1)
                ],
                center: center,
                startRadius: 0,
                endRadius: max(1, radius ?? (max(proxy.size.width, proxy.size.height) * 1.25))
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
