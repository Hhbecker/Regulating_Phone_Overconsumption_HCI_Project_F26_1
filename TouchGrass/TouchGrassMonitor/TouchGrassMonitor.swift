//
//  TouchGrassMonitor.swift
//  TouchGrassMonitor
//
//  Puts shields back up so the obstacle appears again:
//   - at the start of each rule's schedule (for all-day rules that is midnight),
//   - when an unlock window ends (end of the day, or after the cooldown if it's close to midnight),
//   - when the person has used the apps for their chosen allowance after unlocking,
//   - when the "while using" limit is reached.
//

import DeviceActivity
import ManagedSettings

final class TouchGrassMonitor: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Unlock windows start with the shield lifted on purpose.
        guard let rule = rule(for: activity), activity.isRuleSchedule else { return }
        // Start of the schedule (midnight for all-day rules): reset the shield.
        if rule.trigger.shieldsOnOpen, rule.isActive() {
            Shield.apply(rule)
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard let rule = rule(for: activity) else { return }

        if activity.isUnlockWindow {
            // The unlock is over; bring the obstacle back.
            reshield(rule)
        } else if !rule.allDay {
            // A timed window finished, so stop shielding until the next one.
            Shield.lift(rule.id)
        }
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name,
                                         activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        guard let rule = rule(for: activity) else { return }
        // Both the "while using" limit and the post-unlock allowance end in a shield.
        reshield(rule)
    }

    private func reshield(_ rule: Rule) {
        if rule.isActive() { Shield.apply(rule) }
    }

    private func rule(for activity: DeviceActivityName) -> Rule? {
        guard let id = activity.ruleID else { return nil }
        return RuleArchive.rule(withID: id)
    }
}
