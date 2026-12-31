package com.smpltracker.smpl_tracker

import com.smpltracker.smpl_tracker.widget.HabitWidgets
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    /** The home screen is visible again, so the widgets must show the new logs */
    override fun onStop() {
        super.onStop()
        HabitWidgets.updateAll(applicationContext)
    }
}
