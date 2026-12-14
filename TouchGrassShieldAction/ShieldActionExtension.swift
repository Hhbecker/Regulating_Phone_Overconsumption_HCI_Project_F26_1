//
//  ShieldActionExtension.swift
//  TouchGrassShieldAction
//
//  Created by Henry Becker on 12/9/26.
//

import FamilyControls
import ManagedSettings
import UserNotifications
import os

private let log = Logger(subsystem: "com.hbecker.TouchGrass", category: "ShieldAction")

final class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        log.notice("application handler, action=\(String(describing: action))")
        // The app is known here, so the remembered app isn't needed. Clear it so it can't
        // be picked up by a later category tap for a different app.
        UnlockTarget.clearLastShielded()

        // An app blocked through a category isn't in `applicationTokens`. Normally those
        // taps arrive in the category handler below; this fallback only covers the rare
        // case where they arrive here instead. It can't tell which category rule covers
        // the app, so it prefers an active one (see `respond`).
        let rules = RuleArchive.load()
        let listsApp: (Rule) -> Bool = { $0.selection.applicationTokens.contains(application) }
        let listsCategories: (Rule) -> Bool = { !$0.selection.categoryTokens.isEmpty }
        let matching = rules.contains(where: listsApp) ? listsApp : listsCategories
        respond(to: action, target: .app(application),
                matching: matching, completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        // Websites aren't shielded, so there's nothing to unlock individually.
        completionHandler(.close)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        // Apps blocked through a category arrive here. The callback doesn't say which app
        // was opened, so use the one the shield configuration just displayed.
        log.notice("category handler, action=\(String(describing: action))")
        // If iOS didn't identify the app, unlock the whole category instead.
        let target = UnlockTarget.lastShielded ?? .category(category)
        // Use it once only. iOS may show a shield it built earlier without asking the
        // configuration extension again, so a leftover value could be a different app.
        UnlockTarget.clearLastShielded()
        log.notice("category handler: unlocking \(target.key.hasPrefix("a") ? "app" : "whole category")")
        respond(to: action, target: target,
                matching: { $0.selection.categoryTokens.contains(category) },
                completionHandler: completionHandler)
    }

    /// An action extension can't open the app itself, so the button posts a notification;
    /// tapping it launches TouchGrass, which reads `pendingUnlockKey` (see Router).
    private func respond(to action: ShieldAction,
                         target: UnlockTarget,
                         matching isBlockedBy: (Rule) -> Bool,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        // "Close App" (secondary) just dismisses the shield, with no notification.
        guard action == .primaryButtonPressed else {
            log.notice("closing: secondary button")
            completionHandler(.close)
            return
        }

        // Prefer a rule that is currently active, so overlapping rules pick the live one.
        let matches = RuleArchive.load().filter(isBlockedBy)
        log.notice("respond: \(matches.count) matching rules")
        guard let rule = matches.first(where: { $0.isActive() }) ?? matches.first else {
            log.error("closing: no saved rule matches")
            completionHandler(.close)
            return
        }
        Shared.defaults.set(rule.id.uuidString, forKey: Shared.pendingUnlockKey)
        target.register()
        Shared.defaults.set(target.key, forKey: Shared.pendingUnlockTargetKey)

        let content = UNMutableNotificationContent()
        content.title = "Open TouchGrass"
        content.sound = .default
        let request = UNNotificationRequest(identifier: "unlock.\(rule.id.uuidString).\(target.key)",
                                            content: content, trigger: nil)

        // Keep the shield up (.defer) rather than closing it; only respond after the
        // notification is queued, so the process isn't suspended first.
        UNUserNotificationCenter.current().add(request) { error in
            if let error { log.error("notification failed: \(error.localizedDescription)") }
            else { log.notice("notification queued for rule \(rule.id.uuidString)") }
            completionHandler(.defer)
        }
    }
}
