import SwiftUI
import Foundation

struct VisitsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedYear: Int? = nil
    @State private var expandedVisits: Set<String> = []

    private let visits = Visit.samples

    private var years: [Int] {
        Array(Set(visits.map(\.year))).sorted(by: >)
    }

    private var visibleYears: [Int] {
        selectedYear.map { [$0] } ?? years
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.section) {
                    Text("Historia wizyt w RCKiK Poznań")
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))

                    yearFilter

                    ForEach(visibleYears, id: \.self) { year in
                        yearSection(year)
                    }
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.small)
                .padding(.bottom, AppSpacing.section)
            }
            .background { AtmosphericBackground(showsAccentGlow: true) }
            .tint(Color("AccentColor"))
            .navigationTitle("Wizyty")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var yearFilter: some View {
        ScrollView(.horizontal) {
            HStack(spacing: AppSpacing.tiny) {
                filterButton("Wszystkie", year: nil)
                ForEach(years, id: \.self) { year in
                    filterButton(String(year), year: year)
                }
            }
        }
        .scrollIndicators(.hidden)
        .accessibilityLabel("Filtr roku")
    }

    private func filterButton(_ title: String, year: Int?) -> some View {
        let isSelected = selectedYear == year

        return Button {
            withAnimation(reduceMotion ? nil : AppTheme.standardAnimation) {
                selectedYear = year
                expandedVisits.removeAll()
            }
        } label: {
            Text(title)
                .font(AppTypography.supporting.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color("AccentColor") : Color("TextSecondary"))
                .padding(.horizontal, AppSpacing.screen)
                .frame(minHeight: 44)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color("SurfaceElevated"))
                            .overlay {
                                Capsule()
                                    .strokeBorder(Color("AccentColor"), lineWidth: AppTheme.borderWidth)
                            }
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func yearSection(_ year: Int) -> some View {
        let items = visits.filter { $0.year == year }.sorted { $0.id > $1.id }

        return VStack(alignment: .leading, spacing: AppSpacing.medium) {
            SectionHeader(title: String(year), subtitle: nil, actionTitle: nil, action: nil)
                .accessibilityAddTraits(.isHeader)

            AtmosphericGlassCard(
                cornerRadius: AppTheme.cardRadius,
                padding: AppSpacing.card,
                glow: nil
            ) {
                VStack(spacing: 0) {
                    ForEach(items) { visit in
                        visitRow(visit)
                        if visit.id != items.last?.id {
                            Rectangle()
                                .fill(Color("GlassBorder"))
                                .frame(height: AppTheme.borderWidth)
                        }
                    }
                }
            }
        }
    }

    private func visitRow(_ visit: Visit) -> some View {
        let expanded = expandedVisits.contains(visit.id)

        return DisclosureGroup(
            isExpanded: Binding(
                get: { expandedVisits.contains(visit.id) },
                set: { value in
                    withAnimation(reduceMotion ? nil : AppTheme.standardAnimation) {
                        if value {
                            expandedVisits.insert(visit.id)
                        } else {
                            expandedVisits.remove(visit.id)
                        }
                    }
                }
            )
        ) {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                Rectangle()
                    .fill(Color("GlassBorder"))
                    .frame(height: AppTheme.borderWidth)
                LabeledContent {
                    Text(visit.title)
                        .foregroundStyle(Color("TextPrimary"))
                } label: {
                    Text("Data wizyty")
                        .foregroundStyle(Color("TextSecondary"))
                }
                LabeledContent {
                    Text("RCKiK Poznań")
                        .foregroundStyle(Color("TextPrimary"))
                } label: {
                    Text("Centrum")
                        .foregroundStyle(Color("TextSecondary"))
                }
                Text("Brak dodatkowych danych wizyty.")
                    .font(AppTypography.annotation)
                    .foregroundStyle(Color("TextSecondary"))
            }
            .font(AppTypography.supporting)
            .foregroundStyle(Color("TextPrimary"))
            .padding(.top, AppSpacing.small)
        } label: {
            HStack(spacing: AppSpacing.medium) {
                Image(systemName: "calendar")
                    .font(.title3)
                    .foregroundStyle(Color("AccentColor"))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                    Text(visit.title)
                        .font(AppTypography.body.weight(.medium))
                        .foregroundStyle(Color("TextPrimary"))
                    Text("Wizyta w RCKiK")
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .tint(Color("AccentColor"))
        .padding(.vertical, AppSpacing.small)
        .accessibilityValue(expanded ? "Rozwinięta" : "Zwinięta")
    }
}

// Statyczne dane prototypu. W przyszłości można zastąpić je danymi API.
private struct Visit: Identifiable {
    let year: Int
    let month: Int
    let day: Int

    var id: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var title: String {
        let months = ["stycznia", "lutego", "marca", "kwietnia", "maja", "czerwca",
                      "lipca", "sierpnia", "września", "października", "listopada", "grudnia"]
        return "\(day) \(months[month - 1]) \(year)"
    }

    static let samples: [Visit] = [
        .init(year: 2026, month: 12, day: 14),
        .init(year: 2026, month: 9, day: 30),
        .init(year: 2026, month: 7, day: 13),
        .init(year: 2026, month: 4, day: 29),
        .init(year: 2026, month: 2, day: 25),
        .init(year: 2025, month: 12, day: 3),
        .init(year: 2025, month: 8, day: 27),
        .init(year: 2025, month: 6, day: 24),
        .init(year: 2025, month: 3, day: 27),
        .init(year: 2024, month: 12, day: 5),
        .init(year: 2024, month: 9, day: 16),
        .init(year: 2024, month: 6, day: 11),
        .init(year: 2024, month: 4, day: 10),
        .init(year: 2024, month: 1, day: 9)
    ]
}

#Preview("Jasny") {
    VisitsView()
        .preferredColorScheme(.light)
}

#Preview("Ciemny") {
    VisitsView()
        .preferredColorScheme(.dark)
}
