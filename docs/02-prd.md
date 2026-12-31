# Product Requirements Document: smpl-habits

## Overview

### Problem
Existing habit trackers use a "build up" model where you start at 0% and work toward 100%. This creates the wrong mental model - new habits feel like failures from day one.

### Solution
A habit tracker with a **decay model**: habits start at 100% health and degrade when you miss targets. This surfaces which habits need attention rather than showing incomplete progress.

### Target User
Personal use only. Opinionated design for a single user's workflow.

### Success Criteria
- Daily logging takes one tap per habit
- App opens and is usable in under 1 second
- No lost data
- New phone setup = install app, sign in, data appears

---

## Core Concepts

### Decay Model
- **New habits start at 100%** and have a grace period
- **Health stays the same until a day is really missed.** Today is not over, so it is never a miss
- **Each week has rest days.** A habit of 5 times per week has 2 rest days. A daily habit has none. An unlogged day uses a rest day first, and is a miss only when the week has none left
- **A miss takes health**: 5% × 1.1^(misses in a row - 1). A miss costs a weekly habit half of that
- **A log adds health**: 5% × (1 + (100 - health)/100). For a weekly habit, the logs up to the target share this amount
- **Health is between 0% and 100%.** Logs beyond the weekly target do not add health

### Grace Period
Misses in the first days after the start (or after a reset) are free:
- Daily habit: 1 day after the start
- Weekly habit: 7 ÷ target, rounded up. For 3x/week this is 3 days

### Time Boundaries
- **Day boundary**: 2:00 AM local time (night owl friendly)
- **Week start**: Sunday
- Calendar days, not rolling hours

---

## MVP Requirements (v1)

### Must Have

#### Habit Management
- Create habit with name and frequency (daily or X times/week)
- Edit habit name and frequency
- Delete habit (permanent, no archive)
- Manual sort order (drag to reorder)

#### Daily Logging
- Single tap on habit row to log for today
- Toggle behavior: tap again to undo
- Backfill: swipe left to reveal last 7 days, tap any day to toggle
- Binary logging only (done/not done)

#### Health Display
- Show current health % for each habit
- Horizontal progress bar with color coding:
  - Blue with glow: 100% (full health)
  - Green: 70-99% (healthy)
  - Yellow/Amber: 40-69% (warning)
  - Red: below 40% (critical)
- Weekly habits show progress dots (e.g., ●●○ for 2/3)

#### Core Algorithm
- Accelerating decay on missed days
- Matching recovery curve on consistent logs

#### Cloud Sync
- Firebase Firestore for data storage and sync
- Google Sign-In for authentication (single user, no password management)
- Real-time sync across devices
- New phone = install, sign in, data appears automatically
- Offline-first: app works without network, syncs when available

### Should Have (if easy)
- Single daily reminder notification at configurable time

### Out of Scope (v1)
- Data export (JSON/CSV)
- Multiple logs per day (count-based habits)
- Categories or colors
- Notes or descriptions on habits
- Statistics or history views
- Specific day scheduling (Mon/Wed/Fri)

---

## Technical Decisions

### Framework
**Flutter** - chosen for rapid iteration and hot reload during UI development. Can build iOS later if desired.

### Backend / Storage
**Firebase** (using existing GCP project from opencamp):
- **Firestore** - NoSQL document database, real-time sync, offline support built-in
- **Firebase Auth** - Google Sign-In for authentication
- No local SQLite needed - Firestore handles offline caching automatically

Why Firebase over Google Drive:
- Real-time sync vs manual backup/restore
- Offline support built into SDK
- Simpler than managing file exports/imports
- Can query data directly for future web UI

### Infrastructure
- New Firebase/GCP project (same Google account, separate from opencamp)
- Firestore in production mode with security rules
- Single-user app, but auth required for security (can't hardcode credentials)

### Distribution
Sideload APK or ADB install for v1. Play Store later if needed.

### Dev Environment
- Android Studio (needs installation)
- Flutter SDK
- Firebase CLI for project setup
- Physical device for testing (daily phone)

---

## Data Model (Firestore)

### Collection: `users/{userId}/habits`
```
{
  id: String (document ID)
  name: String (max 50 characters)
  frequency_type: "daily" | "weekly"
  frequency_count: Int (1-7 for weekly, e.g., 3 for "3x/week")
  sort_order: Int
  created_at: Timestamp
  updated_at: Timestamp
  health_reset_at: Timestamp? (when set, health calc starts from this date)
  is_paused: Boolean (default false, omits habit from health calculation)
}
```

### Collection: `users/{userId}/logs`
Use composite document ID: `{habitId}_{YYYY-MM-DD}` for natural uniqueness and idempotent writes.
```
{
  habit_id: String (reference)
  logged_date: String (YYYY-MM-DD format)
  created_at: Timestamp
}
```

### Security Rules
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### Computed (client-side)
- `health_percentage`: Calculated from logs and decay algorithm

---

## UX Requirements

### Onboarding
1. App opens to sign-in screen (if not authenticated)
2. "Sign in with Google" button
3. After sign-in, show home screen (empty state if new user)

### Home Screen
1. List of all habits
2. Each habit shows: name, health indicator, quick log action
3. Manual sort order (drag to reorder)
4. Access to habit settings/edit

### Add/Edit Habit
- Name input (max 50 characters)
- Frequency picker (daily, or X times per week with 1-7 selector)
- Delete option with simple confirmation dialog
- Access via long-press on habit row

### Settings
- Sign out option
- Account info display

### Interactions (finalized)
- **Log today**: Single tap on habit row (toggle)
- **Backfill**: Swipe left reveals 7-day drawer with Mon-Sun checkboxes
- **Edit/Delete**: Long-press on habit row
- **Add habit**: Tap FAB, bottom sheet modal appears
- **Reorder**: Drag to reorder (with drag handles)

---

### Home Screen Widgets (v2)
- **All habits**: logs any habit with one tap. One row high, it is a strip of rings. When it is taller, it is a list
- **One habit**: a ring with the health and the name. When it is larger, it also shows the last 7 days, and a tap logs any of them
- Both work without a connection, follow dark mode, and change to the new day soon after 2am

---

## Accessibility Requirements

- Minimum 48dp touch targets
- Color-independent indicators (always show % number alongside color)
- Semantic labels for screen readers (e.g., "Exercise: 85% health, 2 of 3 this week")
- Sufficient color contrast

---

## Performance Requirements

- Native splash screen to mask cold start
- Target: usable in under 1 second (warm start instant, cold start <700ms)
- Firestore offline persistence enabled by default

---

## Future Considerations (v2+)

- Count-based habits (not just binary)
- Per-habit reminders
- Statistics and history views
- Streak visualization
- Web UI (read from same Firestore)
- Data export (JSON/CSV)
- iOS build

