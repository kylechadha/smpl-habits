package com.smpltracker.smpl_tracker.widget

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.temporal.TemporalAdjusters
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/** The hour when a new day starts. A log at 1am counts for the day before */
private const val DAY_START_HOUR = 2L

private const val HEALTH_WINDOW_DAYS = 89L
private const val GRACE_PERIOD_DAILY = 1L
private const val BASE_DECAY_RATE = 5.0
private const val DECAY_ACCELERATION = 1.1
private const val WEEKLY_MISS_WEIGHT = 0.5
private const val MAX_HEALTH = 100.0

data class Habit(
    val id: String,
    val name: String,
    val isDaily: Boolean,
    val frequencyCount: Int,
    val healthStart: LocalDate,
    val isPaused: Boolean = false,
)

/** Get the current day. Before 2am it is still the day before. */
fun currentDay(now: LocalDateTime = LocalDateTime.now()): LocalDate =
    now.minusHours(DAY_START_HOUR).toLocalDate()

/** Get the moment when the current day ends (the next 2am) */
fun nextDayStart(now: LocalDateTime = LocalDateTime.now()): LocalDateTime =
    currentDay(now).plusDays(1).atTime(DAY_START_HOUR.toInt(), 0)

/** Get the start of the week (Sunday) */
fun weekStart(day: LocalDate): LocalDate =
    day.with(TemporalAdjusters.previousOrSame(DayOfWeek.SUNDAY))

/** Count the logs in the week of [today]. Dates have the format YYYY-MM-DD */
fun countWeekLogs(loggedDates: Set<String>, today: LocalDate): Int =
    (0L..6L).count { weekStart(today).plusDays(it).toString() in loggedDates }

/**
 * Calculate the current health of a habit from its logs.
 *
 * This is a copy of lib/utils/decay.dart, which explains the rules. The widgets
 * need it because they run without Flutter. Change both files together.
 * test/fixtures/health_cases.tsv tests both.
 */
fun calculateHealth(habit: Habit, loggedDates: Set<String>, today: LocalDate): Double {
    val gracePeriod =
        if (habit.isDaily) GRACE_PERIOD_DAILY else ceil(7.0 / habit.frequencyCount).toLong()
    val graceEnd = habit.healthStart.plusDays(gracePeriod)
    val weeklyTarget = if (habit.isDaily) 7 else habit.frequencyCount
    val logWeight = if (habit.isDaily) 1.0 else 1.0 / habit.frequencyCount
    val missWeight = if (habit.isDaily) 1.0 else WEEKLY_MISS_WEIGHT

    var health = MAX_HEALTH
    var consecutiveMisses = 0
    var sunday = weekStart(today.minusDays(HEALTH_WINDOW_DAYS))

    while (sunday <= today) {
        val (earlyDays, activeDays) =
            (0L..6L).map(sunday::plusDays).partition { it < habit.healthStart }
        val earlyLogs = earlyDays.count { it.toString() in loggedDates }
        var logsNeeded = max(0, min(weeklyTarget - earlyLogs, activeDays.size))
        var restDays = activeDays.size - logsNeeded

        for (day in activeDays) {
            if (day > today) break
            if (day.toString() in loggedDates) {
                if (logsNeeded == 0) continue
                logsNeeded--
                consecutiveMisses = 0
                val recovery = BASE_DECAY_RATE * (1 + (MAX_HEALTH - health) / 100)
                health = min(MAX_HEALTH, health + recovery * logWeight)
            } else if (day == today || day <= graceEnd) {
                continue
            } else if (restDays > 0) {
                restDays--
            } else {
                val decay = BASE_DECAY_RATE * DECAY_ACCELERATION.pow(consecutiveMisses)
                consecutiveMisses++
                health = max(0.0, health - decay * missWeight)
            }
        }
        sunday = sunday.plusDays(7)
    }
    return health
}
