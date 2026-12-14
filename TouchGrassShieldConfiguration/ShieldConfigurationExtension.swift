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
    // The extension is a separate process, so it can't use the app's Theme.swift;
    // these values mirror Color.tgMint / tgForest / tgInk / tgMuted there.
    // mint is sampled from the app icon's background (RGB 158, 213, 183) so the icon blends in.
    private let mint   = UIColor(red: 158 / 255, green: 213 / 255, blue: 183 / 255, alpha: 1)
    private let forest = UIColor(red: 0.13, green: 0.29, blue: 0.21, alpha: 1)
    private let ink    = UIColor(red: 0.09, green: 0.16, blue: 0.12, alpha: 1)
    private let muted  = UIColor(red: 0.29, green: 0.37, blue: 0.33, alpha: 1)

    // Same artwork as the app icon, bundled in this extension as a plain PNG resource.
    private let grassIcon = UIImage(named: "touchgrassicon")

    private var configuration: ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: mint,
            icon: grassIcon,
            subtitle: ShieldConfiguration.Label(
                text: "This app will not be accessible until the obstacle on TouchGrass is completed",
                color: muted
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "See Obstacle", color: .white),
            primaryButtonBackgroundColor: forest,
            secondaryButtonLabel: ShieldConfiguration.Label(text: "Close App", color: .white)
        )
    }
    

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        UnlockTarget.rememberShielded(application.token)
        return configuration
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        // The category's shield button doesn't say which app was opened, so remember it here.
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
