package com.ersanak.huzurvakti

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class HuzurVaktiWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "huzur_vakti_widget_prefs"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.huzur_vakti_widget)

            val sehir = prefs.getString("sehir", "Huzur Vakti") ?: "Huzur Vakti"
            val siradaki = prefs.getString("siradaki", "Vakitler") ?: "Vakitler"
            val kalan = prefs.getString("kalan", "Vakitleri görmek için dokunun")
                ?: "Vakitleri görmek için dokunun"

            views.setTextViewText(R.id.widget_sehir, sehir)
            views.setTextViewText(R.id.widget_siradaki, siradaki)
            views.setTextViewText(R.id.widget_kalan, kalan)
            views.setTextViewText(R.id.w_imsak, prefs.getString("imsak", "--:--"))
            views.setTextViewText(R.id.w_gunes, prefs.getString("gunes", "--:--"))
            views.setTextViewText(R.id.w_ogle, prefs.getString("ogle", "--:--"))
            views.setTextViewText(R.id.w_ikindi, prefs.getString("ikindi", "--:--"))
            views.setTextViewText(R.id.w_aksam, prefs.getString("aksam", "--:--"))
            views.setTextViewText(R.id.w_yatsi, prefs.getString("yatsi", "--:--"))

            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
