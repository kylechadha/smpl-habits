import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/date_utils.dart';

/// Represents a habit being tracked
class Habit {
  final String id;
  final String name;
  final String frequencyType; // "daily" or "weekly"
  final int frequencyCount; // 1 for daily, 1-7 for weekly
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? healthResetAt; // When set, health calc starts from this date
  final bool isPaused;

  Habit({
    required this.id,
    required this.name,
    required this.frequencyType,
    required this.frequencyCount,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.healthResetAt,
    this.isPaused = false,
  });

  bool get isDaily => frequencyType == 'daily';
  bool get isWeekly => frequencyType == 'weekly';

  /// The first day of the health calculation
  DateTime get healthStartDate => healthResetAt ?? createdAt;

  factory Habit.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) throw StateError('Document ${doc.id} has no data');
    return Habit.fromData(doc.id, data);
  }

  /// A habit that starts at 1am starts on the day before, like a log at 1am
  factory Habit.fromData(String id, Map<String, dynamic> data) {
    DateTime? day(String field) {
      final time = data[field] as Timestamp?;
      return time == null ? null : getCurrentDay(time.toDate());
    }

    return Habit(
      id: id,
      name: data['name'] as String? ?? '',
      frequencyType: data['frequency_type'] as String? ?? 'daily',
      frequencyCount: data['frequency_count'] as int? ?? 1,
      sortOrder: data['sort_order'] as int? ?? 0,
      createdAt: day('created_at') ?? getCurrentDay(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      healthResetAt: day('health_reset_at'),
      isPaused: data['is_paused'] as bool? ?? false,
    );
  }
}
