//
//  TouchGrassMonitor.swift
//  TouchGrassMonitor
//
//  Puts shields back up so the obstacle appears again:
//   - at the start of each rule's schedule (for all-day rules that is midnight),
//   - when an unlock window ends (end of the day, or after the cooldown if it's close to midnight),
//   - when the person has used the apps for their chosen session length after unlocking.
//  It also lifts shields on days a rule doesn't cover, and stops finished unlock windows
//  so they don't pile up against Screen Time's limit on monitored activities.
//

import DeviceActivity
import ManagedSettings

nonisolated final class TouchGrassMonitor: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Unlock windows start with the shield lifted on purpose.
        guard activity.isRuleSchedule, let id = activity.ruleID else { return }
        guard let rule = RuleArchive.rule(withID: id) else {
            // The rule was deleted but its schedule is still running: clean up.
            Shield.lift(id)
            DeviceActivityCenter().stopMonitoring([activity])
            return
        }
        // Start of the schedule (midnight for all-day rules): reset the shield on days
        // the rule covers, and make sure it's off on days it doesn't.
        if rule.isActive() {
            Shield.apply(rule)
        } else {
            Shield.lift(rule.id)
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        let rule = rule(for: activity)

        if activity.isUnlockWindow {
            // Stopping a window early (e.g. a new unlock replacing it) also lands here,
            // possibly after the replacement window has already started under the same
            // name. Only act when the window actually reached its scheduled end.
            guard UnlockWindowEnd.hasEnded(activity) else { return }
            UnlockWindowEnd.clear(for: activity)
            // One-off window: it's finished, so stop monitoring it to free the slot.
            DeviceActivityCenter().stopMonitoring([activity])
            // The unlock is over; bring the obstacle back.
            if let rule { reshield(rule, activity: activity) }
        } else if let rule, !rule.allDay {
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
        // The window has done its job; stop it so it doesn't count against the limit.
        if activity.isUnlockWindow {
            DeviceActivityCenter().stopMonitoring([activity])
        }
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
