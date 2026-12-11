//  ObstacleView.swift — shows one obstacle; calls onComplete when it's cleared.

import SwiftUI

struct ObstacleView: View {
    let kind: ObstacleKind
    var stepGoal: Int = StepGoal.minimum
    var timerSeconds: Int = TimerLength.standard
    /// True when the user is just trying the obstacle from the menu, not unlocking an app.
    var isTrial: Bool = false
    /// Called when the "Correct!" screen starts, so a parent can match its own chrome.
    var onCelebrate: () -> Void = {}
    var onComplete: () -> Void

    @State private var showSuccess = false

    var body: some View {
        // Scrollable so content isn't squashed or clipped when the keyboard is up (e.g. mental maths).
        ScrollView {
            VStack(spacing: 24) {
                if isTrial {
                    trialBanner
                }

                Image(systemName: kind.symbol)
                    .font(.system(size: 36))
                    .frame(width: 72, height: 72)
                    .background(Color.tgChip, in: RoundedRectangle(cornerRadius: 20))
                    .foregroundStyle(Color.tgForest)
                Text(kind.title)
                    .font(.tgHeadline)
                    .foregroundStyle(Color.tgInk)

                switch kind {
                case .timer: CountdownObstacle(seconds: timerSeconds, onComplete: finish)
                case .puzzle:    SlidingPuzzleObstacle(onComplete: finish)
                case .math:      MathObstacle(onComplete: finish)
                case .steps:     StepGoalObstacle(goal: stepGoal, onComplete: finish)
                case .grayscale: GrayscaleObstacle(onComplete: finish)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.tgMint.ignoresSafeArea())
        // Only when trying it out; real unlocks shouldn't be swipeable away.
        .edgeSwipeBack(isEnabled: isTrial && !showSuccess, perform: onComplete)
        .overlay {
            if showSuccess {
                SuccessOverlay()
                    .transition(.opacity)
            }
        }
    }

    private var trialBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(Color.tgForest)
            VStack(alignment: .leading, spacing: 6) {
                Text("Just try it out, you don’t have to get it right yet!")
                    .font(.title3.bold())
                    .foregroundStyle(Color.tgInk)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Once a rule is set, you’ll need to complete it to open the app.")
                    .font(.body)
                    .foregroundStyle(Color.tgMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            VStack(spacing: 4) {
                Button("Close", action: onComplete)
                    .font(.body.bold())
                    .foregroundStyle(Color.tgForest)
                HelpButton()
            }
        }
        .padding(16)
        .background(Color.tgCard, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
    }

    /// Only obstacles with a right answer get the "Correct!" screen.
    private var hasCorrectAnswer: Bool { kind == .puzzle || kind == .math }

    /// Celebrate a correct answer first, then move on (dismiss the trial or advance the unlock flow).
    private func finish() {
        guard hasCorrectAnswer else {
            onComplete()
            return
        }
        guard !showSuccess else { return }
        withAnimation(.easeOut(duration: 0.3)) { showSuccess = true }
        onCelebrate()
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            onComplete()
        }
    }
}

/// Full-screen dark green "Correct!" confirmation with a tick that pops in.
private struct SuccessOverlay: View {
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.tgForest.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 96, weight: .semibold))
                    .foregroundStyle(Color.tgMint)
                    .scaleEffect(appeared ? 1 : 0.3)
                    .symbolEffect(.bounce, value: appeared)
                Text("Correct!")
                    .font(.tgTitle)
                    .foregroundStyle(Color.tgMint)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
            }
        }
        .sensoryFeedback(.success, trigger: appeared)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Correct!")
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { appeared = true }
        }
    }
}
