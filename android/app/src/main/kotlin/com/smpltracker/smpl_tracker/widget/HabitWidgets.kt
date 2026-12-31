package com.smpltracker.smpl_tracker.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import java.time.LocalDate
import java.time.ZoneId

/** The "All habits" widget */
class HabitListWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        finishAfter(HabitWidgets.updateAll(context))
}

/** The "One habit" widget. Each copy of it remembers its own habit */
class HabitWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        finishAfter(HabitWidgets.updateAll(context))

    override fun onDeleted(context: Context, ids: IntArray) =
        ids.forEach { HabitWidgets.forgetHabit(context, it) }
}

/** Handles a tap on a check, the change of day at 2am, and a new time zone */
class WidgetReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val habitId = intent.getStringExtra(EXTRA_HABIT_ID)
        if (intent.action != ACTION_TOGGLE || habitId == null) {
            finishAfter(HabitWidgets.updateAll(context))
            return
        }
        val day = intent.getStringExtra(EXTRA_DAY)?.let(LocalDate::parse)
        finishAfter(HabitWidgets.toggle(context, habitId, day))
    }

    companion object {
        const val ACTION_TOGGLE = "com.smpltracker.smpl_tracker.TOGGLE"
        const val ACTION_NEW_DAY = "com.smpltracker.smpl_tracker.NEW_DAY"
        const val EXTRA_HABIT_ID = "habit_id"
        const val EXTRA_DAY = "day"
    }
}

/** Keep the process alive until the task is done */
private fun BroadcastReceiver.finishAfter(task: Task<*>) {
    val pending = goAsync()
    task.addOnCompleteListener {
        it.exception?.let { e -> Log.e("HabitWidgets", "Widget update failed", e) }
        pending.finish()
    }
}

object HabitWidgets {
    /** Draw every widget again from the data on the phone */
    fun updateAll(context: Context): Task<*> {
        val manager = AppWidgetManager.getInstance(context)
        val listIds = manager.getAppWidgetIds(ComponentName(context, HabitListWidget::class.java))
        val habitIds = manager.getAppWidgetIds(ComponentName(context, HabitWidget::class.java))
        if (listIds.isEmpty() && habitIds.isEmpty()) return Tasks.forResult(null)

        scheduleNewDay(context)
        return HabitStore.load().onSuccessTask { states ->
            val views = WidgetViews(context)
            if (listIds.isNotEmpty()) {
                manager.updateAppWidget(listIds, views.list(states))
            }
            for (id in habitIds) {
                val state = states?.find { it.habit.id == getHabitId(context, id) }
                manager.updateAppWidget(id, views.habit(id, state, isSignedIn = states != null))
            }
            Tasks.forResult(null)
        }
    }

    /**
     * Change the log of one day, or of today when [day] is null. This uses the
     * saved state, not the state on the screen, because a widget can be old.
     */
    fun toggle(context: Context, habitId: String, day: LocalDate?): Task<*> =
        HabitStore.load().onSuccessTask { states ->
            val state = states?.find { it.habit.id == habitId }
            if (state != null && !state.habit.isPaused) {
                val target = day ?: state.today
                HabitStore.setLogged(habitId, target, !state.isLogged(target))
            }
            updateAll(context)
        }

    private fun preferences(context: Context) =
        context.getSharedPreferences("habit_widgets", Context.MODE_PRIVATE)

    private fun getHabitId(context: Context, widgetId: Int): String? =
        preferences(context).getString(widgetId.toString(), null)

    fun saveHabitId(context: Context, widgetId: Int, habitId: String) =
        preferences(context).edit().putString(widgetId.toString(), habitId).apply()

    fun forgetHabit(context: Context, widgetId: Int) =
        preferences(context).edit().remove(widgetId.toString()).apply()

    /** Update soon after 2am. The time does not have to be exact */
    private fun scheduleNewDay(context: Context) {
        val time = nextDayStart().atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val intent = Intent(context, WidgetReceiver::class.java)
            .setAction(WidgetReceiver.ACTION_NEW_DAY)
        val pending =
            PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        context.getSystemService(AlarmManager::class.java).set(AlarmManager.RTC, time, pending)
    }

    /** The tap action for one habit and day. A null [day] is always the current day */
    fun toggleIntent(context: Context, habitId: String, day: LocalDate?): PendingIntent {
        val intent = toggleFillIn(habitId, day)
            .setClass(context, WidgetReceiver::class.java)
            .setAction(WidgetReceiver.ACTION_TOGGLE)
            // Android compares the data, not the extras, to tell intents apart
            .setData(Uri.parse("smpl://toggle/$habitId/${day ?: "today"}"))
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
    }

    /** The part of the tap action that is different for each row of a list */
    fun toggleFillIn(habitId: String, day: LocalDate? = null): Intent = Intent()
        .putExtra(WidgetReceiver.EXTRA_HABIT_ID, habitId)
        .putExtra(WidgetReceiver.EXTRA_DAY, day?.toString())
}
