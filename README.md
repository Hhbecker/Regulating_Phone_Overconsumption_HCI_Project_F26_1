# TouchGrass

Final project for Northeastern University's Computer Human Interaction course CS5340.

**Project title:** Designing and Implementing an App to Regulate Phone Overconsumption

## Team members

| Name | Email |
| --- | --- |
| Henry Becker | becker.he@northeastern.edu |
| Reva Kakaria | kakaria.r@northeastern.edu |
| Dumebi Onyebuchi | onyebuchi.c@northeastern.edu |

## Project overview

Many people spend more time on their phones than they want to, especially on social media. Through user interviews we found that hard blocks are easy to ignore, but a small moment of friction helps people stop and decide whether they really want to open an app.

TouchGrass is an iOS app that puts a **digital obstacle** in front of the apps you choose. Before a blocked app opens (or after you've used it for a set number of minutes), you have to complete an obstacle:

| Obstacle | What you do |
| --- | --- |
| Countdown timer | Wait out a short timer |
| Sliding puzzle | Slide the tiles back into order, 1 to 8 |
| Mental math | Solve one problem in your head |
| Step goal | Walk a set number of steps today |
| Grayscale | The app opens in black and white |

Finishing the obstacles unlocks the app for 15 minutes.

**Main features**

- Onboarding that introduces the obstacles and asks for permissions
- Rules: pick apps, one or more obstacles (run in order), days, times, and when the obstacle kicks in (before opening and/or after X minutes of use)
- Edit a rule by tapping it; delete by swiping left, pressing and holding, or from inside the rule (with Undo)
- A Help page, reachable from the **?** icon on every screen

**How it works**

TouchGrass uses Apple's Screen Time APIs. Rules are stored in a shared App Group so the app and its extensions can all read them.

| Target | Role |
| --- | --- |
| `TouchGrass` | The main SwiftUI app: onboarding, rules, obstacles, help |
| `TouchGrassShieldConfiguration` | Extension that draws the custom TouchGrass screen shown over a blocked app |
| `TouchGrassShieldAction` | Extension that handles taps on that screen and sends the notification that opens your obstacle |

## Dependencies

**Tools**

- A Mac with **Xcode 27** or later (iOS 27 SDK)
- An **iPhone running iOS 27.2 or later**. The Screen Time features don't work in the Simulator; see [Running the app](#running-the-app).
- An **Apple Developer account** selected in Xcode (needed to sign the Family Controls and App Group entitlements)

**Apple frameworks**

- SwiftUI: user interface
- FamilyControls, ManagedSettings, ManagedSettingsUI, DeviceActivity: Screen Time authorization, app picking, and shields
- CoreMotion: step counting for the Step goal obstacle
- UserNotifications: the "your obstacle is ready" notification

**Swift packages** (Xcode downloads these automatically)

- [WrappingStack](https://github.com/diniska/swiftui-wrapping-stack) 1.1.0 or later: wrapping layout for chips

**Capabilities / entitlements** (already set up in the project)

- Family Controls: `com.apple.developer.family-controls`
-  Motion usage description, for the step counter

## Setup instructions

1. **Clone the repository**

   ```bash
   git clone https://github.com/Hhbecker/Regulating_Phone_Overconsumption_HCI_Project_F26_1.git
   cd Regulating_Phone_Overconsumption_HCI_Project_F26_1
   ```

2. **Open the project.** Double-click `TouchGrass.xcodeproj`, or run `open TouchGrass.xcodeproj`.

3. **Wait for packages to resolve.** Xcode fetches WrappingStack on first open. If it doesn't, choose **File › Packages › Resolve Package Versions**.

4. **Set up signing for all three targets.** In the project editor, open **Signing & Capabilities** for each of `TouchGrass`, `TouchGrassShieldConfiguration`, and `TouchGrassShieldAction`:
   - Turn on **Automatically manage signing**.
   - Pick your **Team**.
   - If you're not on the original team, change the bundle identifiers to something unique (for example `com.yourname.TouchGrass`, `com.yourname.TouchGrass.TouchGrassShieldAction`, …).

5. **Match the App Group (only if you changed bundle IDs).** All three targets must share the same App Group:
   - Under **App Groups** in each target, replace `group.com.hbecker.TouchGrass` with your own (for example `group.com.yourname.TouchGrass`).
   - Update `Shared.appGroupID` in `TouchGrass/Shared/Shared.swift` to the same value.

6. **Connect your iPhone** and turn on **Developer Mode** on the phone (**Settings › Privacy & Security › Developer Mode**). Select the phone as the run destination in Xcode.

7. **Select the `TouchGrass` scheme** and press **Run** (⌘R). The first time, you may need to trust the developer profile on the phone (**Settings › General › VPN & Device Management**).

## Running the app

### Frontend

The frontend is the iOS app itself.

- **On an iPhone (recommended):** follow the setup steps above, then press **Run**. Every feature works on a real device, including picking apps, blocking them, and step counting.
- **In the Simulator:** choose an iPhone simulator and press **Run**. You can go through onboarding, try every obstacle, and create and edit rules. In the Simulator, Screen Time can't pick or block real apps (the app skips the "choose at least one app" check there), and the step counter has no data.

**First launch walkthrough**

1. Tap **Get started** on the welcome screen.
2. Optionally try some obstacles (you don't have to), then tap **Next: set up permissions**.
3. Allow **Screen Time** and **Notifications**, then tap **Continue**.
4. On **Your Rules**, tap **+** to make a rule: name it, choose apps, pick obstacles, set days and times, and choose when it kicks in. Tap **Save rule**.
5. Open one of the blocked apps. Tap the TouchGrass screen, then tap the notification to face your obstacle.

### Backend

TouchGrass has **no backend or server**. Everything runs on the device:

- Rules are saved to `UserDefaults` in the shared App Group, so the extensions can read them.
- Blocking is handled by iOS through the Screen Time APIs.
- No data leaves the phone. Apple keeps the list of chosen apps private (as opaque tokens), so the app itself can't see which apps you picked.

There's nothing to install, start, or configure besides the iOS app.

## Test/demo credentials

**None needed.** TouchGrass has no accounts, logins, or API keys. To demo it:

- Use any iPhone signed in to an Apple ID (the Screen Time prompt asks for Face ID / passcode).
- Grant the Screen Time and Notifications permissions when asked.
- For a quick demo, make a rule with the **Countdown timer** set to 10 seconds on an app like Instagram, set to **Every day** and **All day**.

If you need to reset the app, delete it from the phone and run it again from Xcode.
