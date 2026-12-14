package com.example.nama_project

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetActionChannel: MethodChannel? = null

    override fun getInitialRoute(): String {
        return if (isHomeWidgetLaunch(intent)) "/home" else "/"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetActionChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_ACTION_CHANNEL,
        )
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL,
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

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION) {
            widgetActionChannel?.invokeMethod("launch", intent.dataString)
        }
    }

    companion object {
        private const val WIDGET_ACTION_CHANNEL =
            "com.example.nama_project/widget_actions"
        private const val HOME_WIDGET_CHANNEL = "ontimein/home_widget"

        private fun isHomeWidgetLaunch(intent: Intent?): Boolean =
            intent?.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION &&
                intent.data?.scheme == "ontimein"
    }
}
