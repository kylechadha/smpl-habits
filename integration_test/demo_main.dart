import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smpl_tracker/app.dart';
import 'package:smpl_tracker/services/log_service.dart';
import 'package:smpl_tracker/utils/date_utils.dart';
import 'test_user.dart';

/// Runs the real app with sample data and the local Firebase emulators:
/// flutter run -t integration_test/demo_main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final user = await signInTestUser('demo');
  await _addSampleData(user.uid);
  runApp(const ProviderScope(child: SmplTrackerApp()));
}

Future<void> _addSampleData(String uid) async {
  final habits = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('habits');
  if ((await habits.limit(1).get()).docs.isNotEmpty) return;

  final today = getCurrentDay();
  final logs = LogService(uid);
  // Name, times per week (0 is daily), and the days ago without a log
  final samples = [
    ('7am rise', 5, (int d) => addDays(today, -d).weekday > 5),
    ('Exercise', 3, (int d) => d.isOdd),
    ('Read', 0, (int d) => false),
    ('Meditate', 0, (int d) => d < 5 || d % 4 == 0),
    ('No phone in bed', 7, (int d) => d < 14 && d % 3 != 0),
    ('Call family', 1, (int d) => d % 7 != 2),
  ];
  for (final (index, (name, count, isSkipped)) in samples.indexed) {
    final doc = habits.doc('sample-$index');
    final created = Timestamp.fromDate(addDays(today, -40));
    await doc.set({
      'name': name,
      'frequency_type': count == 0 ? 'daily' : 'weekly',
      'frequency_count': count == 0 ? 1 : count,
      'sort_order': index,
      'created_at': created,
      'updated_at': created,
      'is_paused': name == 'Call family',
    });
    await Future.wait([
      for (int day = 1; day <= 40; day++)
        if (!isSkipped(day))
          logs.setLogged(doc.id, addDays(today, -day), logged: true),
    ]);
  }
}
