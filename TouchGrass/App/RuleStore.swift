//  RuleStore.swift

import Foundation
import Combine

@MainActor
final class RuleStore: ObservableObject {
    @Published private(set) var rules: [Rule] = RuleArchive.load()
    
    // Checks if name is taken
    func isNameTaken(_ name: String, excluding id: UUID) -> Bool {
        let wanted = Self.normalized(name)
        return rules.contains { $0.id != id && Self.normalized($0.name) == wanted }
    }

    // "Rule 1", "Rule 2", ... first one not already in use.
    func uniqueDefaultName() -> String {
        var number = rules.count + 1
        while isNameTaken("Rule \(number)", excluding: UUID()) { number += 1 }
        return "Rule \(number)"
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    func save(_ rule: Rule) {
        if let i = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[i] = rule
        } else {
            rules.append(rule)
        }
        RuleArchive.save(rules)
        ScreenTimeManager.shared.apply(rule)
    }

    func delete(_ rule: Rule) {
        rules.removeAll { $0.id == rule.id }
        RuleArchive.save(rules)
        ScreenTimeManager.shared.remove(rule)
    }
}
