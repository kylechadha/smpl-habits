# smpl-habits

Android habit tracker app built with Flutter + Firebase.

## Project Status
- **Phase**: v2 (offline logging, rest days, home screen widgets, dark mode)

## Tech Stack

- **Framework**: Flutter (Dart)
- **Auth**: Google Sign-In via Firebase Auth
- **Database**: Cloud Firestore (offline-first, real-time sync)
- **State**: Riverpod (StreamProviders for reactive UI)
- **UI**: Inter font, Material 3 (`material_ui` package)
- **Widgets**: Kotlin with RemoteViews, Android 12+

## Project Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # Auth routing (sign-in vs home)
├── theme.dart                   # Light and dark colors
├── models/                      # Habit, Log data classes
├── services/                    # Firestore streams and writes (habit_service, log_service)
├── providers/                   # Riverpod providers (auth, day, habits, logs, health)
├── utils/                       # Health algorithm, date helpers
├── screens/                     # sign_in_screen, home_screen
└── widgets/                     # habit_row, modals, backfill drawer, form fields

android/app/src/main/kotlin/.../widget/   # Home screen widgets
integration_test/                # Offline test and demo app, with local Firebase emulators
test/fixtures/health_cases.tsv   # Health cases that the Dart and Kotlin tests share

docs/
├── 01-process.md                # How we work
├── 02-prd.md                    # Product requirements
├── 03-design-guide.md           # Visual design spec
├── 04-system-design.md          # Architecture + phases
├── 05-future.md                 # Deferred features (v2+)
├── 06-testing-unit.md           # Automated tests
├── 07-testing-manual.md         # Manual test checklist
├── backlog.md                   # Task tracking
└── mockups/                     # HTML design mockups
```

## Key Files

- `lib/utils/decay.dart` - Health algorithm (core game mechanic). `widget/Health.kt` is a Kotlin copy. Change both
- `lib/widgets/habit_row_wrapper.dart` - Data-fetching wrapper for presentational HabitRow
- `lib/widgets/habit_form_fields.dart` - Shared form widgets for add/edit modals
- `android/app/google-services.json` - The only Firebase config (gitignored). Get it from the Firebase console or `firebase apps:sdkconfig ANDROID`
- `firestore.rules` - User-scoped security rules

## Development

### Commands
```bash
flutter run                        # Run on connected device/emulator
flutter build apk --debug         # Debug APK
flutter build apk --release       # Release APK
flutter analyze                    # Lint check
flutter test                       # Unit tests
(cd android && ./gradlew :app:testDebugUnitTest)   # Kotlin health tests
```

### Emulator
- AVD: `smpl_tracker_test` (Pixel 7, API 36.1, google_apis_playstore, x86_64 on the Intel laptop)
- Boot: `~/Library/Android/sdk/emulator/emulator -avd smpl_tracker_test -no-audio`
- App with sample data and no Google account: see `docs/06-testing-unit.md`
- Firebase project: `smpl-tracker` (under kylechadha@gmail.com)

### Device Install
- Prefer wireless ADB: `adb tcpip 5555 && adb connect <phone-ip>:5555`
- Install: `adb install -r build/app/outputs/flutter-apk/app-release.apk`. Never uninstall first: logs that are not synced yet are only on the phone
- Run `adb usb` after the install. It closes the network debug port
- The APK must have the same debug key as the installed app, and Firebase must know its SHA-1. Add the SHA-1 in two places: the Firebase Android app, and the Android restrictions of the API key in Google Cloud. Without the second one, Google Sign-In fails after the account picker

### Firebase
- Project ID: `smpl-tracker`
- Console: https://console.firebase.google.com/u/1/project/smpl-tracker
- Auth: Google Sign-In only (no anonymous)
- Firestore security rules: user-scoped read/write
- **Note**: Firebase project ID, Android package (`com.kylechadha.smpl_tracker`), and Dart package remain `smpl_tracker` — renaming would break Firebase config, signing, and Play Store identity. Only the GitHub repo and docs use `smpl-habits`.

## Testing

- **Red/Green/Red workflow**: Before changing behavior, ensure existing tests cover it. Change code → old test fails (red). Write/update tests for new behavior → tests pass (green). This confirms both that the old behavior was captured and the new behavior is correct.
- **Every change needs a test**: Bug fixes get a regression test. Features get unit tests for the core logic. No shipping code changes without corresponding test changes.
- **Test the algorithm, not the widget**: Decay/health logic is pure functions — test with unit tests. Widget layout is verified on emulator.
- Run `flutter test` before every commit.

## Offline Rules

- Never await a Firestore write in the UI. Without a connection the future does not complete, and the screen hangs
- Never call `get()` before a write. It fails without a connection when the document is not on the phone. This broke offline logging in v1
- Use `reportFailure` for write errors

## Git Workflow

- Single `main` branch (solo project, no PRs needed)
- Conventional commits: `feat:`, `fix:`, `docs:`, `refactor:`
- Push after every commit

## Design

- Design spec: `docs/03-design-guide.md`
- Colors: #1A1A2E (primary dark), #10B981 (green), #F59E0B (yellow), #EF4444 (red), #3B82F6 (blue overflow)
- Font: Inter (bundled locally)
- Background: #F7F8FA

## Key Decisions

- **Decay model**: Start 100%, accelerating decay on misses, inverse recovery on logs
- **Today is never a miss** (Kyle, 2026-12-31): Health stays the same until a day is over without a log
- **Rest days**: A weekly habit has 7 - target rest days each week. Only an unlogged day beyond them is a miss. v1 had the same weekly target, but it took health on Saturday and for a slow start of the week. Proposed by Claude, 2026-12-31: take health on the day of the miss, and add health for each log up to the target
- **New frequency** (Kyle, 2026-12-31): Health is calculated again with the new target, also for the old days. It does not start again at 100%
- **No overflow**: Health stops at 100%. Extra logs do not count
- **Day boundary**: 2am local time
- **Week start**: Sunday. Rest days start again, health continues
- **Frequencies**: Daily or X/week only (v1)
- **Logging**: Binary (done/not done)
- **Default new habit**: Weekly 5x/week (Mon-Fri pattern)
- **Reset score**: Sets `healthResetAt` to now; algorithm skips days before that date, health restarts at 100%, logs kept
- **Pause habit**: `isPaused` flag; health shows neutral, tap/swipe disabled, PAUSED badge shown; unpause resets health via `healthResetAt`
- **Drag to reorder**: Explicit drag handle (grip dots) via `ReorderableDragStartListener`, long press opens edit modal
- **Sort order**: `max(sort_order) + 1` on create (not `docs.length`) to avoid collisions after deletions
- **Backfill drawer**: Rolling last 7 days (not week boundaries) so previous day is always accessible

## Emulator Testing

- Package: `com.smpltracker.smpl_tracker` (launch: `adb shell am start -n com.smpltracker.smpl_tracker/.MainActivity`)
- **ADB touch input**: Flutter rejects `PointerDeviceKind.unknown` from ADB by default. Fixed via `_AppScrollBehavior` in `app.dart`. Without this, only widgets outside scrollables (like FAB) respond to ADB taps.
- **Coordinate offset**: ADB coordinates don't map 1:1 to screenshot pixels on this emulator. Use pointer overlay (`adb shell settings put system pointer_location 1`) to calibrate. The mapping varies by emulator session.
- **Widgets**: Google sign-in is not possible on the emulator, so use the demo app
- **Debug vs Release**: Debug APK triggers ANR dialogs on emulator due to frame drops. Use release APK for emulator QC.
- **hw.keyboard**: Setting `hw.keyboard=yes` in AVD config breaks touch input. Keep it at `no`.

## Debug Log - Jun 9, 2026

### Features Added
1. **Reset score** -- `healthResetAt` field on Habit; algorithm skips days before reset date
2. **Pause/unpause habit** -- `isPaused` field; dimmed UI, PAUSED badge, tap/swipe disabled, unpause resets health
3. **Drag-to-reorder** -- Explicit drag handle via `ReorderableDragStartListener`, decoupled from long-press edit
4. **Default weekly 5x** -- New habits default to weekly frequency with 5 selected

### Bugs Fixed
1. **New habit health 97-99%** -- Provisional mid-week penalty missing grace period check (commit 3560176)
2. **Backfill drawer missing previous day** -- Changed from week boundaries (Sun-Sat) to rolling last 7 days (commit 3560176)
3. **Sort order collisions** -- `max(sort_order)+1` instead of `docs.length` (commit 3560176)
4. **DST bug in daysSinceCreation** -- Used un-normalized `date` instead of `dateMidnightNorm` (commit 60dfd26)
5. **getWeekEnd DST susceptibility** -- DateTime constructor instead of Duration addition (commit 60dfd26)
6. **Paused habit swipe loophole** -- Slidable disabled when paused to prevent backfill logging

### Test Coverage: 65 tests (17 new)
- Grace period on mid-week penalty (4 tests)
- healthResetAt reset score (3 tests)
- healthStartDate getter (3 tests)
- getWeekEnd/getWeekStart DST safety (3 tests)
- Rolling 7-day date math (4 tests: month boundary, DST, year boundary, leap year)

### Quality Agent Reviews
- **Code reviewer**: Found paused-habit-swipe loophole (fixed)
- **Architect**: Suggested renaming `healthResetAt` to `healthEpoch` (deferred, getter `healthStartDate` is clear enough)
- **Security**: Low risk, no issues for single-user app
- **Design**: Normalized icon sizes to 24px, outline style, improved touch targets and label contrast

---

## Debug Log - Mar 15, 2026

### Critical Bugs Fixed (Decay Algorithm)

1. **DST DateTime Bug** ✅ FIXED (commit 60edb1e)
   - **Root cause**: `DateTime.subtract(Duration(days: N))` on DST boundaries leaves fractional hours
   - **Example**: `DateTime(2026, 3, 9).subtract(Duration(days: 1))` = `2026-03-07 23:00:00` (not midnight)
   - **Impact**: Date comparisons like `date == weekEnd` failed because time components didn't match
   - **Consequence**: Saturday week evaluations never fired, health stayed at 100% instead of decaying
   - **Fix**: Normalize all dates to midnight before comparison: `DateTime(date.year, date.month, date.day)`
   - **Verified**: 48/48 unit tests passing, including DST edge cases

2. **Sunday Boundary Condition Bug** ✅ FIXED (commit 60edb1e)
   - **Root cause**: Condition `date.isAfter(weekStart)` is false when `date == weekStart` (Sunday)
   - **Impact**: Sunday excluded from mid-week provisional evaluation, allowed health to stay at invalid levels
   - **Fix**: Changed to `(dateMidnightNorm == weekStartMidnight || dateMidnightNorm.isAfter(weekStartMidnight))`
   - **Verified**: RED test "Sunday should not jump to 100% after missing previous week" now passing

3. **Decay Too Steep** ✅ IMPROVED (commit b477fbf)
   - **Issue**: `decayAcceleration = 1.5` caused ~33% health loss per missed week for 5x/week habits
   - **User feedback**: "shouldn't go sharp from 67% to 0%, should be 10-20% loss per week"
   - **Change**: `decayAcceleration = 1.1` → ~15% loss per missed week (gentle, exponential)
   - **Formula effect**: Decay = 5% × 1.1^(misses-1) scales smoothly instead of sharply

### Backfill Drawer Fix (Previous Session)
- ✅ FIXED: Drawer now shows Sunday-Saturday of current week (was missing Sunday)
- Root cause: Loop showed last 7 calendar days instead of week boundaries
- Commit: 92911cb

### Data & Testing
- **No data loss**: All 56 logs across 4 weeks verified in Firestore
- **Unit tests**: 48/48 passing, including 3 critical RED tests for the bugs
- **Emulator verification**: App builds and displays correct health values (7am Rise 38%, not 0%/100%)
- **Test coverage**: Grace periods, DST boundaries, weekly evals, mid-week decay, recovery formula all tested

### Algorithm Behavior
Replaced on Dec 31, 2026. See section 3 of `docs/04-system-design.md`.
