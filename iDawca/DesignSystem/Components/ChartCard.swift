import SwiftUI

// Obudowa wykresu; model i Swift Charts pozostają w widoku funkcjonalnym.
struct ChartCard<Content: View>: View {
    let title: String
    var icon: String?
    var subtitle: String?
    private let content: Content

    init(title: String, icon: String? = "chart.xyaxis.line", subtitle: String? = nil,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        AtmosphericGlassCard {
            VStack(alignment: .leading, spacing: AppSpacing.medium) {
                CardHeader(title: title, icon: icon)
                if let subtitle {
                    Text(subtitle).font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
                content
            }
        }
    }
}
