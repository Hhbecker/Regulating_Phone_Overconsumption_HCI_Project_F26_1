//  RuleStore.swift

import Foundation
import Combine

@MainActor
final class RuleStore: ObservableObject {
    static let undoSeconds = 5

    struct DeletedRule {
        let rule: Rule
        let index: Int
    }

    @Published private(set) var rules: [Rule] = RuleArchive.load()
    /// The most recently deleted rule, available to undo for a few seconds.
    @Published private(set) var lastDeleted: DeletedRule?

    private var undoTask: Task<Void, Never>?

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
        guard let index = rules.firstIndex(where: { $0.id == rule.id }) else { return }
        rules.remove(at: index)
        RuleArchive.save(rules)
        ScreenTimeManager.shared.remove(rule)

        // Keep it around briefly so it can be restored.
        lastDeleted = DeletedRule(rule: rule, index: index)
        undoTask?.cancel()
        undoTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.undoSeconds))
            guard !Task.isCancelled else { return }
            self?.lastDeleted = nil
        }
    }

    func undoDelete() {
        guard let deleted = lastDeleted else { return }
        undoTask?.cancel()
        lastDeleted = nil

        var rule = deleted.rule
        // Someone may have created a rule with the same name in the meantime.
        if isNameTaken(rule.name, excluding: rule.id) {
            var candidate = "\(rule.name) (restored)"
            var number = 2
            while isNameTaken(candidate, excluding: rule.id) {
                candidate = "\(rule.name) (restored \(number))"
                number += 1
            }
            rule.name = candidate
        }

        rules.insert(rule, at: min(deleted.index, rules.count))
        RuleArchive.save(rules)
        ScreenTimeManager.shared.apply(rule)
    }
}
