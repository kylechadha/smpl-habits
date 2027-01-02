package com.smpltracker.smpl_tracker.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Paint
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.smpltracker.smpl_tracker.MainActivity
import com.smpltracker.smpl_tracker.R
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.Locale
import kotlin.math.max

/** The smallest height of a check and a name of two lines, in dp */
private const val COLUMN_ITEM_HEIGHT = 64f

/** The space for a name in the narrowest column of a phone, in dp */
private const val COLUMN_TEXT_WIDTH = 58f

/**
 * Builds the widget layouts. Each widget sends one layout for each size. The
 * launcher shows the one that is closest to the real size and still fits.
 */
class WidgetViews(private val context: Context) {

    /** The "All habits" widget: a strip of rings, a column of checks, or a list */
    fun list(states: List<HabitState>?): RemoteViews {
        if (states == null) return message(R.string.widget_signed_out, openApp())
        if (states.isEmpty()) return message(R.string.widget_no_habits, openApp())

        val active = states.filter { !it.habit.isPaused }
        val columnHeight = max(200f, active.size * COLUMN_ITEM_HEIGHT + 12)
        val roomyHeight = max(260f, active.size * 80f + 12)

        // The launcher picks the closest size. So the lists are also here as
        // tall sizes, or a tall widget of two columns is closer to one column.
        // Android accepts at most 16 sizes, and this is 16 with the strips
        val smallList = listLayout(states, isSmall = true)
        val fullList = listLayout(states, isSmall = false)
        val sizes = mutableMapOf(
            SizeF(40f, 50f) to columnScroll(active),
            SizeF(40f, columnHeight) to column(active, isRoomy = false),
            SizeF(40f, roomyHeight) to column(active, isRoomy = true),
            SizeF(110f, 140f) to smallList,
            SizeF(110f, columnHeight) to smallList,
            SizeF(110f, roomyHeight) to smallList,
            SizeF(200f, 140f) to fullList,
            SizeF(270f, 140f) to fullList,
            SizeF(340f, 140f) to fullList,
            SizeF(200f, columnHeight) to fullList,
            SizeF(200f, roomyHeight) to fullList,
        )
        val rings = active.map(::drawRing)
        for (count in 2..6) {
            sizes[SizeF(count * 58f - 6, 50f)] = strip(states, rings, count)
        }
        return RemoteViews(sizes)
    }

    /** The "One habit" widget: a ring, then more detail as it grows */
    fun habit(widgetId: Int, state: HabitState?, isSignedIn: Boolean): RemoteViews {
        if (!isSignedIn) return message(R.string.widget_signed_out, openApp())
        if (state == null) return message(R.string.widget_habit_gone, pickHabit(widgetId))

        val ring = drawRing(state)
        fun views(layout: Int) = RemoteViews(context.packageName, layout).apply {
            setImageViewBitmap(R.id.ring, ring)
            setContentDescription(R.id.ring, describe(state))
            setTextViewText(R.id.name, state.habit.name)
            setTextViewText(R.id.detail, detail(state))
            setOnClickPendingIntent(android.R.id.background, openApp())
            setOnClickPendingIntent(R.id.ring, toggleOrOpen(state))
        }

        // The launcher changes the old views and does not start again. So each
        // layout must set every visibility, and must remove old child views
        val small = views(R.layout.widget_habit_small).apply {
            setViewVisibility(R.id.detail, View.GONE)
        }
        val square = views(R.layout.widget_habit_small).apply {
            setViewVisibility(R.id.detail, View.VISIBLE)
        }
        val wide = views(R.layout.widget_habit_wide).apply {
            setViewVisibility(R.id.days, View.GONE)
        }
        val week = views(R.layout.widget_habit_wide).apply {
            setViewVisibility(R.id.days, if (state.habit.isPaused) View.GONE else View.VISIBLE)
            removeAllViews(R.id.days)
            for (daysAgo in 6L downTo 0L) {
                addView(R.id.days, day(state, state.today.minusDays(daysAgo)))
            }
        }
        return RemoteViews(
            mapOf(
                SizeF(50f, 50f) to small,
                SizeF(110f, 130f) to square,
                SizeF(160f, 50f) to wide,
                SizeF(220f, 136f) to week,
            ),
        )
    }

    private fun listLayout(states: List<HabitState>, isSmall: Boolean): RemoteViews {
        val active = states.filter { !it.habit.isPaused }
        val left = active.count { !it.isLoggedToday }
        val date = DateTimeFormatter.ofPattern(if (isSmall) "EEE" else "EEEE, MMM d", Locale.US)

        val items = RemoteViews.RemoteCollectionItems.Builder().setHasStableIds(true)
        active.forEachIndexed { i, state -> items.addItem(i.toLong(), row(state, isSmall)) }

        return RemoteViews(context.packageName, R.layout.widget_list).apply {
            setTextViewText(R.id.title, date.format(states.first().today))
            setTextViewText(
                R.id.summary,
                if (left == 0) context.getString(R.string.widget_all_done)
                else context.getString(R.string.widget_left, left),
            )
            setRemoteAdapter(R.id.list, items.build())
            setPendingIntentTemplate(R.id.list, rowTemplate())
            setOnClickPendingIntent(android.R.id.background, openApp())
        }
    }

    private fun row(state: HabitState, isSmall: Boolean): RemoteViews {
        val layout = if (isSmall) R.layout.widget_row_small else R.layout.widget_row
        return RemoteViews(context.packageName, layout).apply {
            setTextViewText(R.id.name, state.habit.name)
            setImageViewResource(R.id.check, checkIcon(state))
            setContentDescription(R.id.check, describe(state))
            setOnClickFillInIntent(R.id.row, HabitWidgets.toggleFillIn(state.habit.id))
            if (!isSmall) {
                setTextViewText(R.id.detail, rowDetail(state))
                setProgressBar(R.id.bar, 100, Math.round(state.health).toInt(), false)
                setColorStateList(
                    R.id.bar,
                    "setProgressTintList",
                    ColorStateList.valueOf(healthColor(state.health)),
                )
            }
        }
    }

    /** One column of checks that fills the height. With more room, they are larger */
    private fun column(active: List<HabitState>, isRoomy: Boolean): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_column).apply {
            setOnClickPendingIntent(android.R.id.background, openApp())
            removeAllViews(android.R.id.background)
            val textSize = columnTextSize(active, if (isRoomy) 14f else 11f)
            for (state in active) {
                val item = columnItem(state, textSize).apply {
                    if (isRoomy) {
                        setViewLayoutWidth(R.id.check, 42f, TypedValue.COMPLEX_UNIT_DIP)
                        setViewLayoutHeight(R.id.check, 42f, TypedValue.COMPLEX_UNIT_DIP)
                    }
                    setOnClickPendingIntent(R.id.item, toggleOrOpen(state))
                }
                addView(android.R.id.background, item)
            }
        }

    /** One column of checks that scrolls, for a height that is too small for all */
    private fun columnScroll(active: List<HabitState>): RemoteViews {
        val items = RemoteViews.RemoteCollectionItems.Builder().setHasStableIds(true)
        val textSize = columnTextSize(active, 11f)
        active.forEachIndexed { i, state ->
            val item = columnItem(state, textSize).apply {
                // The layout height is 0, which only works in the full column
                setViewLayoutHeight(R.id.item, COLUMN_ITEM_HEIGHT, TypedValue.COMPLEX_UNIT_DIP)
                setOnClickFillInIntent(R.id.item, HabitWidgets.toggleFillIn(state.habit.id))
            }
            items.addItem(i.toLong(), item)
        }
        return RemoteViews(context.packageName, R.layout.widget_column_scroll).apply {
            setRemoteAdapter(R.id.list, items.build())
            setPendingIntentTemplate(R.id.list, rowTemplate())
            setOnClickPendingIntent(android.R.id.background, openApp())
        }
    }

    /**
     * The largest text size, in dp, at which every word fits in one line. It
     * starts from the font size that the user chose, up to [largest].
     */
    private fun columnTextSize(active: List<HabitState>, largest: Float): Float {
        val paint = Paint().apply { textSize = 100f }
        val longest = active.flatMap { it.habit.name.split(" ") }
            .maxOfOrNull { paint.measureText(it) / 100 } ?: 1f
        val chosen = 11f * context.resources.configuration.fontScale
        return minOf(chosen, largest, COLUMN_TEXT_WIDTH / longest).coerceAtLeast(8f)
    }

    private fun columnItem(state: HabitState, textSize: Float): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_column_item).apply {
            setTextViewText(R.id.name, state.habit.name)
            setTextViewTextSize(R.id.name, TypedValue.COMPLEX_UNIT_DIP, textSize)
            setImageViewResource(R.id.check, checkIcon(state))
            setContentDescription(R.id.check, describe(state))
        }

    private fun checkIcon(state: HabitState): Int =
        if (state.isLoggedToday) R.drawable.widget_check_on else R.drawable.widget_check_off

    private fun strip(
        states: List<HabitState>,
        rings: List<Bitmap>,
        count: Int,
    ): RemoteViews {
        val active = states.filter { !it.habit.isPaused }
        return RemoteViews(context.packageName, R.layout.widget_strip).apply {
            setOnClickPendingIntent(android.R.id.background, openApp())
            removeAllViews(android.R.id.background)
            active.zip(rings).take(count).forEach { (state, ring) ->
                val item = RemoteViews(context.packageName, R.layout.widget_ring).apply {
                    setImageViewBitmap(R.id.ring, ring)
                    setContentDescription(R.id.ring, describe(state))
                    setTextViewText(R.id.name, state.habit.name)
                    setOnClickPendingIntent(R.id.item, toggleOrOpen(state))
                }
                addView(android.R.id.background, item)
            }
        }
    }

    private fun day(state: HabitState, day: LocalDate): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_day).apply {
            val isLogged = state.isLogged(day)
            val name = day.dayOfWeek.getDisplayName(TextStyle.FULL, Locale.US)
            setTextViewText(R.id.name, name.take(1))
            setImageViewResource(
                R.id.check,
                when {
                    isLogged -> R.drawable.widget_day_on
                    day == state.today -> R.drawable.widget_day_today
                    else -> R.drawable.widget_day_off
                },
            )
            setContentDescription(
                R.id.check,
                context.getString(if (isLogged) R.string.widget_logged else R.string.widget_log, name),
            )
            setOnClickPendingIntent(
                R.id.item,
                HabitWidgets.toggleIntent(context, state.habit.id, day),
            )
        }

    private fun message(text: Int, onClick: PendingIntent): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_message).apply {
            setTextViewText(android.R.id.background, context.getString(text))
            setOnClickPendingIntent(android.R.id.background, onClick)
        }

    private fun describe(state: HabitState): String = context.getString(
        if (state.isLoggedToday) R.string.widget_logged else R.string.widget_log,
        state.habit.name,
    )

    private fun detail(state: HabitState): String = when {
        state.habit.isPaused -> context.getString(R.string.widget_paused)
        state.habit.isDaily -> "${Math.round(state.health)}% health"
        else -> "${state.weekLogs} of ${state.habit.frequencyCount} this week"
    }

    private fun rowDetail(state: HabitState): String {
        val health = "${Math.round(state.health)}%"
        if (state.habit.isDaily) return health
        return "${state.weekLogs}/${state.habit.frequencyCount}  ·  $health"
    }

    private fun toggleOrOpen(state: HabitState): PendingIntent =
        if (state.habit.isPaused) openApp()
        else HabitWidgets.toggleIntent(context, state.habit.id, day = null)

    /** A list needs one shared intent. Android adds the habit of the row to it */
    private fun rowTemplate(): PendingIntent {
        val intent = Intent(context, WidgetReceiver::class.java)
            .setAction(WidgetReceiver.ACTION_TOGGLE)
        return PendingIntent.getBroadcast(context, 1, intent, PendingIntent.FLAG_MUTABLE)
    }

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE,
    )

    private fun pickHabit(widgetId: Int): PendingIntent = PendingIntent.getActivity(
        context,
        widgetId,
        Intent(context, HabitPickerActivity::class.java)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE,
    )
}
