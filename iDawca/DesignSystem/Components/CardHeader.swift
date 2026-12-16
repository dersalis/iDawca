import SwiftUI

struct CardHeader: View {
    let title: String
    var icon: String? = nil
    var tint: Color = .accentColor
    var showsChevron = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
            if let icon {
                Image(systemName: icon).accessibilityHidden(true)
            }
            Text(title).fixedSize(horizontal: false, vertical: true)
            if showsChevron {
                Spacer(minLength: AppSpacing.small)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color("TextSecondary"))
                    .accessibilityHidden(true)
            }
        }
        .font(AppTypography.cardTitle)
        .foregroundStyle(tint)
    }
}
