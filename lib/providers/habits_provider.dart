import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/habit.dart';
import '../services/habit_service.dart';
import 'auth_provider.dart';

/// Provides the HabitService for the current user
final habitServiceProvider = Provider<HabitService?>((ref) {
  final user = ref.watch(authStateProvider).value;
  return user == null ? null : HabitService(user.uid);
});

/// Provides a stream of the current user's habits
final habitsProvider = StreamProvider<List<Habit>>((ref) {
  final service = ref.watch(habitServiceProvider);
  if (service == null) return Stream.value([]);
  return service.watchHabits();
});
