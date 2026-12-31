import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/log.dart';
import '../services/log_service.dart';
import 'auth_provider.dart';

/// Provides the LogService for the current user
final logServiceProvider = Provider<LogService?>((ref) {
  final user = ref.watch(authStateProvider).value;
  return user == null ? null : LogService(user.uid);
});

/// Provides a stream of all the user's logs. Firestore sends local writes
/// here at once, also without a connection.
final logsProvider = StreamProvider<UserLogs>((ref) {
  final service = ref.watch(logServiceProvider);
  if (service == null) return Stream.value(UserLogs.empty);
  return service.watchLogs();
});

/// Provides the logs of one habit
final habitLogsProvider = Provider.family<List<Log>, String>((ref, habitId) {
  return ref.watch(logsProvider).value?.byHabit[habitId] ?? const [];
});

/// True while a log is on the phone but not yet on the server
final hasUnsyncedLogsProvider = Provider<bool>((ref) {
  return ref.watch(logsProvider).value?.hasPendingWrites ?? false;
});
