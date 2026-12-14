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
    // These mirror the light versions of Color.tgForest / tgMuted / tgOnAccent there.
    // The background is a little darker than tgMint: it's sampled from the app icon's
    // background (RGB 158, 213, 183) so the icon blends in.
    //
    // These must be plain, fixed colours. The system draws the shield in its own process,
    // so the ShieldConfiguration is serialized and sent over. Dynamic colours built with
    // UIColor { traits in ... } can't be sent, and iOS silently falls back to the default
    // gray shield. The shield therefore uses the same light palette in light and dark mode.
    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
    }

    private let mint     = rgb(158, 213, 183)
    private let forest   = rgb(33, 74, 54)
    private let muted    = rgb(74, 94, 84)
    private let onAccent = UIColor.white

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
