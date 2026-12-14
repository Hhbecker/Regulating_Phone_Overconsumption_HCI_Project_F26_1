//  ScreenTimeManager.swift
//  Talks to Apple's Screen Time frameworks. These only really work on a physical iPhone.

import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity
import Combine

@MainActor
final class ScreenTimeManager: ObservableObject {
    static let shared = ScreenTimeManager()
    
    @Published private(set) var isRequestingAuthorization = false
    @Published private(set) var isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
    private let center = DeviceActivityCenter()

    func refreshStatus() {
        isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
    }

    func requestAuthorization() async {
        guard !isRequestingAuthorization else { return }   // ignore double taps
        isRequestingAuthorization = true
        defer { isRequestingAuthorization = false }

        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            print("Screen Time authorization failed:", error)
        }
        refreshStatus()
    }

    /// Starts (or restarts) monitoring for a rule. The DeviceActivityMonitor extension
    /// then turns shields on and off at the right times, even when TouchGrass isn't running.
    func apply(_ rule: Rule) {
        remove(rule)
        guard rule.isEnabled, isAuthorized else { return }

        do {
            try center.startMonitoring(.rule(rule.id), during: schedule(for: rule))
        } catch {
            print("Could not start monitoring:", error)
        }

        // If we're already inside the window, shield right away rather than waiting.
        if rule.isActive() {
            Shield.apply(rule)
        }
    }

    func remove(_ rule: Rule) {
        let unlockWindows = center.activities.filter { $0.isUnlockWindow && $0.ruleID == rule.id }
        center.stopMonitoring([.rule(rule.id)] + unlockWindows)
        Shield.lift(rule.id)
    }

    /// Called after the person clears their obstacles. Lifts the shield and starts a
    /// one-off window that runs until the end of the day. The monitor extension puts the
    /// shield back once the apps have been used for `unlockUsageMinutes`, or at the end of
    /// the window (the repeating schedule also resets the shield at midnight).
    func grantUnlock(for rule: Rule, target: UnlockTarget) {
        // Only this app is unlocked; the rule's other apps stay shielded.
        Shield.lift(rule.id, target: target)
        Shared.defaults.removeObject(forKey: Shared.pendingUnlockKey)
        Shared.defaults.removeObject(forKey: Shared.pendingUnlockTargetKey)

        let now = Date()
        let cal = Calendar.current
        // Screen Time schedules must be at least 15 minutes long. Near midnight, run
        // past it; the midnight reset still re-shields at the start of the new day.
        let endOfDay = cal.date(bySettingHour: 23, minute: 59, second: 0, of: now) ?? now
        let minimumEnd = now.addingTimeInterval(15 * 60)
        let end = max(endOfDay, minimumEnd)
        let window = DeviceActivitySchedule(
            intervalStart: cal.dateComponents([.hour, .minute, .second], from: now),
            intervalEnd: cal.dateComponents([.hour, .minute, .second], from: end),
            repeats: false
        )
        target.register()
        let apps: Set<ApplicationToken>
        let categories: Set<ActivityCategoryToken>
        switch target {
        case .app(let token): (apps, categories) = ([token], [])
        case .category(let token): (apps, categories) = ([], [token])
        }
        let allowance = DeviceActivityEvent(
            applications: apps,
            categories: categories,
            webDomains: [],
            threshold: DateComponents(minute: rule.effectiveUnlockUsageMinutes),
            // Only count usage from this unlock onward, so time spent in an earlier
            // session doesn't immediately trip the threshold again.
            includesPastActivity: false
        )
        let name = DeviceActivityName.unlock(rule.id, target: target)
        // Save the new end before stopping the old window. Stopping it makes the monitor
        // receive intervalDidEnd, and the later end tells it the window was replaced, not
        // finished, so it leaves the shield down.
        UnlockWindowEnd.save(end, for: name)
        center.stopMonitoring([name])
        do {
            try center.startMonitoring(name, during: window,
                                       events: [.unlockAllowance: allowance])
        } catch {
            print("Could not start unlock window:", error)
        }
    }

    private func schedule(for rule: Rule) -> DeviceActivitySchedule {
        if rule.allDay {
            return DeviceActivitySchedule(
                intervalStart: DateComponents(hour: 0, minute: 0),
                intervalEnd: DateComponents(hour: 23, minute: 59),
                repeats: true
            )
        }
        // Days of the week are checked inside the monitor extension.
        return DeviceActivitySchedule(intervalStart: rule.start, intervalEnd: rule.end, repeats: true)
    }
}
