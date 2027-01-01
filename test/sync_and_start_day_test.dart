import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smpl_tracker/models/habit.dart';
import 'package:smpl_tracker/providers/logs_provider.dart';
import 'package:smpl_tracker/services/log_service.dart';

class _FakeLogService extends Fake implements LogService {
  final logs = StreamController<UserLogs>();
  var sync = Completer<void>();

  @override
  Stream<UserLogs> watchLogs() => logs.stream;

  @override
  Future<void> waitForSync() => sync.future;
}

void main() {
  test('a habit from before 2am starts on the day before', () {
    Habit habit(DateTime created, [DateTime? reset]) => Habit.fromData('h', {
          'created_at': Timestamp.fromDate(created),
          if (reset != null) 'health_reset_at': Timestamp.fromDate(reset),
        });

    final newYear = DateTime(2027, 1, 1);
    final lateNight = DateTime(2027, 1, 1, 1, 30);
    expect(habit(lateNight).healthStartDate, DateTime(2026, 12, 31));
    expect(habit(DateTime(2027, 1, 1, 2)).healthStartDate, newYear);
    expect(habit(DateTime(2026, 6, 1), lateNight).healthStartDate,
        DateTime(2026, 12, 31));
  });

  test('a removed log is unsynced until the server has it', () async {
    final service = _FakeLogService();
    final container = ProviderContainer(
      overrides: [logServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    container.listen(hasUnsyncedLogsProvider, (_, _) {});
    bool? isUnsynced() => container.read(hasUnsyncedLogsProvider).value;

    service.sync.complete();
    service.logs.add(UserLogs.empty);
    await pumpEventQueue();
    expect(isUnsynced(), isFalse);

    // The new set of logs is empty, as after the removal of the only log
    service.sync = Completer<void>();
    service.logs.add(UserLogs(Map.of({})));
    await pumpEventQueue();
    expect(isUnsynced(), isTrue);

    service.sync.complete();
    await pumpEventQueue();
    expect(isUnsynced(), isFalse);
  });
}
