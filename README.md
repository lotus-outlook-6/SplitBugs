<div align="center">

  <img src="assets/logo/app-icon-1024.png" alt="SplitBugs Logo" width="96" height="96" />

  <h1>SplitBugs</h1>

  <p>
    <strong>Offline-first expense-splitting and group settlement mobile application</strong><br />
    Built with Flutter, Dart, Kotlin, and Gradle for Android.
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.47.1-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-3.13.1-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Kotlin-2.4.0-7F52FF?style=flat-square&logo=kotlin&logoColor=white" alt="Kotlin" />
    <img src="https://img.shields.io/badge/Gradle-9.3.1-02303A?style=flat-square&logo=gradle&logoColor=white" alt="Gradle" />
    <img src="https://img.shields.io/badge/Android-API%2028%2B-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android" />
    <img src="https://img.shields.io/badge/Firebase-Planned-DD2C00?style=flat-square&logo=firebase&logoColor=white" alt="Firebase" />
  </p>

  <p>
    <img src="https://img.shields.io/badge/Built%20with-Google%20Antigravity-4285F4?style=flat-square&logo=google&logoColor=white" alt="Google Antigravity" />
    <img src="https://img.shields.io/badge/AI%20Agent-Gemini-8E75B2?style=flat-square&logo=googlegemini&logoColor=white" alt="Gemini" />
    <img src="https://img.shields.io/badge/Release-v1.0.0-6366F1?style=flat-square" alt="Version 1.0.0" />
  </p>

</div>

---

**SplitBugs** is a cross-platform expense-splitting and group settlement mobile application built with **Flutter**, **Dart**, **Kotlin**, and **Gradle**, developed using **Google Antigravity** and **Gemini**. It enables groups of friends, roommates, and travelers to record shared expenses, split costs equally or unequally using an inline arithmetic calculator, track pairwise debt simplifications, exchange group comments, export formatted settlement summaries, and receive deadline-driven Android OS payment reminders with hardware-backed biometric security.

As of **v1.0.0**, SplitBugs runs as a complete offline-first local application with per-account encrypted credentials and multi-user storage scoping, native Android platform integrations (`BiometricPrompt`, `AlarmManager`, `RemoteInput` inline notification replies, `SoundPool`, and amplitude-controlled `Vibrator` feedback), and an internal Developer Hub for testing notifications, inspecting local storage, and seeding realistic test groups.

---

## Table of Contents

1. [Purpose and Core Capabilities](#purpose-and-core-capabilities)
2. [System Architecture](#system-architecture)
3. [Key Engineering Flows](#key-engineering-flows)
4. [Application Screens Walkthrough (Lock to Developer Hub)](#application-screens-walkthrough-lock-to-developer-hub)
5. [Native Android Integration (Kotlin and Gradle)](#native-android-integration-kotlin-and-gradle)
6. [Local Data, Encryption, and Account Isolation](#local-data-encryption-and-account-isolation)
7. [Master Reference Tables](#master-reference-tables)
8. [Building and Releasing the APK](#building-and-releasing-the-apk)
9. [Upcoming Cloud Roadmap](#upcoming-cloud-roadmap)

---

## Purpose and Core Capabilities

Shared expenses across trips, households, and casual outings quickly become confusing when multiple members pay for different items, split uneven amounts, or forget pending settlements past a deadline. SplitBugs solves this through:

- **Clear Pairwise Debt Resolution**: Calculates net pairwise balances across all expenses and partial payments in a group so members immediately see who owes whom and by what exact amount.
- **Zero-Friction Expense Entry**: Supports equal and exact-split distribution, inline math expressions (`+`, `-`, `*`, `/`, parentheses) evaluated live in the amount field, and automatic category icon detection across 7 categories and 55 subcategories.
- **Deadline Enforcement and Smart Reminders**: Supports optional trip/group start and end dates, non-admin expense locking on overdue unsettled groups, countdown reminders starting 10 days before the deadline, and twice-daily randomized post-deadline reminders between 09:00 and 21:00.
- **Tactile Mobile Experience**: Combines low-latency native audio (`SoundPool` + `AudioPlayers`) with tiered vibration amplitudes (`light`, `medium`, `heavy`), physics-inspired elastic sheets, shimmer refresh skeletons, and custom square photo cropping.
- **Device-Level Security**: Protects user data via an encrypted 4-digit app PIN, hardware biometric unlock (`BiometricPrompt`) with lockout protection until PIN verification, and phone lock verification before decrypting sensitive local keys.

---

## System Architecture

SplitBugs follows a feature-first Flutter architecture layered over state providers, local persistence services, and five typed Android `MethodChannel` bridges written in Kotlin.

```mermaid
flowchart TD
    UI["Flutter UI Layer (Screens & Interactive Sheets)"] --> State["State Management (Provider)"]
    UI --> Router["Navigation & Guards (GoRouter + AppLock Redirect)"]
    State --> GroupsP["GroupsProvider"]
    State --> ActivityP["ActivityProvider"]
    State --> NotifP["NotificationsProvider"]
    State --> ThemeP["ThemeProvider"]

    GroupsP --> Scope["UserAccountService (Email-Scoped Keys)"]
    ActivityP --> Scope
    NotifP --> Scope
    Router --> LockSvc["AppLockService (Per-User Scoped Lock & Biometric Cooldown)"]

    Scope --> Crypto["CryptoService (Salted XOR Cipher + SHA-256 Digest)"]
    Scope --> Store["StorageService (SharedPreferences Wrapper)"]

    UI --> Feedback["FeedbackService"]
    NotifP --> OsNotif["OsNotificationService"]
    GroupsP --> Scheduler["ReminderSchedulerService"]
    LockSvc --> BioSvc["BiometricAuthService"]

    Feedback -->|"com.splitsbug/feedback"| KotlinMain["MainActivity.kt"]
    OsNotif -->|"com.splitsbug/notifications"| KotlinNotif["NotificationHelper.kt & BroadcastReceivers"]
    BioSvc -->|"com.splitsbug/biometrics"| KotlinMain
    LockSvc -->|"com.splitsbug/lifecycle"| KotlinMain
    UI -->|"com.splitsbug/toast & permissions"| KotlinMain
```

### Primary Platform Channels

| Channel Name | Source (Dart) | Native Handler (Kotlin) | Responsibility |
| :--- | :--- | :--- | :--- |
| `com.splitsbug/biometrics` | `BiometricAuthService` | `MainActivity.kt` | Checks biometric hardware/device lock (`KeyguardManager`), runs `BiometricPrompt` and `DEVICE_CREDENTIAL` verification |
| `com.splitsbug/notifications` | `OsNotificationService` | `MainActivity.kt`, `NotificationHelper.kt` | Posts rich OS tray notifications, schedules `AlarmManager` alarms, handles notification tap intents & queued inline replies |
| `com.splitsbug/feedback` | `FeedbackService` | `MainActivity.kt` | Low-latency `SoundPool` tap clicks, tiered one-shot/waveform `Vibrator` feedback, unlock finale, and decrypt haptics |
| `com.splitsbug/lifecycle` | `SplitsbugApp` (`main.dart`) | `MainActivity.onUserLeaveHint` | Detects instant background/app switches for `Immediately` auto-lock without locking on Android notification shade pulls |
| `com.splitsbug/permissions` & `/toast` | `SignupScreen`, `AndroidToastService`, `DebugMenuScreen` | `MainActivity.kt` | Android 13+ `POST_NOTIFICATIONS` runtime requests, native diagnostic queries, and OS toast popups |

---

## Key Engineering Flows

### 1. App Lock, Biometric Cooldown, and Verification Gate

```mermaid
stateDiagram-v2
    [*] --> Locked: Cold Launch or Background Timeout Expired
    Locked --> CheckingBio: Biometric Enabled & Not Locked Out
    CheckingBio --> OSBiometric: Hardware Cooldown == 0
    CheckingBio --> PinEntry: Locked Out or Cooldown > 0

    OSBiometric --> UnlockSequence: Fingerprint Matched
    OSBiometric --> BioLockedOut: Hardware Failure / Max Attempts

    BioLockedOut --> PinEntry: Stays Disabled Across Restarts Until PIN Verified
    PinEntry --> UnlockSequence: Valid 4-Digit PIN (Resets Lockout Flag)
    PinEntry --> MaxAttemptsLogout: 5 Wrong Attempts (Logs Out Safely)

    UnlockSequence --> RevealSplash: Feathered Circular Wipe -> Glide to Splash -> /groups
```

- **Shade-Pull Protection**: `AppLockService.shouldLockOnResume()` distinguishes pulling down the Android notification shade from genuinely leaving the app via `AppLifecycleState.paused` and `MainActivity.onUserLeaveHint()`.
- **External Intent Guard**: Opening Android Gallery/Camera via `PhotoOptionsBottomSheet` wraps calls in `AppLockService.beginExternalFlow()` so `Immediately` lock mode does not interrupt image selection.
- **Persistent Biometric Lockout**: Once Android biometrics fail out, biometric unlock remains visually disabled across restarts in both `AppLockScreen` and Developer Hub until the user enters their valid 4-digit PIN.

---

### 2. Deadline Payment Reminders and Notification Reply Pipeline

```mermaid
flowchart LR
    GroupCheck["Group Has Deadline (endDate != null) & User Owes > 0"] --> Window{"Days Left Until Deadline"}
    Window -->|"> 10 days"| Pre10["Schedule every 2 days starting at Day -10 (10:00 AM)"]
    Window -->|"0 to 10 days"| ActiveCount["Schedule every 2 days down to Day 0 + In-App Alert"]
    Window -->|"< 0 days (Overdue)"| Overdue["Pick 2 Random Times/Day (09:00-21:00, >= 3h gap)"]

    Overdue --> PersistSlots["Persist Today's Slots in overdue_daily_slots_v1"]
    Pre10 --> AlarmMgr["NotificationHelper.scheduleAlarm (AlarmManager)"]
    ActiveCount --> AlarmMgr
    PersistSlots --> AlarmMgr

    AlarmMgr --> Shade["Android System Notification"]
    Shade -->|"User Taps Notification"| DeepLink["Buffered in OsNotificationService -> Opens Target Group / Action After Unlock"]
    Shade -->|"User Replies Inline (Comment Type)"| Receiver["NotificationReplyReceiver -> Tagged With Target User Email -> Synced to Group Comments"]
```

---

## Application Screens Walkthrough (Lock to Developer Hub)

Below is the complete screen-by-screen documentation of SplitBugs in navigation order, from cold launch and security gates down to internal diagnostic screens.

### A. Security Gate and Launch Choreography

#### 1. App Lock Screen (`lib/features/auth/screens/app_lock_screen.dart`)
- **Primary Lock Mode**: Displays the user's rounded squircle avatar (uploaded photo or deterministic monogram badge), greeting (`Welcome back, <Name>`), 4 animated PIN dots with horizontal error-shake feedback, numeric keypad, physical keyboard listener, optional fingerprint trigger below `7`, and `Forgot Passcode?` recovery dialog.
- **Verification Mode (`verificationMode: true`)**: Used when authenticating from Developer Hub. Changes prompt text to `Verify Your Identity` / `Enter your PIN to decrypt the <target>`, keeps forgot-passcode hidden, reveals an emerald `lock_open_rounded` card with the same feathered circular wipe animation (`_FeatheredSquircleMask` + `_CircularWipeRingPainter`), and pops back cleanly to reveal decrypted storage entries.

#### 2. App Launch Splash Screen (`lib/core/widgets/app_launch_splash_screen.dart`)
- Plays upon login, cold launch, or gliding downward cleanly from `AppLockScreen`'s unlocked logo position.
- **Choreography**: Squircle emblem landing (`SplitBugs` title slide) -> staggered drop animation with scale spring and micro-tilt for `"Split expenses with friends"` -> vertical slot-flipping ticker pill (`EASILY`, `TRANSPARENTLY`, `EFFORTLESSLY`, `SEAMLESSLY`, `INSTANTLY`, `FAIRLY`, `SMARTLY`, `TOGETHER`) -> radial zoom-out reveal into the dashboard (`tap anywhere to skip` supported).
- Synchronized with distinct native splash vibration tiers (`playSplashPulse`) and a descending triple-pulse unlock finale.

---

### B. Onboarding and Authentication

#### 3. Welcome Screen (`lib/features/auth/screens/welcome_screen.dart`)
- Branded entry screen showcasing the SplitBugs wordmark, cycling value propositions, **Log In** CTA, and **Sign Up** CTA with tactile feedback and staggered entrance animations.

#### 4. Login Screen (`lib/features/auth/screens/login_screen.dart`)
- Email and password authentication checked against encrypted records in `UserAccountService.authenticateAndActivate(...)`.
- Auto-fills previously used email/decrypted password only when returning from an explicit logout (`has_logged_in_once && is_logged_out`).
- Reloads `GroupsProvider`, `ActivityProvider`, and `NotificationsProvider` cleanly into the signed-in user's scope and restores any auto-disabled app lock.
- Includes a **Sign in with Google** button ready for Firebase Auth wiring (see [roadmap_tasks.md](roadmap_tasks.md)).

#### 5. Sign Up Screen (`lib/features/auth/screens/signup_screen.dart`)
- Staggered form validating full name, email regex, Date of Birth (minimum 12 years old check via `showDatePicker`), international country code dial selector (`+91`, `+1`, `+44`, etc.) with digit validation, and live password strength checklist (minimum 8 chars, upper+lower case, digit, special character).
- Requests Android 13+ `POST_NOTIFICATIONS` permission immediately after successful registration and saves the profile into user-scoped storage.
- Also houses the **Sign up with Google** entry button queued for Firebase onboarding.

---

### C. Core Shell, Groups, Expenses, and Settlements

#### 6. Main Shell (`lib/features/main/screens/main_screen.dart`)
- Hosts the bottom navigation shell (**Groups**, **Activity**, **Settings** tabs) using `StatefulShellRoute`.
- Top header swaps dynamically for inline group search (`SearchBarWidget`) with focus/keyboard management, animated notification bell with unread indicator dot, rotating `+` / `x` Create Group button morph, and an overlay stack rendering the slide-in Notifications panel and Create Group sheet.
- Drains pending OS notification taps and account-tagged offline inline comment replies cleanly once mounted.

#### 7. Groups Dashboard (`lib/features/groups/screens/groups_screen.dart`)
- Displays user groups sorted by most recent activity timestamp, with live weighted search scoring (exact name -> name prefix -> word prefix -> member match -> type match).
- Pull-to-refresh triggers a 1.6-second striped shimmer skeleton reload before re-sorting groups.
- Summarizes net `You owe` / `You are owed` totals formatted in each group's currency and Indian (`#,##,##0.00`) vs. International (`#,##0.00`) grouping rules based on phone country code.

#### 8. Create Group Screen (`lib/features/groups/screens/create_group_screen.dart`)
- Animated creation card supporting group name, type selector (`Trip`, `Home`, `Couple`, `Other`, plus locked `Developer` metadata on seeded groups), optional start/end date range picker, currency selector (`INR (₹)`, `USD ($)`, `EUR (€)`, `GBP (£)`, `AUD ($)`, `CAD ($)`), random color badge, and member chip addition with duplicate protection.

#### 9. Group Details Screen (`lib/features/groups/screens/group_details_screen.dart`)
- Custom `SliverPersistentHeader` collapsing bar displaying the group's type watermark icon (custom `HollowAirplaneIcon` for Trips) or a subtle tilted left-edge feathered group photo when a custom group icon is set.
- Expired unsettled groups visually desaturate the header and lock **Add Expense** for non-admin members (`Contact group admin to make changes`), while preserving access to **Settle Up** so members can clear overdue balances.
- **Interactive Modules**:
  - **Balances Card & Split Breakdown Bottom Sheet** (`balances_card.dart`, `split_breakdown_bottom_sheet.dart`): Pairwise balance list prioritizing debts you owe, then money owed to you; tapping any row opens an itemized ledger sheet with one-tap formatted **WhatsApp** payment breakdown copy.
  - **Activity Card** (`activity_card.dart`): Expandable expense and payment cards with category SVG/Material icon tinting, payer/split breakdown, deletion, and optional deep-link highlight (`initialExpenseId`).
  - **Comments Card** (`comments_card.dart`): Expandable real-time local group chat thread with user avatars and timestamps, auto-expanding when opened from a Comment notification.
  - **Group Members Bottom Sheet** (`group_members_bottom_sheet.dart`): Elastic rubber-band multi-snap sheet (compact -> mid -> full-screen flush top bar with rounded corners animating flat smoothly) showing members, roles, invite action, and non-admin notices.

#### 10. Add Expense Dialog & Smart Category Picker (`add_expense_dialog.dart`, `category_picker_screen.dart`)
- Supports **Equally** (toggles included split members) and **Exactly** (individual per-member amount distribution with live remainder check) split modes.
- Built-in **Math Expression Evaluator** (`MathExpressionEvaluator`): accepts inline expressions such as `(240+60)/3` in amount fields, displays a live evaluated result preview, and commits the evaluated currency string seamlessly.
- **On-Device Smart Category Matching** (`ExpenseCategory.categories` — 7 categories, 55 subcategories): Real-time keyword scorer inspects the expense description and automatically highlights the closest matching item (e.g., `"sweets"` -> `Snacks & sweets`, `"notebook"` -> `Stationery`, `"juice"` -> `Drinks`, `"flight"` -> `Plane`), unless manually overridden in `CategoryPickerScreen`.

#### 11. Settle Up Dialog & Invite Member Dialog (`settle_up_dialog.dart`, `invite_member_dialog.dart`)
- Multi-step settlement flow: choose one or multiple pending debts -> adjust payment amount & optional reason -> animated confirmation tick (`playSettledUp`) recording the payment in group expenses, activity log, and syncing reminder alarms.
- `InviteMemberDialog`: Simulates group invitations with snackbar/toast feedback and removes persistent clutter after submission.

#### 12. Group Settings Screen (`lib/features/groups/screens/group_settings_screen.dart`)
- Allows editing group name, type, start/end deadlines, currency, adding/removing members, changing group photo/color theme (with confirmation dialog to remove existing photo), and deleting the group cleanly from a centralized section.
- For Developer-generated groups (`type == 'Developer'`), type/name/member/date fields are locked with an explicit explanatory notice while still permitting deletion.

---

### D. Activity Feed and Notifications Center

#### 13. Activity Feed Screen (`lib/features/activity/screens/activity_screen.dart`)
- Global chronological ledger across all user groups displaying 10 items initially with a bottom expand arrow to load the next 10 items on demand, plus a 1.6-second shimmer skeleton refresh.
- Supports compact/expanded entries (`first name` compact -> full actor/group details + avatar when expanded) and deep-links straight into the originating group and expense/comment.
- **Activity Filter Bottom Sheet** (`activity_filter_bottom_sheet.dart`): Drag-resizable rubber sheet filtering globally by group(s), activity type (`Expenses`, `Payments`, `Comments`), and date window without layout jumps when toggling selections.

#### 14. Notifications Screen (`lib/features/notifications/screens/notifications_screen.dart`)
- Categorized feed (`Expense`, `Settlement`, `Reminder`, `Invite`, `Comment`) with 10-item expandable pagination and a **Mark all as read** floating button.
- **Swipe Gestures & 10-Second Undo Ring**:
  - Swipe right reveals rounded equal-height **Read/Unread** and **Pin/Unpin** actions.
  - Swipe left enforces a 2-stage delete rule: the first drag reveals and snaps open the red **Delete** pill without accidentally deleting; tapping Delete or performing a second drag animates deletion and triggers a floating toast banner with an **Undo** ring (`_SpinningWireRingPainter`) changing color across 10 seconds (**Green** `10–7s` -> **Yellow** `7–4s` -> **Red** `4–0s`).
- Tapping an **Invite** opens an interactive group preview sheet to **Join** or **Decline**; tapping **Reminder** opens `SettleUpDialog`; tapping **Comment** opens `CommentsCard`; tapping **Expense** opens and expands that expense.

---

### E. Account Settings, Preferences, Custom Cropper, and Legal

#### 15. Settings Hub (`lib/features/settings/screens/settings_screen.dart`)
- Displays active avatar, display name, email, and `Edit Profile` CTA above grouped sections:
  - **Preferences**: Notifications, Sound & Haptics, Security, Appearance
  - **Feedback & Support**: Rate SplitBugs (opens feedback form link via `url_launcher`), Contact Support
  - **Legal & About**: Privacy Policy, Terms of Service, hidden **Developer Hub** (slides in between Terms and App Info once unlocked), App Info & Changelog
- Footer includes **Log out** (with confirmation dialog) and version string `v1.0.0` (tapping 5 times with Android countdown toast unlocks Developer Hub; inactivity after 1.6s resets the tap counter).

#### 16. Edit Profile Screen (`lib/features/settings/screens/edit_profile_screen.dart`) & Photo Crop Editor (`lib/core/widgets/photo_crop_screen.dart`)
- Allows updating name, DOB (`12+` check), phone country code & number (email remains locked with toast prompt directing updates to support), and choosing avatar via Camera, Gallery, Color Theme cycler, or Removal confirmation.
- **Custom Square Photo Crop Editor** (`PhotoCropScreen`): Replaces clunky infinite-ruler crop dialogs with a crisp dark-canvas 1:1 editor featuring:
  - Bounded finite scale slider (`1.0×` start to `4.0×` finish) + pinch-to-zoom + clamped pan.
  - Instant animated `+90°` clockwise rotation directly on tap.
  - Permanently visible action labels underneath icons (`Scale · X.X×`, `Rotate`, `Reset`).
  - Native `ui.instantiateImageCodec` support (handles JPEG, PNG, WebP, and Android HEIC) rendering clean `640×640` square outputs under the 3 MB limit.

#### 17. Notification Preferences (`notifications_settings_screen.dart`) & Sound and Haptics (`sound_haptics_screen.dart`)
- Per-category notification switches (`Master All`, Push/OS tray, Email, Expenses, Settlements, Reminders, Invites, Comments).
- Dedicated audio and vibration toggles with tactile preview feedback.

#### 18. Security Settings (`security_settings_screen.dart`) & Passcode Lock Settings (`passcode_lock_screen.dart`)
- Password change card enforcing strong password criteria against `UserAccountService.verifyActivePassword(...)`.
- Passcode management screen supporting **Unlock using Fingerprint** toggle (with hardware availability & enrollment verification), 2-step **Set / Change 4-Digit Passcode**, expandable **Auto-Lock Timer** (`Immediately`, `After 5 minutes`, `After 10 minutes`, `After 30 minutes`), and **Turn Passcode Off** confirmation PIN entry.
- **Danger Zone**: Account deletion dialog requiring typed `DELETE` + password verification, removing the active user's scoped data and profile cleanly.

#### 19. Appearance Settings (`appearance_settings_screen.dart`)
- Visual preview cards for **System Default**, **Material You (White)**, **Light (Cream)**, **Dark (Grey)**, **Dark (AMOLED)**, and **Splitsbug Theme** (time-adaptive mode shifting dynamically across the day: Light White `04:00–15:00`, Light Cream `15:00–18:00`, Dark Grey `18:00–00:00`, Dark AMOLED `00:00–04:00`).

#### 20. Contact Support (`contact_support_screen.dart`) & Legal / Info (`about_legal_screen.dart`)
- One-tap dial/email launchers and clipboard copy with native Android clipboard toast suppression on Android 13+ (avoiding duplicate OS copy popups).
- Clean local **Privacy Policy**, **Terms of Service**, and **App Info & Changelog** views.

#### 21. Developer Hub & Credential Decrypt Sheet (`lib/features/settings/screens/debug_menu_screen.dart`)
- Unlocked by tapping `v1.0.0` five times in Settings; features a top-right toggle to disable Developer Mode cleanly with confirmation.
- **Data Management**:
  - `Seed Demo Groups`: Pulls 3 unseen groups at a time from a randomized 50-group pool (`DevDummyPool`) covering diverse INR and foreign currencies (`USD`, `EUR`, `GBP`, `AUD`, `CAD`), equal/exact splits, upcoming/no-date timelines, activities, and matching unread notifications.
  - `Reset Pooled Data & Groups`: Wipes only Developer-generated groups, activities, and notifications while keeping user-created groups intact.
  - `Reset App Local Storage`: Full local factory reset including `ThemeProvider.resetToDefault()`.
- **Notification Testing Panel**: Individual buttons for Expense, Settlement, Reminder, Invite, and Comment notifications plus a full-width **Send All Types** trigger linked to a persistent test Developer group (`Group Name · Developer`).
- **System and Diagnostics Card**: Live device model, device class (`Phone`/`Tablet`), Android OS version & API level, viewport DP, physical pixel resolution, DPR, theme brightness, active account, runtime `POST_NOTIFICATIONS` & `VIBRATE` permission status, App Lock status, and feedback flags.
- **Storage Inspector & Credential Decryption Sheet**:
  - Lists all `SharedPreferences` keys individually (`>100` chars truncated to `97 + ...` with animated expand arrow and long-press copy toast).
  - Encrypted credentials (`user_password`, `app_lock_passcode`, and scoped `__*` keys) open `_CredentialDecryptSheet`: displays a 7.8-second decelerating frosted progress bar paired with an expressive liquid-ribbon orbital ring (`_OrbitRingPainter`), morphing glyphs, and balanced rhythmic haptics -> fades cleanly to a blank waiting card -> verifies via Android device lock (`KeyguardManager.isDeviceSecure`) if set, otherwise via OS fingerprint or sliding in the full-screen `AppLockScreen` -> fades in SHA-256 digest and decoded plaintext (`Verification Incomplete` on cancellation or incomplete verification).

---

## Native Android Integration (Kotlin and Gradle)

Although SplitBugs is primarily built in Dart/Flutter, critical Android-only capabilities are implemented cleanly in native Kotlin under [`android/app/src/main/kotlin/com/example/splitsbug_app/`](android/app/src/main/kotlin/com/example/splitsbug_app/):

- **`MainActivity.kt`**: Configures `SoundPool` (`USAGE_ASSISTANCE_SONIFICATION`) preloading `assets/sounds/tap_click.wav` for instant zero-latency clicks; manages `VibratorManager` / `Vibrator` amplitude waveforms (`VibrationEffect.createOneShot` and `createWaveform`); bridges `BiometricPrompt` + `KeyguardManager`; tracks `onUserLeaveHint()` for immediate app-lock triggers; collects hardware/permission diagnostics; and handles `POST_NOTIFICATIONS` runtime requests.
- **`NotificationHelper.kt`**: Creates high-importance channel `splitsbug_alerts`, procedurally draws category-colored rounded `Bitmap` large icons (with miniature code badge overlay for Developer groups) alongside monochrome `ic_stat_splitsbug`, attaches WhatsApp-style `RemoteInput` inline **Reply** actions on Comment notifications, and schedules `AlarmManager.setAndAllowWhileIdle` alarms.
- **`NotificationReplyReceiver.kt`**: Receives Android shade inline replies directly from lockscreen/notification drawer, immediately updates the notification card to `"Reply sent"`, and either dispatches live over `MethodChannel` or queues JSON tagged with `targetUser` into native `SharedPreferences` (`splitsbug_inline_replies`) until the matching user session runs.
- **`NotificationAlarmReceiver.kt`**: Fires scheduled payment reminders cleanly even when the Flutter engine is terminated.
- **Gradle & Custom APK Naming (`android/app/build.gradle.kts`)**: Configured with **Gradle 9.3.1**, **Android Gradle Plugin 9.1.0**, **Kotlin 2.4.0**, **Java 17 toolchain**, and an `afterEvaluate` copy hook that automatically produces tagged artifacts named `splitsbug-v<versionName>-<variant>.apk` alongside standard outputs.

---

## Local Data, Encryption, and Account Isolation

- **Multi-Account Key Scoping** (`UserAccountService`): Account-specific records (groups, activities, notifications, reminder slots, seeded pools, app lock PIN, biometric lockouts, auto-lock timer, and stashed inline replies) are stored under `acct_<normalized_email>__<key>`. Switching or signing up a new user cleanly isolates state without mixing data.
- **Credential Cipher & Digest** (`CryptoService`): User passwords and 4-digit app PINs are encrypted before writing to disk (`enc_v1:<base64url>` using a 6-byte `Random.secure()` salt and rotating byte cipher) and accompanied by a deterministic 64-hex `digestHex` for inspection. *Note: Local cipher storage protects against casual plaintext inspection; server-side Firebase Authentication is queued next.*

---

## Master Reference Tables

### 1. Screens and Modules Catalog

| Category | Screen / Component | File Path | Core Function |
| :--- | :--- | :--- | :--- |
| Security | `AppLockScreen` | `lib/features/auth/screens/app_lock_screen.dart` | Full-screen PIN/biometric gate, lockout cooldown watcher, circular wipe reveal, verification mode |
| Launch | `AppLaunchSplashScreen` | `lib/core/widgets/app_launch_splash_screen.dart` | Word-drop animations, cycling ticker badge, zoom transition, synced splash haptics |
| Auth | `WelcomeScreen` | `lib/features/auth/screens/welcome_screen.dart` | Branded landing screen linking to Login and Signup |
| Auth | `LoginScreen` | `lib/features/auth/screens/login_screen.dart` | Email/password verification, multi-user scope switch, autofill save, Google button hook |
| Auth | `SignupScreen` | `lib/features/auth/screens/signup_screen.dart` | Age/email/phone/password validator, country code currency derivation, notification permission prompt |
| Shell | `MainScreen` | `lib/features/main/screens/main_screen.dart` | Bottom nav (`Groups`, `Activity`, `Settings`), search morph, Create Group & Notifications overlays |
| Groups | `GroupsScreen` | `lib/features/groups/screens/groups_screen.dart` | Activity-sorted group list, weighted search, shimmer refresh, balance summary cards |
| Groups | `CreateGroupScreen` | `lib/features/groups/screens/create_group_screen.dart` | Group setup with dates, currency picker, member chips, and type selection |
| Groups | `GroupDetailsScreen` | `lib/features/groups/screens/group_details_screen.dart` | Parallax header, balances, itemized ledger, comments, member sheet, deadline locking |
| Groups | `CategoryPickerScreen` | `lib/features/groups/screens/category_picker_screen.dart` | Searchable grid across 7 categories and 55 subcategories |
| Groups | `GroupSettingsScreen` | `lib/features/groups/screens/group_settings_screen.dart` | Group editing, member management, avatar upload/crop, confirmation deletes |
| Activity | `ActivityScreen` | `lib/features/activity/screens/activity_screen.dart` | Global feed with 10-item pagination, filter sheet, shimmer refresh, deep linking |
| Alerts | `NotificationsScreen` | `lib/features/notifications/screens/notifications_screen.dart` | Grouped alerts, 2-stage delete, 10s spinning wire Undo ring, invite preview |
| Settings | `SettingsScreen` | `lib/features/settings/screens/settings_screen.dart` | Profile header, preferences hub, 5-tap Developer unlock, logout confirmation |
| Settings | `EditProfileScreen` | `lib/features/settings/screens/edit_profile_screen.dart` | Name, DOB, phone editing, avatar photo/color customization |
| Media | `PhotoCropScreen` | `lib/core/widgets/photo_crop_screen.dart` | Custom 1:1 crop editor with bounded scale bar (`1.0×`–`4.0×`), 90° rotation, HEIC support |
| Settings | `NotificationSettingsScreen` | `lib/features/settings/screens/notifications_settings_screen.dart` | Master & per-event notification preference switches |
| Settings | `SoundHapticsScreen` | `lib/features/settings/screens/sound_haptics_screen.dart` | Global audio click/chime and vibration feedback controls |
| Settings | `SecuritySettingsScreen` | `lib/features/settings/screens/security_settings_screen.dart` | Password update checklist, Passcode Lock navigation, Danger Zone account deletion |
| Settings | `PasscodeLockScreen` | `lib/features/settings/screens/passcode_lock_screen.dart` | PIN creation/change/removal, fingerprint toggle, expandable auto-lock timer |
| Settings | `AppearanceSettingsScreen` | `lib/features/settings/screens/appearance_settings_screen.dart` | System, 4 static light/dark themes, and time-shifting SplitsBug theme |
| Settings | `ContactSupportScreen` | `lib/features/settings/screens/contact_support_screen.dart` | Support phone/email launchers with clipboard fallback |
| Settings | `AboutLegalScreen` | `lib/features/settings/screens/about_legal_screen.dart` | In-app Privacy Policy, Terms of Service, and App Info / Changelog |
| Internal | `DebugMenuScreen` | `lib/features/settings/screens/debug_menu_screen.dart` | 50-group demo seeder, test notifications, device metrics, Storage Inspector, decrypt modal |

### 2. Technology Stack Summary

| Layer | Technology / Library | Version / Detail | Purpose in Project |
| :--- | :--- | :--- | :--- |
| UI Framework | Flutter (Material 3 + Cupertino) | `3.47.1` (stable) | Cross-platform rendering, custom painters, animations, and responsive scaling |
| Language | Dart | `3.13.1` (`sdk: ^3.13.1`) | App logic, state providers, expression parser, and local storage layer |
| Native Android | Kotlin | `2.4.0` (JVM 17) | System notifications, `AlarmManager`, `BiometricPrompt`, `SoundPool`, `Vibrator` |
| Build System | Gradle / AGP | Gradle `9.3.1`, AGP `9.1.0` | Android build pipeline, APK naming script, Kotlin compilation |
| Routing | `go_router` + `animations` | `17.5.0` / `3.0.0` | Route guards, lock redirection, custom slide & shared-axis transitions |
| State | `provider` | `6.1.5+1` | Reactive stores for groups, activities, notifications, and dynamic theme |
| Storage | `shared_preferences` | `2.5.5` | Account-scoped persistence (`StorageService`) |
| Media & Audio | `image_picker`, `audioplayers` | `1.2.3` / `6.1.1` | Camera/gallery input paired with custom `PhotoCropScreen`, asset chime playback |
| Localization & Typography | `intl`, `google_fonts`, `flutter_svg` | `0.20.3` / `8.2.1` / `2.3.0` | Indian (`#,##,##0.00`) vs. International formatting, Plus Jakarta Sans font, SVG category icons |
| External Intents | `url_launcher` | `6.3.3` | Support email/phone dialer and feedback form launch |
| Cloud Queued | `firebase_core`, `firebase_auth` | `4.13.0` / `6.5.7` | Included in `pubspec.yaml`; full auth, Firestore, and FCM integration planned next |

---

## Building and Releasing the APK

### Prerequisites
- Flutter SDK `3.47.1`+ and Dart `3.13.1`+
- Android Studio / Android SDK + JDK 17
- Fetch dependencies:

```bash
flutter pub get
```

### Verify Code and Kotlin Compilation

```bash
flutter analyze
./android/gradlew -p android :app:compileDebugKotlin --offline
```

### Build the Named Release APK

```bash
flutter build apk --release
```

Gradle automatically copies and tags the output artifact to:
`build/app/outputs/flutter-apk/splitsbug-v1.0.0-release.apk`

> Release `.apk` files and keystores (`*.apk`, `*.jks`, `*.keystore`, `google-services.json`) are excluded in `.gitignore` so binaries are distributed cleanly via GitHub Releases rather than committed into git history.

---

## Upcoming Cloud Roadmap

See [roadmap_tasks.md](roadmap_tasks.md) for the complete step-by-step backend milestone checklist:
1. Finalize unique Android `applicationId` and register keystore `SHA-1`/`SHA-256` fingerprints.
2. Connect Firebase Email/Password authentication and Google Sign-In/Sign-Up onboarding.
3. Sync profiles, groups, expenses, settlements, and comments to Cloud Firestore.
4. Wire Firebase Cloud Messaging (FCM) push notifications alongside the existing local notification pipeline.
