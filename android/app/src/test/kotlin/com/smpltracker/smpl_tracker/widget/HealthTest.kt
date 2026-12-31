package com.smpltracker.smpl_tracker.widget

import java.io.File
import java.time.LocalDate
import java.time.LocalDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class HealthTest {
    /** The Dart test reads the same file, so both copies give the same numbers */
    @Test
    fun healthMatchesTheSharedCases() {
        val lines = File("../../test/fixtures/health_cases.tsv").readLines().drop(1)
        assertTrue(lines.size > 100)
        for (line in lines) {
            val cells = line.split("\t")
            val habit = Habit(
                id = "h",
                name = cells[0],
                isDaily = cells[1] == "daily",
                frequencyCount = cells[2].toInt(),
                healthStart = LocalDate.parse(cells[3]),
            )
            val logs = cells[5].split(",").filter { it.isNotEmpty() }.toSet()
            val health = calculateHealth(habit, logs, LocalDate.parse(cells[4]))
            assertEquals(cells[0], cells[6].toDouble(), health, 0.0001)
        }
    }

    @Test
    fun theDayChangesAtTwoInTheMorning() {
        val newYear = LocalDate.of(2027, 1, 1)
        assertEquals(newYear.minusDays(1), currentDay(LocalDateTime.of(2027, 1, 1, 1, 59)))
        assertEquals(newYear, currentDay(LocalDateTime.of(2027, 1, 1, 2, 0)))
        assertEquals(newYear.atTime(2, 0), nextDayStart(LocalDateTime.of(2027, 1, 1, 1, 30)))
        assertEquals(newYear.plusDays(1).atTime(2, 0), nextDayStart(newYear.atTime(2, 0)))
    }

    @Test
    fun theWeekStartsOnSunday() {
        val saturday = LocalDate.of(2027, 1, 2)
        assertEquals(LocalDate.of(2026, 12, 27), weekStart(saturday))
        assertEquals(LocalDate.of(2027, 1, 3), weekStart(saturday.plusDays(1)))
        val logs = setOf("2026-12-26", "2026-12-27", "2027-01-02", "2027-01-03")
        assertEquals(2, countWeekLogs(logs, saturday))
    }
}
