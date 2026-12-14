import SwiftUI

struct SetupAgendaCard: View {
    @Environment(\.colorSchemeContrast) private var contrast
    private let steps = [
        "Learn about the obstacles","Enable permissions",
        "Apply obstacles to apps of your choosing"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Setup agenda")
                .font(.system(size: 18, weight: .semibold))   // Outfit in the prototype
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, title in
                    HStack(spacing: 12) {
                        Text("\(index + 1)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.tgOnAccent)
                            .frame(width: 28, height: 28)
                            .background(Color.tgForest, in: Circle())
                            .accessibilityHidden(true)

                        Text(title)
                            .font(.system(size: 16, weight: .medium))
                            .fixedSize(horizontal: false, vertical: true)   // wrap to extra lines instead of truncating
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Step \(index + 1): \(title)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            // See-through normally; solid with an outline when Increase Contrast is on.
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.tgCard.opacity(contrast == .increased ? 1 : 0.7))
        )
        .overlay {
            if contrast == .increased {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.tgCardBorder, lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
        }
        .foregroundStyle(Color.tgInk)
    }
}

#Preview {
    ZStack {
        Color.tgMint.ignoresSafeArea()
        SetupAgendaCard().padding(28)
    }
}
