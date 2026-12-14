//  Models.swift
//  Target membership: TouchGrass app + ALL THREE extensions.

import Foundation
import FamilyControls

enum ObstacleKind: String, Codable, CaseIterable, Identifiable {
    case timer, puzzle, math, steps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .timer: "Countdown timer"
        case .puzzle: "Sliding puzzle"
        case .math: "Mental math"
        case .steps: "Step goal"
        }
    }

    var shortTitle: String {
        switch self {
        case .timer: "Timer"
        case .puzzle: "Puzzle"
        case .math: "Math"
        case .steps: "Steps"
        }
    }

    var detail: String {
        switch self {
        case .timer: "Wait out a timer before the app opens."
        case .puzzle: "Slide the tiles back into order, 1 to 8."
        case .math: "Solve one problem in your head, correctly."
        case .steps: "Hit your step goal today to unlock."
        }
    }

    var symbol: String {
        switch self {
        case .timer: "timer"
        case .puzzle: "square.grid.3x3"
        case .math: "plus.forwardslash.minus"
        case .steps: "figure.walk"
        }
    }
}

enum StepGoal {
    static let minimum = 1_000
    static let maximum = 50_000
}

/// Session length: how long the apps can be used after an obstacle is cleared, before it comes back.
enum UnlockAllowance {
    static let minimum = 1
    static let maximum = 60
    static let standard = 5
}

enum TimerLength {
    static let minimum = 5
    static let maximum = 1800
    static let standard = 10

    /// "10 seconds", "1 min", "1 min 30 sec"
    static func label(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds) seconds" }
        let minutes = seconds / 60
        let rest = seconds % 60
        return rest == 0 ? "\(minutes) min" : "\(minutes) min \(rest) sec"
    }
}

struct Rule: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "New rule"
    var selection = FamilyActivitySelection()
    var obstacles: [ObstacleKind] = [.timer]          // run in this order
    var weekdays: Set<Int> = Set(1...7)               // Calendar weekday: 1 = Sunday … 7 = Saturday
    var allDay = true
    var start = DateComponents(hour: 22, minute: 0)
    var end = DateComponents(hour: 2, minute: 0)
    var unlockMinutes = 15                            // Screen Time schedules can't be shorter than 15 min
    var unlockUsageMinutes: Int? = nil                // nil = use the default allowance after unlocking
    var stepGoal: Int? = nil                          // nil = use the minimum
    var timerSeconds: Int? = nil                      // nil = use the standard 10 seconds

    var effectiveTimerSeconds: Int {
        min(TimerLength.maximum, max(TimerLength.minimum, timerSeconds ?? TimerLength.standard))
    }
    
    var effectiveUnlockUsageMinutes: Int {
        min(UnlockAllowance.maximum, max(UnlockAllowance.minimum, unlockUsageMinutes ?? UnlockAllowance.standard))
    }

    /// What the obstacle actually uses; never below the minimum.
    var effectiveStepGoal: Int { max(StepGoal.minimum, stepGoal ?? StepGoal.minimum) }
    var isEnabled = true

    var appCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count
    }

    func appliesToday(_ date: Date = .now) -> Bool {
        weekdays.contains(Calendar.current.component(.weekday, from: date))
    }

    /// True if this rule's day/time window covers `date`.
    /// For an overnight window (e.g. 10pm–2am), the part after midnight belongs to the day
    /// the window started, so a Friday-night rule still counts at 1am on Saturday.
    func isActive(at date: Date = .now) -> Bool {
        guard isEnabled else { return false }
        if allDay { return appliesToday(date) }
        let cal = Calendar.current
        let now = cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date)
        let s = (start.hour ?? 0) * 60 + (start.minute ?? 0)
        let e = (end.hour ?? 0) * 60 + (end.minute ?? 0)
        if s <= e {
            return appliesToday(date) && now >= s && now < e
        }
        // Overnight window.
        if now >= s { return appliesToday(date) }
        if now < e {
            let previousDay = cal.date(byAdding: .day, value: -1, to: date) ?? date
            return appliesToday(previousDay)
        }
        return false
    }
}

// MARK: - Reading saved rules

extension Rule {
    /// Reads a saved rule. Obstacles this version doesn't know, such as the removed
    /// Grayscale obstacle, are skipped instead of failing. Without this, one rule that
    /// used Grayscale would stop `RuleArchive.load()` from reading any rules at all.
    /// If skipping leaves a rule with no obstacles, it gets the timer, so the rule
    /// still puts something in front of its apps instead of unlocking them for free.
    /// Any other missing value falls back to its default.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? id
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? name
        selection = try c.decodeIfPresent(FamilyActivitySelection.self, forKey: .selection) ?? selection
        weekdays = try c.decodeIfPresent(Set<Int>.self, forKey: .weekdays) ?? weekdays
        allDay = try c.decodeIfPresent(Bool.self, forKey: .allDay) ?? allDay
        start = try c.decodeIfPresent(DateComponents.self, forKey: .start) ?? start
        end = try c.decodeIfPresent(DateComponents.self, forKey: .end) ?? end
        unlockMinutes = try c.decodeIfPresent(Int.self, forKey: .unlockMinutes) ?? unlockMinutes
        unlockUsageMinutes = try c.decodeIfPresent(Int.self, forKey: .unlockUsageMinutes)
        stepGoal = try c.decodeIfPresent(Int.self, forKey: .stepGoal)
        timerSeconds = try c.decodeIfPresent(Int.self, forKey: .timerSeconds)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled

        let savedObstacles = try c.decodeIfPresent([String].self, forKey: .obstacles) ?? []
        let known = savedObstacles.compactMap(ObstacleKind.init(rawValue:))
        obstacles = known.isEmpty && !savedObstacles.isEmpty ? [.timer] : known
    }
}

/// Rules live in the App Group so the extensions can read them.
enum RuleArchive {
    static func load() -> [Rule] {
        guard let data = Shared.defaults.data(forKey: Shared.rulesKey),
              let rules = try? JSONDecoder().decode([Rule].self, from: data) else { return [] }
        return rules
    }

    static func save(_ rules: [Rule]) {
        if let data = try? JSONEncoder().encode(rules) {
            Shared.defaults.set(data, forKey: Shared.rulesKey)
        }
    }

    static func rule(withID id: UUID) -> Rule? {
        load().first { $0.id == id }
    }
}
