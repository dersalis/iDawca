import SwiftUI

struct StatusIndicator: View {
    enum Status {
        case success, warning, error, information, inactive
        var color: Color {
            switch self {
            case .success: Color("StatusSuccess")
            case .warning: Color("StatusWarning")
            case .error: Color("StatusError")
            case .information: Color("StatusInformation")
            case .inactive: Color("StatusInactive")
            }
        }
        var icon: String {
            switch self {
            case .success: "checkmark.circle"
            case .warning: "exclamationmark.triangle"
            case .error: "xmark.circle"
            case .information: "info.circle"
            case .inactive: "minus.circle"
            }
        }
    }
    let title: String
    let status: Status

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.tiny) {
            Image(systemName: status.icon)
                .foregroundStyle(status.color)
                .accessibilityHidden(true)
            Text(title).foregroundStyle(Color("TextPrimary"))
        }
        .font(AppTypography.supporting)
        .accessibilityElement(children: .combine)
    }
}
