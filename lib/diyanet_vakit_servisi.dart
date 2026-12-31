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

  DateTime get fajr => imsak;
  DateTime get sunrise => gunes;
  DateTime get dhuhr => ogle;
  DateTime get asr => ikindi;
  DateTime get maghrib => aksam;
  DateTime get isha => yatsi;

  DateTime? timeForPrayer(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return imsak;
      case Prayer.sunrise:
        return gunes;
      case Prayer.dhuhr:
        return ogle;
      case Prayer.asr:
        return ikindi;
      case Prayer.maghrib:
        return aksam;
      case Prayer.isha:
        return yatsi;
      case Prayer.none:
        return null;
    }
  }

  Prayer currentPrayer([DateTime? simdi]) {
    final now = simdi ?? DateTime.now();
    if (!now.isBefore(yatsi)) return Prayer.isha;
    if (!now.isBefore(aksam)) return Prayer.maghrib;
    if (!now.isBefore(ikindi)) return Prayer.asr;
    if (!now.isBefore(ogle)) return Prayer.dhuhr;
    if (!now.isBefore(gunes)) return Prayer.sunrise;
    if (!now.isBefore(imsak)) return Prayer.fajr;
    return Prayer.none;
  }

  Prayer nextPrayer([DateTime? simdi]) {
    final now = simdi ?? DateTime.now();
    if (now.isBefore(imsak)) return Prayer.fajr;
    if (now.isBefore(gunes)) return Prayer.sunrise;
    if (now.isBefore(ogle)) return Prayer.dhuhr;
    if (now.isBefore(ikindi)) return Prayer.asr;
    if (now.isBefore(aksam)) return Prayer.maghrib;
    if (now.isBefore(yatsi)) return Prayer.isha;
    return Prayer.none;
  }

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
/// - İnternet varsa Diyanet (Method 13 - Diyanet İşleri Başkanlığı, Türkiye) aylık vakitlerini
///   otomatik çekip cihaz önbelleğine kaydeder; internet kesildiğinde son alınan Diyanet
///   vakitleri sorunsuz gösterilir.
/// - Çevrimdışı hesaplamada saniye kırpma kaynaklı 1 dakikalık sapmayı önlemek için
///   Diyanet temkin yuvarlaması uygulanır.
class DiyanetVakitServisi {
  static const _cacheKey = 'diyanet_aylik_onbellek_v1';
  static const _cacheCoordKey = 'diyanet_onbellek_koordinat_v1';
  static const _proxyUrlKey = 'diyanet_proxy_url_v1';
  static const _ilceKoduKey = 'diyanet_ilce_kodu_v1';
  static const _sonGuncellemeKey = 'diyanet_son_guncelleme_v1';

  static Map<String, GunlukVakitKaydi> _bellekOnbellek = {};
  static String _bellekKoordinat = '';
  static bool _onbellekYuklendi = false;
  static bool _senkronCalisiyor = false;

  static String _coordKey(double lat, double lng) =>
      '${lat.toStringAsFixed(2)},${lng.toStringAsFixed(2)}';

  /// Saniye kırpması yüzünden oluşan 1 dakikalık sapmayı gideren Diyanet yuvarlaması.
  static DateTime _diyanetYuvarla(DateTime dt, {bool gunesMi = false}) {
    final temiz = DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute);
    if (gunesMi) {
      // Güneş doğuşunda temkin gereği aşağı yuvarlanır (saniye atılır)
      return temiz;
    }
    return dt.second >= 30 ? temiz.add(const Duration(minutes: 1)) : temiz;
  }

  static DateTime _saatMetniParse(DateTime gun, String raw) {
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
    if (m == null) return gun;
    final h = int.tryParse(m.group(1)!) ?? 0;
    final min = int.tryParse(m.group(2)!) ?? 0;
    return DateTime(gun.year, gun.month, gun.day, h, min);
  }

  static Future<void> onbellekYukle() async {
    if (_onbellekYuklendi) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _bellekKoordinat = prefs.getString(_cacheCoordKey) ?? '';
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
    await prefs.remove(_cacheCoordKey);
    await prefs.remove(_sonGuncellemeKey);
    _bellekOnbellek = {};
    _bellekKoordinat = '';
  }

  /// İnternet bağlantısı varsa mevcut konum için Diyanet (Method 13) aylık vakitlerini
  /// arka planda indirip çevrimdışı önbelleğe kaydeder. İnternet yoksa sessizce önbelleği korur.
  static Future<bool> otomatikDiyanetSenkronla({
    required double lat,
    required double lng,
    bool zorla = false,
  }) async {
    if (_senkronCalisiyor) return false;
    await onbellekYukle();
    final hedefCoord = _coordKey(lat, lng);
    final bugunKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (!zorla &&
        _bellekKoordinat == hedefCoord &&
        _bellekOnbellek.containsKey(bugunKey) &&
        _bellekOnbellek.length >= 15) {
      return true;
    }

    _senkronCalisiyor = true;
    try {
      final now = DateTime.now();
      final nextMonth = DateTime(now.year, now.month + 1, 1);
      final kayitlar = <String, dynamic>{};
      final bellek = <String, GunlukVakitKaydi>{};

      for (final ay in [now, nextMonth]) {
        final uri = Uri.parse(
          'https://api.aladhan.com/v1/calendar/${ay.year}/${ay.month}'
          '?latitude=$lat&longitude=$lng&method=13',
        );
        final res = await http.get(
          uri,
          headers: const {'User-Agent': 'HuzurVaktiApp/12.7 (Android)'},
        ).timeout(const Duration(seconds: 9));
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        final list = (decoded is Map ? decoded['data'] : null) as List<dynamic>?;
        if (list == null) continue;
        for (final item in list) {
          if (item is! Map<String, dynamic>) continue;
          final timings = item['timings'] as Map<String, dynamic>?;
          final greg = (item['date'] as Map<String, dynamic>?)?['gregorian']
              as Map<String, dynamic>?;
          if (timings == null || greg == null) continue;
          final dStr = (greg['date'] ?? '').toString(); // dd-MM-yyyy
          final parts = dStr.split('-');
          if (parts.length != 3) continue;
          final gun = DateTime(
            int.tryParse(parts[2]) ?? ay.year,
            int.tryParse(parts[1]) ?? ay.month,
            int.tryParse(parts[0]) ?? 1,
          );
          final key = DateFormat('yyyy-MM-dd').format(gun);
          final kayit = GunlukVakitKaydi(
            tarih: key,
            imsak: _saatMetniParse(gun, (timings['Fajr'] ?? '').toString()),
            gunes: _saatMetniParse(gun, (timings['Sunrise'] ?? '').toString()),
            ogle: _saatMetniParse(gun, (timings['Dhuhr'] ?? '').toString()),
            ikindi: _saatMetniParse(gun, (timings['Asr'] ?? '').toString()),
            aksam: _saatMetniParse(gun, (timings['Maghrib'] ?? '').toString()),
            yatsi: _saatMetniParse(gun, (timings['Isha'] ?? '').toString()),
            kaynak: 'diyanet_onbellek',
          );
          kayitlar[key] = kayit.toJson();
          bellek[key] = kayit;
        }
      }

      if (kayitlar.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(kayitlar));
        await prefs.setString(_cacheCoordKey, hedefCoord);
        await prefs.setString(
          _sonGuncellemeKey,
          DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now()),
        );
        _bellekOnbellek = bellek;
        _bellekKoordinat = hedefCoord;
        _onbellekYuklendi = true;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      _senkronCalisiyor = false;
    }
  }

  /// Belirli bir yıl/ay için (ör. Ramazan İmsakiyesi) Diyanet (Method 13) vakitlerini indirip önbelleğe ekler.
  static Future<bool> ayVakitleriniSenkronla({
    required double lat,
    required double lng,
    required int yil,
    required int ay,
  }) async {
    try {
      await onbellekYukle();
      final uri = Uri.parse(
        'https://api.aladhan.com/v1/calendar/$yil/$ay?latitude=$lat&longitude=$lng&method=13',
      );
      final res = await http.get(
        uri,
        headers: const {'User-Agent': 'HuzurVaktiApp/12.9 (Android)'},
      ).timeout(const Duration(seconds: 9));
      if (res.statusCode != 200) return false;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      final list = (decoded is Map ? decoded['data'] : null) as List<dynamic>?;
      if (list == null || list.isEmpty) return false;
      bool eklendi = false;
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final timings = item['timings'] as Map<String, dynamic>?;
        final greg = (item['date'] as Map<String, dynamic>?)?['gregorian']
            as Map<String, dynamic>?;
        if (timings == null || greg == null) continue;
        final parts = (greg['date'] ?? '').toString().split('-');
        if (parts.length != 3) continue;
        final gun = DateTime(
          int.tryParse(parts[2]) ?? yil,
          int.tryParse(parts[1]) ?? ay,
          int.tryParse(parts[0]) ?? 1,
        );
        final key = DateFormat('yyyy-MM-dd').format(gun);
        _bellekOnbellek[key] = GunlukVakitKaydi(
          tarih: key,
          imsak: _saatMetniParse(gun, (timings['Fajr'] ?? '').toString()),
          gunes: _saatMetniParse(gun, (timings['Sunrise'] ?? '').toString()),
          ogle: _saatMetniParse(gun, (timings['Dhuhr'] ?? '').toString()),
          ikindi: _saatMetniParse(gun, (timings['Asr'] ?? '').toString()),
          aksam: _saatMetniParse(gun, (timings['Maghrib'] ?? '').toString()),
          yatsi: _saatMetniParse(gun, (timings['Isha'] ?? '').toString()),
          kaynak: 'diyanet_onbellek',
        );
        eklendi = true;
      }
      if (eklendi) {
        final prefs = await SharedPreferences.getInstance();
        final map = <String, dynamic>{
          for (final e in _bellekOnbellek.entries) e.key: e.value.toJson(),
        };
        await prefs.setString(_cacheKey, jsonEncode(map));
        _bellekKoordinat = _coordKey(lat, lng);
        await prefs.setString(_cacheCoordKey, _bellekKoordinat);
      }
      return eklendi;
    } catch (_) {
      return false;
    }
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
      return (false, 'Bağlantı hatası: çevrimdışı önbellek kullanılıyor.');
    }
  }

  static GunlukVakitKaydi _cevrimdisiHesapla(
    double lat,
    double lng,
    DateTime hedef,
    String key,
  ) {
    final params = CalculationMethod.turkey.getParameters()
      ..madhab = Madhab.shafi;
    final pt = PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(hedef),
      params,
    );
    return GunlukVakitKaydi(
      tarih: key,
      imsak: _diyanetYuvarla(pt.fajr),
      gunes: _diyanetYuvarla(pt.sunrise, gunesMi: true),
      ogle: _diyanetYuvarla(pt.dhuhr),
      ikindi: _diyanetYuvarla(pt.asr),
      aksam: _diyanetYuvarla(pt.maghrib),
      yatsi: _diyanetYuvarla(pt.isha),
      kaynak: 'cevrimdisi_hesap',
    );
  }

  /// İstenen günün vakitlerini önce cihazdaki 30 günlük Diyanet önbelleğinden okur;
  /// internet yokken son alınan vakitleri gösterir, önbellek boşsa temkinli çevrimdışı hesaplar.
  static Future<GunlukVakitKaydi> bugununVakitleriniGetir({
    required double lat,
    required double lng,
    DateTime? tarih,
  }) async {
    await onbellekYukle();
    final hedef = tarih ?? DateTime.now();
    final key = DateFormat('yyyy-MM-dd').format(hedef);
    final hedefCoord = _coordKey(lat, lng);

    final kayitli = _bellekOnbellek[key];
    if (kayitli != null &&
        (_bellekKoordinat.isEmpty || _bellekKoordinat == hedefCoord)) {
      return kayitli;
    }

    return _cevrimdisiHesapla(lat, lng, hedef, key);
  }

  /// Senkron hızlı erişim (önbellek önceden yüklendiyse Diyanet, değilse temkinli anlık hesap).
  static GunlukVakitKaydi senkronVakitGetir({
    required double lat,
    required double lng,
    DateTime? tarih,
  }) {
    final hedef = tarih ?? DateTime.now();
    final key = DateFormat('yyyy-MM-dd').format(hedef);
    final hedefCoord = _coordKey(lat, lng);
    final kayitli = _bellekOnbellek[key];
    if (kayitli != null &&
        (_bellekKoordinat.isEmpty || _bellekKoordinat == hedefCoord)) {
      return kayitli;
    }

    return _cevrimdisiHesapla(lat, lng, hedef, key);
  }
}
