import 'package:flutter/services.dart';

class WidgetServisi {
  static const MethodChannel _kanal =
      MethodChannel('com.ersanak.huzurvakti/widget');

  static Future<void> guncelle({
    required String sehir,
    String hicri = '',
    required String siradaki,
    required String kalan,
    int siradakiIndex = -1,
    required String imsak,
    required String gunes,
    required String ogle,
    required String ikindi,
    required String aksam,
    required String yatsi,
  }) async {
    try {
      await _kanal.invokeMethod('updateWidget', {
        'sehir': sehir,
        'hicri': hicri,
        'siradaki': siradaki,
        'kalan': kalan,
        'siradaki_index': siradakiIndex,
        'imsak': imsak,
        'gunes': gunes,
        'ogle': ogle,
        'ikindi': ikindi,
        'aksam': aksam,
        'yatsi': yatsi,
      });
    } catch (_) {
      // Widget henüz ana ekrana eklenmemiş olabilir.
    }
  }

  /// Zikirmatik için gerçek Android SoundPool ahşap tık sesi ve yerel Vibrator titreşimi.
  static Future<void> tesbihGeriBildirim({
    required bool ses,
    required bool titresim,
    bool guclu = false,
  }) async {
    if (!ses && !titresim) return;
    try {
      await _kanal.invokeMethod('playTasbihFeedback', {
        'sound': ses,
        'vibrate': titresim,
        'strong': guclu,
      });
    } catch (_) {
      // Yerel kanal desteklenmiyorsa sessizce geç.
    }
  }
}
