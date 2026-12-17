import SwiftUI

struct MainTabView: View {
    private enum Destination: Hashable, CaseIterable {
        case dashboard, visits, statistics, awards

        var title: String {
            switch self {
            case .dashboard: "Start"
            case .visits: "Wizyty"
            case .statistics: "Statystyki"
            case .awards: "Odznaczenia"
            }
        }

        var icon: String {
            switch self {
            case .dashboard: "house"
            case .visits: "drop"
            case .statistics: "chart.bar.xaxis"
            case .awards: "medal"
            }
        }
    }

    @State private var selection: Destination = .dashboard
    @State private var showProfile = false

    var body: some View {
        TabView(selection: $selection) {
            Tab("Start", systemImage: "house", value: Destination.dashboard) {
                DashboardView(onOpenProfile: { showProfile = true })
                    .toolbar(.hidden, for: .tabBar)
            }
            Tab("Wizyty", systemImage: "drop", value: Destination.visits) {
                VisitsView()
                    .toolbar(.hidden, for: .tabBar)
            }
            Tab("Statystyki", systemImage: "chart.bar.xaxis", value: Destination.statistics) {
                StatisticsView()
                    .toolbar(.hidden, for: .tabBar)
            }
            Tab("Odznaczenia", systemImage: "medal", value: Destination.awards) {
                AwardsView()
                    .toolbar(.hidden, for: .tabBar)
            }
        }
        .tabViewStyle(.tabBarOnly)
        .tabBarMinimizeBehavior(.never)
        .toolbar(.hidden, for: .tabBar)
        .tint(Color("AccentColor"))
        // Skrót w nagłówku otwiera profil bez zmiany aktywnej zakładki.
        .sheet(isPresented: $showProfile) {
            ProfileView()
                .tint(Color("AccentColor"))
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .atmosphericSheet()
        }
        // Rezerwujemy miejsce na własny pasek, aby nie zasłaniać treści ekranów.
        .safeAreaInset(edge: .bottom, spacing: AppSpacing.tiny) {
            AtmosphericTabBar(
                items: Destination.allCases.map {
                    AtmosphericTabItem(id: $0, title: $0.title, icon: $0.icon)
                },
                selection: $selection
            )
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.tiny)
        }
    }
}

#Preview("TabBar — ciemny") {
    MainTabView().preferredColorScheme(.dark)
}

#Preview("TabBar — jasny") {
    MainTabView().preferredColorScheme(.light)
}

#Preview("TabBar — duży tekst") {
    MainTabView().environment(\.dynamicTypeSize, .accessibility2)
}
