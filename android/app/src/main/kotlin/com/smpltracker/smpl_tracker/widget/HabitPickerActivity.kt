package com.smpltracker.smpl_tracker.widget

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.Toast
import com.smpltracker.smpl_tracker.R

/** Asks which habit a new "One habit" widget shows */
class HabitPickerActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Without a choice, Android removes the new widget again
        setResult(RESULT_CANCELED)

        val widgetId = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        )
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return finish()

        HabitStore.load().addOnCompleteListener(this) { task ->
            val states = if (task.isSuccessful) task.result else null
            if (states.isNullOrEmpty()) {
                val text = if (states == null) R.string.widget_signed_out else R.string.widget_no_habits
                Toast.makeText(this, text, Toast.LENGTH_LONG).show()
                finish()
            } else {
                showPicker(widgetId, states.map { it.habit })
            }
        }
    }

    private fun showPicker(widgetId: Int, habits: List<Habit>) {
        AlertDialog.Builder(this)
            .setTitle(R.string.widget_choose)
            .setItems(habits.map { it.name }.toTypedArray()) { _, index ->
                HabitWidgets.saveHabitId(this, widgetId, habits[index].id)
                HabitWidgets.updateAll(applicationContext)
                setResult(
                    RESULT_OK,
                    Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId),
                )
            }
            .setOnDismissListener { finish() }
            .show()
    }
}
