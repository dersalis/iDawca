import SwiftUI
import UIKit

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
                VStack(spacing: 12) {
                    ProfileIdentityCard(profile: profile)
                    settingsCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            destinationRow("Legitymacja HDK", icon: "creditcard")
            Divider().padding(.leading, 44)
            destinationRow("Powiadomienia", icon: "bell")
            Divider().padding(.leading, 44)
            destinationRow("Prywatność i dane", icon: "shield")
            Divider().padding(.leading, 44)
            ProfileSettingsRow(title: "Ostatnia aktualizacja", icon: "arrow.triangle.2.circlepath", value: profile.lastUpdate)
        }
        .padding(.horizontal, 14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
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
        HStack(spacing: 14) {
            Image(systemName: "person")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 64, height: 64)
                .background(Color.accentColor.opacity(0.14), in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text(profile.name)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                Text(profile.bloodGroup)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.accentColor)
                Text(profile.donationCenter)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

private struct ProfileSettingsRow: View {
    let title: String
    let icon: String
    var value: String? = nil
    var showsChevron = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 14)
        .frame(minHeight: 56)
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
