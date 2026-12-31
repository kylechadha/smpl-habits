import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/habit.dart';
import '../utils/decay.dart';
import 'day_provider.dart';
import 'logs_provider.dart';

/// Provides calculated health for a specific habit. Each habit snapshot brings
/// new Habit objects, so autoDispose drops the results of the old ones.
final habitHealthProvider =
    Provider.autoDispose.family<double, Habit>((ref, habit) {
  if (habit.isPaused) return maxHealth; // Paused habits show neutral health

  return calculateHealth(
    habit,
    ref.watch(habitLogsProvider(habit.id)),
    today: ref.watch(currentDayProvider),
  );
});
