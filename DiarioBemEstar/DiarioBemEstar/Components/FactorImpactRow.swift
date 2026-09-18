import SwiftUI

/// Uma linha do "o que mexe com você": barra divergente + números crus.
struct FactorImpactRow: View {
    let impact: FactorImpact
    /// Maior diferença absoluta da lista, para dimensionar as barras.
    let scale: Double

    private var fraction: Double {
        guard scale > 0 else { return 0 }
        return min(abs(impact.difference) / scale, 1)
    }

    private var tint: Color {
        switch impact.evidence {
        case .insufficient: return .gray
        case .emerging: return impact.isFavorable ? .teal : .orange
        case .moderate, .strong: return impact.isFavorable ? .green : .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: impact.factor.symbolName)
                    .font(.footnote)
                    .foregroundStyle(tint)
                    .frame(width: 20)
                Text(impact.factor.label)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(AppFormatters.signed(impact.difference))
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(tint)
            }

            // Barra que sai do centro: direita para fatores que elevam a nota.
            GeometryReader { proxy in
                let half = proxy.size.width / 2
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 8)
                    Capsule()
                        .fill(tint.opacity(impact.evidence == .insufficient ? 0.35 : 0.85))
                        .frame(width: max(half * fraction, 2), height: 8)
                        .offset(x: impact.isFavorable ? half : half - max(half * fraction, 2))
                }
                .frame(height: 8)
            }
            .frame(height: 10)

            HStack(spacing: 6) {
                Text("Com: \(AppFormatters.number(impact.meanWith)) (\(impact.countWith) dias)")
                Text("·")
                Text("Sem: \(AppFormatters.number(impact.meanWithout)) (\(impact.countWithout) dias)")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                Text(impact.evidence.label)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(tint.opacity(0.15)))
                    .foregroundStyle(tint)
                if let p = impact.pValue, impact.evidence != .insufficient {
                    Text("p = \(AppFormatters.number(p, decimals: 3))")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(impact.factor.label): diferença de \(AppFormatters.signed(impact.difference)) pontos. \(impact.evidence.label).")
    }
}
