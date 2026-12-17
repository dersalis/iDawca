import SwiftUI

// Opis zakładki niezależny od konkretnych ekranów aplikacji.
struct AtmosphericTabItem<Destination: Hashable>: Identifiable {
    let id: Destination
    let title: String
    let icon: String
}

// Pasek korzysta z tej samej powierzchni szklanej co pozostałe kafelki.
struct AtmosphericTabBar<Destination: Hashable>: View {
    let items: [AtmosphericTabItem<Destination>]
    @Binding var selection: Destination

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 21
    @Namespace private var selectionNamespace

    var body: some View {
        AtmosphericGlassCard(cornerRadius: 1000, padding: AppSpacing.tiny) {
            if dynamicTypeSize.isAccessibilitySize {
                // Przy dużym tekście zachowujemy pełne etykiety i dostęp do każdej zakładki.
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(spacing: AppSpacing.tiny) {
                            ForEach(items) { item in
                                tabButton(item, compact: false)
                                    .id(item.id)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { proxy.scrollTo(selection, anchor: .center) }
                    .onChange(of: selection) { _, destination in
                        withAnimation(reduceMotion ? nil : AppTheme.standardAnimation) {
                            proxy.scrollTo(destination, anchor: .center)
                        }
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(items) { item in
                        tabButton(item, compact: true)
                    }
                }
            }
        }
        // Cień rysowany pod całą kapsułką, bez cieni pod ikonami i tekstem.
        .background {
            if !reduceTransparency && contrast != .increased {
                ZStack {
                    // Miękki cień otoczenia podkreśla unoszenie paska nad treścią.
                    RoundedRectangle(cornerRadius: 1000, style: .continuous)
                        .fill(Color("GlassShadow").opacity(colorScheme == .dark ? 0.45 : 0.28))
                        .blur(radius: 20)
                        .offset(y: 6)

                    // Cień kontaktowy oddziela krawędź kapsułki od kafelków.
                    RoundedRectangle(cornerRadius: 1000, style: .continuous)
                        .fill(Color("GlassShadow").opacity(colorScheme == .dark ? 0.18 : 0.12))
                        .blur(radius: 4)
                        .offset(y: 2)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        // Subtelna obwódka oddziela pływający pasek od treści pod nim.
        .overlay {
            RoundedRectangle(cornerRadius: 1000, style: .continuous)
                .strokeBorder(
                    Color("GlassBorder").opacity(contrast == .increased ? 0.85 : (colorScheme == .dark ? 0.55 : 0.35)),
                    lineWidth: contrast == .increased ? 1.5 : max(0.75, AppTheme.borderWidth)
                )
                .overlay {
                    if !reduceTransparency && contrast != .increased {
                        RoundedRectangle(cornerRadius: 1000, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color("GlassHighlight").opacity(0.30),
                                             Color("GlassHighlight").opacity(0.08),
                                             Color("GlassHighlight").opacity(0.02)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.75
                            )
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pasek nawigacji")
        .animation(reduceMotion ? nil : AppTheme.standardAnimation, value: selection)
    }

    private func tabButton(_ item: AtmosphericTabItem<Destination>, compact: Bool) -> some View {
        let isSelected = selection == item.id

        return Button {
            selection = item.id
        } label: {
            VStack(spacing: AppSpacing.tiny) {
                Image(systemName: item.icon)
                    .font(.system(size: iconSize, weight: .regular))
                    .accessibilityHidden(true)

                Text(item.title)
                    .font(AppTypography.annotation)
                    .lineLimit(compact ? 2 : nil)
                    .minimumScaleFactor(compact ? 0.75 : 1)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: !compact, vertical: true)
            }
            .foregroundStyle(isSelected ? Color("AccentColor") : Color("TextSecondary"))
            .padding(.vertical, AppSpacing.small)
            .padding(.horizontal, compact ? 2 : AppSpacing.medium)
            .frame(minWidth: 44, maxWidth: compact ? .infinity : nil, minHeight: 44)
            .background {
                if isSelected {
                    Capsule()
                        .fill(selectionFill)
                        .overlay {
                            Capsule().strokeBorder(
                                Color("GlassBorder").opacity(contrast == .increased ? 0.8 : 0.14),
                                lineWidth: contrast == .increased ? 1 : AppTheme.borderWidth
                            )
                        }
                        .matchedGeometryEffect(id: "activeTab", in: selectionNamespace)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var selectionFill: Color {
        if reduceTransparency || contrast == .increased {
            return Color("SurfaceElevated")
        }
        // Lżejsze zaznaczenie zwiększa kontrast czerwonej ikony i etykiety.
        return Color("GlassHighlight").opacity(AppTheme.highlightOpacity * 0.4)
    }
}
