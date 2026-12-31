package com.ersanak.huzurvakti

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import android.view.WindowManager
import androidx.wear.remote.interactions.RemoteActivityHelper
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "com.ersanak.huzurvakti/widget"
    private val wearChannelName = "com.ersanak.huzurvakti/wear"
    private val wearExecutor = Executors.newSingleThreadExecutor()

    private var soundPool: SoundPool? = null
    private var tikSoundId: Int = 0
    private var tikLoaded: Boolean = false
    private var tts: TextToSpeech? = null
    private var ttsReady: Boolean = false

    private fun initSoundPool() {
        if (soundPool != null) return
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(attrs)
            .build().apply {
                setOnLoadCompleteListener { _, sampleId, status ->
                    if (status == 0 && sampleId == tikSoundId) {
                        tikLoaded = true
                    }
                }
                tikSoundId = load(this@MainActivity, R.raw.tesbih_tik, 1)
            }
    }

    private fun initTts(onReady: (() -> Unit)? = null) {
        if (tts != null) {
            if (ttsReady) onReady?.invoke()
            return
        }
        tts = TextToSpeech(this) { status ->
            if (status == TextToSpeech.SUCCESS) {
                val res = tts?.setLanguage(Locale("ar", "SA"))
                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                    tts?.setLanguage(Locale("ar"))
                }
                try {
                    val voices = tts?.voices
                    if (voices != null) {
                        val arVoices = voices.filter { v ->
                            v.locale?.language?.lowercase() == "ar" && !v.isNetworkConnectionRequired
                        }
                        val erkekSes = arVoices.firstOrNull { v ->
                            val n = v.name.lowercase()
                            (n.contains("male") || n.contains("-ard") || n.contains("-are") ||
                                n.contains("-arm") || n.contains("hamed") || n.contains("tarik") ||
                                n.contains("maged") || n.contains("naayf")) && !n.contains("female")
                        }
                        if (erkekSes != null) {
                            tts?.voice = erkekSes
                        }
                    }
                } catch (_: Exception) {}
                tts?.setPitch(0.96f)
                tts?.setSpeechRate(0.92f)
                ttsReady = true
                onReady?.invoke()
            }
        }
    }

    private fun triggerVibration(strong: Boolean) {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator == null || !vibrator.hasVibrator()) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (strong) {
                vibrator.vibrate(
                    VibrationEffect.createWaveform(longArrayOf(0, 55, 45, 95), -1)
                )
            } else {
                vibrator.vibrate(
                    VibrationEffect.createOneShot(28, 210)
                )
            }
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(if (strong) 120L else 28L)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()
        initTts()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        val prefs = getSharedPreferences(
                            HuzurVaktiWidgetProvider.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        prefs.edit().apply {
                            putString("sehir", call.argument<String>("sehir") ?: "Huzur Vakti")
                            putString("hicri", call.argument<String>("hicri") ?: "")
                            putString("siradaki", call.argument<String>("siradaki") ?: "Vakitler")
                            putString("kalan", call.argument<String>("kalan") ?: "")
                            putInt("siradaki_index", call.argument<Int>("siradaki_index") ?: -1)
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
                        if (ids.isNotEmpty()) {
                            HuzurVaktiWidgetProvider.scheduleNextTick(this)
                        }
                        result.success(true)
                    }

                    "playTasbihFeedback" -> {
                        val sound = call.argument<Boolean>("sound") ?: true
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        val strong = call.argument<Boolean>("strong") ?: false

                        if (sound) {
                            initSoundPool()
                            if (tikLoaded && tikSoundId != 0) {
                                soundPool?.play(tikSoundId, 1.0f, 1.0f, 1, 0, if (strong) 1.18f else 1.0f)
                            }
                        }
                        if (vibrate) {
                            triggerVibration(strong)
                        }
                        result.success(true)
                    }

                    "speakArabic" -> {
                        val text = call.argument<String>("text") ?: ""
                        val rate = (call.argument<Double>("rate") ?: 0.85).toFloat().coerceIn(0.55f, 1.35f)
                        if (text.isNotBlank()) {
                            val konusAr = {
                                tts?.stop()
                                val res = tts?.setLanguage(Locale("ar", "SA"))
                                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                                    tts?.setLanguage(Locale("ar"))
                                }
                                tts?.setPitch(0.96f)
                                tts?.setSpeechRate(rate)
                                tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "huzur_dua")
                            }
                            if (ttsReady) {
                                konusAr()
                            } else {
                                initTts { konusAr() }
                            }
                        }
                        result.success(true)
                    }

                    "speakTurkish" -> {
                        val text = call.argument<String>("text") ?: ""
                        val rate = (call.argument<Double>("rate") ?: 1.0).toFloat().coerceIn(0.6f, 1.6f)
                        if (text.isNotBlank()) {
                            val konus = {
                                tts?.stop()
                                tts?.setLanguage(Locale("tr", "TR"))
                                try {
                                    val trVoices = tts?.voices
                                        ?.filter { v ->
                                            v.locale?.language?.lowercase() == "tr"
                                        }
                                        ?.sortedWith(
                                            compareByDescending<android.speech.tts.Voice> {
                                                !it.isNetworkConnectionRequired
                                            }.thenByDescending { it.quality }
                                        )
                                    val secilenSes = trVoices?.firstOrNull()
                                    if (secilenSes != null) {
                                        tts?.voice = secilenSes
                                    }
                                } catch (_: Exception) {}
                                // Daha yumuşak ve doğal hikaye anlatım temposu
                                tts?.setPitch(0.96f)
                                tts?.setSpeechRate((rate * 0.90f).coerceIn(0.55f, 1.45f))

                                val paragraflar = text
                                    .split(Regex("\\n+"))
                                    .map { it.trim() }
                                    .filter { it.isNotEmpty() }

                                var ilk = true
                                paragraflar.forEachIndexed { pIdx, paragraf ->
                                    val cumleler = paragraf
                                        .split(Regex("(?<=[.!?…])\\s+"))
                                        .map { it.trim() }
                                        .filter { it.isNotEmpty() }
                                    cumleler.forEachIndexed { cIdx, cumle ->
                                        val mod = if (ilk) {
                                            ilk = false
                                            TextToSpeech.QUEUE_FLUSH
                                        } else {
                                            TextToSpeech.QUEUE_ADD
                                        }
                                        tts?.speak(cumle, mod, null, "huzur_hikaye_${pIdx}_$cIdx")
                                        if (cIdx < cumleler.lastIndex) {
                                            tts?.playSilentUtterance(
                                                360L,
                                                TextToSpeech.QUEUE_ADD,
                                                "pause_c_${pIdx}_$cIdx"
                                            )
                                        }
                                    }
                                    if (pIdx < paragraflar.lastIndex) {
                                        tts?.playSilentUtterance(
                                            750L,
                                            TextToSpeech.QUEUE_ADD,
                                            "pause_p_$pIdx"
                                        )
                                    }
                                }
                            }
                            if (ttsReady) {
                                konus()
                            } else {
                                initTts { konus() }
                            }
                        }
                        result.success(true)
                    }

                    "stopSpeak" -> {
                        tts?.stop()
                        result.success(true)
                    }

                    "setSecureScreen" -> {
                        val enable = call.argument<Boolean>("enable") ?: false
                        runOnUiThread {
                            if (enable) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wearChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saattePlayStoreAc" -> {
                        val packageId = call.argument<String>("packageId")
                            ?: "com.ersanak.huzurvakti.wear"
                        try {
                            val remoteHelper = RemoteActivityHelper(this, wearExecutor)
                            val intent = Intent(Intent.ACTION_VIEW)
                                .addCategory(Intent.CATEGORY_BROWSABLE)
                                .setData(Uri.parse("market://details?id=$packageId"))
                            remoteHelper.startRemoteActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WEAR_PLAY_STORE_ERR", e.message, null)
                        }
                    }

                    "saateVakitGonder" -> {
                        try {
                            val payload = call.argument<String>("payload") ?: "{}"
                            val req = PutDataMapRequest.create("/huzur_vakti/vakitler").apply {
                                dataMap.putString("vakitler_json", payload)
                                dataMap.putLong("guncelleme_ms", System.currentTimeMillis())
                            }.asPutDataRequest().setUrgent()

                            Wearable.getDataClient(this)
                                .putDataItem(req)
                                .addOnSuccessListener { result.success(true) }
                                .addOnFailureListener { e ->
                                    result.error("WEAR_SYNC_ERR", e.message, null)
                                }
                        } catch (e: Exception) {
                            result.error("WEAR_SYNC_ERR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        wearExecutor.shutdownNow()
        tts?.stop()
        tts?.shutdown()
        tts = null
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
