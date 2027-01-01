# Automated Tests

| Command | What it tests |
|---------|---------------|
| `flutter test` | Health algorithm, dates, sign-in screen |
| `cd android && ./gradlew :app:testDebugUnitTest` | The Kotlin copy of the health algorithm |
| `flutter test integration_test/offline_test.dart -d <emulator>` | The real app with no connection, then the sync |

## Health Algorithm

`test/decay_test.dart` has the rules, one test for each. `calculateHealth` takes `today`, so tests never depend on the clock:

```dart
calculateHealth(habit, logs, today: DateTime(2024, 6, 15));
```

`test/fixtures/health_cases.tsv` has 150 cases that the Dart and the Kotlin tests share. After a change of the algorithm on purpose, write the new numbers, then change `Health.kt` until its test passes:

```bash
UPDATE_FIXTURES=1 flutter test test/health_fixture_test.dart
```

## Offline Test

It needs an Android emulator and the local Firebase emulators. The Firebase CLI needs Java 25 or newer.

```bash
firebase emulators:start --only auth,firestore --project demo-smpl
flutter test integration_test/offline_test.dart -d emulator-5554
```

Remove the app from the emulator first. A widget on its home screen starts Firestore before the test can connect to the local emulators, and the test fails.

To use the app by hand with sample data and no Google account:

```bash
flutter run -t integration_test/demo_main.dart -d emulator-5554
```

If a widget starts the demo app first, the demo app shows an empty screen. Firestore cannot change to the emulator after the widget uses it. Run `adb shell am force-stop com.smpltracker.smpl_tracker` and open the app again. The real app does not change the settings, so it does not have this problem.

Test widget taps in airplane mode. When a widget starts the process, it writes to the real Google servers with the demo project, and they reject the log.

## Not Covered

Test these by hand: the home screen widgets, drag to reorder, and Google Sign-In. See [Manual Testing](07-testing-manual.md).
