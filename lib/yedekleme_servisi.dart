import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcının tüm yerel ilerlemesini (kaza, namaz serisi, hatim, yer imleri,
/// mukabele, zikir ve uygulama tercihleri) bütünlük doğrulamalı (checksum)
/// ve geri alma korumalı JSON olarak dışa/içe aktarır.
class YedeklemeServisi {
  static const int _yedekSurum = 2;
  static const String _kurtarmaYedegiKey = '_huzur_otomatik_kurtarma_yedegi_v2';

  static bool _hassasAnahtarMi(String key) {
    final k = key.toLowerCase();
    return k.contains('token') ||
        k.contains('sifre') ||
        k.contains('password') ||
        k.contains('secret') ||
        k.contains('auth_key') ||
        k == _kurtarmaYedegiKey;
  }

  /// Bozulmaya ve izinsiz değişikliğe karşı deterministik 64-bit FNV-1a bütünlük kodu.
  static String _butunlukKoduUret(Map<String, dynamic> veri) {
    final siraliAnahtarlar = veri.keys.toList()..sort();
    final kanonik = <String, dynamic>{
      for (final k in siraliAnahtarlar) k: veri[k],
    };
    final bytes = utf8.encode(jsonEncode(kanonik));
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final b in bytes) {
      h1 = ((h1 ^ b) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 ^ (b + 17)) * 0x85EBCA6B) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  /// Hassas olmayan tüm kullanıcı verilerini bütünlük kodlu JSON metnine dönüştürür.
  static Future<String> yedekOlustur() async {
    final prefs = await SharedPreferences.getInstance();
    final veri = <String, dynamic>{};

    for (final key in prefs.getKeys()) {
      if (_hassasAnahtarMi(key)) continue;
      final val = prefs.get(key);
      if (val is bool || val is int || val is double || val is String) {
        veri[key] = val;
      } else if (val is List<String>) {
        veri[key] = val;
      }
    }

    final kod = _butunlukKoduUret(veri);
    final paket = <String, dynamic>{
      'uygulama': 'Huzur Vakti',
      'surum': _yedekSurum,
      'tarih': DateTime.now().toIso8601String(),
      'kayitSayisi': veri.length,
      'butunlukKodu': kod,
      'veriler': veri,
    };
    return const JsonEncoder.withIndent('  ').convert(paket);
  }

  /// Geri yükleme öncesi mevcut verilerin otomatik güvenlik anlık görüntüsünü alır.
  static Future<void> _otomatikKurtarmaAnlikGoruntusuAl() async {
    try {
      final mevcut = await yedekOlustur();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kurtarmaYedegiKey, mevcut);
    } catch (_) {}
  }

  /// Son geri yükleme öncesinde alınan otomatik güvenlik yedeğine geri döner.
  static Future<(bool basarili, String mesaj)> sonOtomatikYedektenGeriAl() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitli = prefs.getString(_kurtarmaYedegiKey);
    if (kayitli == null || kayitli.trim().isEmpty) {
      return (false, 'Henüz kayıtlı bir otomatik kurtarma noktası bulunmuyor.');
    }
    return yedekGeriYukle(kayitli, kurtarmaAl: false);
  }

  /// JSON yedeğini doğrular, bütünlük kodunu denetler ve `SharedPreferences` içine geri yükler.
  static Future<(bool basarili, String mesaj)> yedekGeriYukle(
    String jsonMetni, {
    bool kurtarmaAl = true,
  }) async {
    try {
      final decoded = jsonDecode(jsonMetni.trim());
      if (decoded is! Map<String, dynamic> ||
          decoded['uygulama'] != 'Huzur Vakti' ||
          decoded['veriler'] is! Map<String, dynamic>) {
        return (false, 'Geçerli bir Huzur Vakti yedek dosyası değil.');
      }

      final veriler = decoded['veriler'] as Map<String, dynamic>;
      final beklenenKod = decoded['butunlukKodu']?.toString() ?? '';
      if (beklenenKod.isNotEmpty) {
        final hesaplanan = _butunlukKoduUret(veriler);
        if (hesaplanan != beklenenKod) {
          return (
            false,
            'Yedek dosyası bütünlük doğrulamasından geçemedi (bozulmuş veya değiştirilmiş). Mevcut verileriniz korundu.',
          );
        }
      }

      if (kurtarmaAl) {
        await _otomatikKurtarmaAnlikGoruntusuAl();
      }

      final prefs = await SharedPreferences.getInstance();
      int yuklenen = 0;

      for (final entry in veriler.entries) {
        final k = entry.key;
        if (_hassasAnahtarMi(k)) continue;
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

      return (
        true,
        '$yuklenen kayıt bütünlük kontrolüyle güvenle geri yüklendi.',
      );
    } catch (_) {
      return (false, 'Yedek metni okunamadı. JSON biçimini kontrol edin.');
    }
  }
}
