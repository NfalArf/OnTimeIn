package com.example.nama_project

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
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
        val tasks = (1..3).mapNotNull { index ->
            val id = widgetData.getInt("task_${index}_id", 0)
            if (id == 0) return@mapNotNull null

            WidgetTask(
                id = id,
                title = widgetData.getString("task_${index}_title", "").orEmpty(),
                course = widgetData.getString("task_${index}_course", "").orEmpty(),
                deadline = widgetData.getLong("task_${index}_deadline", 0L),
            )
        }

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.task_summary_widget).apply {
                setTextViewText(
                    R.id.widget_summary,
                    "$pendingCount tugas belum selesai • $completedCount selesai",
                )
                setOnClickPendingIntent(
                    R.id.widget_container,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
                bindTaskRow(context, this, tasks.getOrNull(0), 1)
                bindTaskRow(context, this, tasks.getOrNull(1), 2)
                bindTaskRow(context, this, tasks.getOrNull(2), 3)
                setOnClickPendingIntent(
                    R.id.widget_add_task,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("ontimein://add-task"),
                    ),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun bindTaskRow(
        context: Context,
        views: RemoteViews,
        task: WidgetTask?,
        index: Int,
    ) {
        val rowId = when (index) {
            1 -> R.id.widget_task_row_1
            2 -> R.id.widget_task_row_2
            else -> R.id.widget_task_row_3
        }
        val titleId = when (index) {
            1 -> R.id.widget_task_title_1
            2 -> R.id.widget_task_title_2
            else -> R.id.widget_task_title_3
        }
        val courseId = when (index) {
            1 -> R.id.widget_course_1
            2 -> R.id.widget_course_2
            else -> R.id.widget_course_3
        }
        val countdownId = when (index) {
            1 -> R.id.widget_countdown_1
            2 -> R.id.widget_countdown_2
            else -> R.id.widget_countdown_3
        }
        val detailId = when (index) {
            1 -> R.id.widget_detail_1
            2 -> R.id.widget_detail_2
            else -> R.id.widget_detail_3
        }

        if (task == null) {
            if (index == 1) {
                views.setTextViewText(titleId, "Belum ada tugas aktif")
                views.setTextViewText(courseId, "")
                views.setTextViewText(countdownId, "Semua tugas telah selesai")
                views.setViewVisibility(rowId, View.VISIBLE)
            } else {
                views.setViewVisibility(rowId, View.GONE)
            }
            views.setViewVisibility(detailId, View.GONE)
            return
        }

        views.setViewVisibility(rowId, View.VISIBLE)
        views.setViewVisibility(detailId, View.VISIBLE)
        views.setTextViewText(titleId, task.title)
        views.setTextViewText(courseId, task.course)
        views.setTextViewText(
            countdownId,
            "◷ ${if (task.deadline == 0L) "Deadline tidak tersedia" else countdownFor(task.deadline)}",
        )
        views.setOnClickPendingIntent(
            detailId,
            HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("ontimein://detail?id=${task.id}"),
            ),
        )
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

    private data class WidgetTask(
        val id: Int,
        val title: String,
        val course: String,
        val deadline: Long,
    )
}
