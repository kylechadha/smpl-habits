# System Design & Implementation

## 1. Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                      Flutter App                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │   UI Layer  │  │   Services  │  │   State (Riverpod)  │  │
│  │   Screens   │◄─┤  Auth, DB   │◄─┤   Providers         │  │
│  │   Widgets   │  │  Decay calc │  │   Models            │  │
│  └─────────────┘  └─────────────┘  └─────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    Firebase Backend                          │
│  ┌─────────────────────┐  ┌─────────────────────────────┐   │
│  │   Firebase Auth     │  │   Firestore                  │   │
│  │   Google Sign-In    │  │   Offline persistence       │   │
│  └─────────────────────┘  │   Real-time sync            │   │
│                           └─────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

**Key principles:**
- Offline-first: Firestore handles caching, app works without network
- Real-time sync: Changes appear across devices automatically
- Simple state: Riverpod for dependency injection and reactive state
- Thin service layer: Most logic lives in providers, services are just wrappers

---

## 2. Data Model (Firestore)

### Collection: `users/{userId}/habits`

```typescript
{
  id: String,              // Document ID (auto-generated)
  name: String,            // Max 50 chars
  frequency_type: "daily" | "weekly",
  frequency_count: Int,    // 1 for daily, 1-7 for weekly
  sort_order: Int,         // Manual ordering
  created_at: Timestamp,
  updated_at: Timestamp,
  health_reset_at: Timestamp?,  // Health starts again from this date
  is_paused: Boolean?
}
```

### Collection: `users/{userId}/logs`

**Composite document ID**: `{habitId}_{YYYY-MM-DD}`

```typescript
{
  habit_id: String,
  logged_date: String,     // YYYY-MM-DD format
  created_at: Timestamp
}
```

**Why composite IDs:**
- Natural uniqueness constraint: same habit + date = same doc ID
- Toggle is a simple set/delete operation
- Idempotent: offline writes don't create duplicates
- No need for compound queries to find existing logs

**Example:**
```
Log ID: "abc123_2026-01-11"
→ Habit "abc123" logged on January 11, 2026
→ To log: set(). To remove the log: delete(). Never read first
```

### Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null 
                        && request.auth.uid == userId;
    }
  }
}
```

---

## 3. Decay Algorithm

### Health Color Thresholds

- **Blue**: 100%
- **Green**: 70-99%
- **Yellow**: 40-69%
- **Red**: Below 40%

### Rules

The code is `calculateHealth` in `lib/utils/decay.dart`. It starts at 100% and goes through each day of the last 90 days, one week (Sunday to Saturday) at a time.

A week has a target number of logs. The other days are rest days. A daily habit has a target of 7, so it has no rest days. Each day does one thing:

| Day | Effect |
|-----|--------|
| Logged, target not met yet | Adds health, and ends the row of misses |
| Logged, target already met | Nothing |
| Not logged, and it is today | Nothing. The day is not over |
| Not logged, in the grace period | Nothing |
| Not logged, a rest day is left | Uses one rest day |
| Not logged, no rest day left | A miss. Takes health |

- **Miss**: 5% × 1.1^(misses in a row - 1). A weekly habit pays half
- **Log**: 5% × (1 + (100 - health)/100). A weekly habit gets this amount divided by its target, for each log
- **Grace period**: 1 day for daily habits, `7 / target` days (rounded up) for weekly habits
- **A week that starts late** (new habit, reset, or resume) never needs more logs than it has days left. Logs from before the start still count for that week

### Two Copies

The home screen widgets run without Flutter, so they have a Kotlin copy of the algorithm in `Health.kt`. `test/fixtures/health_cases.tsv` has 150 cases. The Dart and Kotlin tests both read it, so the copies cannot drift apart.

### Day Boundary

The "current day" starts at 2:00 AM local time:

```dart
DateTime getCurrentDay() {
  final now = DateTime.now();
  // If before 2 AM, it's still "yesterday"
  if (now.hour < 2) {
    return DateTime(now.year, now.month, now.day - 1);
  }
  return DateTime(now.year, now.month, now.day);
}
```

---

## 4. Key Flows

### Authentication

```
┌──────────────┐     ┌─────────────┐     ┌──────────────┐
│  App Launch  │────▶│ Check Auth  │────▶│ Home Screen  │
└──────────────┘     └─────────────┘     └──────────────┘
                           │
                           ▼ (not signed in)
                     ┌─────────────┐
                     │ Sign In     │
                     │ Screen      │
                     └─────────────┘
                           │
                           ▼
                     ┌─────────────┐
                     │ Google      │
                     │ Sign-In     │
                     └─────────────┘
```

**Implementation:**
- `firebase_auth` + `google_sign_in` packages
- Auth state persisted by Firebase
- StreamProvider watches `authStateChanges()`
- Sign out clears local state, redirects to sign-in

### Habit CRUD

**Create:**
1. Tap FAB → modal sheet slides up
2. Enter name, select frequency
3. Save → Firestore set with `sort_order` = highest + 1
4. Modal closes, habit appears in list

**Edit:**
1. Long press habit → same modal sheet, prefilled
2. Modify name/frequency
3. Save → Firestore update

**Delete:**
1. Long press → Edit modal includes delete button
2. Tap delete → confirmation dialog
3. Confirm → one batch deletes the habit and all its logs
4. Modal closes, habit removed from list

**Reorder:**
1. Drag the grip dots
2. On drop → batch update `sort_order` for affected habits

### Logging

**Today (tap to toggle):** `LogService.setLogged` writes or deletes the document. It does not read first. A read of a document that is not on the phone fails without a connection, and that was the v1 bug that lost offline logs.

**Backfill (swipe drawer):**
1. Swipe left on habit row → reveals 7-day drawer
2. Tap any day checkbox to toggle
3. Same toggle logic with that day's date
4. Tap close or swipe right → drawer closes

### Sync

Firestore keeps a copy of all data on the phone, and a queue of writes that the server does not have yet.

- **Never wait for a write in the UI.** The future of a write completes only when the server has it. Without a connection it waits, and a screen that awaits it hangs. Close the sheet at once, and use `reportFailure` for errors
- **Never call `get()` in the UI.** Use the streams. They send local writes at once
- One listener serves the habits and one serves all logs, so the app opens from the local copy without a spinner
- When a log stays unsynced for a few seconds, the header shows "Saved on phone"
- No conflict resolution: the last write wins

### Home Screen Widgets

The code is Kotlin, in `android/app/src/main/kotlin/com/smpltracker/smpl_tracker/widget/`.

- `HabitStore` reads and writes the same Firestore copy as the app, so the app and the widgets always agree. It reads with `Source.CACHE`, so it never waits for the network
- `HabitWidgets` draws all widgets again after a tap, when the app closes, at 2am, after a time zone change, and every 30 minutes
- `WidgetViews` builds one layout for each size. The launcher picks the largest one that fits
- The widgets need Android 12, so `minSdk` is 31

---

## 5. Implementation Phases

### Phase 1: Foundation

**Goal:** Signed-in user sees empty home screen

- [x] Flutter project init: `flutter create smpl_tracker`
- [x] Firebase project setup in console
- [x] Add Firebase config (google-services.json / GoogleService-Info.plist)
- [x] Add packages: firebase_core, firebase_auth, google_sign_in
- [x] Basic app shell with Riverpod provider scope
- [x] Sign-in screen with Google button
- [x] Auth state provider, route based on auth
- [x] Empty home screen with app header

**Deliverable:** Can sign in with Google, see "Habits" title and empty state

### Phase 2: Core Data

**Goal:** Can create habits and see them in list

- [x] Add cloud_firestore package
- [x] Habit model class (with Firestore serialization)
- [x] Log model class
- [x] HabitService: CRUD operations
- [x] Habits list provider (StreamProvider from Firestore)
- [x] Home screen: habit list with basic rows
- [x] FAB + Add habit modal (name + frequency picker)
- [x] Create habit flow working

**Deliverable:** Can add habits, they persist across app restarts

### Phase 3: Logging

**Goal:** Can log habits for today and past days

- [x] LogService: toggle log for date
- [x] Logs provider (scoped to habit)
- [x] Tap habit row → toggles today's log
- [x] Logged check mark appears/disappears
- [x] Swipe gesture on habit row
- [x] Backfill drawer UI (7 day checkboxes)
- [x] Drawer toggle functionality

**Deliverable:** Full logging flow works, persists to Firestore

### Phase 4: Health & Polish

**Goal:** Health bars show correct values, UI matches mockups

- [x] Decay algorithm implementation
- [x] Health calculation provider
- [x] Health bar colors (blue/green/yellow/red)
- [x] Health percentage display
- [x] Weekly progress pips for weekly habits
- [x] Edit habit (long press → prefilled modal)
- [x] Delete habit with confirmation
- [x] Drag to reorder

**Deliverable:** App is functionally complete

### Phase 5: Final Polish

**Goal:** Feels good to use

- [x] Animations: check mark scale-in, health bar transitions
- [x] Haptic feedback on tap
- [x] Loading states for async operations
- [x] Error handling with snackbars
- [x] Empty state illustration/message
- [x] Sign out option (settings or profile)
- [x] Test on physical device
- [x] Build release APK

**Deliverable:** Shippable v1

---

## 6. Technical Decisions

### State Management: Riverpod

Why Riverpod over Provider/Bloc:
- Compile-time safety for providers
- Better async support (AsyncValue)
- Easy to scope providers to user context
- Good Firestore integration patterns

**Key providers:** `authStateProvider`, `habitsProvider`, `logsProvider` (all logs, grouped by habit), `habitHealthProvider`, and `currentDayProvider`. The last one updates at 2am and when the app opens again, so a phone that was asleep does not show yesterday.

### Folder Structure

See `CLAUDE.md`.

### Error Handling

**Network errors:** None. A write without a connection waits on the phone.

**Rejected writes:** `reportFailure` shows a snackbar. Firestore undoes the local change.

**Validation errors:** Prevent invalid input (empty name, etc.) via disabled save button.

**Auth errors:** Show error message on sign-in screen, allow retry.

### Performance

- **Start:** The app shows the local copy first, and does not wait for the server
- **Batch writes:** Use batched writes when reordering multiple habits

---

## 7. Dependencies

See `pubspec.yaml`. All versions are exact.

**Intentionally omitted:**
- No routing package (simple enough with Navigator)
- No form validation package (minimal forms)
- No analytics (personal use)
- No crash reporting (personal use)

---

## 8. Testing Strategy

### Manual Testing Checklist

Before shipping:
- [x] Fresh install sign-in flow
- [x] Create daily habit, log today
- [x] Create weekly habit, log 3 days
- [x] Backfill a past day
- [x] Toggle log off/on
- [x] Edit habit name
- [x] Delete habit
- [x] Reorder habits
- [x] Kill app, reopen (data persists)
- [x] Turn off network, use app, turn on (syncs)
- [x] Sign out and back in

### Device Testing

- Primary: Physical Android phone (daily driver)
- Secondary: Android emulator for quick iterations
- Test on both while developing
