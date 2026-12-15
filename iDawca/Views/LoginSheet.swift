import SwiftUI
import UIKit

// MARK: - Arkusz logowania
struct LoginSheet: View {
    @Environment(\.openURL) private var openURL
    @State private var username: String
    @State private var password: String
    @State private var rememberSession = true
    @State private var isPasswordVisible = false
    @State private var submissionPending = false
    @FocusState private var focusedField: Field?

    let isLoading: Bool
    let errorMessage: String?
    let onLogin: (String, String, Bool) -> Void

    private enum Field: Hashable { case username, password }

    init(isLoading: Bool = false, errorMessage: String? = nil,
         onLogin: @escaping (String, String, Bool) -> Void,
         initialUsername: String = "", initialPassword: String = "") {
        self.isLoading = isLoading
        self.errorMessage = errorMessage
        self.onLogin = onLogin
        _username = State(initialValue: initialUsername)
        _password = State(initialValue: initialPassword)
    }

    private var canSubmit: Bool {
        !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty && !isLoading && !submissionPending
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 28) {
                    LoginHeader()
                    VStack(alignment: .leading, spacing: 14) {
                        LoginFormHeader()
                        LoginTextField(username: $username)
                            .focused($focusedField, equals: .username)
                            .onSubmit { focusedField = .password }
                        LoginPasswordField(password: $password, isPasswordVisible: $isPasswordVisible)
                            .focused($focusedField, equals: .password)
                            .onSubmit(submit)
                        RememberSessionRow(isSelected: $rememberSession)
                        if let errorMessage, !errorMessage.isEmpty {
                            LoginErrorView(message: errorMessage)
                        }
                        LoginButton(isLoading: isLoading, isEnabled: canSubmit, action: submit)
                    }
                    .disabled(isLoading || submissionPending)
                    Button("Nie pamiętasz hasła?") {
                        if let url = URL(string: "https://edawca.rckik.poznan.pl/login") { openURL(url) }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                    Divider()
                    FaceIDSection()
                    Spacer(minLength: 0)
                    LoginFooter()
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(minHeight: geometry.size.height)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color(uiColor: .systemBackground))
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .interactiveDismissDisabled(true)
        .onChange(of: isLoading) { _, _ in submissionPending = false }
        .onChange(of: errorMessage) { _, _ in submissionPending = false }
        .onDisappear { password = ""; submissionPending = false }
    }

    private func submit() {
        guard canSubmit else { return }
        focusedField = nil
        submissionPending = true
        onLogin(username.trimmingCharacters(in: .whitespacesAndNewlines), password, rememberSession)
        // Rodzic powinien ustawić stan ładowania i zamknąć arkusz po sukcesie.
        // Krótka blokada zabezpiecza przed ponownym naciśnięciem przed aktualizacją rodzica.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            submissionPending = false
        }
    }
}

private struct LoginHeader: View {
    @ScaledMetric(relativeTo: .largeTitle) private var logoSize = 92.0
    var body: some View {
        VStack(spacing: 12) {
            BloodDropLogo().frame(width: logoSize * 0.8, height: logoSize)
            Text("eDawca").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text("Twoje krwiodawstwo").font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }
}

private struct BloodDropShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.5, y: 0))
        p.addCurve(to: CGPoint(x: w, y: h * 0.65), control1: CGPoint(x: w * 0.65, y: h * 0.22), control2: CGPoint(x: w, y: h * 0.47))
        p.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w, y: h * 0.85), control2: CGPoint(x: w * 0.78, y: h))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.65), control1: CGPoint(x: w * 0.22, y: h), control2: CGPoint(x: 0, y: h * 0.85))
        p.addCurve(to: CGPoint(x: w * 0.5, y: 0), control1: CGPoint(x: 0, y: h * 0.47), control2: CGPoint(x: w * 0.35, y: h * 0.22))
        p.closeSubpath()
        return p
    }
}

private struct BloodDropLogo: View {
    var body: some View {
        BloodDropShape()
            .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.28, blue: 0.36), Color(red: 0.72, green: 0.07, blue: 0.18)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                GeometryReader { g in
                    Path { p in
                        let w = g.size.width, h = g.size.height
                        p.move(to: CGPoint(x: w * 0.23, y: h * 0.46))
                        p.addQuadCurve(to: CGPoint(x: w * 0.32, y: h * 0.80), control: CGPoint(x: w * 0.10, y: h * 0.69))
                    }.stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                }
            }
            .accessibilityHidden(true)
    }
}

private struct LoginFormHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zaloguj się").font(.title.bold()).accessibilityAddTraits(.isHeader)
            Text("Użyj swojego konta w portalu eDawca, aby uzyskać dostęp do danych krwiodawcy.")
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Wspólny wygląd pól
private struct LoginFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(.horizontal, 14).padding(.vertical, 12)
            .frame(minHeight: 48)
            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(uiColor: .separator), lineWidth: 1) }
    }
}

private struct LoginTextField: View {
    @Binding var username: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Login").font(.subheadline).foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("Wprowadź login", text: $username)
                .textContentType(.username).autocorrectionDisabled()
                .textInputAutocapitalization(.never).submitLabel(.next)
                .accessibilityLabel("Login").modifier(LoginFieldStyle())
        }
    }
}

private struct LoginPasswordField: View {
    @Binding var password: String
    @Binding var isPasswordVisible: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hasło").font(.subheadline).foregroundStyle(.secondary).accessibilityHidden(true)
            HStack(spacing: 4) {
                Group {
                    if isPasswordVisible { TextField("Wprowadź hasło", text: $password) }
                    else { SecureField("Wprowadź hasło", text: $password) }
                }
                .textContentType(.password).autocorrectionDisabled()
                .textInputAutocapitalization(.never).submitLabel(.go)
                .accessibilityLabel("Hasło").modifier(LoginFieldStyle())
                Button { isPasswordVisible.toggle() } label: {
                    Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary).frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPasswordVisible ? "Ukryj hasło" : "Pokaż hasło")
            }
        }
    }
}

private struct RememberSessionRow: View {
    @Binding var isSelected: Bool
    var body: some View {
        Button { isSelected.toggle() } label: {
            HStack(spacing: 10) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle").font(.title2)
                Text("Zapamiętaj sesję")
                Spacer(minLength: 0)
            }.foregroundStyle(.primary).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Zapamiętaj sesję")
        .accessibilityValue(isSelected ? "Włączone" : "Wyłączone")
    }
}

private struct LoginButton: View {
    let isLoading: Bool
    let isEnabled: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Group {
                if isLoading { ProgressView().tint(.white) }
                else { Text("Zaloguj się").font(.headline) }
            }
            .foregroundStyle(.white)
            .padding(.vertical, 14).frame(maxWidth: .infinity, minHeight: 52)
            .background(Color(red: 0.85, green: 0.25, blue: 0.32).opacity(isEnabled || isLoading ? 1 : 0.48), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain).disabled(!isEnabled)
        .accessibilityLabel(isLoading ? "Logowanie w toku" : "Zaloguj się")
    }
}

private struct FaceIDSection: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "faceid").font(.largeTitle).foregroundStyle(Color.accentColor).accessibilityHidden(true)
            Text("Face ID").font(.headline)
            Text("Szybki dostęp po pierwszym zalogowaniu").font(.subheadline).foregroundStyle(.secondary)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

private struct LoginFooter: View {
    var body: some View {
        VStack(spacing: 6) {
            Label("Bezpieczne połączenie z portalem", systemImage: "lock")
            Text("RCKiK Poznań")
            Text("Integracja z portalem w przygotowaniu").font(.caption2)
        }.font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
}

private struct LoginErrorView: View {
    let message: String
    var body: some View {
        Label(message, systemImage: "exclamationmark.circle")
            .font(.subheadline).foregroundStyle(Color(uiColor: .systemRed))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

// MARK: - Podglądy niezależne od usług
#Preview("Ciemny – pusty formularz") {
    LoginSheet(onLogin: { _, _, _ in }).preferredColorScheme(.dark)
}
#Preview("Jasny – pusty formularz") {
    LoginSheet(onLogin: { _, _, _ in }).preferredColorScheme(.light)
}
#Preview("Wypełniony formularz") {
    LoginSheet(onLogin: { _, _, _ in }, initialUsername: "demo", initialPassword: "demo123")
}
#Preview("Logowanie") {
    LoginSheet(isLoading: true, onLogin: { _, _, _ in }, initialUsername: "demo", initialPassword: "demo123")
}
#Preview("Błąd") {
    LoginSheet(errorMessage: "Nieprawidłowy login lub hasło.", onLogin: { _, _, _ in })
}
#Preview("Dynamic Type") {
    LoginSheet(onLogin: { _, _, _ in }).environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Natywny arkusz") {
    Color(uiColor: .systemBackground).sheet(isPresented: .constant(true)) {
        LoginSheet(onLogin: { _, _, _ in })
    }
}
