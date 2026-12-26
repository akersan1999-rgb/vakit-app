import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GunlukVakitKaydi {
  final String tarih; // yyyy-MM-dd
  final DateTime imsak;
  final DateTime gunes;
  final DateTime ogle;
  final DateTime ikindi;
  final DateTime aksam;
  final DateTime yatsi;
  final String kaynak; // 'diyanet_onbellek' veya 'cevrimdisi_hesap'

  const GunlukVakitKaydi({
    required this.tarih,
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
    required this.kaynak,
  });

  bool get diyanetMi => kaynak == 'diyanet_onbellek';

  Map<String, dynamic> toJson() => {
        'tarih': tarih,
        'imsak': imsak.toIso8601String(),
        'gunes': gunes.toIso8601String(),
        'ogle': ogle.toIso8601String(),
        'ikindi': ikindi.toIso8601String(),
        'aksam': aksam.toIso8601String(),
        'yatsi': yatsi.toIso8601String(),
        'kaynak': kaynak,
      };

  factory GunlukVakitKaydi.fromJson(Map<String, dynamic> m) => GunlukVakitKaydi(
        tarih: (m['tarih'] ?? '').toString(),
        imsak: DateTime.tryParse(m['imsak'].toString()) ?? DateTime.now(),
        gunes: DateTime.tryParse(m['gunes'].toString()) ?? DateTime.now(),
        ogle: DateTime.tryParse(m['ogle'].toString()) ?? DateTime.now(),
        ikindi: DateTime.tryParse(m['ikindi'].toString()) ?? DateTime.now(),
        aksam: DateTime.tryParse(m['aksam'].toString()) ?? DateTime.now(),
        yatsi: DateTime.tryParse(m['yatsi'].toString()) ?? DateTime.now(),
        kaynak: (m['kaynak'] ?? 'diyanet_onbellek').toString(),
      );
}

/// Ana Ekran, Bildirimler, Android Widget ve Saat Modu için TEK ortak vakit kaynağı.
/// - Güvenli ara sunucu (Cloudflare Worker) ayarlıysa 30 günlük Diyanet vakitlerini
///   çekip cihazda çevrimdışı önbelleğe alır (APK içinde şifre/anahtar bulunmaz).
/// - İnternet kapalıysa veya sunucu ayarlanmadıysa otomatik olarak Türkiye
///   parametreleriyle (`CalculationMethod.turkey`) çevrimdışı hesaplama yapar.
class DiyanetVakitServisi {
  static const _cacheKey = 'diyanet_aylik_onbellek_v1';
  static const _proxyUrlKey = 'diyanet_proxy_url_v1';
  static const _ilceKoduKey = 'diyanet_ilce_kodu_v1';
  static const _sonGuncellemeKey = 'diyanet_son_guncelleme_v1';

  static Map<String, GunlukVakitKaydi> _bellekOnbellek = {};
  static bool _onbellekYuklendi = false;

  static Future<void> onbellekYukle() async {
    if (_onbellekYuklendi) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final yeni = <String, GunlukVakitKaydi>{};
        for (final entry in map.entries) {
          if (entry.value is Map<String, dynamic>) {
            yeni[entry.key] =
                GunlukVakitKaydi.fromJson(entry.value as Map<String, dynamic>);
          }
        }
        _bellekOnbellek = yeni;
      }
    } catch (_) {}
    _onbellekYuklendi = true;
  }

  static Future<String> proxyUrlOku() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_proxyUrlKey) ?? '';
  }

  static Future<String> ilceKoduOku() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_ilceKoduKey) ?? '';
  }

  static Future<String> sonGuncellemeOku() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sonGuncellemeKey) ?? '';
  }

  static Future<void> sunucuAyarlariniKaydet({
    required String proxyUrl,
    required String ilceKodu,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_proxyUrlKey, proxyUrl.trim());
    await prefs.setString(_ilceKoduKey, ilceKodu.trim());
  }

  static Future<void> onbellegiTemizle() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    await prefs.remove(_sonGuncellemeKey);
    _bellekOnbellek = {};
  }

  /// Güvenli ara sunucu üzerinden 30 günlük Diyanet vakitlerini indirip
  /// cihaz önbelleğine kaydeder.
  static Future<(bool basarili, String mesaj)> aylikVakitleriGuncelle([
    String? ilceKoduOverride,
  ]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final proxyUrl = (prefs.getString(_proxyUrlKey) ?? '').trim();
      final ilceKodu =
          (ilceKoduOverride ?? prefs.getString(_ilceKoduKey) ?? '').trim();

      if (proxyUrl.isEmpty) {
        return (false, 'Önce Cloudflare ara sunucu adresini girin.');
      }
      if (ilceKodu.isEmpty) {
        return (false, 'Önce Diyanet ilçe kodunu girin (örn: 9268).');
      }

      final sep = proxyUrl.contains('?') ? '&' : '?';
      final uri = Uri.parse('$proxyUrl${sep}ilce=$ilceKodu');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) {
        return (false, 'Sunucu yanıtı: HTTP ${res.statusCode}');
      }

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! List) {
        return (false, 'Geçersiz JSON vakit listesi.');
      }

      final kayitlar = <String, dynamic>{};
      final bellek = <String, GunlukVakitKaydi>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final tarih = (item['tarih'] ?? '').toString();
        if (tarih.isEmpty) continue;
        kayitlar[tarih] = item;
        bellek[tarih] = GunlukVakitKaydi.fromJson(item);
      }
      if (kayitlar.isEmpty) {
        return (false, 'Sunucudan vakit kaydı dönmedi.');
      }

      await prefs.setString(_cacheKey, jsonEncode(kayitlar));
      final zaman = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
      await prefs.setString(_sonGuncellemeKey, zaman);
      _bellekOnbellek = bellek;
      _onbellekYuklendi = true;
      return (true, '${kayitlar.length} günlük Diyanet vakti çevrimdışı kaydedildi.');
    } catch (e) {
      return (false, 'Bağlantı hatası: çevrimdışı hesaplama kullanılıyor.');
    }
  }

  /// İstenen günün vakitlerini önce 30 günlük Diyanet önbelleğinden okur;
  /// yoksa anında çevrimdışı Türkiye hesaplama yöntemiyle üretir.
  static Future<GunlukVakitKaydi> bugununVakitleriniGetir({
    required double lat,
    required double lng,
    DateTime? tarih,
  }) async {
    await onbellekYukle();
    final hedef = tarih ?? DateTime.now();
    final key = DateFormat('yyyy-MM-dd').format(hedef);

    final kayitli = _bellekOnbellek[key];
    if (kayitli != null) return kayitli;

    final params = CalculationMethod.turkey.getParameters()
      ..madhab = Madhab.shafi;
    final pt = PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(hedef),
      params,
    );
    return GunlukVakitKaydi(
      tarih: key,
      imsak: pt.fajr,
      gunes: pt.sunrise,
      ogle: pt.dhuhr,
      ikindi: pt.asr,
      aksam: pt.maghrib,
      yatsi: pt.isha,
      kaynak: 'cevrimdisi_hesap',
    );
  }

  /// Senkron hızlı erişim (önbellek önceden yüklendiyse Diyanet, değilse anlık hesap).
  static GunlukVakitKaydi senkronVakitGetir({
    required double lat,
    required double lng,
    DateTime? tarih,
  }) {
    final hedef = tarih ?? DateTime.now();
    final key = DateFormat('yyyy-MM-dd').format(hedef);
    final kayitli = _bellekOnbellek[key];
    if (kayitli != null) return kayitli;

    final params = CalculationMethod.turkey.getParameters()
      ..madhab = Madhab.shafi;
    final pt = PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(hedef),
      params,
    );
    return GunlukVakitKaydi(
      tarih: key,
      imsak: pt.fajr,
      gunes: pt.sunrise,
      ogle: pt.dhuhr,
      ikindi: pt.asr,
      aksam: pt.maghrib,
      yatsi: pt.isha,
      kaynak: 'cevrimdisi_hesap',
    );
  }
}
