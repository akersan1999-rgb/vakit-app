import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcının tüm yerel ilerlemesini (kaza, namaz serisi, hatim, yer imleri,
/// mukabele ve uygulama tercihleri) JSON olarak dışa/içe aktarır.
class YedeklemeServisi {
  static const int _yedekSurum = 1;

  /// Hassas olmayan tüm kullanıcı verilerini JSON metnine dönüştürür.
  static Future<String> yedekOlustur() async {
    final prefs = await SharedPreferences.getInstance();
    final veri = <String, dynamic>{};

    for (final key in prefs.getKeys()) {
      final val = prefs.get(key);
      if (val is bool || val is int || val is double || val is String) {
        veri[key] = val;
      } else if (val is List<String>) {
        veri[key] = val;
      }
    }

    final paket = <String, dynamic>{
      'uygulama': 'Huzur Vakti',
      'surum': _yedekSurum,
      'tarih': DateTime.now().toIso8601String(),
      'veriler': veri,
    };
    return const JsonEncoder.withIndent('  ').convert(paket);
  }

  /// JSON yedeğini doğrular ve `SharedPreferences` içine geri yükler.
  static Future<(bool basarili, String mesaj)> yedekGeriYukle(
    String jsonMetni,
  ) async {
    try {
      final decoded = jsonDecode(jsonMetni.trim());
      if (decoded is! Map<String, dynamic> ||
          decoded['uygulama'] != 'Huzur Vakti' ||
          decoded['veriler'] is! Map<String, dynamic>) {
        return (false, 'Geçerli bir Huzur Vakti yedek dosyası değil.');
      }

      final veriler = decoded['veriler'] as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      int yuklenen = 0;

      for (final entry in veriler.entries) {
        final k = entry.key;
        final v = entry.value;
        if (v is bool) {
          await prefs.setBool(k, v);
          yuklenen++;
        } else if (v is int) {
          await prefs.setInt(k, v);
          yuklenen++;
        } else if (v is double) {
          await prefs.setDouble(k, v);
          yuklenen++;
        } else if (v is String) {
          await prefs.setString(k, v);
          yuklenen++;
        } else if (v is List) {
          await prefs.setStringList(k, v.map((e) => e.toString()).toList());
          yuklenen++;
        }
      }

      return (true, '$yuklenen kayıt başarıyla geri yüklendi.');
    } catch (_) {
      return (false, 'Yedek metni okunamadı. JSON biçimini kontrol edin.');
    }
  }
}
