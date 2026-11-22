package com.example.nama_project

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.concurrent.TimeUnit

class TaskSummaryWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val pendingCount = widgetData.getInt("pending_count", 0)
        val completedCount = widgetData.getInt("completed_count", 0)
        val closestTitle = widgetData.getString("closest_title", "").orEmpty()
        val closestCourse = widgetData.getString("closest_course", "").orEmpty()
        val deadline = widgetData.getLong("closest_deadline", 0L)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.task_summary_widget).apply {
                setTextViewText(
                    R.id.widget_summary,
                    "$pendingCount tugas belum selesai • $completedCount selesai",
                )
                setTextViewText(
                    R.id.widget_task_title,
                    closestTitle.ifEmpty { "Tidak ada deadline aktif" },
                )
                setTextViewText(R.id.widget_course, closestCourse)
                setTextViewText(
                    R.id.widget_countdown,
                    if (deadline == 0L) "Semua tugas telah selesai"
                    else countdownFor(deadline),
                )
                setOnClickPendingIntent(
                    R.id.widget_container,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun countdownFor(deadlineMillis: Long): String {
        val remainingMillis = deadlineMillis - System.currentTimeMillis()
        if (remainingMillis < 0) {
            val overdueDays = TimeUnit.MILLISECONDS.toDays(-remainingMillis)
            return if (overdueDays == 0L) "Deadline terlewat" else "Terlambat $overdueDays hari"
        }

        val totalMinutes = TimeUnit.MILLISECONDS.toMinutes(remainingMillis)
        val days = totalMinutes / (24 * 60)
        val hours = (totalMinutes % (24 * 60)) / 60
        val minutes = totalMinutes % 60
        return when {
            days > 0 -> "$days hari $hours jam lagi"
            hours > 0 -> "$hours jam $minutes menit lagi"
            else -> "$minutes menit lagi"
        }
    }
}
