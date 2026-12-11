//  Theme.swift — colours taken from the TouchGrass prototype screens.

import SwiftUI

extension Color {
    static let tgMint   = Color(red: 0.69, green: 0.88, blue: 0.79)   // screen background
    static let tgForest = Color(red: 0.13, green: 0.29, blue: 0.21)   // buttons, selected chips
    static let tgInk    = Color(red: 0.09, green: 0.16, blue: 0.12)   // headings
    static let tgMuted  = Color(red: 0.29, green: 0.37, blue: 0.33)   // body text
    static let tgCard   = Color(red: 0.96, green: 0.98, blue: 0.96)   // cards
    static let tgChip   = Color(red: 0.86, green: 0.93, blue: 0.89)   // icon tiles, presets
}

extension Font {
    static let tgTitle    = Font.system(size: 34, weight: .bold, design: .rounded)
    static let tgHeadline = Font.system(size: 24, weight: .bold, design: .rounded)
}

struct TGPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var dimmed = false          // looks disabled but still responds to taps

    func makeBody(configuration: Configuration) -> some View {
        let active = isEnabled && !dimmed
        configuration.label
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .foregroundStyle(active ? Color.white : Color.tgForest.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(active ? Color.tgForest : Color.tgForest.opacity(0.2))
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Swipe in from the left edge to go back, like a navigation pop. Used on sheets,
/// which otherwise only dismiss by swiping down.
private struct EdgeSwipeBack: ViewModifier {
    let isEnabled: Bool
    let action: () -> Void
    @GestureState private var dragX: CGFloat = 0

    private let edgeWidth: CGFloat = 24
    private let threshold: CGFloat = 90

    func body(content: Content) -> some View {
        content
            .offset(x: dragX)   // content follows the finger so the gesture feels live
            .animation(.interactiveSpring, value: dragX)
            .overlay(alignment: .leading) {
                if isEnabled {
                    Color.clear
                        .frame(width: edgeWidth)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 10)
                                .updating($dragX) { value, state, _ in
                                    state = max(0, value.translation.width)
                                }
                                .onEnded { value in
                                    if value.translation.width > threshold
                                        || value.predictedEndTranslation.width > threshold * 2 {
                                        action()
                                    }
                                }
                        )
                        .ignoresSafeArea()
                        .accessibilityHidden(true)
                }
            }
    }
}

/// Lets a full-screen layout adapt to any phone size. The content is placed in a
/// ScrollView that is at least as tall as the screen, so on large phones it looks
/// exactly like a fixed layout (Spacers still push things apart), while on smaller
/// phones it scrolls instead of getting cut off.
private struct FitsScreen: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { geo in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)   // no bounce when everything already fits
        }
    }
}

extension View {
    func fitsScreen() -> some View {
        modifier(FitsScreen())
    }

    func edgeSwipeBack(isEnabled: Bool = true, perform action: @escaping () -> Void) -> some View {
        modifier(EdgeSwipeBack(isEnabled: isEnabled, action: action))
    }
}

struct Chip: View {
    let title: String
    let selected: Bool
    var badge: Int? = nil
    var minWidth: CGFloat? = nil   // lets a group of chips share the same width
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let badge { Text("\(badge)").font(.caption.bold()) }
                Text(title).font(.subheadline.bold())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minWidth: minWidth)
            .foregroundStyle(selected ? Color.white : Color.tgForest)
            .background(Capsule().fill(selected ? Color.tgForest : Color.clear))
            .overlay(Capsule().stroke(Color.tgForest, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
