//  RulesPage.swift — list of rules.

import SwiftUI

struct RulesPage: View {
    @EnvironmentObject private var store: RuleStore
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @State private var editing: Rule?
    @State private var ruleToDelete: Rule?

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
                            .contextMenu {
                                Button {
                                    editing = rule
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    ruleToDelete = rule
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    ruleToDelete = rule
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                    }
                }

                Section {
                    NavigationLink("Try the obstacles") { ObstacleMenuView() }
                }

                #if DEBUG
                Section("Debug") {
                    Button("Replay onboarding") {
                        withAnimation(.easeInOut(duration: 0.35)) { didOnboard = false }
                    }
                }
                #endif
            }
            .scrollContentBackground(.hidden)
            .background(Color.tgMint.ignoresSafeArea())
            .navigationTitle("Your Rules")
            .toolbar {
                Button {
                    var newRule = Rule()
                    newRule.name = store.uniqueDefaultName()
                    editing = newRule
                } label: {
                    Image(systemName: "plus")
                }
            }
            .sheet(item: $editing) { rule in
                RuleEditorView(rule: rule)
            }
            .overlay(alignment: .bottom) {
                if let deleted = store.lastDeleted {
                    UndoBanner(ruleName: deleted.rule.name) {
                        withAnimation { store.undoDelete() }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: store.lastDeleted?.rule.id)
            .confirmationDialog(
                "Delete “\(ruleToDelete?.name ?? "")”?",
                isPresented: Binding(
                    get: { ruleToDelete != nil },
                    set: { if !$0 { ruleToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete rule", role: .destructive) {
                    if let rule = ruleToDelete { store.delete(rule) }
                    ruleToDelete = nil
                }
                Button("Cancel", role: .cancel) { ruleToDelete = nil }
            } message: {
                Text("This removes the rule and stops its obstacles from appearing. This can’t be undone.")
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
            Text(rule.obstacles.map(\.shortTitle).joined(separator: " → "))
                .font(.subheadline)
            Text("\(triggerText) · \(rule.appCount) app\(rule.appCount == 1 ? "" : "s")")
                .font(.caption)
                .foregroundStyle(Color.tgMuted)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)   // stretch to the full width
        .contentShape(Rectangle())                         // the whole rectangle is tappable
    }
}

struct UndoBanner: View {
    let ruleName: String
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text("Deleted “\(ruleName)”")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button("Undo", action: onUndo)
                .font(.subheadline.bold())
                .foregroundStyle(Color.tgMint)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 16)
        .background(Color.tgForest, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
        .accessibilityElement(children: .combine)
    }
}
