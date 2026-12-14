package com.example.nama_project

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "ontimein/home_widget",
        ).setMethodCallHandler { call, result ->
            if (call.method == "clearSummary") {
                getSharedPreferences(
                    OnTimeInWidgetProvider.PREFERENCES,
                    Context.MODE_PRIVATE,
                ).edit()
                    .clear()
                    .apply()

                val manager = AppWidgetManager.getInstance(this)
                val provider = ComponentName(this, OnTimeInWidgetProvider::class.java)
                OnTimeInWidgetProvider.updateWidgets(
                    this,
                    manager.getAppWidgetIds(provider),
                )
                result.success(null)
                return@setMethodCallHandler
            }

            if (call.method != "updateSummary") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val values = call.arguments as? Map<*, *>
            if (values == null) {
                result.error("invalid_arguments", "Ringkasan widget tidak valid.", null)
                return@setMethodCallHandler
            }

            getSharedPreferences(
                OnTimeInWidgetProvider.PREFERENCES,
                Context.MODE_PRIVATE,
            ).edit()
                .putString(
                    OnTimeInWidgetProvider.TASK_TITLE,
                    values["taskTitle"] as? String ?: "OnTimeIn",
                )
                .putString(
                    OnTimeInWidgetProvider.COURSE,
                    values["course"] as? String ?: "",
                )
                .putString(
                    OnTimeInWidgetProvider.COUNTDOWN,
                    values["countdown"] as? String ?: "",
                )
                .putLong(
                    OnTimeInWidgetProvider.DEADLINE_MILLIS,
                    values["deadlineMillis"] as? Long ?: 0L,
                )
                .putInt(
                    OnTimeInWidgetProvider.ACTIVE_TASK_COUNT,
                    values["activeTaskCount"] as? Int ?: 0,
                )
                .apply()

            val manager = AppWidgetManager.getInstance(this)
            val provider = ComponentName(this, OnTimeInWidgetProvider::class.java)
            OnTimeInWidgetProvider.updateWidgets(
                this,
                manager.getAppWidgetIds(provider),
            )
            result.success(null)
        }
    }
}
