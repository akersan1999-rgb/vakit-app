import 'package:flutter/services.dart';

class WidgetServisi {
  static const MethodChannel _kanal =
      MethodChannel('com.ersanak.huzurvakti/widget');

  static Future<void> guncelle({
    required String sehir,
    required String siradaki,
    required String kalan,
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
        'siradaki': siradaki,
        'kalan': kalan,
        'imsak': imsak,
        'gunes': gunes,
        'ogle': ogle,
        'ikindi': ikindi,
        'aksam': aksam,
        'yatsi': yatsi,
      });
    } catch (_) {
      // Widget henüz eklenmemiş veya desteklenmeyen platformdaysa sessizce geç
    }
  }
}
