package com.smpltracker.smpl_tracker.widget

import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import com.google.firebase.Timestamp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.DocumentReference
import com.google.firebase.firestore.DocumentSnapshot
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.Source
import java.time.LocalDate
import java.time.ZoneId

/** One habit and its logs, as the widgets show it */
class HabitState(val habit: Habit, val loggedDates: Set<String>, val today: LocalDate) {
    val isLoggedToday = isLogged(today)
    val health = if (habit.isPaused) 100.0 else calculateHealth(habit, loggedDates, today)
    val weekLogs = countWeekLogs(loggedDates, today)

    fun isLogged(day: LocalDate) = day.toString() in loggedDates
}

/**
 * Reads and writes the Firestore copy on the phone. The Flutter app uses the
 * same copy, so both always agree, also without a connection.
 */
object HabitStore {
    private fun userDoc(): DocumentReference? =
        FirebaseAuth.getInstance().currentUser?.let {
            FirebaseFirestore.getInstance().collection("users").document(it.uid)
        }

    /** Load all habits in display order. The result is null when nobody is signed in. */
    fun load(): Task<List<HabitState>?> {
        val user = userDoc() ?: return Tasks.forResult(null)
        val habits = user.collection("habits").orderBy("sort_order").get(Source.CACHE)
        val logs = user.collection("logs").get(Source.CACHE)

        return Tasks.whenAll(habits, logs).continueWith { all ->
            all.result // Throws if a read failed
            val today = currentDay()
            val datesByHabit = logs.result.documents.groupBy(
                { it.getString("habit_id") },
                { it.getString("logged_date").orEmpty() },
            )
            habits.result.documents.map {
                HabitState(parseHabit(it), datesByHabit[it.id].orEmpty().toSet(), today)
            }
        }
    }

    /**
     * Save or remove the log of one day. Firestore works in order, so a load
     * after this call sees the write. The server gets it when there is a connection.
     */
    fun setLogged(habitId: String, day: LocalDate, logged: Boolean) {
        val doc = userDoc()?.collection("logs")?.document("${habitId}_$day") ?: return
        if (logged) {
            doc.set(
                mapOf(
                    "habit_id" to habitId,
                    "logged_date" to day.toString(),
                    "created_at" to FieldValue.serverTimestamp(),
                ),
            )
        } else {
            doc.delete()
        }
    }

    private fun parseHabit(doc: DocumentSnapshot): Habit {
        val start = doc.getTimestamp("health_reset_at") ?: doc.getTimestamp("created_at")
        return Habit(
            id = doc.id,
            name = doc.getString("name").orEmpty(),
            isDaily = doc.getString("frequency_type") != "weekly",
            frequencyCount = doc.getLong("frequency_count")?.toInt() ?: 1,
            healthStart = currentDay(
                (start ?: Timestamp.now()).toDate().toInstant()
                    .atZone(ZoneId.systemDefault()).toLocalDateTime(),
            ),
            isPaused = doc.getBoolean("is_paused") ?: false,
        )
    }
}
