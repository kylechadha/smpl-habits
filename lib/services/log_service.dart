import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/log.dart';
import '../utils/date_utils.dart';

/// All logs of a user, grouped by habit ID
class UserLogs {
  final Map<String, List<Log>> byHabit;

  const UserLogs(this.byHabit);

  static const empty = UserLogs({});
}

/// Service for habit log operations
class LogService {
  final String userId;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  LogService(this.userId);

  CollectionReference<Map<String, dynamic>> get _logsCollection {
    return _firestore.collection('users').doc(userId).collection('logs');
  }

  /// Watch all logs with one listener
  Stream<UserLogs> watchLogs() {
    return _logsCollection.snapshots().map((snapshot) {
      final byHabit = <String, List<Log>>{};
      for (final doc in snapshot.docs) {
        final log = Log.fromFirestore(doc);
        (byHabit[log.habitId] ??= []).add(log);
      }
      return UserLogs(byHabit);
    });
  }

  /// Completes when the server has every write that is now on the phone.
  /// Snapshot metadata cannot tell this, because it does not show removed logs.
  Future<void> waitForSync() => _firestore.waitForPendingWrites();

  /// Save or remove the log of one day.
  ///
  /// This never reads first: a read of a missing document fails without a
  /// connection. The write goes to the phone at once, and to the server when
  /// there is a connection. The future completes only after the server has the
  /// write, so the UI must not wait for it.
  Future<void> setLogged(String habitId, DateTime date, {required bool logged}) {
    final dateStr = formatDateForStorage(date);
    final doc = _logsCollection.doc(Log.createId(habitId, dateStr));
    if (!logged) return doc.delete();
    return doc.set({
      'habit_id': habitId,
      'logged_date': dateStr,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
}
