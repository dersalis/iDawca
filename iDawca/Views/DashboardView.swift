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
    var donorCard: DonorCardData? = nil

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
        dataUpdatedAt: mockDate(2026, 12, 14),
        donorCard: .mock
    )

    private static func mockDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        // Wszystkie daty demonstracyjne są poprawnymi datami gregoriańskimi.
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}

// MARK: - Wspólny styl i formatowanie

private enum DashboardStyle {
    // Kolor akcentu pochodzi z zasobów aplikacji (Assets.xcassets/AccentColor).
    static let accent = Color("AccentColor")
    // Natywne kolory iOS automatycznie reagują na zmianę wyglądu systemu.
    static let background = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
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
    @State private var showDonorCard = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                DashboardHeader(onOpenDonorCard: presentDonorCard)
                DashboardGreeting(name: data.vocativeName)
                NextDonationCard(data: data)
                metrics
                DonorCardShortcut(action: presentDonorCard)
                DataFreshnessView(date: data.dataUpdatedAt)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(DashboardStyle.background.ignoresSafeArea())
        .sheet(isPresented: $showDonorCard) {
            DonorCardSheet(data: data.donorCard, bloodType: data.bloodType)
                .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func presentDonorCard() {
        showDonorCard = true
        onOpenDonorCard()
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
    @ScaledMetric(relativeTo: .title2) private var logoSize: CGFloat = 30.8

    var body: some View {
        HStack(spacing: 7) {
            Image("Logo")
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: logoSize, height: logoSize)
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

// MARK: - Dane i podgląd legitymacji

struct DonorCardData {
    let displayName: String
    let institution: String
    let maskedNumber: String
    let issuedAt: Date
    var institutionAddress: String = ""
    var personalIdentifier: String = "—"
    var cardBloodType: String? = nil

    // Dane fikcyjne; identyfikator PESEL jest celowo nieprawidłowy.
    static let mock = DonorCardData(
        displayName: "Adam Nowicki",
        institution: "Regionalne Centrum Krwiodawstwa i Krwiolecznictwa w Poznaniu",
        maskedNumber: "TEST-583192",
        issuedAt: DashboardData.calendar.date(from: DateComponents(year: 2025, month: 6, day: 18))!,
        institutionAddress: "Marcelińska 44, 60-354 Poznań",
        personalIdentifier: "00000000000",
        cardBloodType: "A RhD+"
    )
}

struct DonorCardSheet: View {
    let data: DonorCardData?
    let bloodType: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "creditcard")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(DashboardStyle.accent)
                        .accessibilityHidden(true)
                    Text("Legitymacja HDK")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                }
                if let data {
                    DonorCardPreview(data: data, bloodType: bloodType)
                        // Łączny margines boczny 44,8 pt; odstępy pionowe bez zmian.
                        .padding(.horizontal, 28.8)
                        .padding(.vertical, 16)
                } else {
                    ContentUnavailableView("Brak legitymacji", systemImage: "creditcard",
                                           description: Text("Dane legitymacji nie są dostępne."))
                }
            }
            .padding(16)
            .padding(.top, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Dwustronna legitymacja

struct DonorCardPreview: View {
    let data: DonorCardData
    let bloodType: String
    @State private var showsBack = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var angle: Double { showsBack ? 180 : 0 }

    var body: some View {
        VStack(spacing: 12) {
            Button(action: flip) {
                // Obie strony uczestniczą w układzie, więc karta nie zmienia wymiarów.
                ZStack {
                    face(front)
                        .modifier(DonorCardFlip(angle: angle, isBack: false, reduceMotion: reduceMotion))
                        .accessibilityHidden(showsBack)
                    face(back)
                        .modifier(DonorCardFlip(angle: angle, isBack: true, reduceMotion: reduceMotion))
                        .accessibilityHidden(!showsBack)
                }
                .fixedSize(horizontal: false, vertical: true)
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityValue(showsBack ? "Rewers, 2 z 2" : "Awers, 1 z 2")
            .accessibilityHint("Obraca legitymację na drugą stronę")

            HStack(spacing: 7) {
                Circle().fill(showsBack ? Color.secondary.opacity(0.35) : DashboardStyle.accent)
                    .frame(width: 7, height: 7)
                Circle().fill(showsBack ? DashboardStyle.accent : Color.secondary.opacity(0.35))
                    .frame(width: 7, height: 7)
            }
            .accessibilityHidden(true)
        }
    }

    private func flip() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.55)) {
            showsBack.toggle()
        }
    }

    private func face<Content: View>(_ content: Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            content
            Spacer(minLength: 8)
            Text("PODGLĄD • DANE DEMONSTRACYJNE")
                .font(.caption2.weight(.medium))
                .tracking(0.5)
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
        .modifier(DonorCardSurface())
    }

    private var bloodBadge: some View {
        Text(data.cardBloodType ?? bloodType)
            .font(.subheadline.weight(.bold))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(.white.opacity(0.16), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel("Grupa krwi: \(data.cardBloodType ?? bloodType)")
    }

    private var cardTitle: some View {
        Text("LEGITYMACJA HONOROWEGO DAWCY KRWI")
            .font(.caption2.weight(.semibold))
            .tracking(0.7)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var front: some View {
        VStack(alignment: .leading, spacing: 14) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) { cardTitle; bloodBadge }
            } else {
                HStack(alignment: .top, spacing: 8) {
                    cardTitle
                    Spacer(minLength: 4)
                    bloodBadge
                }
            }
            Text(data.displayName.replacingOccurrences(of: " ", with: "\n"))
                .font(.title.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            separator
            Text(data.institution)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            if !data.institutionAddress.isEmpty {
                Text(data.institutionAddress)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    private var back: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("DANE LEGITYMACJI")
                .font(.caption2.weight(.semibold))
                .tracking(0.7)
                .accessibilityAddTraits(.isHeader)
            field("Numer PESEL", value: data.personalIdentifier)
            separator
            field("Numer legitymacji", value: data.maskedNumber)
            field("Data wystawienia legitymacji", value: DashboardStyle.date(data.issuedAt, pattern: "dd.MM.yyyy"))
        }
    }

    private var separator: some View {
        Rectangle().fill(.white.opacity(0.28)).frame(height: 1).accessibilityHidden(true)
    }

    private func field(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.caption2).foregroundStyle(.white.opacity(0.85))
            Text(value).font(.subheadline.weight(.medium)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

// Przełączenie widoczności następuje w połowie obrotu, bez lustrzanego tekstu.
private struct DonorCardFlip: AnimatableModifier {
    var angle: Double
    let isBack: Bool
    let reduceMotion: Bool
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(reduceMotion ? 0 : angle - (isBack ? 180 : 0)),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.55)
            .opacity((angle >= 90) == isBack ? 1 : 0)
    }
}

// Wspólna powierzchnia awersu i rewersu: laminat, faza i grubość tworzywa.
private struct DonorCardSurface: ViewModifier {
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    // Spód karty przesunięty o 1 pt tworzy widoczną grubość.
                    shape.fill(DashboardStyle.accent)
                        .overlay { shape.fill(.black.opacity(0.18)) }
                        .offset(y: 1)
                    shape.fill(DashboardStyle.accent)
                        .overlay {
                            LinearGradient(colors: [.white.opacity(0.12), .clear, .black.opacity(0.18)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                        .overlay(alignment: .trailing) {
                            Image(systemName: "drop")
                                .font(.system(size: 155, weight: .ultraLight))
                                .foregroundStyle(.white.opacity(0.09))
                                .rotationEffect(.degrees(-18))
                                .offset(x: 38, y: 8)
                        }
                        .overlay {
                            LinearGradient(stops: [
                                .init(color: .white.opacity(0.10), location: 0),
                                .init(color: .white.opacity(0.025), location: 0.30),
                                .init(color: .clear, location: 0.55)
                            ], startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                        .clipShape(shape)
                }
                .accessibilityHidden(true)
            }
            .overlay {
                // Delikatny refleks na górnej i lewej krawędzi oraz miękka dolna faza.
                shape.strokeBorder(
                    LinearGradient(stops: [
                        .init(color: .white.opacity(0.42), location: 0),
                        .init(color: .white.opacity(0.25), location: 0.22),
                        .init(color: .white.opacity(0.07), location: 0.48),
                        .init(color: .black.opacity(0.08), location: 0.72),
                        .init(color: .black.opacity(0.22), location: 1)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.1)
                    .overlay {
                        shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.18), .clear, .black.opacity(0.10)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.8)
                            .blur(radius: 0.7)
                            .clipShape(shape)
                    }
                    .overlay {
                        shape.inset(by: 1.2).strokeBorder(.white.opacity(0.04), lineWidth: 0.5)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            // Grupowanie zapobiega nakładaniu cieni poszczególnych warstw.
            .compositingGroup()
            .shadow(color: .black.opacity(0.10), radius: 7, x: 0, y: 3)
            .shadow(color: .black.opacity(0.22), radius: 19, x: 0, y: 9)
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

#Preview("Podgląd legitymacji HDK") {
    DonorCardSheet(data: .mock, bloodType: "B RhD+")
}
