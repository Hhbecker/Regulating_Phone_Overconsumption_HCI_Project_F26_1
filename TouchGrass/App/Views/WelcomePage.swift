//  OnboardingFlow.swift — Welcome → Pick obstacles → Permissions

import SwiftUI
import UserNotifications

struct WelcomePage: View {
    @AppStorage("didOnboard") private var didOnboard = false
    @State private var step: Step = .welcome

    enum Step: Hashable { case welcome, obstacles, permissions }

    var body: some View {
        GeometryReader { geo in
            let bottomInset = geo.safeAreaInsets.bottom
            // Grass scales with the screen: ~24% of the height (220pt on a large iPhone),
            // kept within sensible bounds for very small or very large screens.
            let grassHeight = min(max(geo.size.height * 0.24, 140), 240)

            // Paged TabView so the user can swipe left/right between onboarding pages;
            // the buttons on each page still advance programmatically.
            TabView(selection: $step) {
                WelcomeView(bottomInset: bottomInset, grassHeight: grassHeight) { go(to: .obstacles) }
                    .tag(Step.welcome)
                ObstacleMenuView { go(to: .permissions) }
                    .padding(.bottom, bottomInset)
                    .tag(Step.obstacles)
                PermissionsView { withAnimation(.easeInOut(duration: 0.35)) { didOnboard = true } }
                    .padding(.bottom, bottomInset)
                    .tag(Step.permissions)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)
        }
        .background(Color.tgMint.ignoresSafeArea())
        .onChange(of: didOnboard) { _, done in
            if !done { step = .welcome }   // replaying onboarding starts back at the welcome screen
        }
    }

    private func go(to next: Step) {
        withAnimation(.easeInOut(duration: 0.3)) { step = next }
    }
}

import SwiftUI

struct WelcomeView: View {
    var bottomInset: CGFloat = 0
    var grassHeight: CGFloat = 220
    var onContinue: () -> Void
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.tgMint.ignoresSafeArea()

            // Decorative layer, kept separate from the buttons
            Color.clear
                .overlay(alignment: .bottom) {
                    Image("GrassIllustration")
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: grassHeight)
                        .clipped()
                        .accessibilityIgnoresInvertColors()   // Smart Invert leaves the artwork alone
                        .accessibilityHidden(true)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false) 

            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("TouchGrass")
                            .font(.system(size: 46, weight: .bold))   // Outfit in the prototype
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)   // shrinks slightly on narrow phones instead of wrapping
                        Spacer()
                        HelpButton()
                    }
                    Text("Welcome to TouchGrass!")
                        .font(.system(size: 21, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                }

                SetupAgendaCard()

                Spacer(minLength: 0)

                VStack(spacing: 12) {
                    Button("Get started", action: onContinue)
                        .buttonStyle(TGPrimaryButtonStyle())
                }
                // Keeps the buttons above the grass (168pt over 220pt of grass in the original design).
                .padding(.bottom, grassHeight * 0.76 + bottomInset)
            }
            .padding(.horizontal, 28)
            .padding(.top, 40)
            .fitsScreen()   // scrolls on small phones instead of clipping
        }
        .foregroundStyle(Color.tgInk)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct PermissionsView: View {
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @Environment(\.scenePhase) private var scenePhase
    var onDone: () -> Void
    @State private var notificationsAllowed = false
    @State private var showPermissionAlert = false

    private var screenTimeOK: Bool {
        #if targetEnvironment(simulator)
        return true                    // Screen Time can't be granted in the simulator
        #else
        return screenTime.isAuthorized
        #endif
    }

    private var allGranted: Bool { screenTimeOK && notificationsAllowed }

    private var missingMessage: String {
        var missing: [String] = []
        if !screenTimeOK { missing.append("Screen Time") }
        if !notificationsAllowed { missing.append("Notifications") }
        return "TouchGrass needs \(missing.joined(separator: " and ")) permission to work. Allow \(missing.count == 1 ? "it" : "them") to continue."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Two quick permissions")
                    .font(.tgTitle)
                    .foregroundStyle(Color.tgInk)
                Spacer()
                HelpButton()
            }

            permissionCard(
                icon: "hourglass",
                title: "Screen Time",
                text: "Lets TouchGrass put obstacles in front of the apps you pick. Your app list stays on your phone.",
                granted: screenTime.isAuthorized,
                loading: screenTime.isRequestingAuthorization
            ) {
                Task { await screenTime.requestAuthorization() }
            }

            permissionCard(
                icon: "bell.badge",
                title: "Notifications",
                text: "When you tap a blocked app's shield, a notification brings you here to face your obstacle.",
                granted: notificationsAllowed
            ) {
                Task {
                    let ok = try? await UNUserNotificationCenter.current()
                        .requestAuthorization(options: [.alert, .sound])
                    notificationsAllowed = ok ?? false
                }
            }

            Spacer()

            Button("Continue") {
                if allGranted {
                    onDone()
                } else {
                    showPermissionAlert = true
                }
            }
            .buttonStyle(TGPrimaryButtonStyle(dimmed: !allGranted))
            .accessibilityHint(allGranted ? "" : "Allow both permissions first")
        }
        .padding(24)
        .fitsScreen()   // scrolls on small phones instead of clipping
        .background(Color.tgMint.ignoresSafeArea())
        .task { await refreshNotifications() }
        .onChange(of: scenePhase) { _, phase in
            // Pick up changes made in Settings when the user comes back.
            if phase == .active { Task { await refreshNotifications() } }
        }
        .alert("Permissions needed", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("OK", role: .cancel) { }
        } message: {
            Text(missingMessage)
        }
    }

    private func refreshNotifications() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsAllowed = settings.authorizationStatus == .authorized
    }

    private func permissionCard(icon: String, title: String, text: String,
                                granted: Bool, loading: Bool = false,
                                action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .frame(width: 52, height: 52)
                .background(Color.tgChip, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(Color.tgForest)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.title3.bold()).foregroundStyle(Color.tgInk)
                Text(text).font(.body).foregroundStyle(Color.tgMuted)
                if granted {
                    Label("Allowed", systemImage: "checkmark.circle.fill")
                        .font(.body.bold())
                        .foregroundStyle(Color.tgForest)
                } else {
                    Button(action: action) {
                        Text("Allow")
                            .foregroundStyle(Color.tgOnAccent)  // readable on the accent in light and dark
                            .opacity(loading ? 0 : 1)          // keeps the button the same size
                            .overlay {
                                if loading { ProgressView().tint(Color.tgOnAccent) }
                            }
                    }
                    .font(.body.bold())
                    .buttonStyle(.borderedProminent)
                    .allowsHitTesting(!loading)
                    .accessibilityLabel(loading ? "Requesting permission" : "Allow")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tgCardBackground(cornerRadius: 22)
    }
}
