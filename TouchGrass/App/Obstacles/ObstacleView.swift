//  ObstacleView.swift — shows one obstacle; calls onComplete when it's cleared.

import SwiftUI

private struct ObstacleCloseKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    /// Closes the current obstacle page (exits the unlock flow or trial).
    var obstacleClose: () -> Void {
        get { self[ObstacleCloseKey.self] }
        set { self[ObstacleCloseKey.self] = newValue }
    }
}

/// Shown on an obstacle page until the obstacle's own "Continue"/"Check" button replaces it.
struct ObstacleCloseButton: View {
    @Environment(\.obstacleClose) private var close

    var body: some View {
        // Styling lives inside the label so the whole card is tappable, not just the text.
        Button(action: close) {
            Text("Close")
                .font(.headline)
                .foregroundStyle(Color.tgForest)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.tgCard, in: RoundedRectangle(cornerRadius: 16))
                .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

struct ObstacleView: View {
    let kind: ObstacleKind
    /// Called when the user taps "Close". Defaults to dismissing via `onComplete` (trial mode).
    var onClose: (() -> Void)? = nil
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
        .environment(\.obstacleClose, onClose ?? onComplete)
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
                Text("You don’t have to complete this obstacle now!")
                    .font(.title3.bold())
                    .foregroundStyle(Color.tgInk)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Just try it out.")
                    .font(.body)
                    .foregroundStyle(Color.tgMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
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
