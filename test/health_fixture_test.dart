import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smpl_tracker/models/habit.dart';
import 'package:smpl_tracker/models/log.dart';
import 'package:smpl_tracker/utils/decay.dart';

/// The app and the home screen widgets each have a copy of the health code.
/// HealthTest.kt reads the same file, so both must give the same numbers.
///
/// After a change of the algorithm on purpose, write new numbers with:
/// UPDATE_FIXTURES=1 flutter test test/health_fixture_test.dart
void main() {
  final file = File('test/fixtures/health_cases.tsv');

  test('health matches the shared cases', () {
    final lines = file.readAsLinesSync();
    final updated = <String>[lines.first];

    for (final line in lines.skip(1)) {
      final [name, type, count, start, today, dates, expected] =
          line.split('\t');
      final habit = Habit(
        id: 'h',
        name: name,
        frequencyType: type,
        frequencyCount: int.parse(count),
        sortOrder: 0,
        createdAt: DateTime.parse(start),
        updatedAt: DateTime.parse(start),
      );
      final logs = [
        for (final date in dates.split(',').where((d) => d.isNotEmpty))
          Log(
            id: 'h_$date',
            habitId: 'h',
            loggedDate: date,
            createdAt: DateTime.parse(date),
          ),
      ];
      final health = calculateHealth(habit, logs, today: DateTime.parse(today))
          .toStringAsFixed(4);
      updated.add([name, type, count, start, today, dates, health].join('\t'));

      if (Platform.environment['UPDATE_FIXTURES'] == null) {
        expect(health, expected, reason: name);
      }
    }

    if (Platform.environment['UPDATE_FIXTURES'] != null) {
      file.writeAsStringSync('${updated.join('\n')}\n');
    }
  });
}
