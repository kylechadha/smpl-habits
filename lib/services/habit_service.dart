import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/habit.dart';

/// Service for habit CRUD operations.
///
/// Each write goes to the phone at once, and to the server when there is a
/// connection. The futures complete only after the server has the write, so
/// the UI must not wait for them.
class HabitService {
  final String userId;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Firestore accepts at most 500 writes in one batch
  static const _maxBatchSize = 500;

  HabitService(this.userId);

  DocumentReference<Map<String, dynamic>> get _userDoc {
    return _firestore.collection('users').doc(userId);
  }

  CollectionReference<Map<String, dynamic>> get _habitsCollection {
    return _userDoc.collection('habits');
  }

  /// Watch all habits for the user, ordered by sort_order
  Stream<List<Habit>> watchHabits() {
    return _habitsCollection
        .orderBy('sort_order')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Habit.fromFirestore).toList());
  }

  /// Create a new habit
  Future<void> createHabit({
    required String name,
    required String frequencyType,
    required int frequencyCount,
    required int sortOrder,
  }) {
    final now = Timestamp.now();
    return _habitsCollection.doc().set({
      'name': name,
      'frequency_type': frequencyType,
      'frequency_count': frequencyCount,
      'sort_order': sortOrder,
      'created_at': now,
      'updated_at': now,
    });
  }

  /// Update an existing habit. A new frequency starts health again at 100%,
  /// because the old days had a different target.
  Future<void> updateHabit(
    Habit habit, {
    required String name,
    required String frequencyType,
    required int frequencyCount,
  }) {
    final isNewFrequency = frequencyType != habit.frequencyType ||
        frequencyCount != habit.frequencyCount;
    return _habitsCollection.doc(habit.id).update({
      'name': name,
      'frequency_type': frequencyType,
      'frequency_count': frequencyCount,
      if (isNewFrequency) 'health_reset_at': Timestamp.now(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Reset health to 100% from today. All logs stay.
  Future<void> resetHealth(String habitId) {
    return _habitsCollection.doc(habitId).update({
      'health_reset_at': Timestamp.now(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Pause or resume a habit. A resumed habit starts again at 100%.
  Future<void> setPaused(String habitId, {required bool isPaused}) {
    return _habitsCollection.doc(habitId).update({
      'is_paused': isPaused,
      if (!isPaused) 'health_reset_at': Timestamp.now(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Delete a habit and all its logs
  Future<void> deleteHabit(String habitId, Iterable<String> logIds) async {
    final docs = [
      _habitsCollection.doc(habitId),
      for (final id in logIds) _userDoc.collection('logs').doc(id),
    ];
    final commits = <Future<void>>[];
    for (int i = 0; i < docs.length; i += _maxBatchSize) {
      final batch = _firestore.batch();
      docs.skip(i).take(_maxBatchSize).forEach(batch.delete);
      commits.add(batch.commit());
    }
    await Future.wait(commits);
  }

  /// Update sort order for multiple habits
  Future<void> reorderHabits(List<String> habitIds) {
    final batch = _firestore.batch();
    for (int i = 0; i < habitIds.length; i++) {
      batch.update(_habitsCollection.doc(habitIds[i]), {
        'sort_order': i,
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }
}
