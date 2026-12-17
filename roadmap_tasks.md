# 📋 SplitsBug App — Feature & Enhancement Roadmap

This document outlines the planned future tasks for SplitsBug. These items are queued for implementation in future development cycles.

---

## 📱 1. Mobile UI Scaling & Small Screen Optimization
*Ensure compact, fluid, and thumb-friendly UI layouts across varying mobile screen sizes (small/budget devices, large flagships, and foldables).*

- [ ] **Adaptive Dimension & Font Scaling Utility**
  - Implement a scalable sizing system (e.g. `MediaQuery`-based scaling or layout constraints).
  - Prevent text overflow/truncation on screens under `360dp` width.
- [ ] **Compact Spacing & Padding Adjustments**
  - Reduce oversized card vertical margins and padding on small devices (`< 700dp` height).
  - Optimize bottom sheets and dialog heights to prevent viewport cramping when virtual keyboards appear.
- [ ] **Thumb-Friendly Touch Targets**
  - Ensure all clickable icons and buttons adhere to the minimum `48x48dp` touch target guideline without visually cluttering small screens.
- [ ] **Bottom Navigation & FAB Proportions**
  - Fine-tune bottom bar icon sizing, labels, and floating action button padding on compact devices.

---

## 🔊 2. Audio & Haptic Feedback System
*Deliver a tactile, premium sensory experience for user interactions.*

- [x] **Haptics Integration (`HapticFeedback` / `flutter_vibrate`)**
  - **Light Impact**: Tab switching, bottom sheet drag snaps, list item taps.
  - **Medium Impact**: Expense added, balance settled up, member invited.
  - **Heavy / Double Pulse**: Deleting an expense, removing a member, error notifications.
  - **Selection Click**: Stepper adjustments, date picker scrolls.
- [x] **Sound Effects Engine (`audioplayers` / native audio chimes)**
  - Add sound asset folder (`assets/sounds/` with lightweight `.wav` / `.mp3` files):
    - `expense_added.mp3` (pleasant positive chime)
    - `settled_up.mp3` (success fanfare/coin clink)
    - `sheet_open.mp3` / `sheet_close.mp3` (subtle swoosh)
    - `error.mp3` (gentle alert tone)
  - Create `SoundService` with caching and volume preloading.
- [x] **User Preference Controls**
  - Global toggle in Settings to enable/disable sound effects.
  - Global toggle in Settings to enable/disable haptic vibrations.

---

## 🔔 3. Notification System & Panel
*Robust local and push notifications to keep users synchronized with group activities.*

- [ ] **Notification Center Screen / Sheet**
  - Activity feed of mentions, new expenses, settlements, and group invites.
  - "Mark all as read" and swipe-to-dismiss actions.
  - Unread notification badges on app bar and bottom nav icon.
- [ ] **Local Notification Scheduling (`flutter_local_notifications`)**
  - Payment reminder notifications ("Reminder: You owe ₹X to Y").
  - Monthly/weekly expense summary digests.
- [ ] **Push Notification Pipeline (Firebase Cloud Messaging - FCM)**
  - Background and foreground message listeners.
  - Deep-linking directly to specific group or expense details from notifications.

---

## 🛠️ 4. Developer / Debug Menu
*In-app diagnostic and testing hub for rapid development, QA, and troubleshooting.*

- [x] **Hidden Debug Entry Point**
  - Trigger via 5 rapid taps on app version in Settings, or long-press on header logo.
- [x] **State & Storage Inspection**
  - View raw `SharedPreferences` key-value pairs with live editing.
  - Inspect cached group records, offline queue, and user session tokens.
- [x] **Mock Data & Quick Actions**
  - "Seed Dummy Data" button (instantly inject 5 test groups with 20 sample expenses).
  - "Reset Local Storage / Factory Reset" button.
  - "Simulate Offline Mode" network toggle.
- [x] **Device & Performance Metrics**
  - Screen dimensions, device DPI, render frame rate overlay, and build flavor info.
  - View real-time API call logs and error stack traces.

---

## ⚙️ 5. Dedicated Settings Page
*Comprehensive preferences and account management.*

- [ ] **Appearance & Themes**
  - Theme mode selector: System Default, Pure Dark (AMOLED), Vibrant Purple Light.
  - Accent color customizer (optional brand palette presets).
- [ ] **Currency & Localization**
  - Default currency selector (₹ INR, $ USD, € EUR, £ GBP, etc.).
  - Number formatting styles (Indian numbering system `1,00,000` vs International `100,000`).
- [x] **Sound & Haptics Toggles**
  - Sliders/switches for interaction feedback.
- [ ] **Account & Data Management**
  - Edit Profile (Name, Phone, UPI ID / payment handle, Avatar customization).
  - Export group data (CSV / PDF report generation).
  - Clear cache and account deletion options.
- [ ] **About & Legal**
  - App version, changelog, privacy policy, terms of service, and licenses.

---

## 📊 Priority & Milestone Summary

| Phase | Category | Complexity | Target Priority |
| :--- | :--- | :---: | :---: |
| **Phase 1** | Mobile UI Scaling for Small Devices | Medium | 🔴 High |
| **Phase 2** | Settings Page & User Preferences | Medium | 🔴 High |
| **Phase 3** | Haptics & Sound Effects Engine | Low - Medium | 🟡 Medium |
| **Phase 4** | In-App & Push Notifications | Medium - High | 🟡 Medium |
| **Phase 5** | Developer / Debug Menu | Low | 🟢 Low / Internal |
