import SwiftUI
import Foundation

@MainActor
struct ContentView: View {
    @State private var loginModel = LoginViewModel()
    @Environment(\.scenePhase) private var scenePhase

    // Arkusz zamyka się wyłącznie po zmianie stanu autoryzacji.
    private var showLogin: Binding<Bool> {
        Binding(
            get: { loginModel.state != .checkingSession && !loginModel.state.allowsDashboardAccess },
            set: { _ in }
        )
    }

    var body: some View {
        ZStack {
            if loginModel.state.allowsDashboardAccess {
                DashboardView()
            } else if loginModel.state == .checkingSession {
                VStack(spacing: 16) {
                    if loginModel.sessionManager.requiresServerValidation {
                        Text("Wymagane potwierdzenie sesji")
                            .font(.headline)
                        Text("\(loginModel.errorMessage ?? "Weryfikacja zapisanej sesji przez portal nie jest jeszcze skonfigurowana.")")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Zaloguj się ponownie") { loginModel.logout() }
                            .buttonStyle(.borderedProminent)
                    } else {
                        ProgressView("Sprawdzanie sesji…")
                    }
                }
                .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(uiColor: .systemBackground))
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
        .task {
            if scenePhase == .active {
                loginModel.restoreSessionIfNeeded()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                loginModel.restoreSessionIfNeeded()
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
