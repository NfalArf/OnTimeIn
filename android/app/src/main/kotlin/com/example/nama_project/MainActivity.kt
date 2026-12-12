package com.example.nama_project

import android.content.Intent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetActionChannel: MethodChannel? = null

    override fun getInitialRoute(): String {
        return if (isHomeWidgetLaunch(intent)) "/home" else "/login"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetActionChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_ACTION_CHANNEL,
        )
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

        private fun isHomeWidgetLaunch(intent: Intent?): Boolean =
            intent?.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION &&
                intent.data?.scheme == "ontimein"
    }
}
