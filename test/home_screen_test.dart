import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smpl_tracker/models/habit.dart';
import 'package:smpl_tracker/models/log.dart';
import 'package:smpl_tracker/providers/day_provider.dart';
import 'package:smpl_tracker/providers/habits_provider.dart';
import 'package:smpl_tracker/providers/logs_provider.dart';
import 'package:smpl_tracker/screens/home_screen.dart';
import 'package:smpl_tracker/services/log_service.dart';
import 'package:smpl_tracker/theme.dart';
import 'package:smpl_tracker/utils/date_utils.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  Habit habit(String id, String name, {bool isPaused = false}) => Habit(
        id: id,
        name: name,
        frequencyType: 'weekly',
        frequencyCount: 5,
        sortOrder: 0,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        healthResetAt: DateTime(2026, 12, 27),
        isPaused: isPaused,
      );

  Log log(String habitId, DateTime day) => Log(
        id: '${habitId}_$day',
        habitId: habitId,
        loggedDate: formatDateForStorage(day),
        createdAt: day,
      );

  Future<void> pumpHome(
    WidgetTester tester,
    UserLogs logs, {
    bool isUnsynced = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentDayProvider.overrideWithValue(today),
          habitsProvider.overrideWith((ref) => Stream.value([
                habit('run', 'Run'),
                habit('swim', 'Swim', isPaused: true),
              ])),
          logsProvider.overrideWith((ref) => Stream.value(logs)),
          hasUnsyncedLogsProvider.overrideWith((ref) => Stream.value(isUnsynced)),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double unsyncedOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(find.ancestor(
        of: find.text('Saved on phone'),
        matching: find.byType(AnimatedOpacity),
      ))
      .opacity;

  testWidgets('shows health, the week, and paused habits', (tester) async {
    await pumpHome(
      tester,
      UserLogs({
        'run': [log('run', today), log('run', addDays(today, -1))],
      }),
    );

    expect(find.text('Thursday, Dec 31'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(unsyncedOpacity(tester), 0);
    expect(
      find.bySemanticsLabel('Run: 100% health, 2 of 5 this week'),
      findsOneWidget,
    );
  });

  testWidgets('says when logs are only on the phone', (tester) async {
    await pumpHome(tester, UserLogs.empty, isUnsynced: true);
    expect(unsyncedOpacity(tester), 1);
  });

  testWidgets('asks before sign out', (tester) async {
    await pumpHome(tester, UserLogs.empty);
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Habits'), findsOneWidget);
  });
}
