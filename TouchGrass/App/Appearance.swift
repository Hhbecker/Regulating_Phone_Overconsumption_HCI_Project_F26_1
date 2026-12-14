//  Appearance.swift — lets people choose Light or Dark for TouchGrass only, or match the phone.
//  Target membership: TouchGrass app only.

import SwiftUI
import UIKit

enum AppearanceSetting: String, CaseIterable, Identifiable {
    case system, light, dark

    /// Saved in the app's own defaults: it's a preference for this app, not something
    /// the extensions need.
    static let storageKey = "appearance"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "Match phone"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var symbol: String {
        switch self {
        case .system: "iphone"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    private var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Sets the style on the app's windows rather than using SwiftUI's
    /// `preferredColorScheme`. That also covers sheets, alerts and Apple's app picker,
    /// and switching back to "Match phone" takes effect straight away.
    func apply() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = interfaceStyle
            }
        }
    }
}

/// The sun/moon button on Your Rules. Opens a short menu: Match phone, Light, Dark.
struct AppearanceButton: View {
    @AppStorage(AppearanceSetting.storageKey) private var appearance: AppearanceSetting = .system

    var body: some View {
        Menu {
            Picker("Appearance", selection: $appearance) {
                ForEach(AppearanceSetting.allCases) { option in
                    Label(option.title, systemImage: option.symbol).tag(option)
                }
            }
        } label: {
            Image(systemName: appearance.symbol)
                .font(.title2)
                .foregroundStyle(Color.tgForest)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Appearance")
        .accessibilityValue(appearance.title)
        .accessibilityHint("Choose light or dark for TouchGrass, or match your phone")
    }
}
