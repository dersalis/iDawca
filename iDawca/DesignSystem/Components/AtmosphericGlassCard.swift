import SwiftUI

// Wspólna powierzchnia dla treści dowolnego typu.
struct AtmosphericGlassCard<Content: View>: View {
    var cornerRadius: CGFloat
    var padding: CGFloat
    var glow: Color?
    private let content: Content
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    init(cornerRadius: CGFloat = AppTheme.cardRadius,
         padding: CGFloat = AppSpacing.card,
         glow: Color? = nil,
         @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.glow = glow
        self.content = content()
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if reduceTransparency || contrast == .increased {
                    shape.fill(Color("SurfacePrimary"))
                } else {
                    shape.fill(LinearGradient(colors: [Color("GlassGradientStart"), Color("GlassGradientMiddle"), Color("GlassGradientEnd")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay { GlassHighlight().clipShape(shape) }
                        .overlay {
                            if let glow {
                                GlassHighlight(tint: glow, center: .topTrailing, intensity: AppTheme.accentGlowOpacity).clipShape(shape)
                            }
                        }
                }
            }
            .overlay {
                shape.strokeBorder(
                    Color("GlassBorder").opacity(contrast == .increased ? 0.65 : (scheme == .dark ? 0.5 : 0.12)),
                    lineWidth: contrast == .increased ? 1 : AppTheme.borderWidth
                )
                .overlay {
                    if !reduceTransparency && contrast != .increased {
                        shape.strokeBorder(LinearGradient(colors: [Color("GlassHighlight").opacity(0.18), Color("GlassHighlight").opacity(0)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: AppTheme.borderWidth)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

#Preview("Glass card") {
    AtmosphericGlassCard(glow: Color("BloodRedGlow")) {
        Text("Oddana krew").foregroundStyle(Color("TextPrimary"))
    }.padding()
}
