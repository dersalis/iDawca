import SwiftUI
import Foundation
import UIKit

// MARK: - Model danych

struct DashboardData {
    let firstName: String
    let vocativeName: String
    let totalBloodMilliliters: Int
    let bloodType: String
    let visitCount: Int
    let lastDonationDate: Date
    let nextDonationDate: Date
    let minimumWaitingDays: Int
    let referenceDate: Date
    let awardThresholdMilliliters: Int
    let dataUpdatedAt: Date

    // Stała strefa czasowa zapewnia poprawne obliczenia dni kalendarzowych.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw") ?? .current
        return calendar
    }

    private func days(from start: Date, to end: Date) -> Int {
        let calendar = Self.calendar
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: start),
                                       to: calendar.startOfDay(for: end)).day ?? 0
    }

    var remainingDays: Int { max(0, days(from: referenceDate, to: nextDonationDate)) }
    var elapsedDays: Int { min(max(0, minimumWaitingDays), max(0, days(from: lastDonationDate, to: referenceDate))) }
    var waitingProgress: Double {
        guard minimumWaitingDays > 0 else { return 0 }
        return Double(elapsedDays) / Double(minimumWaitingDays)
    }
    var totalBloodLiters: Double { Double(totalBloodMilliliters) / 1000 }
    var awardProgress: Double {
        guard awardThresholdMilliliters > 0 else { return 0 }
        return Double(totalBloodMilliliters) / Double(awardThresholdMilliliters)
    }
    var awardThresholdLiters: Double { Double(awardThresholdMilliliters) / 1000 }

    static let mock = DashboardData(
        firstName: "Damian", vocativeName: "Damianie",
        totalBloodMilliliters: 5850, bloodType: "B RhD+", visitCount: 14,
        lastDonationDate: mockDate(2026, 12, 14),
        nextDonationDate: mockDate(2027, 2, 8), minimumWaitingDays: 56,
        referenceDate: mockDate(2026, 12, 15), awardThresholdMilliliters: 20000,
        dataUpdatedAt: mockDate(2026, 12, 14)
    )

    private static func mockDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        // Wszystkie daty demonstracyjne są poprawnymi datami gregoriańskimi.
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}

// MARK: - Wspólny styl i formatowanie

private enum DashboardStyle {
    static let accent = Color(red: 1, green: 69.0 / 255, blue: 58.0 / 255)
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .black : .systemGroupedBackground
    })
    static let card = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 28.0 / 255, green: 28.0 / 255, blue: 30.0 / 255, alpha: 1) : .secondarySystemGroupedBackground
    })
    static let radius: CGFloat = 22
    static let padding: CGFloat = 16
    static let spacing: CGFloat = 10

    // Wspólny nagłówek kafelków, inspirowany widokiem statystyk.
    static let cardTitleFont: Font = .subheadline.weight(.medium)
    static let locale = Locale(identifier: "pl_PL")

    static func number(_ value: Double, digits: Int = 2) -> String {
        value.formatted(.number.precision(.fractionLength(0...digits)).locale(locale))
    }

    static func date(_ value: Date, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = DashboardData.calendar
        formatter.timeZone = DashboardData.calendar.timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: value)
    }

    static func dayLabel(_ count: Int) -> String { "\(count) \(count == 1 ? "dzień" : "dni")" }
}

private struct DashboardCardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(DashboardStyle.card, in: RoundedRectangle(cornerRadius: DashboardStyle.radius, style: .continuous))
    }
}

private extension View {
    func dashboardCard() -> some View { modifier(DashboardCardBackground()) }
}

// MARK: - Widok główny

struct DashboardView: View {
    var data: DashboardData = .mock
    var onOpenDonorCard: () -> Void = {}
    var onOpenVisits: () -> Void = {}
    var onOpenAwards: () -> Void = {}
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                DashboardHeader(onOpenDonorCard: onOpenDonorCard)
                DashboardGreeting(name: data.vocativeName)
                NextDonationCard(data: data)
                metrics
                DonorCardShortcut(action: onOpenDonorCard)
                DataFreshnessView(date: data.dataUpdatedAt)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(DashboardStyle.background.ignoresSafeArea())
    }

    private var metrics: some View {
        // Przy rozmiarach dostępności jedna kolumna zapobiega obcinaniu tekstu.
        let columns = Array(repeating: GridItem(.flexible(), spacing: DashboardStyle.spacing, alignment: .top),
                            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, alignment: .center, spacing: DashboardStyle.spacing) {
            TotalBloodCard(data: data)
            BloodTypeCard(data: data)
            Button(action: onOpenVisits) { VisitCountCard(data: data) }
                .buttonStyle(.plain)
                .accessibilityHint("Otwiera historię wizyt")
            Button(action: onOpenAwards) { AwardProgressCard(data: data) }
                .buttonStyle(.plain)
                .accessibilityHint("Otwiera odznaczenia")
        }
    }
}

// MARK: - Nagłówek i powitanie

struct DashboardHeader: View {
    var onOpenDonorCard: () -> Void = {}

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "drop")
                .foregroundStyle(DashboardStyle.accent)
                .accessibilityHidden(true)
            Text("iDawca").font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button(action: onOpenDonorCard) {
                Image(systemName: "creditcard")
                    .font(.title3.weight(.medium))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Otwórz legitymację HDK")
        }
        .font(.title2)
    }
}

struct DashboardGreeting: View {
    let name: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cześć, \(name)!")
                .font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Twoje krwiodawstwo")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Kolejna donacja

struct NextDonationCard: View {
    let data: DashboardData
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Kolejna możliwa donacja", systemImage: "calendar.badge.clock")
                .font(DashboardStyle.cardTitleFont)
                .foregroundStyle(DashboardStyle.accent)
            Text(DashboardStyle.date(data.nextDonationDate, pattern: "d MMMM yyyy"))
                .font(.largeTitle.weight(.regular))
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    remaining
                    Spacer(minLength: 8)
                    elapsed
                }
                VStack(alignment: .leading, spacing: 4) {
                    remaining
                    elapsed
                }
            }
            LinearProgressBar(progress: data.waitingProgress)
                .accessibilityHidden(true)
            Text("Przewidywany termin według eDawca")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(DashboardStyle.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dashboardCard()
        .accessibilityElement(children: .combine)
    }

    private var remaining: some View {
        Text(DashboardStyle.dayLabel(data.remainingDays))
            .font(.title.weight(.regular))
            .foregroundStyle(DashboardStyle.accent)
            .accessibilityLabel("Pozostało \(DashboardStyle.dayLabel(data.remainingDays))")
    }
    private var elapsed: some View {
        Text("\(data.elapsedDays) z \(data.minimumWaitingDays) dni")
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

struct LinearProgressBar: View {
    let progress: Double
    var tint: Color = DashboardStyle.accent
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 7

    var body: some View {
        ProgressView(value: min(1, max(0, progress)))
            .progressViewStyle(DashboardLinearProgressStyle(tint: tint, height: height))
            .accessibilityLabel("Postęp")
            .accessibilityValue(Text(min(1, max(0, progress)).formatted(.percent.precision(.fractionLength(0)).locale(DashboardStyle.locale))))
    }
}

private struct DashboardLinearProgressStyle: ProgressViewStyle {
    let tint: Color
    let height: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(uiColor: .systemFill))
                Capsule().fill(tint)
                    .frame(width: geometry.size.width * CGFloat(configuration.fractionCompleted ?? 0))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Kafelki statystyk

struct MetricCard: View {
    let title: String
    let value: String
    let symbol: String
    let tint: Color
    var unit: String? = nil
    @ScaledMetric(relativeTo: .body) private var minimumHeight: CGFloat = 112
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Ikona i podpis tworzą jeden kolorowy nagłówek, jak w ekranie wzorcowym.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: symbol)
                    .accessibilityHidden(true)
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(DashboardStyle.cardTitleFont)
            .foregroundStyle(tint)
            Spacer(minLength: 8)
            valueText
                .font(.largeTitle.weight(.regular))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.65)
                .monospacedDigit()
        }
        .padding(DashboardStyle.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: minimumHeight, alignment: .topLeading)
        .dashboardCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(unit == "l" ? "\(value) litra" : value)
    }

    private var valueText: Text {
        if let unit {
            return Text("\(value) \(Text(unit).font(.subheadline.weight(.regular)).foregroundColor(.secondary))")
        }
        return Text(value)
    }
}

struct TotalBloodCard: View {
    let data: DashboardData
    var body: some View {
        MetricCard(title: "Oddana krew", value: DashboardStyle.number(data.totalBloodLiters),
                   symbol: "drop", tint: DashboardStyle.accent, unit: "l")
    }
}

struct BloodTypeCard: View {
    let data: DashboardData
    var body: some View {
        MetricCard(title: "Grupa krwi", value: data.bloodType,
                   symbol: "heart.text.square",
                   tint: DashboardStyle.accent)
    }
}

struct VisitCountCard: View {
    let data: DashboardData
    var body: some View {
        MetricCard(title: "Wizyty", value: DashboardStyle.number(Double(data.visitCount), digits: 0),
                   symbol: "calendar", tint: DashboardStyle.accent)
    }
}

struct AwardProgressCard: View {
    let data: DashboardData
    var body: some View {
        MetricCard(title: "Do \(DashboardStyle.number(data.awardThresholdLiters)) litrów",
                   value: DashboardStyle.number(data.awardProgress * 100) + "%",
                   symbol: "medal", tint: DashboardStyle.accent)
    }
}

// MARK: - Legitymacja i aktualność danych

struct DonorCardShortcut: View {
    var action: () -> Void = {}
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "creditcard")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(DashboardStyle.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Legitymacja HDK")
                        .font(DashboardStyle.cardTitleFont)
                        .foregroundStyle(DashboardStyle.accent)
                    Text("Twój dokument krwiodawcy")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(DashboardStyle.padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .dashboardCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otwiera dokument krwiodawcy")
    }
}

struct DataFreshnessView: View {
    let date: Date
    var body: some View {
        Text("Stan danych: \(DashboardStyle.date(date, pattern: "dd.MM.yyyy"))")
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

// MARK: - Podglądy SwiftUI

#Preview("Start — ciemny") {
    DashboardView().preferredColorScheme(.dark)
}
#Preview("Start — jasny") {
    DashboardView().preferredColorScheme(.light)
}
#Preview("Start — duży tekst") {
    DashboardView().environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Kolejna donacja") {
    NextDonationCard(data: .mock).padding().background(DashboardStyle.background)
}
#Preview("Oddana krew") {
    TotalBloodCard(data: .mock).frame(width: 180).padding().background(DashboardStyle.background)
}
#Preview("Grupa krwi") {
    BloodTypeCard(data: .mock).frame(width: 180).padding().background(DashboardStyle.background)
}
#Preview("Wizyty") {
    VisitCountCard(data: .mock).frame(width: 180).padding().background(DashboardStyle.background)
}
#Preview("Odznaczenia") {
    AwardProgressCard(data: .mock).frame(width: 180).padding().background(DashboardStyle.background)
}
#Preview("Legitymacja HDK") {
    DonorCardShortcut().padding().background(DashboardStyle.background)
}
