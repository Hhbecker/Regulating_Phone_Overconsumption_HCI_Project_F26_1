//  Shared.swift
//  Target membership: TouchGrass app + ALL THREE extensions.

import Foundation
import CryptoKit
import FamilyControls
import ManagedSettings
import DeviceActivity

enum Shared {
    /// Change this to the App Group you create in Signing & Capabilities.
    /// It must be identical in the app and every extension.
    static let appGroupID = "group.com.hbecker.TouchGrass"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static let rulesKey = "rules.v1"
    /// Set by the Shield Action extension when someone taps "See Obstacle".
    static let pendingUnlockKey = "pendingUnlockRuleID"
    /// Which single app/category within the rule the person is unlocking (see `UnlockTarget.key`).
    static let pendingUnlockTargetKey = "pendingUnlockTargetKey"
    /// Maps `UnlockTarget.key` to the app's token.
    static let unlockTokensKey = "unlockTokens.v1"
    /// The app whose shield was most recently shown (set by the shield configuration extension).
    static let lastShieldedAppKey = "lastShieldedApp"
    /// Maps an unlock window's activity name to its scheduled end (seconds since 1970).
    static let unlockWindowEndsKey = "unlockWindowEnds.v1"
}

// MARK: - When unlock windows are scheduled to end

/// `intervalDidEnd` fires both when an unlock window reaches its scheduled end and when
/// `stopMonitoring` cancels it early (e.g. a new unlock replacing the old window). Saving the
/// scheduled end lets the monitor tell the two apart and only re-shield on a real end.
enum UnlockWindowEnd {
    /// Callbacks can arrive slightly before the scheduled end, so allow a little slack.
    private static let tolerance: TimeInterval = 60

    static func save(_ end: Date, for activity: DeviceActivityName) {
        var map = Shared.defaults.dictionary(forKey: Shared.unlockWindowEndsKey) as? [String: Double] ?? [:]
        map[activity.rawValue] = end.timeIntervalSince1970
        Shared.defaults.set(map, forKey: Shared.unlockWindowEndsKey)
    }

    static func clear(for activity: DeviceActivityName) {
        var map = Shared.defaults.dictionary(forKey: Shared.unlockWindowEndsKey) as? [String: Double] ?? [:]
        map[activity.rawValue] = nil
        Shared.defaults.set(map, forKey: Shared.unlockWindowEndsKey)
    }

    /// True if the window has reached its scheduled end, false if it was cancelled early.
    /// Windows with no saved end are treated as finished, matching the old behavior.
    static func hasEnded(_ activity: DeviceActivityName, at date: Date = .now) -> Bool {
        let map = Shared.defaults.dictionary(forKey: Shared.unlockWindowEndsKey) as? [String: Double]
        guard let end = map?[activity.rawValue] else { return true }
        return date.timeIntervalSince1970 >= end - tolerance
    }
}

// MARK: - A single app (or category) within a rule

/// Obstacles and session timers apply to one app at a time when iOS tells us which app it is.
/// If an app is blocked through a category and iOS doesn't identify it, the whole category
/// is the unit instead.
enum UnlockTarget: Equatable {
    case app(ApplicationToken)
    case category(ActivityCategoryToken)

    private var prefix: String {
        switch self {
        case .app: "a"
        case .category: "c"
        }
    }

    private var tokenData: Data {
        switch self {
        case .app(let token): (try? JSONEncoder().encode(token)) ?? Data()
        case .category(let token): (try? JSONEncoder().encode(token)) ?? Data()
        }
    }

    /// Stable across processes, so the app, shield extension and monitor can all agree on it.
    var key: String {
        prefix + SHA256.hash(data: tokenData).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// Apps inside a category can't be listed from the rule's selection, so remember the
    /// token by key for the app and the monitor to look up later.
    func register() {
        var map = Shared.defaults.dictionary(forKey: Shared.unlockTokensKey) as? [String: Data] ?? [:]
        map[key] = tokenData
        Shared.defaults.set(map, forKey: Shared.unlockTokensKey)
    }

    /// The shield action for a category doesn't say which app was opened, but the shield
    /// configuration may, right before the shield is shown. It records the app here.
    /// When iOS doesn't give a token, the old value is cleared so a different app's
    /// token is never used by mistake.
    static func rememberShielded(_ token: ApplicationToken?) {
        guard let token else {
            clearLastShielded()
            return
        }
        Shared.defaults.set(UnlockTarget.app(token).tokenData, forKey: Shared.lastShieldedAppKey)
    }

    static var lastShielded: UnlockTarget? {
        guard let data = Shared.defaults.data(forKey: Shared.lastShieldedAppKey),
              let token = try? JSONDecoder().decode(ApplicationToken.self, from: data) else { return nil }
        return .app(token)
    }

    /// Called by the shield action once it has used (or ignored) the remembered app.
    /// iOS may reuse a shield it already built without asking the configuration extension
    /// again, so a value left behind could belong to a different app next time.
    static func clearLastShielded() {
        Shared.defaults.removeObject(forKey: Shared.lastShieldedAppKey)
    }

    static func lookup(key: String) -> UnlockTarget? {
        let map = Shared.defaults.dictionary(forKey: Shared.unlockTokensKey) as? [String: Data]
        guard let data = map?[key] else { return nil }
        if key.hasPrefix("c") {
            return (try? JSONDecoder().decode(ActivityCategoryToken.self, from: data)).map { .category($0) }
        }
        return (try? JSONDecoder().decode(ApplicationToken.self, from: data)).map { .app($0) }
    }
}

// MARK: - Names used by Screen Time APIs

extension DeviceActivityName {
    /// The repeating schedule for a rule (e.g. every day 10pm–2am).
    static func rule(_ id: UUID) -> Self { Self("rule.\(id.uuidString)") }
    /// A one-off unlock window for one app of a rule after someone clears their obstacle.
    static func unlock(_ id: UUID, target: UnlockTarget) -> Self {
        Self("unlock.\(id.uuidString).\(target.key)")
    }

    var isRuleSchedule: Bool { rawValue.hasPrefix("rule.") }
    var isUnlockWindow: Bool { rawValue.hasPrefix("unlock.") }

    /// The rule this activity belongs to, parsed back out of its name.
    var ruleID: UUID? {
        let parts = rawValue.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        return UUID(uuidString: String(parts[1]))
    }

    /// For unlock windows: which app of the rule was unlocked.
    var unlockTargetKey: String? {
        let parts = rawValue.split(separator: ".")
        return isUnlockWindow && parts.count >= 3 ? String(parts[2]) : nil
    }
}

extension DeviceActivityEvent.Name {
    /// After unlocking: re-shield once the person has used the apps for the session length.
    static let unlockAllowance = Self("unlockAllowance")
}

extension ManagedSettingsStore.Name {
    static func rule(_ id: UUID) -> Self { Self("rule.\(id.uuidString)") }
}

// MARK: - Applying and lifting shields

enum Shield {
    static func apply(_ rule: Rule) {
        let store = ManagedSettingsStore(named: .rule(rule.id))
        let s = rule.selection
        store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
        store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
        // Websites are deliberately ignored.
    }

    static func lift(_ ruleID: UUID) {
        ManagedSettingsStore(named: .rule(ruleID)).clearAllSettings()
    }

    /// Lifts the shield for one app of a rule, leaving every other app shielded. If the app
    /// is blocked through a category, it's added to that category's exception list.
    static func lift(_ ruleID: UUID, target: UnlockTarget) {
        let store = ManagedSettingsStore(named: .rule(ruleID))
        switch target {
        case .app(let token):
            var apps = store.shield.applications ?? []
            apps.remove(token)
            store.shield.applications = apps.isEmpty ? nil : apps
            if case .specific(let cats, var except)? = store.shield.applicationCategories {
                except.insert(token)
                store.shield.applicationCategories = .specific(cats, except: except)
            }
        case .category(let token):
            guard case .specific(var cats, let except)? = store.shield.applicationCategories else { return }
            cats.remove(token)
            store.shield.applicationCategories = cats.isEmpty ? nil : .specific(cats, except: except)
        }
    }

    /// Puts the shield back on one app (or category) of a rule.
    static func restore(_ rule: Rule, target: UnlockTarget) {
        let store = ManagedSettingsStore(named: .rule(rule.id))
        switch target {
        case .app(let token):
            if rule.selection.applicationTokens.contains(token) {
                var apps = store.shield.applications ?? []
                apps.insert(token)
                store.shield.applications = apps
            }
            if case .specific(let cats, var except)? = store.shield.applicationCategories {
                except.remove(token)
                store.shield.applicationCategories = .specific(cats, except: except)
            }
        case .category(let token):
            guard rule.selection.categoryTokens.contains(token) else { return }
            var cats: Set<ActivityCategoryToken> = []
            var except: Set<ApplicationToken> = []
            if case .specific(let current, let currentExcept)? = store.shield.applicationCategories {
                cats = current
                except = currentExcept
            }
            cats.insert(token)
            store.shield.applicationCategories = .specific(cats, except: except)
        }
    }
}
