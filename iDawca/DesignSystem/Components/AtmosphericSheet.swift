import SwiftUI

// Wspólna oprawa natywnych arkuszy; nie zastępuje prezentacji iOS.
struct AtmosphericSheet: ViewModifier {
    func body(content: Content) -> some View {
        content
            .presentationCornerRadius(AppTheme.cardRadius)
            .presentationBackground {
                AtmosphericSheetSurface()
            }
    }
}

private struct AtmosphericSheetSurface: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    private var usesOpaqueSurface: Bool {
        reduceTransparency || contrast == .increased
    }

    var body: some View {
        ZStack {
            // Tło wypełnia cały arkusz, bez wewnętrznego marginesu.
            // Za końcowy kształt i zewnętrzny cień odpowiada system iOS.
            Color(usesOpaqueSurface ? "SurfacePrimary" : "BackgroundPrimary")

            if !usesOpaqueSurface {
                AtmosphericBackground(showsAccentGlow: false)
            }
        }
        .overlay {
            // Jedna cienka krawędź, bez dodatkowej ramki ani cienia wewnętrznego.
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .strokeBorder(edgeStyle, lineWidth: contrast == .increased ? 1 : AppTheme.borderWidth)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var edgeStyle: AnyShapeStyle {
        if contrast == .increased {
            return AnyShapeStyle(Color("GlassBorder").opacity(0.85))
        }
        if reduceTransparency {
            return AnyShapeStyle(Color("GlassBorder").opacity(0.20))
        }
        return AnyShapeStyle(LinearGradient(
            colors: [
                Color("GlassHighlight").opacity(colorScheme == .dark ? 0.22 : 0.16),
                Color("GlassBorder").opacity(0.12),
                Color("GlassBorder").opacity(0.07)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ))
    }
}

extension View {
    // Stosuj wewnątrz .sheet, na głównym widoku arkusza.
    func atmosphericSheet() -> some View {
        modifier(AtmosphericSheet())
    }
}
