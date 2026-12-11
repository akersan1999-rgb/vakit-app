package com.ersanak.huzurvakti

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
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
            val hicri = prefs.getString("hicri", "") ?: ""
            val siradaki = prefs.getString("siradaki", "Vakitler") ?: "Vakitler"
            val kalan = prefs.getString("kalan", "Dokunun") ?: "Dokunun"
            val siradakiIndex = prefs.getInt("siradaki_index", -1)

            views.setTextViewText(R.id.widget_sehir, sehir)
            views.setTextViewText(R.id.widget_hicri, hicri)
            views.setTextViewText(R.id.widget_siradaki, siradaki)
            views.setTextViewText(R.id.widget_kalan, kalan)
            views.setTextViewText(R.id.w_imsak, prefs.getString("imsak", "--:--"))
            views.setTextViewText(R.id.w_gunes, prefs.getString("gunes", "--:--"))
            views.setTextViewText(R.id.w_ogle, prefs.getString("ogle", "--:--"))
            views.setTextViewText(R.id.w_ikindi, prefs.getString("ikindi", "--:--"))
            views.setTextViewText(R.id.w_aksam, prefs.getString("aksam", "--:--"))
            views.setTextViewText(R.id.w_yatsi, prefs.getString("yatsi", "--:--"))

            val cols = intArrayOf(
                R.id.col_imsak,
                R.id.col_gunes,
                R.id.col_ogle,
                R.id.col_ikindi,
                R.id.col_aksam,
                R.id.col_yatsi
            )
            val lbls = intArrayOf(
                R.id.lbl_imsak,
                R.id.lbl_gunes,
                R.id.lbl_ogle,
                R.id.lbl_ikindi,
                R.id.lbl_aksam,
                R.id.lbl_yatsi
            )
            val vals = intArrayOf(
                R.id.w_imsak,
                R.id.w_gunes,
                R.id.w_ogle,
                R.id.w_ikindi,
                R.id.w_aksam,
                R.id.w_yatsi
            )

            for (i in cols.indices) {
                val aktif = i == siradakiIndex
                views.setInt(
                    cols[i],
                    "setBackgroundResource",
                    if (aktif) R.drawable.widget_pill_active else R.drawable.widget_pill_normal
                )
                views.setTextColor(
                    lbls[i],
                    if (aktif) Color.parseColor("#FFE082") else Color.parseColor("#CBE0D8")
                )
                views.setTextColor(
                    vals[i],
                    if (aktif) Color.parseColor("#FFF8DC") else Color.parseColor("#FFFFFF")
                )
            }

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
