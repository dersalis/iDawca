import SwiftUI

struct ProfileView: View {
    private let profile = ProfileData(
        name: "Damian",
        bloodGroup: "B RhD+",
        donationCenter: "RCKiK Poznań",
        lastUpdate: "14.12.2026"
    )

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.section) {
                    ProfileIdentityCard(profile: profile)
                    settingsCard
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.small)
                .padding(.bottom, AppSpacing.section)
            }
            .background { AtmosphericBackground(showsAccentGlow: true) }
            .tint(Color("AccentColor"))
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var settingsCard: some View {
        AtmosphericGlassCard(cornerRadius: AppTheme.cardRadius, padding: AppSpacing.card) {
            VStack(spacing: 0) {
                destinationRow("Legitymacja HDK", icon: "creditcard")
                Divider().padding(.leading, 24 + AppSpacing.medium)
                destinationRow("Powiadomienia", icon: "bell")
                Divider().padding(.leading, 24 + AppSpacing.medium)
                destinationRow("Prywatność i dane", icon: "shield")
                Divider().padding(.leading, 24 + AppSpacing.medium)
                ProfileSettingsRow(title: "Ostatnia aktualizacja", icon: "arrow.triangle.2.circlepath", value: profile.lastUpdate)
            }
        }
    }

    private func destinationRow(_ title: String, icon: String) -> some View {
        NavigationLink {
            ContentUnavailableView(title, systemImage: icon, description: Text("Funkcjonalność zostanie udostępniona w kolejnym etapie."))
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
        } label: {
            ProfileSettingsRow(title: title, icon: icon, showsChevron: true)
        }
        .buttonStyle(.plain)
    }
}

private struct ProfileData {
    let name: String
    let bloodGroup: String
    let donationCenter: String
    let lastUpdate: String
}

private struct ProfileIdentityCard: View {
    let profile: ProfileData

    var body: some View {
        AtmosphericGlassCard(cornerRadius: AppTheme.cardRadius, padding: AppSpacing.card) {
            HStack(spacing: AppSpacing.medium) {
                Image(systemName: "person")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Color("AccentColor"))
                    .frame(width: 64, height: 64)
                    .background(Color("AccentColor").opacity(0.14), in: Circle())
                    .accessibilityHidden(true)
    
                VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                    Text(profile.name)
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(Color("TextPrimary"))
                    Text(profile.bloodGroup)
                        .font(AppTypography.body.weight(.medium))
                        .foregroundStyle(Color("AccentColor"))
                    Text(profile.donationCenter)
                        .font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ProfileSettingsRow: View {
    let title: String
    let icon: String
    var value: String? = nil
    var showsChevron = false

    var body: some View {
        HStack(spacing: AppSpacing.medium) {
            Image(systemName: icon)
                .font(AppTypography.body.weight(.medium))
                .foregroundStyle(Color("AccentColor"))
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(title)
                .font(AppTypography.body)
                .foregroundStyle(Color("TextPrimary"))
            Spacer(minLength: AppSpacing.small)
            if let value {
                Text(value)
                    .font(AppTypography.supporting)
                    .foregroundStyle(Color("TextSecondary"))
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(AppTypography.annotation.weight(.semibold))
                    .foregroundStyle(Color("TextTertiary"))
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, AppSpacing.medium)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Jasny") {
    ProfileView()
        .preferredColorScheme(.light)
}

#Preview("Ciemny") {
    ProfileView()
        .preferredColorScheme(.dark)
}
