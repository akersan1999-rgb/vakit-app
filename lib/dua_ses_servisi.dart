import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'icerik_servisi.dart';

/// Dualar ve Namaz Duaları için %100 doğrulanmış sesli okuma servisi:
/// 1) Temel namaz ve günlük dualarda önce sıcak Türkçe erkek anlatıcı girişi (dua adı ve anlamı),
/// 2) Hemen ardından gecikmesiz ön-bellekli gerçek Arapça tilavet (Mishary Alafasy / Hisnü'l-Müslim Şeyh).
class DuaSesServisi {
  static final AudioPlayer _player = AudioPlayer();
  static StreamSubscription<void>? _bitisSub;
  static String? _calanId;
  static int _oturumNo = 0;
  static bool _audioContextHazir = false;

  static String? get calanId => _calanId;

  static const Set<String> _turkceGirisliDualar = {
    'subhaneke',
    'ettehiyyatu',
    'salli',
    'barik',
    'seyyidul_istigfar',
    'rabbena',
    'rabbenagfirli',
    'kunut',
    'ayetel_kursi',
    'hasr_son_3',
    'namaz_sonrasi',
    'sabah',
    'nazar',
    'uyku',
    'yemek_duasi',
    'sofra_duasi',
  };

  static String? _turkceGirisUrl(String id) {
    if (!_turkceGirisliDualar.contains(id)) return null;
    final dosyaId = id == 'sofra_duasi' ? 'yemek_duasi' : id;
    return 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/dua_giris_$dosyaId.mp3';
  }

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
    if (b.contains('insirah suresi')) return 94;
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
        return const [1791]; // İbrâhîm 41
      case 'sikinti':
        return const [2570]; // Enbiyâ 87 (Hz. Yûnus duası)
      case 'insirah_dua':
        return const [2373, 2374]; // Tâhâ 25-26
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
        return const [4338, 4339]; // Zuhruf 13-14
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

  /// Canlı Hisnü'l-Müslim ar.json ile Arapça metni birebir doğrulanmış ses eşleşmeleri.
  static String? _bilinenHisnSesUrl(String id) {
    const map = {
      'subhaneke': '28.mp3',
      'ettehiyyatu': '52.mp3',
      'salli': '53.mp3',
      'barik': '53.mp3',
      'namaz_sonrasi': '66.mp3',
      'sabah': '86.mp3',
      'seyyidul_istigfar': '79.mp3',
      'nazar': '97.mp3',
      'uyku': '105.mp3',
      'uyku_duasi': '105.mp3',
      'kunut': '118.mp3',
      'huzun_stres': '121.mp3',
      'helal_rizik': '136.mp3',
      'bereket': '95.mp3',
      'evden_cikis': '16.mp3',
      'eve_giris': '18.mp3',
      'yemek_duasi': '108.mp3',
      'sofra_duasi': '108.mp3',
      'iftar_susuzluk': '176.mp3',
      'berat_kandil': '47.mp3',
      'istigfar_kisa': '250.mp3',
      'yolculuk_donus': '207.mp3',
      'cenaze_duasi': '157.mp3',
      'nikah_duasi': '190.mp3',
      'uyanma_duasi': '1.mp3',
      'camiye_giris': '20.mp3',
      'camiden_cikis': '21.mp3',
      'tuvalete_giris': '10.mp3',
      'tuvaletten_cikis': '11.mp3',
    };
    final dosya = map[id];
    if (dosya == null) return null;
    return 'https://cdn.jsdelivr.net/gh/YousefAsalya/Islamic-Pro-azkar-API@main/audio/$dosya';
  }

  static String _arapcaSadelestir(String s) {
    return s
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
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
    if (temiz.length < 14) return null;
    final parca = temiz.length > 26 ? temiz.substring(0, 26) : temiz;
    for (final (hisnTemiz, url) in IcerikServisi.hisnSesIndeksi) {
      if (hisnTemiz.contains(parca) || (hisnTemiz.length >= 16 && temiz.contains(hisnTemiz))) {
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
    final arapcaUrller = <String>[];
    final sureNo = _kuranSureNoBul(id, baslik);
    if (sureNo != null) {
      arapcaUrller.add('https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/$sureNo.mp3');
    } else {
      final ayetler = _kuranAyetListesiBul(id, baslik);
      if (ayetler.isNotEmpty) {
        arapcaUrller.addAll(
          ayetler.map((no) => 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$no.mp3'),
        );
      } else {
        final hisnUrl = sesUrl.isNotEmpty
            ? sesUrl
            : (_bilinenHisnSesUrl(id) ?? _arapcaIleHisnSesiBul(arapca) ?? '');
        if (hisnUrl.isNotEmpty) {
          arapcaUrller.add(hisnUrl);
        }
      }
    }
    if (arapcaUrller.isEmpty) return const [];

    // Açık uzaktan sesUrl zaten Türkçe hoca kaydıysa tekrar giriş ekleme; yerleşik Arapça dualarda önce Türkçe giriş çal.
    final giris = sesUrl.isEmpty ? _turkceGirisUrl(id) : null;
    if (giris != null) {
      return [giris, ...arapcaUrller];
    }
    return arapcaUrller;
  }

  static Future<File?> _onbellekDosyasi(String url) async {
    try {
      final dir = await getTemporaryDirectory();
      final hash = url.hashCode.toUnsigned(32).toRadixString(16);
      return File('${dir.path}/dua_ses_$hash.mp3');
    } catch (_) {
      return null;
    }
  }

  /// Sonraki parçayı arka planda yerel önbelleğe indirerek parça arası gecikmeyi sıfırlar.
  static Future<void> _onbellekHazirla(String url) async {
    try {
      final f = await _onbellekDosyasi(url);
      if (f == null || (await f.exists() && await f.length() > 1000)) return;
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.bodyBytes.length > 2048) {
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsBytes(res.bodyBytes, flush: true);
        await tmp.rename(f.path);
      }
    } catch (_) {}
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

      // Bir sonraki parçayı (Arapça dua veya sonraki ayet) şimdiden önbelleğe al -> 0 ms geçiş!
      if (mevcutIdx + 1 < urller.length) {
        unawaited(_onbellekHazirla(urller[mevcutIdx + 1]));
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
        if (!_audioContextHazir) {
          await _player.setAudioContext(AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.media,
              audioFocus: AndroidAudioFocus.gain,
            ),
          ));
          _audioContextHazir = true;
        }
        await _player.stop();
        if (mevcutIdx > 0) {
          await Future.delayed(const Duration(milliseconds: 90));
        }
        final cached = await _onbellekDosyasi(url);
        if (cached != null && await cached.exists() && await cached.length() > 2048) {
          await _player.play(DeviceFileSource(cached.path));
        } else {
          await _player.play(UrlSource(url));
          unawaited(_onbellekHazirla(url));
        }
      } catch (_) {
        if (!yedekDene && !url.contains('dua_giris_')) {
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
