import SwiftUI

struct MetricValue: View {
    enum Size { case compact, standard, prominent }
    let value: String
    var unit: String? = nil
    var size: Size = .standard
    var accessibilityText: String? = nil
    @ScaledMetric(relativeTo: .title) private var compactSize = 30.0
    @ScaledMetric(relativeTo: .title) private var standardSize = 38.0
    @ScaledMetric(relativeTo: .largeTitle) private var prominentSize = 48.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(value: String, unit: String? = nil, size: Size = .standard, accessibilityText: String? = nil) {
        self.value = value
        self.unit = unit
        self.size = size
        self.accessibilityText = accessibilityText
    }

    private var pointSize: CGFloat {
        switch size {
        case .compact: compactSize
        case .standard: standardSize
        case .prominent: prominentSize
        }
    }
    private var number: some View {
        Text(value)
            .font(AppTypography.metric(size: pointSize))
            .foregroundStyle(Color("TextPrimary"))
            .contentTransition(reduceMotion ? .identity : .numericText())
    }
    private var unitText: some View {
        Text(unit ?? "")
            .font(AppTypography.supporting)
            .foregroundStyle(Color("TextSecondary"))
    }
    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                    number
                    if unit != nil { unitText }
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: AppSpacing.tiny) {
                        number.fixedSize(horizontal: true, vertical: false)
                        if unit != nil { unitText.fixedSize() }
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.tiny) {
                        number
                        if unit != nil { unitText }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityText ?? [value, unit].compactMap { $0 }.joined(separator: " ")))
    }
}
