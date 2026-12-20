# 🔥 SplitsBug App — Firebase & Cloud Integration Plan

> Local UI, haptics, sound effects, biometric/PIN app lock, custom photo cropper, notification scheduling, Developer Hub, and multi-account local scoping are complete. This roadmap tracks the next implementation cycle: connecting Firebase Auth (Email + Google), Cloud Firestore, and Push Notifications.

---

## 📦 Phase 1: Android Package ID, Firebase Project & Gradle Setup

- [ ] **1. Finalize Unique Android Application ID**
  - Update `applicationId` (currently `com.example.splitsbug_app`) in `android/app/build.gradle.kts` (and matching manifest/Kotlin package references if needed) before registering the app in Firebase Console.
- [ ] **2. Generate & Register Keystore Fingerprints (Required for Google Sign-In)**
  - Export Android debug (and future release) keystore `SHA-1` and `SHA-256` fingerprints.
  - Add both fingerprints to the Android app entry in Firebase Console.
- [ ] **3. Configure Firebase Files & Gradle Plugins**
  - Run `flutterfire configure` (or add `android/app/google-services.json` and `lib/firebase_options.dart`).
  - Wire the `com.google.gms.google-services` plugin in `android/settings.gradle.kts` and `android/app/build.gradle.kts`.
- [ ] **4. Add Missing Dependencies & Initialize Firebase**
  - Keep existing `firebase_core` and `firebase_auth` in `pubspec.yaml`.
  - Add `google_sign_in` (plus `cloud_firestore` and `firebase_messaging` when ready for Phase 3/4).
  - Uncomment and wire `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` in `lib/main.dart`.

---

## 🔐 Phase 2: Firebase Email Auth & Google Sign-In / Sign-Up

- [ ] **1. Enable Providers in Firebase Console**
  - Turn on **Email/Password** and **Google** providers under *Firebase Authentication -> Sign-in method*.
- [ ] **2. Email Login, Signup & Password Reset**
  - Wire `SignupScreen` (`lib/features/auth/screens/signup_screen.dart`) to create accounts via `FirebaseAuth.instance.createUserWithEmailAndPassword(...)` and optionally send verification emails.
  - Wire `LoginScreen` (`lib/features/auth/screens/login_screen.dart`) to sign in via `FirebaseAuth.instance.signInWithEmailAndPassword(...)`.
  - Add a **Forgot Password?** email reset flow (`sendPasswordResetEmail`) on `LoginScreen`.
  - Sync `UserAccountService` active scope to the authenticated Firebase user cleanly on login/logout.
- [ ] **3. Google Sign-In & First-Time Google Sign-Up Onboarding**
  - Wire **Sign in with Google** (`login_screen.dart`) and **Sign up with Google** (`signup_screen.dart`) to `GoogleSignIn` -> `GoogleAuthProvider.credential(...)` -> `signInWithCredential`.
  - Since Google only returns Name and Email, prompt first-time Google Sign-Up users with a clean onboarding step for **Date of Birth** (12+ validation) and **Phone Number + Country Code** (preserving automatic currency detection).
- [ ] **4. Security Settings Integration**
  - Update `SecuritySettingsScreen` (`lib/features/settings/screens/security_settings_screen.dart`) so **Change Password** (`updatePassword` with re-authentication) and **Delete Account** (`user.delete()` with re-authentication) act against Firebase Auth as well as clearing local scoped storage.

---

## ☁️ Phase 3: Cloud Firestore & Real-Time Group Sync

- [ ] **1. User Profiles Collection (`users/{uid}`)**
  - Store Name, Email, DOB, Phone/Country Code, and PFP avatar/color in Firestore so logging in on another device restores the user's profile seamlessly.
- [ ] **2. Groups, Expenses, Settlements & Comments Sync**
  - Mirror `GroupsProvider`, `ActivityProvider`, and `NotificationsProvider` with Firestore collections/streams so invites, added expenses, settlements, and group comments sync across friends' devices in real time.
- [ ] **3. Offline Support & Data Migration**
  - Handle merging or migrating any pre-existing local groups when an existing user signs into Firebase for the first time.

---

## 🔔 Phase 4: Push Notification Pipeline (FCM)

- [ ] **1. Firebase Cloud Messaging (FCM) Setup**
  - Save per-device FCM tokens under each user's Firestore profile.
  - Handle foreground and background FCM messages alongside the existing local `OsNotificationService` & `NotificationHelper.kt` channels.
- [ ] **2. Deep-Linking & Notification Actions**
  - Route incoming FCM notification payloads (new expenses, settlements, group invites, comments, inline replies) through `OsNotificationService` so tapping opens the exact group/item (even behind App Lock).

---

## 🧹 Phase 5: Optional Cleanup & Release Prep

- [ ] **1. Dependency Trim**
  - Remove unused `image_cropper` from `pubspec.yaml` (replaced by custom `PhotoCropScreen` in `lib/core/widgets/photo_crop_screen.dart`) to reduce APK size.
- [ ] **2. Play Store / Production Signing Config**
  - Replace debug signing in `android/app/build.gradle.kts` (`signingConfigs.getByName("debug")`) with a proper release keystore config when preparing a public release.
- [ ] **3. End-to-End Verification**
  - Test Email Signup/Login, Password Reset, Google Sign-In/Sign-Up, Multi-Account App Lock isolation, Firestore sync, and APK release build (`splitsbug-v<version>-release.apk`).
