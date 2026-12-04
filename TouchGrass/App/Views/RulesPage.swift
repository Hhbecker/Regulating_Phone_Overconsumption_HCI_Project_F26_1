//  HomeView.swift — list of rules.

import SwiftUI

struct RulesPage: View {
    @EnvironmentObject private var store: RuleStore
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @State private var editing: Rule?

    #if DEBUG
    // Same key the root view uses. Setting it to false swaps the root back to WelcomePage.
    @AppStorage("didOnboard") private var didOnboard = true
    #endif

    var body: some View {
        NavigationStack {
            List {
                if !screenTime.isAuthorized {
                    Section {
                        Text("TouchGrass needs Screen Time access before rules can block anything.")
                        Button("Allow Screen Time access") {
                            Task { await screenTime.requestAuthorization() }
                        }
                    }
                }

                Section("Your rules") {
                    if store.rules.isEmpty {
                        Text("No rules yet. Tap + to put an obstacle in front of an app.")
                            .foregroundStyle(Color.tgMuted)
                    }
                    ForEach(store.rules) { rule in
                        Button { editing = rule } label: { RuleRow(rule: rule) }
                            .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        offsets.map { store.rules[$0] }.forEach { store.delete($0) }
                    }
                }

                Section {
                    NavigationLink("Try the obstacles") { ObstacleMenuView() }
                }

                #if DEBUG
                Section("Debug") {
                    Button("Replay onboarding") {withAnimation(.easeInOut(duration: 0.35)) { didOnboard = false }}
                }
                #endif
            }
            .scrollContentBackground(.hidden)
            .background(Color.tgMint.ignoresSafeArea())
            .navigationTitle("Your Rules")
            .toolbar {
                Button { editing = Rule() } label: { Image(systemName: "plus") }
            }
            .sheet(item: $editing) { rule in
                RuleEditorView(rule: rule)
            }
        }
    }
}

struct RuleRow: View {
    let rule: Rule

    private var triggerText: String {
        switch rule.trigger {
        case .onOpen: "As soon as the app opens"
        case .afterMinutes(let m): "After \(m) min in the app"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(rule.name).font(.headline).foregroundStyle(Color.tgInk)
            Text(rule.obstacles.map { kind in
                    switch kind {
                    case .steps: "Steps (\(rule.effectiveStepGoal.formatted()))"
                    case .timer: "Timer (\(TimerLength.label(rule.effectiveTimerSeconds)))"
                    default: kind.shortTitle
                    }
                }.joined(separator: " → "))
                .font(.subheadline)
            Text("\(triggerText) · \(rule.appCount) app\(rule.appCount == 1 ? "" : "s")")
                .font(.caption)
                .foregroundStyle(Color.tgMuted)
        }
        .padding(.vertical, 4)
    }
}
