//  UnlockFlowView.swift — runs a rule's obstacles in order, then unlocks.

import SwiftUI

struct UnlockFlowView: View {
    let rule: Rule
    let target: UnlockTarget?
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @ObservedObject private var router = Router.shared
    @State private var step = 0
    @State private var celebrating = false   // obstacle's "Correct!" screen is showing

    var body: some View {
        ZStack {
            (celebrating ? Color.tgSuccessBackground : Color.tgMint).ignoresSafeArea()
            if step < rule.obstacles.count {
                VStack(spacing: 0) {
                    HStack {
                        Text("Obstacle \(step + 1) of \(rule.obstacles.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.tgMuted)
                        Spacer()
                        HelpButton()
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .opacity(celebrating ? 0 : 1)
                    .allowsHitTesting(!celebrating)
                    ObstacleView(
                        kind: rule.obstacles[step],
                        onClose: {
                            Shared.defaults.removeObject(forKey: Shared.pendingUnlockKey)
                            Shared.defaults.removeObject(forKey: Shared.pendingUnlockTargetKey)
                            router.unlockRule = nil
                        },
                        stepGoal: rule.effectiveStepGoal,
                        timerSeconds: rule.effectiveTimerSeconds,
                        onCelebrate: {
                            withAnimation(.easeOut(duration: 0.3)) { celebrating = true }
                        }
                    ) {
                        withAnimation {
                            celebrating = false
                            step += 1
                        }
                    }
                    .id(step)    // fresh state for each obstacle
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.tgForest)
                    Text("Unlocked for \(rule.effectiveUnlockUsageMinutes) min of use")
                        .font(.tgHeadline)
                        .foregroundStyle(Color.tgInk)
                    Text("Head back to your app. Once you’ve used it for that long, the obstacle comes back.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.tgMuted)
                    Button("Done") { router.unlockRule = nil }
                        .buttonStyle(TGPrimaryButtonStyle())
                }
                .padding(24)
                .onAppear {
                    if let target { screenTime.grantUnlock(for: rule, target: target) }
                }
            }
        }
    }
}
