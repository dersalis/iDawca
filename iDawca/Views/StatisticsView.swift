import SwiftUI
import Charts

struct StatisticsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.section) {
                    Text("Twoje krwiodawstwo w liczbach")
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))

                    yearFilter
                    summary
                    visitsChart
                    annualSummary
                    regularity
                    activity
                    Text("Stan danych: 14.12.2026")
                        .font(AppTypography.annotation)
                        .foregroundStyle(Color("TextTertiary"))
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.small)
                .padding(.bottom, AppSpacing.section)
            }
            .background { AtmosphericBackground(showsAccentGlow: true) }
            .navigationTitle("Statystyki")
            .navigationBarTitleDisplayMode(.large)
        }
        // Jawny akcent z Assets również dla współdzielonych komponentów.
        .accentColor(Color("AccentColor"))
        .tint(Color("AccentColor"))
    }

    private var yearFilter: some View {
        ScrollView(.horizontal) {
            HStack(spacing: AppSpacing.tiny) {
                StatisticsFilterButton(label: "Wszystkie", selected: selectedYear == nil) { updateSelectedYear(nil) }
                ForEach(Array(years.reversed()), id: \.self) { year in
                    StatisticsFilterButton(label: String(year), selected: selectedYear == year) { updateSelectedYear(year) }
                }
            }
        }
        .scrollIndicators(.hidden)
        .accessibilityLabel("Filtr roku")
    }

    private func updateSelectedYear(_ year: Int?) {
        withAnimation(reduceMotion ? nil : AppTheme.standardAnimation) {
            selectedYear = year
        }
    }

    private var summary: some View {
        HStack(spacing: AppSpacing.medium) {
            MetricCard(title: "Oddana krew", value: "5,85", unit: "l", icon: "drop", subtitle: "Cała historia", tint: Color("AccentColor"), glow: nil, size: .compact)
            MetricCard(title: "Liczba wizyt", value: String(visitCount), unit: nil, icon: "calendar.badge.checkmark", subtitle: selectedYear.map { String($0) } ?? "Cała historia", tint: Color("AccentColor"), glow: nil, size: .compact)
        }
    }

    private var visitsChart: some View {
        ChartCard(title: "Liczba wizyt", icon: "chart.bar.xaxis", subtitle: nil) {
            MetricValue(value: String(visitCount), size: .standard)
            Chart(years, id: \.self) { year in
                BarMark(x: .value("Rok", String(year)), y: .value("Wizyty", visits[year, default: 0]), width: .ratio(0.52))
                    .foregroundStyle(Color("ChartPrimary").opacity(selectedYear == nil || selectedYear == year ? 1 : 0.22))
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        Text(String(visits[year, default: 0])).font(AppTypography.supporting.weight(.medium)).foregroundStyle(Color("TextPrimary"))
                    }
            }
            .chartYScale(domain: 0...6)
            .chartYAxis {
                AxisMarks(position: .trailing, values: Array(0...5)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Color("ChartGrid"))
                    AxisValueLabel().foregroundStyle(Color("ChartAxis"))
                }
            }
            .chartXAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(Color("ChartAxis")) } }
            .frame(height: 210)
            .accessibilityLabel("Liczba wizyt według lat")
        }
    }

    private var annualSummary: some View {
        ChartCard(title: "Liczba wizyt w poszczególnych latach", icon: "chart.bar.xaxis", subtitle: nil) {
            ForEach(years, id: \.self) { year in
                HStack(spacing: AppSpacing.medium) {
                    Text(String(year)).font(AppTypography.supporting).monospacedDigit().foregroundStyle(Color("TextPrimary"))
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color("ChartPrimary"))
                            .frame(width: proxy.size.width * CGFloat(visits[year, default: 0]) / 5)
                    }
                    .frame(height: 18)
                    Text(String(visits[year, default: 0])).font(AppTypography.supporting.weight(.medium)).foregroundStyle(Color("TextPrimary")).frame(width: 24, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
            Rectangle().fill(Color("GlassBorder")).frame(height: AppTheme.borderWidth).padding(.vertical, AppSpacing.tiny)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 2), alignment: .leading, spacing: AppSpacing.medium) {
                statistic("Średnia przerwa", "82 dni")
                statistic("Wizyty rocznie", "4,67")
                statistic("Najkrótsza przerwa", "62 dni")
                statistic("Najdłuższa przerwa", "112 dni")
            }
            Text("Cała historia wizyt · 2024–2026").font(AppTypography.annotation).foregroundStyle(Color("TextSecondary"))
        }
    }

    private var regularity: some View {
        ChartCard(title: "Systematyczność wizyt", icon: "stopwatch", subtitle: nil) {
            Text("Średni odstęp między wizytami w 2026 r.")
                .font(AppTypography.supporting).foregroundStyle(Color("TextSecondary"))
            HStack {
                MetricValue(value: "73", unit: "dni", size: .standard)
                Spacer()
                Text("2026").font(AppTypography.annotation).foregroundStyle(Color("TextSecondary"))
            }
            Chart {
                ForEach(intervals.indices, id: \.self) { index in
                    BarMark(x: .value("Miesiąc", intervalMonths[index]), y: .value("Dni", intervals[index]), width: .ratio(0.52))
                        .foregroundStyle(Color("ChartPrimary"))
                        .cornerRadius(6)
                        .annotation(position: .top) {
                            Text(String(intervals[index])).font(AppTypography.supporting.weight(.medium)).foregroundStyle(Color("TextPrimary"))
                        }
                }
                RuleMark(y: .value("Odniesienie", 56))
                    .foregroundStyle(Color("ChartReference"))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .chartYScale(domain: 0...110)
            .chartYAxis {
                AxisMarks(position: .trailing, values: [0, 20, 40, 60, 80, 100]) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Color("ChartGrid"))
                    AxisValueLabel().foregroundStyle(Color("ChartAxis"))
                }
            }
            .chartXAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(Color("ChartAxis")) } }
            .frame(height: 210)
            HStack(alignment: .top, spacing: AppSpacing.small) {
                Rectangle().fill(Color("ChartReference")).frame(width: 12, height: 2).padding(.top, 6)
                Text("56 dni – minimalna standardowa przerwa dla krwi pełnej")
                    .font(AppTypography.supporting).foregroundStyle(Color("TextSecondary"))
            }
            Rectangle().fill(Color("GlassBorder")).frame(height: AppTheme.borderWidth)
            HStack(alignment: .top, spacing: AppSpacing.small) {
                statistic("Najkrótszy", "63 dni")
                statistic("Średni", "73 dni")
                statistic("Najdłuższy", "79 dni")
            }
        }
    }

    private var activity: some View {
        AtmosphericGlassCard(cornerRadius: AppTheme.cardRadius, padding: AppSpacing.card) {
            VStack(alignment: .leading, spacing: AppSpacing.medium) {
                CardHeader(title: "Aktywność w ciągu roku", icon: "calendar", tint: Color("AccentColor"))
                HStack(spacing: AppSpacing.tiny) {
                    ForEach(years, id: \.self) { year in
                        StatisticsFilterButton(label: String(year), selected: activityYear == year) {
                            withAnimation(reduceMotion ? nil : AppTheme.standardAnimation) { activityYear = year }
                        }
                    }
                }
                HStack {
                    MetricValue(value: "\(activeMonths[activityYear, default: []].count) / 12", size: .standard)
                    Spacer()
                    Text("Miesiące z wizytami").font(AppTypography.supporting).foregroundStyle(Color("TextSecondary"))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.tiny), count: 6), spacing: AppSpacing.small) {
                    ForEach(months.indices, id: \.self) { index in
                        monthCell(index)
                    }
                }
                Rectangle().fill(Color("GlassBorder")).frame(height: AppTheme.borderWidth).padding(.vertical, AppSpacing.tiny)
                HStack {
                    legend("Zarejestrowana wizyta", color: Color("BloodRed"))
                    Spacer(minLength: AppSpacing.tiny)
                    legend("Brak wizyty", color: Color("SurfaceElevated"))
                }
            }
        }
    }

    private func monthCell(_ index: Int) -> some View {
        let active = activeMonths[activityYear, default: []].contains(index)
        return VStack(spacing: AppSpacing.tiny) {
            RoundedRectangle(cornerRadius: 7)
                .fill(active ? Color("BloodRed") : Color("SurfaceElevated"))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: active ? "drop" : "minus")
                        .font(AppTypography.annotation.weight(.medium))
                        .foregroundStyle(active ? Color("TextPrimary") : Color("TextDisabled"))
                }
            Text(months[index]).font(AppTypography.annotation).foregroundStyle(Color("TextSecondary"))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(months[index]), \(active ? "zarejestrowana wizyta" : "brak wizyty")")
    }

    private func statistic(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            Text(label).font(AppTypography.supporting).foregroundStyle(Color("TextSecondary"))
            MetricValue(value: value.hasSuffix(" dni") ? String(value.dropLast(4)) : value, unit: value.hasSuffix(" dni") ? "dni" : nil, size: .compact)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legend(_ label: String, color: Color) -> some View {
        HStack(spacing: AppSpacing.tiny) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(AppTypography.annotation).foregroundStyle(Color("TextSecondary"))
        }
    }
}

// Filtr statystyk korzysta z tej samej stylistyki co filtr wizyt.
private struct StatisticsFilterButton: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(AppTypography.supporting.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color("AccentColor") : Color("TextSecondary"))
                .padding(.horizontal, AppSpacing.screen)
                .frame(minHeight: 44)
                .background {
                    if selected {
                        Capsule()
                            .fill(Color("SurfaceElevated"))
                            .overlay {
                                Capsule().strokeBorder(Color("AccentColor"), lineWidth: AppTheme.borderWidth)
                            }
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    StatisticsView()
}
