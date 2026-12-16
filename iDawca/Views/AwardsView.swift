import SwiftUI
import Foundation

struct AwardsView: View {
    // Dane statyczne do czasu integracji z portalem eDawca.
    private let donatedMilliliters = 5_850

    private let badges: [DonationBadge] = [
        .init(id: "third", title: "Zasłużony Honorowy Dawca Krwi III stopnia", threshold: 6_000, color: Color(red: 0.78, green: 0.48, blue: 0.32)),
        .init(id: "second", title: "Zasłużony Honorowy Dawca Krwi II stopnia", threshold: 12_000, color: .gray),
        .init(id: "first", title: "Zasłużony Honorowy Dawca Krwi I stopnia", threshold: 18_000, color: Color(red: 0.78, green: 0.59, blue: 0.12)),
        .init(id: "national", title: "Honorowy Dawca Krwi – Zasłużony dla Zdrowia Narodu", threshold: 20_000, color: .purple)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Twoja droga honorowego dawcy krwi")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ForEach(badges) { badge in
                    DonationBadgeCard(badge: badge, donatedMilliliters: donatedMilliliters)
                }

                Text("Osiągnięcie progu ilościowego nie oznacza automatycznego nadania odznaczenia.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 700)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Odznaki")
        .navigationBarTitleDisplayMode(.large)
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
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "medal")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(badge.color)
                    .frame(width: 32)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(badge.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Próg: \(liters(badge.threshold)) litrów")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    percentageLabel
                    Spacer(minLength: 8)
                    volumeLabel
                }
                VStack(alignment: .leading, spacing: 4) {
                    percentageLabel
                    volumeLabel
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(uiColor: .tertiarySystemFill))
                    Capsule().fill(Color.accentColor)
                        .frame(width: geometry.size.width * CGFloat(progress))
                }
            }
            .frame(height: 8)
            .accessibilityHidden(true)

            Text(remainingText)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var percentageLabel: some View {
        Text(percentage)
            .font(.system(.largeTitle, design: .default, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(.primary)
    }

    private var volumeLabel: some View {
        Text("\(liters(donatedMilliliters)) / \(liters(badge.threshold)) l")
            .font(.subheadline.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(.primary)
    }
}

#Preview("Jasny") {
    NavigationStack { AwardsView() }
        .preferredColorScheme(.light)
}

#Preview("Ciemny") {
    NavigationStack { AwardsView() }
        .preferredColorScheme(.dark)
}
