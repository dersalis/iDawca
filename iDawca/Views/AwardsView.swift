import SwiftUI
import Foundation

struct AwardsView: View {
    // Dane statyczne do czasu integracji z portalem eDawca.
    private let donatedMilliliters = 5_850

    private let badges: [DonationBadge] = [
        .init(id: "third", title: "Zasłużony Honorowy Dawca Krwi III stopnia", threshold: 6_000, color: Color("AwardBronze")),
        .init(id: "second", title: "Zasłużony Honorowy Dawca Krwi II stopnia", threshold: 12_000, color: Color("AwardSilver")),
        .init(id: "first", title: "Zasłużony Honorowy Dawca Krwi I stopnia", threshold: 18_000, color: Color("AwardGold")),
        .init(id: "national", title: "Honorowy Dawca Krwi – Zasłużony dla Zdrowia Narodu", threshold: 20_000, color: Color("AwardNational"))
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.medium) {
                    Text("Twoja droga honorowego dawcy krwi")
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))

                    ForEach(badges) { badge in
                        DonationBadgeCard(badge: badge, donatedMilliliters: donatedMilliliters)
                    }

                    Text("Osiągnięcie progu ilościowego nie oznacza automatycznego nadania odznaczenia.")
                        .font(AppTypography.annotation)
                        .foregroundStyle(Color("TextSecondary"))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 700)
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.small)
                .padding(.bottom, AppSpacing.section)
                .frame(maxWidth: .infinity)
            }
            .background { AtmosphericBackground(showsAccentGlow: true) }
            .navigationTitle("Odznaki")
            .navigationBarTitleDisplayMode(.large)
        }
        .tint(Color("AccentColor"))
    }
}

private struct DonationBadge: Identifiable {
    let id: String
    let title: String
    let threshold: Int
    let color: Color
}

private struct DonationBadgeCard: View {
    let badge: DonationBadge
    let donatedMilliliters: Int

    private var progress: Double {
        min(1, max(0, Double(donatedMilliliters) / Double(badge.threshold)))
    }

    private var remaining: Int {
        max(0, badge.threshold - donatedMilliliters)
    }

    private func liters(_ milliliters: Int) -> String {
        (Double(milliliters) / 1_000).formatted(
            .number.precision(.fractionLength(0...3)).locale(Locale(identifier: "pl_PL"))
        )
    }

    private var percentage: String {
        progress.formatted(.percent.precision(.fractionLength(0...2)).locale(Locale(identifier: "pl_PL")))
    }

    private var remainingText: String {
        if remaining == 0 { return "Próg ilościowy osiągnięty" }
        if remaining < 1_000 { return "Pozostało \(remaining) ml" }
        return "Pozostało \(liters(remaining)) l"
    }

    var body: some View {
        AtmosphericGlassCard(
            cornerRadius: AppTheme.cardRadius,
            padding: AppSpacing.card
        ) {
            VStack(alignment: .leading, spacing: AppSpacing.medium) {
                HStack(alignment: .top, spacing: AppSpacing.medium) {
                    Image(systemName: "medal")
                        .font(.title2)
                        .foregroundStyle(badge.color)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                        CardHeader(title: badge.title, tint: Color("AccentColor"))
                        Text("Próg: \(liters(badge.threshold)) litrów")
                            .font(AppTypography.supporting)
                            .foregroundStyle(Color("TextSecondary"))
                    }
                }

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        percentageLabel
                        Spacer(minLength: AppSpacing.small)
                        volumeLabel
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                        percentageLabel
                        volumeLabel
                    }
                }

                SegmentedProgressBar(
                    progress: progress,
                    segments: 60,
                    majorEvery: 10,
                    showsIndicator: false,
                    accessibilityTitle: "Postęp do odznaczenia"
                )

                if remaining == 0 {
                    StatusIndicator(title: remainingText, status: .information)
                } else {
                    Text(remainingText)
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var percentageLabel: some View {
        MetricValue(value: percentage, size: .standard)
    }

    private var volumeLabel: some View {
        Text("\(liters(donatedMilliliters)) / \(liters(badge.threshold)) l")
            .font(AppTypography.supporting.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(Color("TextPrimary"))
    }
}

#Preview("Jasny") {
    AwardsView()
        .preferredColorScheme(.light)
}

#Preview("Ciemny") {
    AwardsView()
        .preferredColorScheme(.dark)
}
