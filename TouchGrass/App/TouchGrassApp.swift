//  TouchGrassApp.swift

import SwiftUI
import UserNotifications
import Combine

@main
struct TouchGrassApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = RuleStore()
    @ObservedObject private var screenTime = ScreenTimeManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(screenTime)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                screenTime.refreshStatus()
                Router.shared.checkPendingUnlock()
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @ObservedObject private var router = Router.shared
    @AppStorage("didOnboard") private var didOnboard = false
    /// Light, Dark or Match phone, chosen with the button on Your Rules.
    @AppStorage(AppearanceSetting.storageKey) private var appearance: AppearanceSetting = .system
    @State private var showRules: Bool          // drives the slide

    init() {
        // Start in the right place on launch, with no animation.
        _showRules = State(initialValue: UserDefaults.standard.bool(forKey: "didOnboard"))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                WelcomePage()
                    .offset(x: showRules ? -geo.size.width : 0)
                    .allowsHitTesting(!showRules)
                    .accessibilityHidden(showRules)

                RulesPage()
                    .offset(x: showRules ? 0 : geo.size.width)
                    .allowsHitTesting(showRules)
                    .accessibilityHidden(!showRules)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(Color.tgMint.ignoresSafeArea())
        .tint(.tgForest)
        // Apply the saved appearance at launch, and again whenever it changes.
        .onAppear { appearance.apply() }
        .onChange(of: appearance) { _, newValue in newValue.apply() }
        .onChange(of: didOnboard) { _, newValue in
            withAnimation(.easeInOut(duration: 0.4)) {
                showRules = newValue
            }
        }
        .sheet(item: $router.unlockRule) { rule in
            UnlockFlowView(rule: rule, target: router.unlockTarget)
                .environmentObject(screenTime)
                .interactiveDismissDisabled()
        }
    }
}


/// Decides which sheet to show when the app opens from a shield notification.
@MainActor
final class Router: ObservableObject {
    static let shared = Router()
    @Published var unlockRule: Rule?
    /// The single app of `unlockRule` whose obstacle is being cleared.
    var unlockTarget: UnlockTarget?

    func checkPendingUnlock() {
        guard unlockRule == nil,
              let idString = Shared.defaults.string(forKey: Shared.pendingUnlockKey),
              let id = UUID(uuidString: idString),
              let rule = RuleArchive.rule(withID: id),
              let targetKey = Shared.defaults.string(forKey: Shared.pendingUnlockTargetKey),
              let target = UnlockTarget.lookup(key: targetKey) else { return }
        unlockTarget = target
        unlockRule = rule
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // Tapping the "Your obstacle is ready" notification lands here.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        await MainActor.run { Router.shared.checkPendingUnlock() }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
