//
//  TouchGrassMonitor.swift
//  TouchGrassMonitor
//
//  Puts shields back up so the obstacle appears again:
//   - at the start of each rule's schedule (for all-day rules that is midnight),
//   - when an unlock window ends (end of the day, or after the cooldown if it's close to midnight),
//   - when the person has used the apps for their chosen session length after unlocking.
//

import DeviceActivity
import ManagedSettings

nonisolated final class TouchGrassMonitor: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Unlock windows start with the shield lifted on purpose.
        guard let rule = rule(for: activity), activity.isRuleSchedule else { return }
        // Start of the schedule (midnight for all-day rules): reset the shield.
        if rule.isActive() {
            Shield.apply(rule)
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard let rule = rule(for: activity) else { return }

        if activity.isUnlockWindow {
            // Stopping a window early (e.g. a new unlock replacing it) also lands here.
            // Only re-shield when the window actually reached its scheduled end.
            guard UnlockWindowEnd.hasEnded(activity) else { return }
            UnlockWindowEnd.clear(for: activity)
            // The unlock is over; bring the obstacle back.
            reshield(rule, activity: activity)
        } else if !rule.allDay {
            // A timed window finished, so stop shielding until the next one.
            Shield.lift(rule.id)
        }
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name,
                                         activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        guard let rule = rule(for: activity) else { return }
        // The session length is up; bring the obstacle back.
        reshield(rule, activity: activity)
    }

    /// Unlock windows belong to a single app, so only that app gets its shield back.
    private func reshield(_ rule: Rule, activity: DeviceActivityName) {
        guard rule.isActive() else { return }
        if let key = activity.unlockTargetKey, let target = UnlockTarget.lookup(key: key) {
            Shield.restore(rule, target: target)
        } else {
            Shield.apply(rule)
        }
    }

    private func rule(for activity: DeviceActivityName) -> Rule? {
        guard let id = activity.ruleID else { return nil }
        return RuleArchive.rule(withID: id)
    }
}
