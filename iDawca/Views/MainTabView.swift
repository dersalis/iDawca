import SwiftUI

struct MainTabView: View {
    private enum Destination: Hashable {
        case dashboard
        case visits
        case statistics
        case awards
        case profile
    }

    @State private var selection: Destination = .dashboard

    var body: some View {
        TabView(selection: $selection) {
            Tab("Start",
                systemImage: "house",
                value: Destination.dashboard) {
                DashboardView()
            }

            Tab("Wizyty",
                systemImage: "drop",
                value: Destination.visits) {
                VisitsView()
            }

            Tab("Statystyki",
                systemImage: "chart.bar.xaxis",
                value: Destination.statistics) {
                StatisticsView()
            }

            Tab("Odznaczenia",
                systemImage: "medal",
                value: Destination.awards) {
                AwardsView()
            }

            Tab("Profil",
                systemImage: "person.crop.circle",
                value: Destination.profile) {
                ProfileView()
            }
        }
        .tabViewStyle(.tabBarOnly)
        .tabBarMinimizeBehavior(.never)
        .tint(Color.accentColor)
    }
}
