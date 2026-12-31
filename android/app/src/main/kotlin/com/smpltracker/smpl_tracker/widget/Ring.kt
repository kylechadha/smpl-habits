package com.smpltracker.smpl_tracker.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface

private const val RING_SIZE = 192
private const val STROKE = 17f

/** Works on light and dark backgrounds, because a bitmap cannot follow the theme */
private val TRACK_COLOR = Color.argb(56, 128, 132, 152)

/** The health colors of the app. Same limits as healthColors in lib/theme.dart */
fun healthColor(health: Double): Int = Color.parseColor(
    when {
        health >= 100 -> "#3B82F6"
        health >= 70 -> "#10B981"
        health >= 40 -> "#F59E0B"
        else -> "#EF4444"
    },
)

/**
 * Draw the health of a habit as a ring. The center shows a check mark when
 * today is logged, and the health number when it is not.
 */
fun drawRing(state: HabitState): Bitmap {
    val bitmap = Bitmap.createBitmap(RING_SIZE, RING_SIZE, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val center = RING_SIZE / 2f
    val inset = STROKE / 2 + 1
    val color = healthColor(state.health)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    paint.color = TRACK_COLOR
    canvas.drawCircle(center, center, center - inset, paint)
    if (state.habit.isPaused) {
        canvas.drawLine(center - 14, center - 24, center - 14, center + 24, paint)
        canvas.drawLine(center + 14, center - 24, center + 14, center + 24, paint)
        return bitmap
    }

    paint.color = color
    val sweep = (state.health * 3.6).toFloat()
    val end = RING_SIZE - inset
    if (sweep > 0) canvas.drawArc(inset, inset, end, end, -90f, sweep, false, paint)

    if (state.isLoggedToday) {
        paint.style = Paint.Style.FILL
        paint.color = Color.parseColor("#10B981")
        canvas.drawCircle(center, center, center - STROKE - 11, paint)
        paint.style = Paint.Style.STROKE
        paint.color = Color.WHITE
        paint.strokeWidth = 13f
        val check = Path().apply {
            moveTo(center - 28, center + 2)
            lineTo(center - 8, center + 22)
            lineTo(center + 30, center - 20)
        }
        canvas.drawPath(check, paint)
    } else {
        paint.style = Paint.Style.FILL
        paint.textAlign = Paint.Align.CENTER
        paint.textSize = 62f
        paint.typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
        val baseline = center - (paint.ascent() + paint.descent()) / 2
        canvas.drawText(Math.round(state.health).toString(), center, baseline, paint)
    }
    return bitmap
}
