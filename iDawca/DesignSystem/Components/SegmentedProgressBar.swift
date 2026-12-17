import SwiftUI

// Rysowanie skali bez tworzenia osobnego widoku dla każdej kreski.
struct SegmentedProgressBar: View {
    let progress: Double
    var segments: Int = 56
    var majorEvery: Int = 7
    var showsIndicator = false
    var accessibilityTitle = "Postęp"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    init(progress: Double, segments: Int = 56, majorEvery: Int = 7, showsIndicator: Bool = false, accessibilityTitle: String = "Postęp") {
        self.progress = progress
        self.segments = segments
        self.majorEvery = majorEvery
        self.showsIndicator = showsIndicator
        self.accessibilityTitle = accessibilityTitle
    }

    private var fraction: Double { progress.isFinite ? min(1, max(0, progress)) : 0 }
    var body: some View {
        Canvas { context, size in
            let count = max(1, min(segments, min(200, Int(size.width / 3))))
            let step = size.width / CGFloat(count)
            let width = min(2, step * 0.50)
            let completed = Int((fraction * Double(count)).rounded(.down))
            for i in 0..<count {
                let height: CGFloat = i.isMultiple(of: max(1, majorEvery)) ? 22 : 14
                let rect = CGRect(x: (CGFloat(i) + 0.5) * step - width / 2,
                                  y: (size.height - height) / 2, width: width, height: height)
                let path = Path(roundedRect: rect, cornerRadius: width / 2)
                if i < completed {
                    context.fill(path, with: .color(Color("ProgressActive")))
                } else {
                    // Zachowujemy kolor skali z Assets i wzmacniamy kontrast
                    // neutralnym kolorem tekstu, niezależnie od refleksu szkła.
                    context.fill(path, with: .color(Color("ProgressInactive")))
                    context.fill(path, with: .color(
                        Color("TextPrimary").opacity(contrast == .increased ? 0.65 : 0.36)
                    ))
                }
                if contrast == .increased && i < completed {
                    context.stroke(path, with: .color(Color("TextPrimary")), lineWidth: 0.5)
                }
            }
            if showsIndicator && size.width >= 8 {
                let x = 4 + (size.width - 8) * CGFloat(fraction)
                context.fill(Path(ellipseIn: CGRect(x: x - 4, y: size.height / 2 - 4, width: 8, height: 8)), with: .color(Color("ProgressIndicator")))
            }
        }
        .frame(height: 26)
        .animation(reduceMotion ? nil : AppTheme.standardAnimation, value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityTitle))
        .accessibilityValue(Text(fraction.formatted(.percent.precision(.fractionLength(0...1)))))
    }
}

#Preview("Progress") {
    SegmentedProgressBar(progress: 0.65, showsIndicator: true).padding()
}

#Preview("Oczekiwanie — ciemny") {
    AtmosphericGlassCard {
        SegmentedProgressBar(progress: 1.0 / 56, showsIndicator: true)
    }
    .padding(AppSpacing.screen)
    .background { AtmosphericBackground() }
    .preferredColorScheme(.dark)
}

#Preview("Oczekiwanie — jasny") {
    AtmosphericGlassCard {
        SegmentedProgressBar(progress: 1.0 / 56, showsIndicator: true)
    }
    .padding(AppSpacing.screen)
    .background { AtmosphericBackground() }
    .preferredColorScheme(.light)
}
