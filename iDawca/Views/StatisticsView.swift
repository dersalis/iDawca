import SwiftUI
import Charts
import UIKit

// Wspólne parametry stylistyczne kafelków statystyk.
private enum StatisticsCardStyle {
    static let radius: CGFloat = 24
    static let padding: CGFloat = 16
    static let spacing: CGFloat = 10
    static let background = Color(uiColor: .secondarySystemGroupedBackground)
}

struct StatisticsView: View {
    @State private var selectedYear: Int? = nil
    @State private var activityYear = 2026

    private let years = [2024, 2025, 2026]
    private let visits = [2024: 5, 2025: 4, 2026: 5]
    private let months = ["Sty", "Lut", "Mar", "Kwi", "Maj", "Cze", "Lip", "Sie", "Wrz", "Paź", "Lis", "Gru"]
    // Dane demonstracyjne. Rok 2026 odpowiada zatwierdzonemu prototypowi.
    private let activeMonths: [Int: Set<Int>] = [2024: [1, 3, 5, 8, 11], 2025: [2, 5, 8, 11], 2026: [1, 3, 6, 8, 11]]
    private let intervals = [63, 75, 79, 75]
    private let intervalMonths = ["Kwi", "Lip", "Wrz", "Gru"]

    private var visitCount: Int {
        selectedYear.map { visits[$0, default: 0] } ?? visits.values.reduce(0, +)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: StatisticsCardStyle.spacing) {
                Text("Twoje krwiodawstwo w liczbach")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                yearFilter
                summary
                visitsChart
                annualSummary
                regularity
                activity
                Text("Stan danych: 14.12.2026")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Statystyki")
    }

    private var yearFilter: some View {
        HStack(spacing: 4) {
            StatisticsFilterButton(label: "Wszystkie", selected: selectedYear == nil) { selectedYear = nil }
            ForEach(Array(years.reversed()), id: \.self) { year in
                StatisticsFilterButton(label: String(year), selected: selectedYear == year) { selectedYear = year }
            }
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            StatisticsMetricCard(symbol: "drop", label: "Oddana krew", value: "5,85 l", detail: "Cała historia")
            StatisticsMetricCard(symbol: "calendar.badge.checkmark", label: "Liczba wizyt", value: String(visitCount), detail: selectedYear.map { String($0) } ?? "Cała historia")
        }
    }

    private var visitsChart: some View {
        StatisticsPanel(title: "Liczba wizyt", symbol: "chart.bar.xaxis") {
            Text(String(visitCount)).font(.largeTitle.weight(.regular)).monospacedDigit()
            Chart(years, id: \.self) { year in
                BarMark(x: .value("Rok", String(year)), y: .value("Wizyty", visits[year, default: 0]), width: .ratio(0.52))
                    .foregroundStyle(Color.accentColor.opacity(selectedYear == nil || selectedYear == year ? 1 : 0.22))
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        Text(String(visits[year, default: 0])).font(.subheadline.weight(.medium)).foregroundStyle(Color.primary)
                    }
            }
            .chartYScale(domain: 0...6)
            .chartYAxis {
                AxisMarks(position: .trailing, values: Array(0...5)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    AxisValueLabel()
                }
            }
            .chartXAxis { AxisMarks { _ in AxisValueLabel() } }
            .frame(height: 210)
            .accessibilityLabel("Liczba wizyt według lat")
        }
    }

    private var annualSummary: some View {
        StatisticsPanel(title: "Liczba wizyt w poszczególnych latach", symbol: "chart.bar.xaxis") {
            ForEach(years, id: \.self) { year in
                HStack(spacing: 10) {
                    Text(String(year)).font(.subheadline).monospacedDigit()
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.accentColor)
                            .frame(width: proxy.size.width * CGFloat(visits[year, default: 0]) / 5)
                    }
                    .frame(height: 18)
                    Text(String(visits[year, default: 0])).font(.subheadline.weight(.medium)).frame(width: 24, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
            Divider().padding(.vertical, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 2), alignment: .leading, spacing: 12) {
                statistic("Średnia przerwa", "82 dni")
                statistic("Wizyty rocznie", "4,67")
                statistic("Najkrótsza przerwa", "62 dni")
                statistic("Najdłuższa przerwa", "112 dni")
            }
            Text("Cała historia wizyt · 2024–2026").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var regularity: some View {
        StatisticsPanel(title: "Systematyczność wizyt", symbol: "stopwatch") {
            Text("Średni odstęp między wizytami w 2026 r.")
                .font(.subheadline).foregroundStyle(.secondary)
            HStack {
                Text("73 dni").font(.largeTitle.weight(.regular))
                Spacer()
                Text("2026").font(.footnote).foregroundStyle(.secondary)
            }
            Chart {
                ForEach(intervals.indices, id: \.self) { index in
                    BarMark(x: .value("Miesiąc", intervalMonths[index]), y: .value("Dni", intervals[index]), width: .ratio(0.52))
                        .foregroundStyle(Color.accentColor)
                        .cornerRadius(6)
                        .annotation(position: .top) {
                            Text(String(intervals[index])).font(.subheadline.weight(.medium)).foregroundStyle(Color.primary)
                        }
                }
                RuleMark(y: .value("Odniesienie", 56))
                    .foregroundStyle(Color.green)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .chartYScale(domain: 0...110)
            .chartYAxis {
                AxisMarks(position: .trailing, values: [0, 20, 40, 60, 80, 100]) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    AxisValueLabel()
                }
            }
            .chartXAxis { AxisMarks { _ in AxisValueLabel() } }
            .frame(height: 210)
            HStack(alignment: .top, spacing: 6) {
                Rectangle().fill(Color.green).frame(width: 12, height: 2).padding(.top, 6)
                Text("56 dni – minimalna standardowa przerwa dla krwi pełnej")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            HStack(alignment: .top, spacing: 8) {
                statistic("Najkrótszy", "63 dni")
                statistic("Średni", "73 dni")
                statistic("Najdłuższy", "79 dni")
            }
        }
    }

    private var activity: some View {
        StatisticsPanel(title: "Aktywność w ciągu roku", symbol: "calendar") {
            HStack(spacing: 4) {
                ForEach(years, id: \.self) { year in
                    StatisticsFilterButton(label: String(year), selected: activityYear == year) { activityYear = year }
                }
            }
            HStack {
                Text("\(activeMonths[activityYear, default: []].count) / 12").font(.largeTitle.weight(.regular))
                Spacer()
                Text("Miesiące z wizytami").font(.caption).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 6), spacing: 8) {
                ForEach(months.indices, id: \.self) { index in
                    monthCell(index)
                }
            }
            Divider().padding(.vertical, 4)
            HStack {
                legend("Zarejestrowana wizyta", color: .accentColor)
                Spacer(minLength: 4)
                legend("Brak wizyty", color: Color(uiColor: .tertiarySystemFill))
            }
        }
    }

    private func monthCell(_ index: Int) -> some View {
        let active = activeMonths[activityYear, default: []].contains(index)
        return VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 7)
                .fill(active ? Color.accentColor : Color(uiColor: .tertiarySystemFill))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: active ? "drop" : "minus")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(active ? Color.white : Color.secondary)
                }
            Text(months[index]).font(.caption2).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(months[index]), \(active ? "zarejestrowana wizyta" : "brak wizyty")")
    }

    private func statistic(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.regular)).minimumScaleFactor(0.65).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legend(_ label: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

private struct StatisticsFilterButton: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(selected ? Color.primary : Color.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(selected ? Color(uiColor: .tertiarySystemFill) : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct StatisticsCardHeader: View {
    let title: String
    let symbol: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol)
                .accessibilityHidden(true)
            Text(title)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(Color.accentColor)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct StatisticsMetricCard: View {
    let symbol: String
    let label: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: StatisticsCardStyle.spacing) {
            StatisticsCardHeader(title: label, symbol: symbol)
            Text(value)
                .font(.largeTitle.weight(.regular))
                .foregroundStyle(Color.primary)
                .monospacedDigit()
                .minimumScaleFactor(0.65)
                .lineLimit(1)
            Text(detail).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(StatisticsCardStyle.padding)
        .background(StatisticsCardStyle.background, in: RoundedRectangle(cornerRadius: StatisticsCardStyle.radius, style: .continuous))
    }
}

private struct StatisticsPanel<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: StatisticsCardStyle.spacing) {
            StatisticsCardHeader(title: title, symbol: symbol)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(StatisticsCardStyle.padding)
        .background(StatisticsCardStyle.background, in: RoundedRectangle(cornerRadius: StatisticsCardStyle.radius, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        StatisticsView()
    }
}
