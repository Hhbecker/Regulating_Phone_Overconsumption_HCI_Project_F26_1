//  RuleEditorView.swift — "New rule": apps, obstacles, days and times, trigger.

import SwiftUI
import FamilyControls

struct RuleEditorView: View {
    @EnvironmentObject private var store: RuleStore
    @Environment(\.dismiss) private var dismiss

    @State private var rule: Rule
    // When the obstacle appears. Either or both can be on.
    @State private var beforeOpening: Bool
    @State private var whileUsing: Bool
    @State private var delayMinutes: Int
    @State private var showPicker = false
    @State private var showObstacleMenu = false
    @State private var obstacleChipWidth: CGFloat?   // width of the widest obstacle chip
    @State private var confirmingDelete = false

    init(rule: Rule) {
        _rule = State(initialValue: rule)
        // A brand-new rule has no obstacles yet; leave the trigger unselected too.
        let isNew = rule.obstacles.isEmpty
        _beforeOpening = State(initialValue: !isNew && rule.trigger.shieldsOnOpen)
        _whileUsing = State(initialValue: !isNew && rule.trigger.usageMinutes != nil)
        _delayMinutes = State(initialValue: rule.trigger.usageMinutes ?? 10)
    }

    // Mon → Sun, using Calendar weekday numbers (1 = Sunday).
    private let dayOrder = [2, 3, 4, 5, 6, 7, 1]
    private let dayLetters = ["M", "T", "W", "T", "F", "S", "S"]

    // MARK: - Validation

    private var trimmedName: String {
        rule.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var nameIsEmpty: Bool { trimmedName.isEmpty }
    private var nameTaken: Bool { store.isNameTaken(rule.name, excluding: rule.id) }

    /// True when this rule has already been saved (not a brand-new one).
    private var isExisting: Bool { store.rules.contains { $0.id == rule.id } }

    private var nameWarning: String? {
        if nameIsEmpty { return "Give the rule a name." }
        if nameTaken { return "Another rule already uses that name." }
        return nil
    }

    private var obstaclesWarning: String? {
        rule.obstacles.isEmpty ? "Pick at least one obstacle." : nil
    }

    private var appsWarning: String? {
        #if targetEnvironment(simulator)
        return nil                       // the app picker doesn't work in the simulator
        #else
        return rule.appCount == 0 ? "Choose at least one app." : nil
        #endif
    }

    private var triggerWarning: String? {
        !beforeOpening && !whileUsing ? "Choose when the obstacle should appear." : nil
    }

    private var daysWarning: String? {
        rule.weekdays.isEmpty ? "Pick at least one day." : nil
    }

    private var canSave: Bool {
        nameWarning == nil && obstaclesWarning == nil && appsWarning == nil
            && daysWarning == nil && triggerWarning == nil
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    card("Name") {
                        TextField("Rule name", text: $rule.name)
                            .textFieldStyle(.roundedBorder)
                        warning(nameWarning)
                    }
                    
                    card("1 · Apps", subtitle: "Choose the apps or categories this rule covers. Websites are not included, and TouchGrass can't block itself.") {
                        if rule.appCount > 0 { SelectedAppsList(selection: rule.selection) }
                        Button {
                            showPicker = true
                        } label: {
                            Label(rule.appCount == 0 ? "Choose apps" : "\(rule.appCount) selected · Change",
                                  systemImage: "apps.iphone")
                        }
                        .buttonStyle(.bordered)
                        warning(appsWarning)
                    }

                    card("2 · Obstacles", subtitle: "Pick one or more. They run in this order.") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: obstacleChipWidth ?? 110), alignment: .leading)],
                                  alignment: .leading, spacing: 10) {
                            ForEach(ObstacleKind.allCases) { kind in
                                let position = rule.obstacles.firstIndex(of: kind)
                                Chip(title: kind.shortTitle,
                                     selected: position != nil,
                                     badge: position.map { $0 + 1 },
                                     minWidth: obstacleChipWidth) {
                                    toggle(kind)
                                }
                                // Track the widest chip so every chip can match it.
                                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                                    obstacleChipWidth = max(obstacleChipWidth ?? 0, width)
                                }
                            }
                        }
                        warning(obstaclesWarning)
                        Button {
                            showObstacleMenu = true
                        } label: {
                            Label("View obstacles", systemImage: "eye")
                        }
                        .buttonStyle(.bordered)
                    }

                    if rule.obstacles.contains(.timer) {
                        card("Timer length", subtitle: "How long to wait before the app opens.") {
                            Stepper(
                                TimerLength.label(rule.effectiveTimerSeconds),
                                value: timerBinding,
                                in: TimerLength.minimum...TimerLength.maximum,
                                step: 5
                            )
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), alignment: .leading)],
                                      alignment: .leading, spacing: 10) {
                                ForEach([10, 30, 60, 120, 300, 600, 900, 1200, 1800], id: \.self) { value in
                                    Chip(title: value < 60 ? "\(value)s" : "\(value / 60) min",
                                         selected: rule.effectiveTimerSeconds == value) {
                                        rule.timerSeconds = value
                                    }
                                }
                            }
                        }
                    }

                    if rule.obstacles.contains(.steps) {
                        card("Step goal", subtitle: "Steps to walk today before the app unlocks. Between 1,000 and 50,000.") {
                            Stepper(
                                "\(rule.effectiveStepGoal.formatted()) steps",
                                value: stepGoalBinding,
                                in: StepGoal.minimum...StepGoal.maximum,
                                step: 500
                            )
                            HStack(spacing: 8) {
                                ForEach([2_500, 5_000, 10_000], id: \.self) { value in
                                    Chip(title: value.formatted(), selected: rule.effectiveStepGoal == value) {
                                        rule.stepGoal = value
                                    }
                                }
                            }
                        }
                    }

                    card("3 · Days and times") {
                        HStack(spacing: 6) {
                            ForEach(0..<7, id: \.self) { i in
                                dayButton(weekday: dayOrder[i], letter: dayLetters[i])
                            }
                        }
                        HStack(spacing: 8) {
                            preset("Every day", Set(1...7))
                            preset("School nights", [1, 2, 3, 4, 5])
                            preset("Weekends", [7, 1])
                        }
                        warning(daysWarning)
                        Toggle("All day", isOn: $rule.allDay)
                            .font(.headline)
                        if !rule.allDay {
                            HStack {
                                DatePicker("From", selection: time(\.start), displayedComponents: .hourAndMinute)
                                Text("to")
                                    .bold()
                                    .foregroundStyle(Color.tgMuted)
                                DatePicker("To", selection: time(\.end), displayedComponents: .hourAndMinute)
                            }
                            .labelsHidden()
                        }
                    }

                    card("4 · When it kicks in", subtitle: triggerSubtitle) {
                        HStack(spacing: 10) {
                            Chip(title: "Before opening", selected: beforeOpening) { beforeOpening.toggle() }
                            Chip(title: "While using", selected: whileUsing) { whileUsing.toggle() }
                        }
                        .padding(.top, 8)   // breathing room below the description
                        if whileUsing {
                            Stepper("After \(delayMinutes) min of use", value: $delayMinutes, in: 1...120)
                        }
                        warning(triggerWarning)
                    }

                    if isExisting {
                        Button(role: .destructive) {
                            confirmingDelete = true
                        } label: {
                            Label("Delete rule", systemImage: "trash")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                }
                .padding(20)
            }
            .background(Color.tgMint.ignoresSafeArea())
            .navigationTitle("New rule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HelpButton()
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Save rule", action: save)
                    .buttonStyle(TGPrimaryButtonStyle())
                    .disabled(!canSave)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                    .background(Color.tgMint)
            }
            .sheet(isPresented: $showPicker) {
                AppPickerScreen(selection: $rule.selection)
            }            .sheet(isPresented: $showObstacleMenu) {
                // Same "try it out" menu as onboarding, so the rule in progress isn't lost.
                NavigationStack {
                    ObstacleMenuView()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showObstacleMenu = false }
                            }
                        }
                }
                .edgeSwipeBack { showObstacleMenu = false }
            }
            .alert(
                "Are you sure you want to delete “\(trimmedName)”?",
                isPresented: $confirmingDelete
            ) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    store.delete(rule)
                    dismiss()
                }
            } message: {
                Text("This removes the rule and stops its obstacles from appearing.")
            }
        }
        .edgeSwipeBack { dismiss() }   // same as Cancel
    }

    // MARK: - Pieces

    private var triggerSubtitle: String {
        switch (beforeOpening, whileUsing) {
        case (true, true):  "The obstacle appears when you open the app, and again after a while."
        case (false, true): "The obstacle appears after you’ve used the app for a while."
        case (true, false): "The obstacle appears as soon as you open the app."
        case (false, false): "Pick one or both."
        }
    }

    private var stepGoalBinding: Binding<Int> {
        Binding(
            get: { rule.effectiveStepGoal },
            set: { rule.stepGoal = max(StepGoal.minimum, $0) }
        )
    }

    private var timerBinding: Binding<Int> {
        Binding(
            get: { rule.effectiveTimerSeconds },
            set: { rule.timerSeconds = min(TimerLength.maximum, max(TimerLength.minimum, $0)) }
        )
    }

    @ViewBuilder
    private func warning(_ text: String?) -> some View {
        if let text {
            Text(text)
                .font(.footnote.bold())
                .foregroundStyle(.red)
        }
    }

    private func card<Content: View>(_ title: String, subtitle: String? = nil,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline).foregroundStyle(Color.tgInk)
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(Color.tgMuted)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tgCard, in: RoundedRectangle(cornerRadius: 22))
    }

    private func dayButton(weekday: Int, letter: String) -> some View {
        let on = rule.weekdays.contains(weekday)
        return Button {
            if on { rule.weekdays.remove(weekday) } else { rule.weekdays.insert(weekday) }
        } label: {
            Text(letter)
                .font(.subheadline.bold())
                .frame(width: 40, height: 40)
                .foregroundStyle(on ? Color.white : Color.tgForest)
                .background(Circle().fill(on ? Color.tgForest : Color.tgChip))
        }
        .buttonStyle(.plain)
    }

    private func preset(_ title: String, _ days: Set<Int>) -> some View {
        let selected = rule.weekdays == days
        return Button {
            rule.weekdays = days
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(selected ? Color.white : Color.tgForest)
                .background(Capsule().fill(selected ? Color.tgForest : Color.tgChip))
        }
        .buttonStyle(.plain)
        .animation(nil, value: selected)
    }

    private func time(_ keyPath: WritableKeyPath<Rule, DateComponents>) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(from: rule[keyPath: keyPath]) ?? .now },
            set: { rule[keyPath: keyPath] = Calendar.current.dateComponents([.hour, .minute], from: $0) }
        )
    }

    private func toggle(_ kind: ObstacleKind) {
        if let i = rule.obstacles.firstIndex(of: kind) {
            rule.obstacles.remove(at: i)
        } else {
            rule.obstacles.append(kind)
        }
    }

    private func save() {
        rule.name = trimmedName
        switch (beforeOpening, whileUsing) {
        case (true, true):  rule.trigger = .both(delayMinutes)
        case (false, true): rule.trigger = .afterMinutes(delayMinutes)
        default:            rule.trigger = .onOpen
        }
        store.save(rule)
        dismiss()
    }
}
