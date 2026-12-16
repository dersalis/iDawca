import SwiftUI

struct MetricCard: View {
    let title: String
    let value: String
    var unit: String? = nil
    var icon: String? = nil
    var subtitle: String? = nil
    var tint: Color = .accentColor
    var glow: Color? = nil
    var size: MetricValue.Size = .compact

    var body: some View {
        AtmosphericGlassCard(cornerRadius: AppTheme.compactRadius, glow: glow) {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                CardHeader(title: title, icon: icon, tint: tint)
                MetricValue(value: value, unit: unit, size: size)
                if let subtitle {
                    Text(subtitle).font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Metrics") {
    MetricCard(title: "Oddana krew", value: "5,85", unit: "l", icon: "drop", glow: Color("BloodRedGlow"))
        .padding()
}
