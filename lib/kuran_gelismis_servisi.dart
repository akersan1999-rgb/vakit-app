import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tek bir kelimenin ses dosyasındaki zaman aralığı (milisaniye).
class KelimeSegmenti {
  final int kelimeIndex; // 1-tabanlı kelime sırası
  final int baslangicMs;
  final int bitisMs;

  const KelimeSegmenti({
    required this.kelimeIndex,
    required this.baslangicMs,
    required this.bitisMs,
  });

  bool kapsarMi(int pozisyonMs) =>
      pozisyonMs >= baslangicMs && pozisyonMs <= bitisMs;
}

/// Bir ayetin tüm kelime zamanlamaları.
class AyetZamanlama {
  final String ayetAnahtari; // örn. "36:1"
  final int baslangicMs;
  final int bitisMs;
  final List<KelimeSegmenti> kelimeler;

  const AyetZamanlama({
    required this.ayetAnahtari,
    required this.baslangicMs,
    required this.bitisMs,
    required this.kelimeler,
  });

  /// Verilen ses pozisyonunda okunan 1-tabanlı kelime indeksini döndürür.
  int? aktifKelimeIndex(int pozisyonMs) {
    for (final s in kelimeler) {
      if (s.kapsarMi(pozisyonMs)) return s.kelimeIndex;
    }
    return null;
  }
}

class SureZamanlamaPaketi {
  final int sureNo;
  final int kariId;
  final String sesUrl;
  final List<AyetZamanlama> ayetler;

  const SureZamanlamaPaketi({
    required this.sureNo,
    required this.kariId,
    required this.sesUrl,
    required this.ayetler,
  });

  /// Verilen ses pozisyonunda aktif (ayetAnahtari, kelimeIndex) çiftini döndürür.
  (String? ayetAnahtari, int? kelimeIndex) aktifKonum(Duration pozisyon) {
    final ms = pozisyon.inMilliseconds;
    for (final ayet in ayetler) {
      if (ms >= ayet.baslangicMs && ms <= ayet.bitisMs) {
        return (ayet.ayetAnahtari, ayet.aktifKelimeIndex(ms));
      }
    }
    return (null, null);
  }
}

/// Güvenilir kelime zamanlama kaynağı: Quran.com API v4 (`segments=true`).
/// Desteklenen karilerde kelime-kelime birebir vurgu sağlar ve sonucu cihaza önbellekler.
class KelimeZamanlamaServisi {
  static const Map<int, String> desteklenenKariler = {
    7: 'Mişari Raşid el-Afasi',
    6: 'Mahmud Halil el-Husari',
    2: 'Abdülbasit Abdüssamed',
    9: 'Muhammed Sıddık el-Minşavi',
  };

  static Future<File> _onbellekDosyasi(int kariId, int sureNo) async {
    final dir = await getApplicationDocumentsDirectory();
    final klasor = Directory('${dir.path}/kuran_zamanlama');
    if (!klasor.existsSync()) {
      await klasor.create(recursive: true);
    }
    return File('${klasor.path}/kari_${kariId}_sure_$sureNo.json');
  }

  /// Sure için kelime bazlı zamanlama verisini önce yerel önbellekten, yoksa
  /// `https://api.quran.com/api/v4/chapter_recitations/{kariId}/{sureNo}?segments=true`
  /// adresinden çeker.
  static Future<SureZamanlamaPaketi?> sureZamanlamasiGetir({
    required int sureNo,
    int kariId = 7,
  }) async {
    try {
      final dosya = await _onbellekDosyasi(kariId, sureNo);
      String hamJson;
      if (dosya.existsSync()) {
        hamJson = await dosya.readAsString();
      } else {
        final uri = Uri.parse(
          'https://api.quran.com/api/v4/chapter_recitations/$kariId/$sureNo?segments=true',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) return null;
        hamJson = res.body;
        await dosya.writeAsString(hamJson);
      }

      final decoded = jsonDecode(hamJson) as Map<String, dynamic>;
      final audioFile = decoded['audio_file'] as Map<String, dynamic>?;
      if (audioFile == null) return null;

      final sesUrl = (audioFile['audio_url'] ?? '').toString();
      final timestamps = audioFile['timestamps'] as List<dynamic>? ?? const [];

      final ayetler = <AyetZamanlama>[];
      for (final item in timestamps) {
        if (item is! Map<String, dynamic>) continue;
        final anahtar = (item['verse_key'] ?? '').toString();
        final bas = (item['timestamp_from'] as num?)?.toInt() ?? 0;
        final bit = (item['timestamp_to'] as num?)?.toInt() ?? 0;
        final rawSegs = item['segments'] as List<dynamic>? ?? const [];

        final kelimeler = <KelimeSegmenti>[];
        for (final seg in rawSegs) {
          if (seg is List && seg.length >= 3) {
            final idx = (seg[0] as num?)?.toInt();
            final sBas = (seg[1] as num?)?.toInt();
            final sBit = (seg[2] as num?)?.toInt();
            if (idx != null && sBas != null && sBit != null) {
              kelimeler.add(
                KelimeSegmenti(
                  kelimeIndex: idx,
                  baslangicMs: sBas,
                  bitisMs: sBit,
                ),
              );
            }
          }
        }
        ayetler.add(
          AyetZamanlama(
            ayetAnahtari: anahtar,
            baslangicMs: bas,
            bitisMs: bit,
            kelimeler: kelimeler,
          ),
        );
      }

      return SureZamanlamaPaketi(
        sureNo: sureNo,
        kariId: kariId,
        sesUrl: sesUrl,
        ayetler: ayetler,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Çevrimdışı sure ses dosyası indirme ve depolama yöneticisi.
class CevrimdisiKuranServisi {
  static Future<Directory> _sesKlasoru() async {
    final dir = await getApplicationDocumentsDirectory();
    final klasor = Directory('${dir.path}/kuran_cevrimdisi');
    if (!klasor.existsSync()) {
      await klasor.create(recursive: true);
    }
    return klasor;
  }

  static Future<File> sureSesDosyasi(int kariId, int sureNo) async {
    final klasor = await _sesKlasoru();
    return File('${klasor.path}/k${kariId}_s$sureNo.mp3');
  }

  static Future<bool> indirildiMi(int kariId, int sureNo) async {
    final f = await sureSesDosyasi(kariId, sureNo);
    return f.existsSync() && f.lengthSync() > 1024;
  }

  static Future<(bool basarili, String mesaj)> sureIndir({
    required int sureNo,
    int kariId = 7,
  }) async {
    try {
      final paket = await KelimeZamanlamaServisi.sureZamanlamasiGetir(
        sureNo: sureNo,
        kariId: kariId,
      );
      if (paket == null || paket.sesUrl.isEmpty) {
        return (false, 'Ses adresi alınamadı. İnternet bağlantısını kontrol edin.');
      }
      final res = await http
          .get(Uri.parse(paket.sesUrl))
          .timeout(const Duration(seconds: 60));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
        return (false, 'İndirme başarısız (HTTP ${res.statusCode}).');
      }
      final dosya = await sureSesDosyasi(kariId, sureNo);
      await dosya.writeAsBytes(res.bodyBytes);
      final mb = (res.bodyBytes.length / (1024 * 1024)).toStringAsFixed(1);
      return (true, 'Sure çevrimdışı kaydedildi ($mb MB).');
    } catch (_) {
      return (false, 'İndirme sırasında bağlantı kesildi.');
    }
  }

  static Future<void> sureSil(int kariId, int sureNo) async {
    final f = await sureSesDosyasi(kariId, sureNo);
    if (f.existsSync()) {
      await f.delete();
    }
  }
}

/// Okuma hızı, tekrar sayısı, yer imleri, 30 cüz hatim ve günlük okuma takibi.
class HatimVeYerImiServisi {
  static const _hizKey = 'kuran_oynatma_hizi_v1';
  static const _tekrarKey = 'kuran_ayet_tekrar_v1';
  static const _yerImleriKey = 'kuran_yer_imleri_v1';
  static const _hatimCuzKey = 'kuran_hatim_cuzler_v1';
  static const _okunanSayfaKey = 'kuran_okunan_sayfa_toplam_v1';

  static Future<double> hizOku() async {
    final p = await SharedPreferences.getInstance();
    return p.getDouble(_hizKey) ?? 1.0;
  }

  static Future<void> hizKaydet(double hiz) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_hizKey, hiz.clamp(0.75, 1.5));
  }

  static Future<int> tekrarOku() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_tekrarKey) ?? 1;
  }

  static Future<void> tekrarKaydet(int tekrar) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_tekrarKey, tekrar);
  }

  static Future<List<Map<String, dynamic>>> yerImleriniOku() async {
    final p = await SharedPreferences.getInstance();
    final ham = p.getString(_yerImleriKey);
    if (ham == null || ham.isEmpty) return [];
    try {
      final liste = jsonDecode(ham) as List<dynamic>;
      return liste.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> yerImiEkle({
    required int sureNo,
    required String sureAdi,
    required int ayetNo,
    required int sayfaNo,
  }) async {
    final mevcut = await yerImleriniOku();
    mevcut.removeWhere(
      (e) => e['sureNo'] == sureNo && e['ayetNo'] == ayetNo,
    );
    mevcut.insert(0, {
      'sureNo': sureNo,
      'sureAdi': sureAdi,
      'ayetNo': ayetNo,
      'sayfaNo': sayfaNo,
      'tarih': DateTime.now().toIso8601String(),
    });
    final p = await SharedPreferences.getInstance();
    await p.setString(_yerImleriKey, jsonEncode(mevcut));
  }

  static Future<Set<int>> hatimCuzleriOku() async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_hatimCuzKey) ?? const [];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  static Future<Set<int>> hatimCuzDegistir(int cuzNo) async {
    final set = await hatimCuzleriOku();
    if (set.contains(cuzNo)) {
      set.remove(cuzNo);
    } else {
      set.add(cuzNo);
    }
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
      _hatimCuzKey,
      set.map((e) => e.toString()).toList()..sort(),
    );
    return set;
  }

  static Future<int> okunanSayfaOku() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_okunanSayfaKey) ?? 0;
  }

  static Future<int> okunanSayfaArtir([int adet = 1]) async {
    final p = await SharedPreferences.getInstance();
    final yeni = (p.getInt(_okunanSayfaKey) ?? 0) + adet;
    await p.setInt(_okunanSayfaKey, yeni);
    return yeni;
  }
}


/// Tüm kâriler için doğrulanmış `cdn.islamic.network` bitrate haritası + otomatik yedek sunucu.
/// Bazı kâriler (örn. Abdülbâsıt, es-Sudeys) 128kbps'de bulunmaz; 192/64kbps dener,
/// ağ hatası olursa ar.alafasy/128 yedeğine düşer.
Future<File?> _kuranOnbellekDosyasi(String kariKodu, int globalNo) async {
  try {
    final dir = await getTemporaryDirectory();
    final k = kariKodu.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    return File('${dir.path}/kuran_${k}_$globalNo.mp3');
  } catch (_) {
    return null;
  }
}

/// Sonraki ayetin ses dosyasını arka planda indirip hazırlar (Mushaf ayet geçişinde 0 ms gecikme).
Future<void> kariSesOnbellekle(String kariKodu, int globalNo) async {
  try {
    final f = await _kuranOnbellekDosyasi(kariKodu, globalNo);
    if (f == null || (await f.exists() && await f.length() > 1000)) return;
    final b = kariKodu == 'ar.abdulbasitmurattal' ? 192 : 128;
    final url = 'https://cdn.islamic.network/quran/audio/$b/$kariKodu/$globalNo.mp3';
    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 6));
    if (res.statusCode == 200 && res.bodyBytes.length > 1000) {
      await f.writeAsBytes(res.bodyBytes, flush: true);
    }
  } catch (_) {}
}

Future<void> kariSesOynat(
  AudioPlayer player,
  String kariKodu,
  int globalNo, {
  int? sonrakiGlobalNo,
}) async {
  if (sonrakiGlobalNo != null && sonrakiGlobalNo > 0) {
    unawaited(kariSesOnbellekle(kariKodu, sonrakiGlobalNo));
  }

  // Yerel önbellekte hazırsa ağ beklemeden anında çal!
  final cached = await _kuranOnbellekDosyasi(kariKodu, globalNo);
  if (cached != null && await cached.exists() && await cached.length() > 1000) {
    try {
      await player.stop();
      await player.play(DeviceFileSource(cached.path));
      return;
    } catch (_) {}
  }

  const Map<String, List<int>> bitrateHaritasi = {
    'ar.alafasy': [128, 64],
    'ar.husary': [128, 64],
    'ar.abdulbasitmurattal': [192, 64],
    'ar.abdurrahmaansudais': [192, 64],
    'ar.mahermuaiqly': [128, 64],
    'ar.shaatree': [128, 64],
  };

  final oranlar = bitrateHaritasi[kariKodu] ?? const [128, 192, 64];
  final adaylar = <String>[
    for (final b in oranlar)
      'https://cdn.islamic.network/quran/audio/$b/$kariKodu/$globalNo.mp3',
    if (kariKodu != 'ar.alafasy')
      'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNo.mp3',
  ];

  Object? sonHata;
  for (final url in adaylar) {
    try {
      await player.stop();
      await player.play(UrlSource(url));
      unawaited(kariSesOnbellekle(kariKodu, globalNo));
      return;
    } catch (e) {
      sonHata = e;
    }
  }
  if (sonHata != null) throw sonHata;
}
