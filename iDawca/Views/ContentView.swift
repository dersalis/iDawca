
import SwiftUI

struct ContentView: View {
    
    @State private var showLogin = true
    @State private var isAuthenticating = false
    @State private var loginError: String?
    
    var body: some View {
        DashboardView()
            .sheet(isPresented: $showLogin) {
                LoginSheet(
                    isLoading: isAuthenticating,
                    errorMessage: loginError,
                    onLogin: { username, password, rememberSession in
                        // Tutaj zostanie podłączona autoryzacja.
                    }
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled(true)
            }
    }
}

#Preview {
    ContentView()
}
