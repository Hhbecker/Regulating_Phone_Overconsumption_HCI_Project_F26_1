//
//  ShieldActionExtension.swift
//  TouchGrassShieldAction
//
//  Created by Henry Becker on 12/9/26.
//

import FamilyControls
import ManagedSettings
import UserNotifications

final class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, matching: { $0.selection.applicationTokens.contains(application) },
                completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, matching: { $0.selection.webDomainTokens.contains(webDomain) },
                completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, matching: { $0.selection.categoryTokens.contains(category) },
                completionHandler: completionHandler)
    }

    /// An action extension can't open the app itself, so the button posts a notification;
    /// tapping it launches TouchGrass, which reads `pendingUnlockKey` (see Router).
    private func respond(to action: ShieldAction,
                         matching isBlockedBy: (Rule) -> Bool,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        // "Close App" (secondary) just dismisses the shield, with no notification.
        guard action == .primaryButtonPressed else {
            completionHandler(.close)
            return
        }

        // Prefer a rule that is currently active, so overlapping rules pick the live one.
        let matches = RuleArchive.load().filter(isBlockedBy)
        guard let rule = matches.first(where: { $0.isActive() }) ?? matches.first else {
            completionHandler(.close)
            return
        }
        Shared.defaults.set(rule.id.uuidString, forKey: Shared.pendingUnlockKey)

        let content = UNMutableNotificationContent()
        content.title = "Open TouchGrass to complete your obstacle"
        content.sound = .default
        let request = UNNotificationRequest(identifier: "unlock.\(rule.id.uuidString)",
                                            content: content, trigger: nil)

        // Keep the shield up (.defer) rather than closing it; only respond after the
        // notification is queued, so the process isn't suspended first.
        UNUserNotificationCenter.current().add(request) { _ in
            completionHandler(.defer)
        }
    }
}

