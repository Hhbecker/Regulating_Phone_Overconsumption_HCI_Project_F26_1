//
//  ShieldConfigurationExtension.swift
//  TouchGrassShieldConfiguration
//
//  Created by Henry Becker on 12/9/26.
//

import ManagedSettings
import ManagedSettingsUI
import UIKit
import os

private let log = Logger(subsystem: "com.hbecker.TouchGrass", category: "ShieldConfiguration")

final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    // The extension is a separate process, so it can't use the app's Theme.swift.
    // These mirror Color.tgForest / tgMuted / tgOnAccent there, including their dark
    // versions. In light mode the background is a little darker than tgMint: it's
    // sampled from the app icon's background (RGB 158, 213, 183) so the icon blends in.
    // Each colour also has a stronger version for Increase Contrast, matching Theme.swift.
    private static func adaptive(light: UIColor, dark: UIColor,
                                 lightHigh: UIColor, darkHigh: UIColor) -> UIColor {
        UIColor { traits in
            let high = traits.accessibilityContrast == .high
            if traits.userInterfaceStyle == .dark { return high ? darkHigh : dark }
            return high ? lightHigh : light
        }
    }
    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
    }

    private let mint     = adaptive(light: rgb(158, 213, 183), dark: rgb(15, 31, 24),
                                    lightHigh: rgb(158, 213, 183), darkHigh: rgb(5, 12, 9))
    private let forest   = adaptive(light: rgb(33, 74, 54), dark: rgb(127, 211, 175),
                                    lightHigh: rgb(18, 41, 29), darkHigh: rgb(166, 232, 201))
    private let muted    = adaptive(light: rgb(74, 94, 84), dark: rgb(169, 191, 180),
                                    lightHigh: rgb(28, 38, 33), darkHigh: rgb(211, 227, 219))
    private let onAccent = adaptive(light: .white, dark: rgb(15, 31, 24),
                                    lightHigh: .white, darkHigh: rgb(5, 12, 9))

    // Same artwork as the app icon, bundled in this extension as a plain PNG resource.
    private let grassIcon = UIImage(named: "touchgrassicon")

    private var configuration: ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: mint,
            icon: grassIcon,
            subtitle: ShieldConfiguration.Label(
                // Mentions opening TouchGrass directly, in case notifications are off and
                // no notification appears. The app picks up the waiting obstacle on open.
                text: "Complete your obstacle in TouchGrass to open this app. Tap See Obstacle, then tap the notification, or just open TouchGrass.",
                color: muted
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "See Obstacle", color: onAccent),
            primaryButtonBackgroundColor: forest,
            // The secondary button has no background of its own, so it sits directly on
            // the mint. Dark green text keeps it readable (white on mint was about 1.6:1).
            secondaryButtonLabel: ShieldConfiguration.Label(text: "Close App", color: forest)
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        UnlockTarget.rememberShielded(application.token)
        return configuration
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        // The category's shield button doesn't say which app was opened, so remember it here.
        // If there's no token, rememberShielded clears the old one rather than keeping it.
        log.notice("shielding app in category; token available: \(application.token != nil), bundle id: \(application.bundleIdentifier ?? "nil")")
        UnlockTarget.rememberShielded(application.token)
        return configuration
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        configuration
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        configuration
    }
}
