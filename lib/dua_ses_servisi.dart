import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'icerik_servisi.dart';

/// Dualar ve Namaz Duaları için %100 gerçek erkek hoca sesli okuma servisi.
/// Robot/TTS sesi kesinlikle kullanmaz:
/// 1) Kur'an sure ve ayet dualarında (Haşr 22-24 dâhil ardışık ayetler) Mishary Alafasy stüdyo tilaveti,
/// 2) Hisnü'l-Müslim ve eşleşen namaz/günlük dualarda gerçek erkek Şeyh MP3 kaydı çalar.
class DuaSesServisi {
  static final AudioPlayer _player = AudioPlayer();
  static StreamSubscription<void>? _bitisSub;
  static String? _calanId;
  static int _oturumNo = 0;

  static String? get calanId => _calanId;

  static int? _kuranSureNoBul(String id, String baslik) {
    final b = baslik
        .toLowerCase()
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u');
    if (b.contains('fatiha')) return 1;
    if (b.contains('yasin')) return 36;
    if (b.contains('fetih')) return 48;
    if (b.contains('rahman')) return 55;
    if (b.contains('vakia')) return 56;
    if (b.contains('mulk') || b.contains('tebareke')) return 67;
    if (b.contains('duha')) return 93;
    if (b.contains('insirah')) return 94;
    if (b.contains('tin suresi')) return 95;
    if (b.contains('alak suresi')) return 96;
    if (b.contains('kadir suresi')) return 97;
    if (b.contains('zilzal')) return 99;
    if (b.contains('adiyat')) return 100;
    if (b.contains('karia')) return 101;
    if (b.contains('tekasur')) return 102;
    if (b.contains('asr suresi')) return 103;
    if (b.contains('humeze')) return 104;
    if (b.contains('fil suresi')) return 105;
    if (b.contains('kureys')) return 106;
    if (b.contains('maun')) return 107;
    if (b.contains('kevser')) return 108;
    if (b.contains('kafirun')) return 109;
    if (b.contains('nasr suresi')) return 110;
    if (b.contains('tebbet') || b.contains('mesed')) return 111;
    if (b.contains('ihlas')) return 112;
    if (b.contains('felak')) return 113;
    if (b.contains('nas suresi')) return 114;
    return null;
  }

  static List<int> _kuranAyetListesiBul(String id, String baslik) {
    switch (id) {
      case 'hasr_son_3':
        return const [5148, 5149, 5150]; // Haşr 22, 23, 24 (Hüvallâhüllezî)
      case 'amenerrasulu':
        return const [292, 293]; // Bakara 285-286
      case 'cuma_hutbesi_duasi':
        return const [1991]; // Nahl 90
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
      case 'tevekkul':
        return const [1364]; // Tevbe 129
    }
    final b = baslik
        .toLowerCase()
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u');
    if (b.contains('hasr') || b.contains('huvallahullezi')) {
      return const [5148, 5149, 5150];
    }
    if (b.contains('amenerrasulu')) return const [292, 293];
    if (b.contains('ayetel')) return const [262];
    if (b.contains('rabbena atina')) return const [208];
    if (b.contains('rabbenagfirli')) return const [1791];
    if (b.contains('yunus')) return const [2570];
    return const [];
  }

  static String? _hocaDuaSesUrl(String id, String baslik) {
    final k = '${id}_$baslik'.toLowerCase();
    const temel = 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler';
    if (k.contains('nikah') || k.contains('evlilik')) {
      return '$temel/dua_hoca_nikah.mp3';
    }
    if (k.contains('hasr') || k.contains('hüvallâh') || k.contains('huvallah')) {
      return '$temel/dua_hoca_hasr_22_24.mp3';
    }
    if (k.contains('cenaze') || k.contains('kabir') || k.contains('rahmet')) {
      return '$temel/dua_hoca_cenaze_rahmet.mp3';
    }
    if (k.contains('subhaneke') || k.contains('ettehiyyatu') || k.contains('salli') ||
        k.contains('barik') || k.contains('kunut') || k.contains('namaz_sonrasi') ||
        k.contains('salavat') || k.contains('tesbihat')) {
      return '$temel/dua_hoca_namaz_tesbihat.mp3';
    }
    if (k.contains('nazar') || k.contains('korunma') || k.contains('uyku')) {
      return '$temel/dua_hoca_nazar_korunma.mp3';
    }
    if (k.contains('iftar') || k.contains('sahur') || k.contains('kadir') ||
        k.contains('uc_aylar') || k.contains('ramazan') || k.contains('cuma_duasi')) {
      return '$temel/dua_hoca_ramazan_iftar.mp3';
    }
    if (k.contains('tovbe') || k.contains('tevbe') || k.contains('istigfar') ||
        k.contains('tuncina') || k.contains('kandil') || k.contains('huzun') ||
        k.contains('stres') || k.contains('kalp_sebati')) {
      return '$temel/dua_hoca_tevbe_istigfar.mp3';
    }
    if (k.contains('sifa') || k.contains('şifa') || k.contains('hasta') || k.contains('afiyet')) {
      return '$temel/dua_hoca_sifa_ve_huzur.mp3';
    }
    if (k.contains('sabah') || k.contains('aksam') || k.contains('akşam')) {
      return '$temel/dua_hoca_sabah_aksam.mp3';
    }
    if (k.contains('yemek') || k.contains('sofra')) {
      return '$temel/dua_hoca_yemek_bereket.mp3';
    }
    if (k.contains('aile') || k.contains('evlat') || k.contains('anne_baba')) {
      return '$temel/dua_hoca_aile_huzuru.mp3';
    }
    if (k.contains('ilim') || k.contains('sinav') || k.contains('sınav')) {
      return '$temel/dua_hoca_faydali_ilim.mp3';
    }
    if (k.contains('hatim') || k.contains('rizik') || k.contains('rızık') ||
        k.contains('bereket') || k.contains('yolculuk') || k.contains('evden') ||
        k.contains('eve_giris') || k.contains('hayir_kapisi')) {
      return '$temel/dua_hoca_hatim_bereket.mp3';
    }
    return '$temel/dua_hoca_gonul_ferahligi.mp3';
  }

  static String? _bilinenHisnSesUrl(String id) {
    const map = {
      'seyyidul_istigfar': '79.mp3',
      'evden_cikis': '16.mp3',
      'eve_giris': '17.mp3',
      'camiye_giris': '20.mp3',
      'camiden_cikis': '21.mp3',
      'uyku_duasi': '101.mp3',
      'uyanma_duasi': '1.mp3',
      'yemek_duasi': '178.mp3',
      'tuvalete_giris': '10.mp3',
      'tuvaletten_cikis': '11.mp3',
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
        : (_hocaDuaSesUrl(id, baslik) ??
            _bilinenHisnSesUrl(id) ??
            _arapcaIleHisnSesiBul(arapca) ??
            '');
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

    int mevcutIdx = 0;

    Future<void> oynatSuAnki({bool yedekDene = false}) async {
      if (_oturumNo != oturum || _calanId != id) return;
      if (mevcutIdx >= urller.length) {
        _calanId = null;
        await _bitisSub?.cancel();
        _bitisSub = null;
        onBitti?.call();
        return;
      }

      String url = urller[mevcutIdx];
      if (yedekDene) {
        final dosya = url.split('/').last;
        if (url.contains('jsdelivr') && dosya.endsWith('.mp3')) {
          url = 'https://www.hisnmuslim.com/audio/ar/$dosya';
        } else if (url.contains('/audio/128/ar.alafasy/')) {
          url = url.replaceFirst('/128/', '/64/');
        }
      }

      try {
        await _player.play(UrlSource(url));
      } catch (_) {
        if (!yedekDene) {
          await oynatSuAnki(yedekDene: true);
        } else {
          mevcutIdx++;
          await oynatSuAnki();
        }
      }
    }

    await _bitisSub?.cancel();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (_oturumNo != oturum || _calanId != id) return;
      mevcutIdx++;
      oynatSuAnki();
    });

    await oynatSuAnki();
    return true;
  }

  static Future<void> durdur() async {
    _oturumNo++;
    _calanId = null;
    await _bitisSub?.cancel();
    _bitisSub = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  static Future<void> dispose() async {
    await _bitisSub?.cancel();
    _bitisSub = null;
    await _player.dispose();
  }
}
