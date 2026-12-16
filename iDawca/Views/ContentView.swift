
import SwiftUI
import Foundation

@MainActor
struct ContentView: View {

    @State private var loginModel = LoginViewModel()
    @Environment(\.scenePhase) private var scenePhase
    @State private var validationRetry = 0

    // Arkusz zamyka się wyłącznie po zmianie stanu autoryzacji.
    private var showLogin: Binding<Bool> {
        Binding(
            get: {
                loginModel.state != .checkingSession
                    && !loginModel.state.allowsDashboardAccess
            },
            set: { _ in }
        )
    }

    var body: some View {
        ZStack {
            if loginModel.state.allowsDashboardAccess {

                MainTabView()

            } else if loginModel.state == .checkingSession {

                VStack(spacing: 16) {
                    if loginModel.sessionManager.requiresServerValidation {

                        Text("Potwierdzanie sesji")
                            .font(.headline)

                        Text(
                            loginModel.errorMessage
                                ?? "Sprawdzanie sesji w portalu eDawca…"
                        )
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                        if loginModel.errorMessage != nil {
                            Button("Spróbuj ponownie") {
                                validationRetry += 1
                            }
                            .buttonStyle(.bordered)
                        } else {
                            ProgressView()
                        }

                        Button("Zaloguj się ponownie") {
                            loginModel.logout()
                        }
                        .buttonStyle(.borderedProminent)

                    } else {
                        ProgressView("Sprawdzanie sesji…")
                    }
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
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

        // Jedno zadanie weryfikacji dla aktualnej sesji i próby ponowienia.
        .task(
            id: ValidationTaskID(
                sessionID: loginModel.sessionManager.sessionID,
                retry: validationRetry
            )
        ) {
            guard loginModel.sessionManager.requiresServerValidation,
                  let endpoint = ProtectedEndpoint.sessionValidation
            else {
                return
            }

            do {
                try await AuthorizedClient(
                    manager: loginModel.sessionManager
                )
                .validate(
                    endpoint,
                    as: HelloResponse.self
                ) { _ in true }
            } catch {
                // AuthorizedClient obsługuje błędy i zmianę stanu sesji.
            }
        }

        // Kontrola lokalnego czasu wygaśnięcia także podczas korzystania z aplikacji.
        .task(id: loginModel.session?.expirationDate) {
            while !Task.isCancelled,
                  let session = loginModel.session {

                loginModel.expireSessionIfNeeded()

                guard loginModel.session != nil else {
                    return
                }

                do {
                    try await Task.sleep(
                        for: .seconds(
                            min(
                                60,
                                max(0.1, session.remainingTime())
                            )
                        )
                    )
                } catch {
                    return
                }
            }
        }
    }
}

private struct ValidationTaskID: Equatable {
    let sessionID: UUID?
    let retry: Int
}
