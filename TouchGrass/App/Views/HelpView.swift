//  HelpView.swift — plain-language guide to using TouchGrass, plus the "?" button that opens it.

import SwiftUI

/// Question-mark button shown on every page. Opens the help guide in a sheet.
struct HelpButton: View {
    @State private var showHelp = false

    var body: some View {
        Button {
            showHelp = true
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.title2)
                .foregroundStyle(Color.tgForest)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Help")
        .accessibilityHint("Explains how to use TouchGrass")
        .sheet(isPresented: $showHelp) {
            HelpView()
        }
    }
}

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("TouchGrass puts a small challenge, called an obstacle, in front of apps you want to use less.")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Color.tgForest)
                        .fixedSize(horizontal: false, vertical: true)

                    section("Getting started", icon: "flag.checkered", points: [
                        "**1.** Allow Screen Time and notifications.",
                        "**2.** Tap the **+** button in the top right of Your Rules.",
                        "**3.** Pick your apps, pick an obstacle, then tap **Save rule**.",
                        "That’s it. Your rule starts working right away."
                    ])

                    section("Do I have to try the obstacles?", icon: "sparkles", points: [
                        "**No.** Trying them is just for fun, so you know what to expect.",
                        "You can skip them and make a rule straight away.",
                        "In a try-out, you don’t need to get it right. Tap **Close** to leave."
                    ])

                    section("Why does it need Screen Time?", icon: "hourglass", points: [
                        "Screen Time is how iPhone lets an app pause other apps.",
                        "Without it, TouchGrass can’t put obstacles in front of anything.",
                        "Your list of apps stays on your phone. We can’t see what you use.",
                        "Notifications let TouchGrass open your obstacle when you tap a blocked app."
                    ])

                    section("Making a rule", icon: "plus.circle", points: [
                        "Tap the round **+** button in the top right corner of Your Rules.",
                        "**Name:** call it something you’ll recognise, like “Bedtime Instagram”.",
                        "**Apps:** tap **Choose apps**. Search or open a category, tap the circle next to each app until it shows a tick, then tap **Done**. The button will say how many you chose.",
                        "**Obstacles:** tap one or more. The number on each shows the order they come in.",
                        "**Days and times:** pick the days. Turn off **All day** to choose a start and end time.",
                        "**Session length:** how long you can use an app after clearing its obstacle.",
                        "If something is missing, red text tells you what to fix before you can save."
                    ])

                    section("When it kicks in", icon: "clock", points: [
                        "The obstacle shows up when you open a blocked app. Closing and reopening the app during your session won’t bring it back.",
                        "Once you clear it, you can use that app for your session length (1 to 60 minutes).",
                        "After that, the obstacle comes back. Everything also resets at midnight.",
                        "To change the session length, open the rule and tap **+** or **−** under **Session length**."
                    ])

                    section("Changing a rule", icon: "pencil", points: [
                        "Tap anywhere on a rule in Your Rules to open it.",
                        "Change what you like, then tap **Save rule**.",
                        "Tap **Cancel** to leave without changing anything."
                    ])

                    section("Deleting a rule", icon: "trash", points: [
                        "There are three ways:",
                        "**Swipe left** on the rule, then tap **Delete**.",
                        "**Press and hold** the rule, then tap **Delete**.",
                        "**Open the rule** and tap **Delete rule** at the bottom.",
                        "Deleted by mistake? Tap **Undo** at the bottom of the screen."
                    ])

                    section("When you open a blocked app", icon: "lock", points: [
                        "You’ll see a TouchGrass screen instead of the app.",
                        "Tap **See Obstacle**, then tap the notification that appears to open TouchGrass.",
                        "No notification? Open TouchGrass yourself and your obstacle will be waiting.",
                        "Finish the obstacle and that app unlocks. Your other blocked apps stay blocked.",
                        "Tap **Close App** if you change your mind."
                    ])

                    section("Getting around", icon: "arrow.uturn.backward", points: [
                        "Swipe in from the left edge of the screen to go back.",
                        "Tap **?** on any page to come back to this help.",
                        "Tap the sun or moon button next to Your Rules to make TouchGrass light or dark, or to match your phone."
                    ])
                }
                .padding(20)
            }
            .background(Color.tgMint.ignoresSafeArea())
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .edgeSwipeBack { dismiss() }
    }

    /// A card with an icon, a heading and a short list of plain-language points.
    private func section(_ title: String, icon: String, points: [LocalizedStringKey]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(Color.tgInk)
                .accessibilityAddTraits(.isHeader)
            ForEach(points.indices, id: \.self) { i in
                Text(points[i])
                    .font(.body)
                    .foregroundStyle(Color.tgMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tgCardBackground(cornerRadius: 22)
    }
}

#Preview {
    HelpView()
}
