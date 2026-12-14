//  Theme.swift — colours taken from the TouchGrass prototype screens, with a dark version
//  of each. They follow the system Light/Dark setting automatically, and switch to
//  stronger versions when Settings › Accessibility › Display & Text Size ›
//  Increase Contrast is on.
//
//  The names describe their role in light mode. In dark mode the roles stay the same but
//  the brightness flips: tgMint (background) becomes a very dark green, and tgForest
//  (buttons, accents) becomes a light green. So anything drawn ON tgForest must use
//  tgOnAccent rather than white.
//
//  Contrast: every text pairing is at least 4.5:1 (WCAG AA) normally, and at least
//  7:1 (WCAG AAA) with Increase Contrast on.

import SwiftUI
import UIKit

/// Builds a colour that switches with the system appearance and the Increase Contrast
/// setting. Nonisolated so UIKit can resolve it from any thread.
nonisolated private func adaptive(light: UIColor, dark: UIColor,
                                  lightHigh: UIColor, darkHigh: UIColor) -> Color {
    Color(uiColor: UIColor { traits in
        let high = traits.accessibilityContrast == .high
        if traits.userInterfaceStyle == .dark {
            return high ? darkHigh : dark
        }
        return high ? lightHigh : light
    })
}

nonisolated private func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
    UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
}

extension Color {
    /// Screen background.
    static let tgMint   = adaptive(light: rgb(176, 224, 201), dark: rgb(15, 31, 24),
                                   lightHigh: rgb(176, 224, 201), darkHigh: rgb(5, 12, 9))
    /// Buttons, selected chips, accent text and icons.
    static let tgForest = adaptive(light: rgb(33, 74, 54), dark: rgb(127, 211, 175),
                                   lightHigh: rgb(18, 41, 29), darkHigh: rgb(166, 232, 201))
    /// Headings.
    static let tgInk    = adaptive(light: rgb(23, 41, 31), dark: rgb(230, 242, 236),
                                   lightHigh: rgb(5, 12, 8), darkHigh: rgb(255, 255, 255))
    /// Body text.
    static let tgMuted  = adaptive(light: rgb(74, 94, 84), dark: rgb(169, 191, 180),
                                   lightHigh: rgb(28, 38, 33), darkHigh: rgb(211, 227, 219))
    /// Cards.
    static let tgCard   = adaptive(light: rgb(245, 250, 245), dark: rgb(27, 46, 37),
                                   lightHigh: rgb(255, 255, 255), darkHigh: rgb(27, 46, 37))
    /// Icon tiles, presets.
    static let tgChip   = adaptive(light: rgb(219, 237, 227), dark: rgb(38, 61, 50),
                                   lightHigh: rgb(219, 237, 227), darkHigh: rgb(44, 70, 58))
    /// Text and icons drawn on top of tgForest (white in light mode, dark green in dark mode).
    static let tgOnAccent = adaptive(light: .white, dark: rgb(15, 31, 24),
                                     lightHigh: .white, darkHigh: rgb(5, 12, 9))
    /// The full-screen "Correct!" celebration. In dark mode it stays dark instead of
    /// flashing a bright screen.
    static let tgSuccessBackground = adaptive(light: rgb(33, 74, 54), dark: rgb(31, 74, 56),
                                              lightHigh: rgb(18, 41, 29), darkHigh: rgb(20, 56, 41))
    static let tgSuccessForeground = adaptive(light: rgb(176, 224, 201), dark: rgb(127, 211, 175),
                                              lightHigh: rgb(176, 224, 201), darkHigh: rgb(166, 232, 201))
    /// Outline drawn around cards only when Increase Contrast is on, so their edges don't
    /// depend on a slight difference in shade.
    static let tgCardBorder = adaptive(light: .clear, dark: .clear,
                                       lightHigh: rgb(28, 38, 33), darkHigh: rgb(211, 227, 219))
    /// Warnings and errors. Darker than the system red (which is about 3.4:1 on cards and
    /// 2.4:1 on the mint) so it stays readable on both. At least 5:1 on cards and the
    /// background in every mode, and at least 7:1 with Increase Contrast on. The dark
    /// versions are a soft pink-red, because a deep red disappears on dark green.
    static let tgWarning = adaptive(light: rgb(163, 32, 26), dark: rgb(255, 138, 128),
                                    lightHigh: rgb(122, 23, 18), darkHigh: rgb(255, 180, 171))
}

/// The standard card background. With Increase Contrast on, it also gets an outline.
private struct TGCardBackground: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast
    let cornerRadius: CGFloat
    var style: RoundedCornerStyle = .circular

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: style)
        content
            .background(Color.tgCard, in: shape)
            .overlay {
                if contrast == .increased {
                    shape.strokeBorder(Color.tgCardBorder, lineWidth: 1.5)
                        .allowsHitTesting(false)
                }
            }
    }
}

extension View {
    /// Use instead of `.background(Color.tgCard, in: RoundedRectangle(...))`.
    func tgCardBackground(cornerRadius: CGFloat, style: RoundedCornerStyle = .circular) -> some View {
        modifier(TGCardBackground(cornerRadius: cornerRadius, style: style))
    }
}

extension Font {
    static let tgTitle    = Font.system(size: 34, weight: .bold, design: .rounded)
    static let tgHeadline = Font.system(size: 24, weight: .bold, design: .rounded)
}

struct TGPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorSchemeContrast) private var contrast
    var dimmed = false          // looks disabled but still responds to taps

    func makeBody(configuration: Configuration) -> some View {
        let active = isEnabled && !dimmed
        let high = contrast == .increased
        // With Increase Contrast, an unavailable button is still easy to read: solid
        // label and an outline, instead of faded text on a faint fill.
        configuration.label
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .foregroundStyle(active ? Color.tgOnAccent : Color.tgForest.opacity(high ? 1 : 0.6))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(active ? Color.tgForest : Color.tgForest.opacity(high ? 0.12 : 0.2))
            )
            .overlay {
                if !active && high {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.tgForest, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        .allowsHitTesting(false)
                }
            }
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
            .foregroundStyle(selected ? Color.tgOnAccent : Color.tgForest)
            .background(Capsule().fill(selected ? Color.tgForest : Color.clear))
            .overlay(Capsule().stroke(Color.tgForest, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
