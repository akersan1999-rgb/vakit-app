package com.ersanak.huzurvakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import java.util.Calendar

class HuzurVaktiWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        if (action == ACTION_WIDGET_TICK ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_BOOT_COMPLETED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, HuzurVaktiWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                for (id in ids) {
                    updateAppWidget(context, manager, id)
                }
                scheduleNextTick(context)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, widgetId)
        }
        scheduleNextTick(context)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        scheduleNextTick(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelTick(context)
    }

    companion object {
        const val PREFS_NAME = "huzur_vakti_widget_prefs"
        const val ACTION_WIDGET_TICK = "com.ersanak.huzurvakti.ACTION_WIDGET_TICK"
        private const val TICK_REQ_CODE = 4471

        private fun parseMinutes(hhmm: String?): Int? {
            if (hhmm.isNullOrBlank()) return null
            val parts = hhmm.trim().split(":")
            if (parts.size < 2) return null
            val h = parts[0].toIntOrNull() ?: return null
            val m = parts[1].toIntOrNull() ?: return null
            return h * 60 + m
        }

        private fun formatKalan(dakika: Int): String {
            val d = dakika.coerceAtLeast(1)
            val sa = d / 60
            val dk = d % 60
            return if (sa > 0) "$sa sa $dk dk" else "$dk dk"
        }

        fun scheduleNextTick(context: Context) {
            try {
                val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                val tickIntent = Intent(context, HuzurVaktiWidgetProvider::class.java).apply {
                    action = ACTION_WIDGET_TICK
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    TICK_REQ_CODE,
                    tickIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                val now = System.currentTimeMillis()
                // Bir sonraki tam dakika başına (+1 saniye güvenlik payı) kur
                val nextMinute = ((now / 60000L) + 1L) * 60000L + 1000L
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarm.setAndAllowWhileIdle(AlarmManager.RTC, nextMinute, pi)
                } else {
                    alarm.set(AlarmManager.RTC, nextMinute, pi)
                }
            } catch (_: Exception) {}
        }

        fun cancelTick(context: Context) {
            try {
                val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                val tickIntent = Intent(context, HuzurVaktiWidgetProvider::class.java).apply {
                    action = ACTION_WIDGET_TICK
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    TICK_REQ_CODE,
                    tickIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                alarm.cancel(pi)
            } catch (_: Exception) {}
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.huzur_vakti_widget)

            val sehir = prefs.getString("sehir", "Huzur Vakti") ?: "Huzur Vakti"
            val hicri = prefs.getString("hicri", "") ?: ""
            val imsak = prefs.getString("imsak", "--:--") ?: "--:--"
            val gunes = prefs.getString("gunes", "--:--") ?: "--:--"
            val ogle = prefs.getString("ogle", "--:--") ?: "--:--"
            val ikindi = prefs.getString("ikindi", "--:--") ?: "--:--"
            val aksam = prefs.getString("aksam", "--:--") ?: "--:--"
            val yatsi = prefs.getString("yatsi", "--:--") ?: "--:--"

            // Uygulama kapalıyken bile güncel saate göre sıradaki vakit ve kalan süreyi canlı hesapla
            val adlar = arrayOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
            val saatler = arrayOf(imsak, gunes, ogle, ikindi, aksam, yatsi)
            val dakikalar = saatler.map { parseMinutes(it) }

            var siradaki = prefs.getString("siradaki", "Vakitler") ?: "Vakitler"
            var kalan = prefs.getString("kalan", "Dokunun") ?: "Dokunun"
            var siradakiIndex = prefs.getInt("siradaki_index", -1)

            if (dakikalar.all { it != null }) {
                val cal = Calendar.getInstance()
                val simdiDk = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
                var bulunan = -1
                for (i in dakikalar.indices) {
                    if (dakikalar[i]!! > simdiDk) {
                        bulunan = i
                        break
                    }
                }
                if (bulunan >= 0) {
                    siradakiIndex = bulunan
                    siradaki = adlar[bulunan]
                    kalan = formatKalan(dakikalar[bulunan]!! - simdiDk)
                } else {
                    // Yatsı geçti -> ertesi gün İmsak
                    siradakiIndex = 0
                    siradaki = "İmsak"
                    val kalanDk = (24 * 60 - simdiDk) + dakikalar[0]!!
                    kalan = formatKalan(kalanDk)
                }
            }

            views.setTextViewText(R.id.widget_sehir, sehir)
            views.setTextViewText(R.id.widget_hicri, hicri)
            views.setTextViewText(R.id.widget_siradaki, siradaki)
            views.setTextViewText(R.id.widget_kalan, kalan)
            views.setTextViewText(R.id.w_imsak, imsak)
            views.setTextViewText(R.id.w_gunes, gunes)
            views.setTextViewText(R.id.w_ogle, ogle)
            views.setTextViewText(R.id.w_ikindi, ikindi)
            views.setTextViewText(R.id.w_aksam, aksam)
            views.setTextViewText(R.id.w_yatsi, yatsi)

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
