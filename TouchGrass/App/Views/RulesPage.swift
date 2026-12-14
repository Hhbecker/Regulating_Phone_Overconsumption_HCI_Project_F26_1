//  RulesPage.swift — list of rules.

import SwiftUI
import UserNotifications

struct RulesPage: View {
    @EnvironmentObject private var store: RuleStore
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var editing: Rule?
    @State private var ruleToDelete: Rule?
    /// nil until checked. Shields rely on a notification to bring people here.
    @State private var notificationStatus: UNAuthorizationStatus?

    private var notificationsOff: Bool {
        notificationStatus == .denied || notificationStatus == .notDetermined
    }

    // #if DEBUG
    // // Same key the root view uses. Setting it to false swaps the root back to WelcomePage.
    // @AppStorage("didOnboard") private var didOnboard = true
    // #endif

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Title row: help and appearance sit beside the title, well away from the + button.
                HStack(spacing: 4) {
                    Text("Your Rules")
                        .font(.tgTitle)
                        .foregroundStyle(Color.tgInk)
                        .accessibilityAddTraits(.isHeader)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)   // room for both buttons on small iPhones
                    HelpButton()
                    AppearanceButton()
                    Spacer()
                    Button {
                        var newRule = Rule()
                        newRule.name = store.uniqueDefaultName()
                        // Start blank so the user makes every choice themselves.
                        newRule.obstacles = []
                        newRule.weekdays = []
                        editing = newRule
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(Color.tgMint)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Color.tgForest))
                            .overlay(Circle().stroke(Color.tgMint.opacity(0.25), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add rule")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                List {
                    if notificationsOff {
                        Section {
                            Text("Notifications are off, so tapping **See Obstacle** on a blocked app won’t bring you here. You can still open TouchGrass yourself to face your obstacle.")
                            Button(notificationStatus == .notDetermined ? "Allow notifications" : "Turn on in Settings") {
                                if notificationStatus == .notDetermined {
                                    Task {
                                        _ = try? await UNUserNotificationCenter.current()
                                            .requestAuthorization(options: [.alert, .sound])
                                        await refreshNotifications()
                                    }
                                } else if let url = URL(string: UIApplication.openSettingsURLString) {
                                    // Once someone has said no, iOS only lets them change it in Settings.
                                    UIApplication.shared.open(url)
                                }
                            }
                        }
                    }

                    if !screenTime.isAuthorized {
                        Section {
                            Text("TouchGrass needs Screen Time access before rules can block anything.")
                            Button {
                                Task { await screenTime.requestAuthorization() }
                            } label: {
                                if screenTime.isRequestingAuthorization {
                                    HStack(spacing: 8) {
                                        ProgressView()
                                        Text("Requesting…")
                                    }
                                } else {
                                    Text("Allow Screen Time access")
                                }
                            }
                            .disabled(screenTime.isRequestingAuthorization)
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

                    // #if DEBUG
                    // Section("Debug") {
                    //     Button("Replay onboarding") {
                    //         withAnimation(.easeInOut(duration: 0.35)) { didOnboard = false }
                    //     }
                    // }
                    // #endif
                }
                .scrollContentBackground(.hidden)
                .task { await refreshNotifications() }
                .onChange(of: scenePhase) { _, phase in
                    // Pick up changes made in Settings when the person comes back.
                    if phase == .active { Task { await refreshNotifications() } }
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
                .alert(
                    "Are you sure you want to delete “\(ruleToDelete?.name ?? "")”?",
                    isPresented: Binding(
                        get: { ruleToDelete != nil },
                        set: { if !$0 { ruleToDelete = nil } }
                    )
                ) {
                    Button("Cancel", role: .cancel) { ruleToDelete = nil }
                    Button("Delete", role: .destructive) {
                        if let rule = ruleToDelete { store.delete(rule) }
                        ruleToDelete = nil
                    }
                } message: {
                    Text("This removes the rule and stops its obstacles from appearing.")
                }
            }
            .background(Color.tgMint.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func refreshNotifications() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = settings.authorizationStatus
    }
}

struct RuleRow: View {
    let rule: Rule

    private var triggerText: String {
        "\(rule.effectiveUnlockUsageMinutes) min sessions"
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
                .foregroundStyle(Color.tgOnAccent)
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
