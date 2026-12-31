import 'dart:math';
import '../models/habit.dart';
import '../models/log.dart';
import 'date_utils.dart';

/// Core parameters for the health calculation.
/// The home screen widgets use a Kotlin copy of this file:
/// android/app/src/main/kotlin/com/smpltracker/smpl_tracker/widget/Health.kt
/// Change both. test/fixtures/health_cases.tsv tests both.
const int healthWindowDays = 89;
const int gracePeriodDaily = 1;
const double baseDecayRate = 5.0;
const double decayAcceleration = 1.1; // Each miss in a row costs 10% more
const double weeklyMissWeight = 0.5; // A miss costs a weekly habit half
const double maxHealth = 100.0;
const double minHealth = 0.0;

/// Calculate the current health of a habit from its logs.
///
/// Each week has a target number of logs. The other days are rest days. A
/// daily habit has no rest days. Each day does one thing:
/// - A logged day adds health, until the week meets its target
/// - An unlogged day uses a rest day, if the week has one left
/// - Any other unlogged day is a miss, and takes health
///
/// Today is not over, so it can add health but it can never take health.
/// [today] can be provided for testing; defaults to getCurrentDay().
double calculateHealth(Habit habit, List<Log> logs, {DateTime? today}) {
  final lastDay = today ?? getCurrentDay();
  final startDay = addDays(habit.healthStartDate, 0);
  final graceEnd = addDays(startDay, _gracePeriod(habit));
  final loggedDates = logs.map((log) => log.loggedDate).toSet();
  bool isLogged(DateTime day) => loggedDates.contains(formatDateForStorage(day));

  final weeklyTarget = habit.isDaily ? 7 : habit.frequencyCount;
  final logWeight = habit.isDaily ? 1.0 : 1.0 / habit.frequencyCount;
  final missWeight = habit.isDaily ? 1.0 : weeklyMissWeight;

  double health = maxHealth;
  int consecutiveMisses = 0;
  var weekStart = getWeekStart(addDays(lastDay, -healthWindowDays));

  for (; !weekStart.isAfter(lastDay); weekStart = addDays(weekStart, 7)) {
    final week = [for (int i = 0; i < 7; i++) addDays(weekStart, i)];
    final activeDays = week.where((day) => !day.isBefore(startDay)).toList();
    final earlyLogs =
        week.where((day) => day.isBefore(startDay) && isLogged(day)).length;

    // A week that starts late cannot need more logs than it has days
    int logsNeeded = max(0, min(weeklyTarget - earlyLogs, activeDays.length));
    int restDays = activeDays.length - logsNeeded;

    for (final day in activeDays) {
      if (day.isAfter(lastDay)) break;

      if (isLogged(day)) {
        if (logsNeeded == 0) continue;
        logsNeeded--;
        consecutiveMisses = 0;
        health = min(maxHealth, health + _recoveryAmount(health) * logWeight);
      } else if (day == lastDay || !day.isAfter(graceEnd)) {
        continue;
      } else if (restDays > 0) {
        restDays--;
      } else {
        consecutiveMisses++;
        health = max(minHealth, health - _decayAmount(consecutiveMisses) * missWeight);
      }
    }
  }

  return health;
}

/// Count the logs in the week of [today]
int countWeekLogs(List<Log> logs, DateTime today) {
  final start = formatDateForStorage(getWeekStart(today));
  final end = formatDateForStorage(getWeekEnd(today));
  return logs
      .where((log) =>
          log.loggedDate.compareTo(start) >= 0 &&
          log.loggedDate.compareTo(end) <= 0)
      .length;
}

/// Days after the start when a miss is free. Less frequent habits get more
int _gracePeriod(Habit habit) {
  return habit.isDaily ? gracePeriodDaily : (7 / habit.frequencyCount).ceil();
}

/// Accelerating decay: 5%, 5.5%, 6.05%, ...
double _decayAmount(int consecutiveMisses) {
  return baseDecayRate * pow(decayAcceleration, consecutiveMisses - 1);
}

/// Recovery is larger when health is lower: 5% at full health, 10% at zero
double _recoveryAmount(double currentHealth) {
  return baseDecayRate * (1 + (maxHealth - currentHealth) / 100);
}
