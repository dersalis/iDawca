import SwiftUI

// Wspólna przestrzeń oświetlenia dla grupy kafelków.
// Poza grupą każdy kafelek zachowuje dotychczasowe oświetlenie.
enum AtmosphericGridLighting {
    static let coordinateSpace = "AtmosphericGridLighting"
}

private struct AtmosphericGridSizeKey: EnvironmentKey {
    static let defaultValue: CGSize? = nil
}

extension EnvironmentValues {
    var atmosphericGridSize: CGSize? {
        get { self[AtmosphericGridSizeKey.self] }
        set { self[AtmosphericGridSizeKey.self] = newValue }
    }
}

// Przeliczenie współrzędnych wspólnego światła na lokalne współrzędne kafelka.
private struct AtmosphericLightGeometry {
    let gridSize: CGSize
    let cardFrame: CGRect

    func localPoint(x: CGFloat, y: CGFloat) -> UnitPoint {
        UnitPoint(
            x: (x * gridSize.width - cardFrame.minX) / max(1, cardFrame.width),
            y: (y * gridSize.height - cardFrame.minY) / max(1, cardFrame.height)
        )
    }

    var start: UnitPoint { localPoint(x: 0, y: 0) }
    var end: UnitPoint { localPoint(x: 1, y: 1) }
    var center: UnitPoint { localPoint(x: -0.05, y: -0.15) }
    var radius: CGFloat { max(gridSize.width, gridSize.height) * 1.25 }
}

// Wspólna powierzchnia dla treści dowolnego typu.
struct AtmosphericGlassCard<Content: View>: View {
    var cornerRadius: CGFloat
    var padding: CGFloat
    var glow: Color?
    private let content: Content
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme
    @Environment(\.atmosphericGridSize) private var gridSize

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
                } else if let gridSize, gridSize.width > 0, gridSize.height > 0 {
                    GeometryReader { proxy in
                        let lighting = AtmosphericLightGeometry(
                            gridSize: gridSize,
                            cardFrame: proxy.frame(in: .named(AtmosphericGridLighting.coordinateSpace))
                        )
                        glassSurface(lighting: lighting)
                    }
                } else {
                    glassSurface(lighting: nil)
                }
            }
            .overlay {
                if let gridSize, gridSize.width > 0, gridSize.height > 0,
                   !reduceTransparency, contrast != .increased {
                    GeometryReader { proxy in
                        let lighting = AtmosphericLightGeometry(
                            gridSize: gridSize,
                            cardFrame: proxy.frame(in: .named(AtmosphericGridLighting.coordinateSpace))
                        )
                        edge(lighting: lighting)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                } else {
                    edge(lighting: nil)
                }
            }
    }

    private func glassSurface(lighting: AtmosphericLightGeometry?) -> some View {
        // Współrzędne gradientu i refleksu odnoszą się do całej siatki.
        shape.fill(.ultraThinMaterial)
            .overlay {
                shape.fill(Color("GlassSurface").opacity(scheme == .dark ? 0.30 : 0.45))
            }
            .overlay {
                shape.fill(LinearGradient(
                    colors: [Color("GlassGradientStart").opacity(0.28), Color("GlassGradientMiddle").opacity(0.12), Color("GlassGradientEnd").opacity(0.22)],
                    startPoint: lighting?.start ?? .topLeading,
                    endPoint: lighting?.end ?? .bottomTrailing
                ))
            }
            .overlay {
                GlassHighlight(
                    center: lighting?.center ?? UnitPoint(x: -0.05, y: -0.15),
                    intensity: AppTheme.highlightOpacity,
                    radius: lighting?.radius
                )
                .clipShape(shape)
            }
            .overlay {
                if let glow {
                    GlassHighlight(tint: glow, center: .topTrailing, intensity: AppTheme.accentGlowOpacity)
                        .clipShape(shape)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func edge(lighting: AtmosphericLightGeometry?) -> some View {
        shape.strokeBorder(
            edgeStyle(lighting: lighting),
            lineWidth: contrast == .increased ? 1 : 0.65
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func edgeStyle(lighting: AtmosphericLightGeometry?) -> AnyShapeStyle {
        if contrast == .increased {
            return AnyShapeStyle(Color("GlassBorder").opacity(0.85))
        }
        if reduceTransparency {
            return AnyShapeStyle(Color("GlassBorder").opacity(0.20))
        }
        return AnyShapeStyle(LinearGradient(
            colors: [
                Color("GlassHighlight").opacity(scheme == .dark ? 0.40 : 0.26),
                Color("GlassBorder").opacity(0.22),
                Color("GlassBorder").opacity(0.14)
            ],
            startPoint: lighting?.start ?? .topLeading,
            endPoint: lighting?.end ?? .bottomTrailing
        ))
    }

}

#Preview("Glass card") {
    AtmosphericGlassCard(glow: Color("BloodRedGlow")) {
        Text("Oddana krew").foregroundStyle(Color("TextPrimary"))
    }.padding()
}
