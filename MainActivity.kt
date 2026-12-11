package com.ersanak.huzurvakti

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.ersanak.huzurvakti/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val prefs = getSharedPreferences(
                        HuzurVaktiWidgetProvider.PREFS_NAME,
                        Context.MODE_PRIVATE
                    )
                    prefs.edit().apply {
                        putString("sehir", call.argument<String>("sehir") ?: "Huzur Vakti")
                        putString("siradaki", call.argument<String>("siradaki") ?: "Vakitler")
                        putString("kalan", call.argument<String>("kalan") ?: "")
                        putString("imsak", call.argument<String>("imsak") ?: "--:--")
                        putString("gunes", call.argument<String>("gunes") ?: "--:--")
                        putString("ogle", call.argument<String>("ogle") ?: "--:--")
                        putString("ikindi", call.argument<String>("ikindi") ?: "--:--")
                        putString("aksam", call.argument<String>("aksam") ?: "--:--")
                        putString("yatsi", call.argument<String>("yatsi") ?: "--:--")
                        apply()
                    }

                    val manager = AppWidgetManager.getInstance(this)
                    val ids = manager.getAppWidgetIds(
                        ComponentName(this, HuzurVaktiWidgetProvider::class.java)
                    )
                    for (id in ids) {
                        HuzurVaktiWidgetProvider.updateAppWidget(this, manager, id)
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
