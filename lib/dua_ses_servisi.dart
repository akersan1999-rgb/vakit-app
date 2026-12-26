import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'icerik_servisi.dart';

/// Dualar ve Namaz Duaları için %100 gerçek erkek hoca sesli okuma servisi.
/// Robot/TTS sesi kesinlikle kullanmaz:
/// 1) Kur'an sure ve ayet dualarında (Haşr 22-24 dâhil ardışık ayetler) Mishary Alafasy stüdyo tilaveti,
/// 2) Hisnü'l-Müslim ve eşleşen namaz/günlük dualarda gerçek erkek Şeyh MP3 kaydı çalar.
class DuaSesServisi {
  static final AudioPlayer _player = AudioPlayer();
  static String? _calanId;
  static int _oturumNo = 0;

  static String? get calanId => _calanId;

  static int? _kuranSureNoBul(String id, String baslik) {
    final b = baslik.toLowerCase();
    if (b.contains('fâtiha') || b.contains('fatiha')) return 1;
    if (b.contains('inşirah') || b.contains('insirah suresi')) return 94;
    if (b.contains('ihlâs') || b.contains('ihlas')) return 112;
    if (b.contains('felak')) return 113;
    if (b.contains('nâs suresi') || b.contains('nas suresi')) return 114;
    return null;
  }

  static List<int> _kuranAyetListesiBul(String id, String baslik) {
    switch (id) {
      case 'hasr_son_3':
        return const [5148, 5149, 5150]; // Haşr 22, 23, 24 (Hüvallâhüllezî)
      case 'cuma_hutbesi_duasi':
        return const [1991]; // Nahl 90 (İnnallâhe ye'muru bil-adli vel-ihsân)
      case 'ayetel_kursi':
        return const [262]; // Bakara 255
      case 'rabbena':
        return const [208]; // Bakara 201
      case 'rabbenagfirli':
        return const [1791]; // İbrahim 41
      case 'sikinti':
        return const [2570]; // Enbiyâ 87
      case 'insirah_dua':
        return const [2373]; // Tâhâ 25
      case 'ilim':
        return const [2462]; // Tâhâ 114
      case 'hayir_kapisi':
        return const [2109]; // İsrâ 80
      case 'anne_baba':
        return const [2053]; // İsrâ 24
      case 'aile_huzuru':
        return const [2929]; // Furkân 74
      case 'hz_adem_tovbe':
        return const [977]; // A'râf 23
      case 'yolculuk':
        return const [4338]; // Zuhruf 13
    }
    final b = baslik.toLowerCase();
    if (b.contains('haşr') || b.contains('hüvallâhüllezî')) {
      return const [5148, 5149, 5150];
    }
    if (b.contains('âyetel') || b.contains('ayetel')) return const [262];
    if (b.contains('rabbenâ âtinâ') || b.contains('rabbena atina')) return const [208];
    if (b.contains('rabbenâğfirlî') ||
        b.contains('rabbenagfirli') ||
        b.contains('rabbenağfirlî')) {
      return const [1791];
    }
    if (b.contains('yûnus') || b.contains('yunus')) return const [2570];
    return const [];
  }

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

  static List<String> _siraUrlleri({
    required String id,
    required String baslik,
    required String arapca,
    String sesUrl = '',
  }) {
    final sureNo = _kuranSureNoBul(id, baslik);
    if (sureNo != null) {
      return ['https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/$sureNo.mp3'];
    }
    final ayetler = _kuranAyetListesiBul(id, baslik);
    if (ayetler.isNotEmpty) {
      return ayetler
          .map((no) => 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$no.mp3')
          .toList();
    }
    final hisnUrl = sesUrl.isNotEmpty
        ? sesUrl
        : (_bilinenHisnSesUrl(id) ?? _arapcaIleHisnSesiBul(arapca) ?? '');
    if (hisnUrl.isNotEmpty) {
      return [hisnUrl];
    }
    return const [];
  }

  static bool gercekHocaSesiVarMi({
    required String id,
    required String baslik,
    required String arapca,
    String sesUrl = '',
  }) {
    return _siraUrlleri(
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
    final oturum = ++_oturumNo;

    final urller = _siraUrlleri(
      id: id,
      baslik: baslik,
      arapca: arapca,
      sesUrl: sesUrl,
    );
    if (urller.isEmpty) {
      _calanId = null;
      return false;
    }

    Future<void> _siraylaCal(int idx) async {
      if (_oturumNo != oturum || _calanId != id) return;
      if (idx >= urller.length) {
        _calanId = null;
        onBitti?.call();
        return;
      }
      final url = urller[idx];
      try {
        _player.onPlayerComplete.first.then((_) {
          if (_oturumNo == oturum && _calanId == id) {
            _siraylaCal(idx + 1);
          }
        });
        await _player.play(UrlSource(url));
      } catch (_) {
        // Hisn fallback
        final dosya = url.split('/').last;
        if (url.contains('jsdelivr') && dosya.endsWith('.mp3')) {
          try {
            await _player.play(UrlSource('https://www.hisnmuslim.com/audio/ar/$dosya'));
            return;
          } catch (_) {}
        }
        if (_oturumNo == oturum && _calanId == id) {
          _calanId = null;
          onBitti?.call();
        }
      }
    }

    _siraylaCal(0);
    return true;
  }

  static Future<void> durdur() async {
    _oturumNo++;
    _calanId = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  static Future<void> dispose() async {
    await _player.dispose();
  }
}
