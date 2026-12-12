package com.example.nama_project

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit

class OnTimeInWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        updateWidgets(context, appWidgetIds)
    }

    companion object {
        const val PREFERENCES = "ontimein_widget"
        const val TASK_TITLE = "task_title"
        const val COURSE = "course"
        const val COUNTDOWN = "countdown"
        const val DEADLINE_MILLIS = "deadline_millis"
        const val ACTIVE_TASK_COUNT = "active_task_count"

        fun updateWidgets(context: Context, appWidgetIds: IntArray) {
            val preferences = context.getSharedPreferences(
                PREFERENCES,
                Context.MODE_PRIVATE,
            )
            val manager = AppWidgetManager.getInstance(context)
            appWidgetIds.forEach { widgetId ->
                val views = RemoteViews(
                    context.packageName,
                    R.layout.ontimein_widget,
                ).apply {
                    setTextViewText(
                        R.id.widget_task_title,
                        preferences.getString(TASK_TITLE, "Buka OnTimeIn")
                            ?: "Buka OnTimeIn",
                    )
                    setTextViewText(
                        R.id.widget_course,
                        preferences.getString(COURSE, "Ringkasan tugas akademik")
                            ?: "Ringkasan tugas akademik",
                    )
                    setTextViewText(
                        R.id.widget_countdown,
                        getCountdown(
                            preferences.getLong(DEADLINE_MILLIS, 0L),
                            preferences.getString(COUNTDOWN, "Belum ada data tugas")
                                ?: "Belum ada data tugas",
                        ),
                    )
                    setTextViewText(
                        R.id.widget_active_count,
                        "${preferences.getInt(ACTIVE_TASK_COUNT, 0)} tugas aktif",
                    )

                    val launchIntent = context.packageManager
                        .getLaunchIntentForPackage(context.packageName)
                    if (launchIntent != null) {
                        val pendingIntent = PendingIntent.getActivity(
                            context,
                            widgetId,
                            launchIntent,
                            PendingIntent.FLAG_UPDATE_CURRENT or
                                PendingIntent.FLAG_IMMUTABLE,
                        )
                        setOnClickPendingIntent(R.id.widget_root, pendingIntent)
                    }
                }
                manager.updateAppWidget(widgetId, views)
            }
        }

        private fun getCountdown(deadlineMillis: Long, fallback: String): String {
            if (deadlineMillis == 0L) return fallback

            val zone = ZoneId.systemDefault()
            val deadlineDate = Instant.ofEpochMilli(deadlineMillis)
                .atZone(zone)
                .toLocalDate()
            val days = ChronoUnit.DAYS.between(LocalDate.now(zone), deadlineDate).toInt()
            return when {
                days < 0 -> "Terlambat ${-days} hari"
                days == 0 -> "Deadline hari ini"
                days == 1 -> "Deadline besok"
                else -> "Deadline $days hari lagi"
            }
        }
    }
}
