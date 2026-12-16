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

TouchGrass is an iOS app that puts a **digital obstacle** in front of the apps you choose. Before a blocked app opens (or after you've used it for a set number of minutes), you have to complete an obstacle: [Link to initial prototype](https://claude.ai/artifact/YaJ2PHtAREbqeqAZ9CsdKp?sk=RphBDLXsh77adD7rMbJYYw#play-15dd8cd198dd)

| Obstacle | What you do |
| --- | --- |
| Countdown timer | Wait out a short timer |
| Sliding puzzle | Slide the tiles back into order, 1 to 8 |
| Mental math | Solve one problem in your head |
| Step goal | Walk a set number of steps today |

**Main features**

- Onboarding that introduces the obstacles and asks for permissions
<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 18 38" src="https://github.com/user-attachments/assets/79f8c4b9-54ae-4fec-88ab-df8045161944" />

<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 18 50" src="https://github.com/user-attachments/assets/4ac581e6-88e5-47f0-b205-6f8be898d091" />

- Rules: pick apps, one or more obstacles (run in order), days, times, and your session(how long you want to use the app before the obstacles show up again)
<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 19 13" src="https://github.com/user-attachments/assets/5252eddb-5753-4bb0-83c7-d5c4f8597cbb" />

- Edit a rule by tapping it; delete by swiping left, pressing and holding, or from inside the rule (with Undo)
<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 24 17" src="https://github.com/user-attachments/assets/14855093-46fa-4b95-a651-8e4364f401fd" />

- A Help page, reachable from the **?** icon on every screen
<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 24 25" src="https://github.com/user-attachments/assets/887ee5ef-270a-4a63-b37d-4323e40e1449" />

- Switch between light and dark modes of the app
<img width="500" height="1087" alt="Simulator Screenshot - iPhone 17 Pro - 2026-12-14 at 18 26 50" src="https://github.com/user-attachments/assets/6c9c11b7-240d-4d7a-8dae-e2f1a260c159" />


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
- An **iPhone running iOS 26.0 or later**. The Screen Time features don't work in the Simulator; see [Running the app](#running-the-app).
- An **Apple Developer account** selected in Xcode (needed to sign the Family Controls and App Group entitlements)

**Apple frameworks**

- SwiftUI: user interface
- FamilyControls, ManagedSettings, ManagedSettingsUI, DeviceActivity: Screen Time authorization, app picking, and shields
- CoreMotion: step counting for the Step goal obstacle
- UserNotifications: the "your obstacle is ready" notification

**Capabilities / entitlements** (already set up in the project)

- Family Controls: `com.apple.developer.family-controls`
-  Motion usage description, for the step counter

  [Dependency doc](https://docs.google.com/document/d/16zZ4t_oWRPU5qZmjF0taCmuwqvnuihGxQV8w_C_lstw/edit?usp=sharing) 

## Setup instructions

1. **Clone the repository**

   ```bash
   git clone https://github.com/Hhbecker/Regulating_Phone_Overconsumption_HCI_Project_F26_1.git
   cd Regulating_Phone_Overconsumption_HCI_Project_F26_1
   ```

2. **Open the project.** Double-click `TouchGrass.xcodeproj`, or run `open TouchGrass.xcodeproj`.

3. **Wait for packages to resolve.**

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

## Initial usability testing and evaluation

**Project summary:** The goal of our iPhone app TouchGrass is to help users regulate their use of addictive apps by allowing users to specify obstacles they must overcome (waiting for a timer, solving a math problem, solving a puzzle, etc) before they can access addictive apps.

**Research question:** Can a first time user create, modify, or delete a rule putting obstacles in front of one or more apps without help?

**Success criteria:** At least 2 out of 3 users can set a rule in a maximum of 4 minutes.

### Tasks

1. You are spending more time on Instagram than you would like. You have decided that having to solve a math problem before getting access to Instagram would help you use it less compulsively. Show me how you would set that up with TouchGrass.
2. You’ve realized that the rule you set up isn’t quite working for you because it only pops up when you first open the app. You want to make it also show up at ten-minute intervals while you’re using the app. Show me how you would modify an existing rule to make that change.
3. You want to delete a rule you’ve already implemented. Show me how you would find a rule and delete it.

### Participants

Three Northeastern University graduate students. These participants match our personas because they are graduate students and iPhone users who find themselves using social media apps more than they would like. They are all interested in reducing their social media/phone usage and finding better ways to regulate their screen time.

### Results

| Task | Success Rate | Median Time | Average Errors | Average SEQ |
| --- | --- | --- | --- | --- |
| Task 1 | 3/3 | 5m6s | 1.7 | 4.3 |
| Task 2 | 2.5/3 | 1m17s | 1 | 4.3 |
| Task 3 | 2/3 | 44s | 2 | 4 |

**Average SUS score:** 75.8

### Top findings

1. **Rule Creation/Modification Form Confusion:** Three out of three users found the wording of some rule setting options confusing, particularly when trying to change the amount/interval that obstacles kick in.
   - **Nielsen heuristic:** User control and freedom
   - **Severity:** 3
   - **Supporting observation:** There was an issue with finding the correct feature within the create rule page because there are two settings that have similar names.

2. **Rule Deletion:** Two out of three users had a hard time figuring out how to delete rules and were looking for delete buttons in places that they didn’t exist.
   - **Nielsen heuristic:** Consistency and standards
   - **Severity:** 3
   - **Supporting quote:** “I don’t see a delete button, maybe I need to unchoose the activity. Ok, but I can’t save the rule.”

3. **Permissions Problems:** Two out of three users did not understand why they needed to allow screen time permissions.
   - **Nielsen heuristic:** Help users recognize, diagnose, and recover from errors
   - **Severity:** 2
   - **Supporting quote:** On the permissions page: “I need to put math before the video. I don’t know whether I need these things.”

4. **Obstacle Demo Confusion:** Two out of three users thought that they were required to solve or try out an obstacle before creating a rule.
   - **Nielsen heuristic:** Flexibility and efficiency of use
   - **Severity:** 2
   - **Supporting quote:** “Do I need to try all these obstacles?”

5. **Navigation/Haptics:** Three out of three users had issues with the app selection form, and two out of three users felt that touch screen gestures could be improved.
   - **Nielsen heuristic:** Visibility of system status
   - **Severity:** 2
   - **Supporting quote:** “When he tried to open the rule, it only opened up if he clicked its title; the entire card is not clickable.”

## Known problems

**The grayscale obstacle**
We originally planned to implement a grayscale obstacle which would turn the phone to grayscale after a certain amount of time on an app. iOS does not allow third party apps to modify the iPhone's color saturation settings so it was not possible for us to implement this obstacle. 

**Picking an entire app group in the app selector**
The app selector supports selecting individual apps or entire app categories. If the user selects a category, the TouchGrass rule is shared across all apps in the category rather than applying to each app in the category indivdually. This means tackling an obstacle for one app in the category removes the obstacle from all other apps in the category. This is not the intended behavior but iOS does not allow third party apps to see the individual apps in a category so TouchGrass is forced to interact with the category as a whole.  

**Removing apps from the app selector that shouldn’t be blocked**
There is no way to customize which apps show in the app selector. We did not want the TouchGrass app to show in the app selector because the user might try to create a rule to put an obstacle in front of the TouchGrass app. If the user tries this the rule will not function because we do not want users to be blocked from TouchGrass. 

**Latency issues**
Sometimes it takes a long time for the app picker to register button presses. Sometimes it takes a long time for the notification access pop-ups to appear. These delays are caused by iOS and there is nothing we can do to speed them up.

  
## Video Link

https://drive.google.com/file/d/1zOU123bGaAagGsSMMEtk-wo8mg3n_TjO/view?usp=sharing

Task shown in our video: Opening the app, trying out the obstacles, creating a rule for Instagram with a 10-second timer obstacle, and using Instagram with a rule implemented
Expected result: Instagram is blocked on first open and after 1 minute such that a 10-second timer must be waited out before it can be re-opened.

## Credit to AI

Claude Code was used to speed up software development. 


