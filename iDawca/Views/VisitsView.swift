import SwiftUI
import Foundation

struct VisitsView: View {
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
                LazyVStack(alignment: .leading, spacing: 20) {
                    Text("Historia wizyt w RCKiK Poznań")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    yearFilter

                    ForEach(visibleYears, id: \.self) { year in
                        yearSection(year)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Wizyty")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var yearFilter: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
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
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedYear = year
                expandedVisits.removeAll()
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color(uiColor: .secondarySystemFill))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func yearSection(_ year: Int) -> some View {
        let items = visits.filter { $0.year == year }.sorted { $0.id > $1.id }

        return VStack(alignment: .leading, spacing: 12) {
            Text(String(year))
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(items) { visit in
                    visitRow(visit)
                    if visit.id != items.last?.id {
                        Divider()
                            .padding(.horizontal, 16)
                    }
                }
            }
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func visitRow(_ visit: Visit) -> some View {
        let expanded = expandedVisits.contains(visit.id)

        return DisclosureGroup(
            isExpanded: Binding(
                get: { expandedVisits.contains(visit.id) },
                set: { value in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if value {
                            expandedVisits.insert(visit.id)
                        } else {
                            expandedVisits.remove(visit.id)
                        }
                    }
                }
            )
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Divider()
                LabeledContent("Data wizyty", value: visit.title)
                LabeledContent("Centrum", value: "RCKiK Poznań")
                Text("Brak dodatkowych danych wizyty.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .padding(.top, 8)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    Text(visit.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text("Wizyta w RCKiK")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .tint(Color.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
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
