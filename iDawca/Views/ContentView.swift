import SwiftUI
import Foundation

@MainActor
struct ContentView: View {
    @State private var loginModel = LoginViewModel()
    @Environment(\.scenePhase) private var scenePhase

    // Arkusz zamyka się wyłącznie po zmianie stanu autoryzacji.
    private var showLogin: Binding<Bool> {
        Binding(
            get: { !loginModel.state.allowsDashboardAccess },
            set: { _ in }
        )
    }

    var body: some View {
        ZStack {
            if loginModel.state.allowsDashboardAccess {
                DashboardView()
            } else {
                // Nie tworzymy widoku z danymi dawcy przed autoryzacją.
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
        }
        .sheet(isPresented: showLogin) {
            LoginSheet(
                isLoading: loginModel.isLoading,
                errorMessage: loginModel.errorMessage,
                onLogin: { username, password, rememberSession in
                    loginModel.login(
                        username: username,
                        password: password,
                        rememberSession: rememberSession
                    )
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
            .interactiveDismissDisabled(true)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                loginModel.expireSessionIfNeeded()
            }
        }
        // Kontrola lokalnego czasu wygaśnięcia także podczas korzystania z aplikacji.
        .task(id: loginModel.session?.expirationDate) {
            while !Task.isCancelled, let session = loginModel.session {
                loginModel.expireSessionIfNeeded()
                guard loginModel.session != nil else { return }
                do {
                    try await Task.sleep(for: .seconds(min(60, max(0.1, session.remainingTime()))))
                } catch {
                    return
                }
            }
        }
    }
}
