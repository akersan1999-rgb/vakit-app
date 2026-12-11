import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'icerik_servisi.dart';

/// Dualar ve Namaz Duaları için %100 gerçek erkek hoca sesli okuma servisi.
/// Robot/TTS sesi kesinlikle kullanmaz:
/// 1) Kur'an sure ve ayet dualarında Mishary Alafasy stüdyo tilaveti,
/// 2) Hisnü'l-Müslim ve eşleşen namaz/günlük dualarda gerçek erkek Şeyh MP3 kaydı çalar.
class DuaSesServisi {
  static final AudioPlayer _player = AudioPlayer();
  static String? _calanId;

  static String? get calanId => _calanId;

  /// Tam sure olarak okunacak dualar (Mishary Alafasy tam sure MP3)
  static int? _kuranSureNoBul(String id, String baslik) {
    final b = baslik.toLowerCase();
    if (b.contains('fâtiha') || b.contains('fatiha')) return 1;
    if (b.contains('inşirah') || b.contains('insirah suresi')) return 94;
    if (b.contains('ihlâs') || b.contains('ihlas')) return 112;
    if (b.contains('felak')) return 113;
    if (b.contains('nâs suresi') || b.contains('nas suresi')) return 114;
    return null;
  }

  /// Kur'an ayeti olan dualar (Mishary Alafasy global ayet MP3)
  static int? _kuranAyetNoBul(String id, String baslik) {
    switch (id) {
      case 'ayetel_kursi':
        return 262; // Bakara 255
      case 'rabbena':
        return 208; // Bakara 201
      case 'rabbenagfirli':
        return 1791; // İbrahim 41
      case 'sikinti':
        return 2570; // Enbiyâ 87
      case 'insirah_dua':
        return 2373; // Tâhâ 25
      case 'ilim':
        return 2462; // Tâhâ 114
      case 'hayir_kapisi':
        return 2109; // İsrâ 80
      case 'anne_baba':
        return 2053; // İsrâ 24
      case 'aile_huzuru':
        return 2929; // Furkân 74
      case 'hz_adem_tovbe':
        return 977; // A'râf 23
      case 'yolculuk':
        return 4338; // Zuhruf 13
    }
    final b = baslik.toLowerCase();
    if (b.contains('âyetel') || b.contains('ayetel')) return 262;
    if (b.contains('rabbenâ âtinâ') || b.contains('rabbena atina')) return 208;
    if (b.contains('rabbenâğfirlî') ||
        b.contains('rabbenagfirli') ||
        b.contains('rabbenağfirlî')) {
      return 1791;
    }
    if (b.contains('yûnus') || b.contains('yunus')) return 2570;
    return null;
  }

  /// Bilinen yerleşik dualar için doğrudan Hisnü'l-Müslim gerçek Şeyh MP3 dosyaları
  static String? _bilinenHisnSesUrl(String id) {
    const map = {
      'seyyidul_istigfar': '79.mp3',
      'evden_cikis': '16.mp3',
    };
    final dosya = map[id];
    if (dosya == null) return null;
    return 'https://cdn.jsdelivr.net/gh/YousefAsalya/Islamic-Pro-azkar-API@main/audio/$dosya';
  }

  static String _arapcaSadelestir(String s) {
    return s
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll(RegExp(r'[^\u0621-\u064A]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
  }

  /// Yerleşik duanın Arapça metnini Hisnü'l-Müslim gerçek Şeyh MP3 arşiviyle eşleştirir
  static String? _arapcaIleHisnSesiBul(String arapca) {
    if (arapca.trim().isEmpty || IcerikServisi.hisnSesIndeksi.isEmpty) {
      return null;
    }
    final temiz = _arapcaSadelestir(arapca);
    if (temiz.length < 12) return null;
    final parca = temiz.length > 26 ? temiz.substring(0, 26) : temiz;
    for (final (hisnTemiz, url) in IcerikServisi.hisnSesIndeksi) {
      if (hisnTemiz.contains(parca) || temiz.contains(hisnTemiz)) {
        return url;
      }
    }
    return null;
  }

  static List<String> _adaySesUrlleri({
    required String id,
    required String baslik,
    required String arapca,
    String sesUrl = '',
  }) {
    final adaylar = <String>[];

    final sureNo = _kuranSureNoBul(id, baslik);
    if (sureNo != null) {
      adaylar.add(
        'https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/$sureNo.mp3',
      );
    }
    final ayetNo = _kuranAyetNoBul(id, baslik);
    if (ayetNo != null) {
      adaylar.add(
        'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$ayetNo.mp3',
      );
    }

    final hisnUrl = sesUrl.isNotEmpty
        ? sesUrl
        : (_bilinenHisnSesUrl(id) ?? _arapcaIleHisnSesiBul(arapca) ?? '');
    if (hisnUrl.isNotEmpty) {
      adaylar.add(hisnUrl);
      final dosyaAdi = hisnUrl.split('/').last;
      if (dosyaAdi.endsWith('.mp3')) {
        adaylar.add('https://www.hisnmuslim.com/audio/ar/$dosyaAdi');
      }
    }
    return adaylar;
  }

  /// Yalnızca gerçek hoca MP3 kaydı bulunan dualar için true döner (robot ses yok).
  static bool gercekHocaSesiVarMi({
    required String id,
    required String baslik,
    required String arapca,
    String sesUrl = '',
  }) {
    return _adaySesUrlleri(
      id: id,
      baslik: baslik,
      arapca: arapca,
      sesUrl: sesUrl,
    ).isNotEmpty;
  }

  static Future<bool> calVeyaDurdur({
    required String id,
    required String baslik,
    required String arapca,
    String sesUrl = '',
    VoidCallback? onBitti,
  }) async {
    if (_calanId == id) {
      await durdur();
      return false;
    }
    await durdur();
    _calanId = id;

    final adaylar = _adaySesUrlleri(
      id: id,
      baslik: baslik,
      arapca: arapca,
      sesUrl: sesUrl,
    );

    for (final url in adaylar) {
      try {
        _player.onPlayerComplete.first.then((_) {
          if (_calanId == id) {
            _calanId = null;
            onBitti?.call();
          }
        });
        await _player.play(UrlSource(url));
        return true;
      } catch (_) {}
    }

    _calanId = null;
    return false;
  }

  static Future<void> durdur() async {
    _calanId = null;
    try {
      await _player.stop();
    } catch (_) {}
  }
}
