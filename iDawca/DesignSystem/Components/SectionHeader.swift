import SwiftUI

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
            VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                Text(title).font(AppTypography.sectionTitle)
                    .foregroundStyle(Color("TextPrimary"))
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(AppTypography.supporting)
                        .foregroundStyle(Color("TextSecondary"))
                }
            }
            if let actionTitle, let action {
                Spacer(minLength: AppSpacing.small)
                Button(actionTitle, action: action)
                    .font(AppTypography.supporting)
                    .tint(.accentColor)
                    .frame(minHeight: 44)
            }
        }
    }
}
