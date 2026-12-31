import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'tema.dart';

const Map<int, String> turkceSureIsimleri = {
  1: 'Fâtiha',
  2: 'Bakara',
  3: 'Âl-i İmrân',
  4: 'Nisâ',
  5: 'Mâide',
  6: 'En\'âm',
  7: 'A\'râf',
  8: 'Enfâl',
  9: 'Tevbe',
  10: 'Yûnus',
  11: 'Hûd',
  12: 'Yûsuf',
  13: 'Ra\'d',
  14: 'İbrâhîm',
  15: 'Hicr',
  16: 'Nahl',
  17: 'İsrâ',
  18: 'Kehf',
  19: 'Meryem',
  20: 'Tâhâ',
  21: 'Enbiyâ',
  22: 'Hac',
  23: 'Mü\'minûn',
  24: 'Nûr',
  25: 'Furkân',
  26: 'Şuarâ',
  27: 'Neml',
  28: 'Kasas',
  29: 'Ankebût',
  30: 'Rûm',
  31: 'Lokmân',
  32: 'Secde',
  33: 'Ahzâb',
  34: 'Sebe\'',
  35: 'Fâtır',
  36: 'Yâsîn',
  37: 'Sâffât',
  38: 'Sâd',
  39: 'Zümer',
  40: 'Mü\'min',
  41: 'Fussilet',
  42: 'Şûrâ',
  43: 'Zuhruf',
  44: 'Duhân',
  45: 'Câsiye',
  46: 'Ahkâf',
  47: 'Muhammed',
  48: 'Fetih',
  49: 'Hucurât',
  50: 'Kâf',
  51: 'Zâriyât',
  52: 'Tûr',
  53: 'Necm',
  54: 'Kamer',
  55: 'Rahmân',
  56: 'Vâkıa',
  57: 'Hadîd',
  58: 'Mücâdele',
  59: 'Haşr',
  60: 'Mümtehine',
  61: 'Saf',
  62: 'Cuma',
  63: 'Münâfikûn',
  64: 'Teğâbün',
  65: 'Talâk',
  66: 'Tahrîm',
  67: 'Mülk',
  68: 'Kalem',
  69: 'Hâkka',
  70: 'Meâric',
  71: 'Nûh',
  72: 'Cin',
  73: 'Müzzemmil',
  74: 'Müddessir',
  75: 'Kıyâmet',
  76: 'İnsân',
  77: 'Mürselât',
  78: 'Nebe\'',
  79: 'Nâziât',
  80: 'Abese',
  81: 'Tekvîr',
  82: 'İnfitâr',
  83: 'Mutaffifîn',
  84: 'İnşikâk',
  85: 'Bürûc',
  86: 'Târık',
  87: 'A\'lâ',
  88: 'Gâşiye',
  89: 'Fecr',
  90: 'Beled',
  91: 'Şems',
  92: 'Leyl',
  93: 'Duhâ',
  94: 'İnşirâh',
  95: 'Tîn',
  96: 'Alak',
  97: 'Kadir',
  98: 'Beyyine',
  99: 'Zilzâl',
  100: 'Âdiyât',
  101: 'Kâria',
  102: 'Tekâsür',
  103: 'Asr',
  104: 'Hümeze',
  105: 'Fîl',
  106: 'Kureyş',
  107: 'Mâûn',
  108: 'Kevser',
  109: 'Kâfirûn',
  110: 'Nasr',
  111: 'Tebbet',
  112: 'İhlâs',
  113: 'Felak',
  114: 'Nâs',
};

String sureTurkceAdi(int numara, [String yedek = '']) {
  return turkceSureIsimleri[numara] ?? yedek;
}


class _YasinAyet {
  final int no;
  final String arapca;
  final String okunus;
  final String mealTr;
  final String mealEn;
  final String sesUrl;

  const _YasinAyet({
    required this.no,
    required this.arapca,
    required this.okunus,
    required this.mealTr,
    required this.mealEn,
    required this.sesUrl,
  });

  Map<String, dynamic> toJson() => {
        'no': no,
        'ar': arapca,
        'ok': okunus,
        'tr': mealTr,
        'en': mealEn,
        'ses': sesUrl,
      };

  factory _YasinAyet.fromJson(Map<String, dynamic> j) => _YasinAyet(
        no: (j['no'] as num?)?.toInt() ?? 1,
        arapca: (j['ar'] ?? '').toString(),
        okunus: (j['ok'] ?? '').toString(),
        mealTr: (j['tr'] ?? '').toString(),
        mealEn: (j['en'] ?? '').toString(),
        sesUrl: (j['ses'] ?? '').toString(),
      );
}

/// Yâsîn-i Şerif (36. Sure - 83 Ayet):
/// - Arapça metin (Uthmani), Türkçe okunuş, Diyanet Türkçe meali (+ İngilizce meal)
/// - Ayet bazlı sesli dinleme (Alafasy), okunan ayet canlı işaretleme ve otomatik kaydırma
/// - Ayarlanabilir yazı boyutu ve kalınan ayet kaydı (çevrimdışı önbellekli)
class YasinEkrani extends StatefulWidget {
  const YasinEkrani({super.key});

  @override
  State<YasinEkrani> createState() => _YasinEkraniState();
}

class _YasinEkraniState extends State<YasinEkrani> {
  static const String _cacheKey = 'yasin_cache_v1';
  static const String _kalinanKey = 'yasin_kalinan_ayet_v1';
  static const String _boyutKey = 'yasin_yazi_boyutu_v1';

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  final Map<int, GlobalKey> _ayetKeyleri = {};

  List<_YasinAyet> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  bool _okunusGoster = true;
  bool _mealGoster = true;
  double _arapcaBoyut = 26;
  int _kalinanAyet = 1;
  int? _calanAyet;
  bool _oynatiliyor = false;

  @override
  void initState() {
    super.initState();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      final suAn = _calanAyet;
      if (suAn != null && suAn < _ayetler.length) {
        _ayetiCal(suAn + 1);
      } else {
        setState(() {
          _oynatiliyor = false;
          _calanAyet = null;
        });
      }
    });
    _baslat();
  }

  @override
  void dispose() {
    _bitisSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _baslat() async {
    final prefs = await SharedPreferences.getInstance();
    _kalinanAyet = prefs.getInt(_kalinanKey) ?? 1;
    _arapcaBoyut = prefs.getDouble(_boyutKey) ?? 26;

    final ham = prefs.getString(_cacheKey);
    if (ham != null && ham.isNotEmpty) {
      try {
        final list = (jsonDecode(ham) as List)
            .map((e) => _YasinAyet.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (list.length == 83) {
          if (!mounted) return;
          setState(() {
            _ayetler = list;
            _yukleniyor = false;
            _hata = null;
          });
          return;
        }
      } catch (_) {}
    }
    await _internettenYukle();
  }

  Future<void> _internettenYukle() async {
    if (mounted) {
      setState(() {
        _yukleniyor = true;
        _hata = null;
      });
    }
    try {
      final url = Uri.parse(
        'https://api.alquran.cloud/v1/surah/36/editions/quran-uthmani,tr.transliteration,tr.diyanet,en.sahih,ar.alafasy',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final data = body['data'] as List;
      final arAyahs = (data[0]['ayahs'] as List);
      final okAyahs = (data[1]['ayahs'] as List);
      final trAyahs = (data[2]['ayahs'] as List);
      final enAyahs = (data[3]['ayahs'] as List);
      final sesAyahs = (data[4]['ayahs'] as List);

      final liste = <_YasinAyet>[];
      for (int i = 0; i < arAyahs.length; i++) {
        liste.add(_YasinAyet(
          no: (arAyahs[i]['numberInSurah'] as num).toInt(),
          arapca: (arAyahs[i]['text'] ?? '').toString(),
          okunus: i < okAyahs.length ? (okAyahs[i]['text'] ?? '').toString() : '',
          mealTr: i < trAyahs.length ? (trAyahs[i]['text'] ?? '').toString() : '',
          mealEn: i < enAyahs.length ? (enAyahs[i]['text'] ?? '').toString() : '',
          sesUrl: i < sesAyahs.length ? (sesAyahs[i]['audio'] ?? '').toString() : '',
        ));
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(liste.map((e) => e.toJson()).toList()));

      if (!mounted) return;
      setState(() {
        _ayetler = liste;
        _yukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _hata = DilServisi.kod == 'en'
            ? 'Could not load Surah Yasin. Please check your connection.'
            : (DilServisi.kod == 'ar'
                ? 'تعذر تحميل سورة يس. يرجى التحقق من الاتصال.'
                : 'Yâsîn-i Şerif yüklenemedi. İnternet bağlantınızı kontrol edin.');
      });
    }
  }

  Future<void> _kalinanKaydet(int ayetNo, {bool bildir = false}) async {
    setState(() => _kalinanAyet = ayetNo);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kalinanKey, ayetNo);
    if (bildir && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            DilServisi.kod == 'en'
                ? 'Saved verse $ayetNo as bookmark.'
                : (DilServisi.kod == 'ar'
                    ? 'تم حفظ الآية $ayetNo كعلامة مرجعية.'
                    : '$ayetNo. ayet kalınan yer olarak kaydedildi.'),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _boyutDegistir(double delta) async {
    final yeni = (_arapcaBoyut + delta).clamp(18.0, 40.0);
    setState(() => _arapcaBoyut = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_boyutKey, yeni);
  }

  void _ayeteKaydir(int ayetNo) {
    final key = _ayetKeyleri[ayetNo];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        alignment: 0.18,
      );
    }
  }

  Future<void> _ayetiCal(int ayetNo) async {
    if (_ayetler.isEmpty || ayetNo < 1 || ayetNo > _ayetler.length) return;
    final ayet = _ayetler[ayetNo - 1];
    if (ayet.sesUrl.isEmpty) return;
    try {
      await _player.stop();
      setState(() {
        _calanAyet = ayetNo;
        _oynatiliyor = true;
      });
      await _kalinanKaydet(ayetNo);
      WidgetsBinding.instance.addPostFrameCallback((_) => _ayeteKaydir(ayetNo));
      await _player.play(UrlSource(ayet.sesUrl));
    } catch (_) {
      if (!mounted) return;
      setState(() => _oynatiliyor = false);
    }
  }

  Future<void> _oynatDuraklat() async {
    if (_oynatiliyor) {
      await _player.pause();
      setState(() => _oynatiliyor = false);
    } else if (_calanAyet != null) {
      await _player.resume();
      setState(() => _oynatiliyor = true);
    } else {
      await _ayetiCal(_kalinanAyet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dil = DilServisi.kod;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          DilServisi.t('menu_yasin'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Yazı Küçült',
            onPressed: () => _boyutDegistir(-2),
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          IconButton(
            tooltip: 'Yazı Büyüt',
            onPressed: () => _boyutDegistir(2),
            icon: const Icon(Icons.text_increase_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Üst kontrol çubuğu: Kalınan ayet + Okunuş / Meal anahtarları
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.bookmark_rounded, size: 16),
                    label: Text(
                      dil == 'en'
                          ? 'Resume: Verse $_kalinanAyet'
                          : (dil == 'ar' ? 'المتابعة: الآية $_kalinanAyet' : 'Kaldığım Yer: $_kalinanAyet. Ayet'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    onPressed: () => _ayeteKaydir(_kalinanAyet),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(
                      dil == 'en' ? 'Transliteration' : (dil == 'ar' ? 'النطق' : 'Okunuş'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _okunusGoster,
                    onSelected: (v) => setState(() => _okunusGoster = v),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(
                      dil == 'en' ? 'Translation' : (dil == 'ar' ? 'المعنى' : 'Diyanet Meali'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _mealGoster,
                    onSelected: (v) => setState(() => _mealGoster = v),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _yukleniyor
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(DilServisi.t('yukleniyor')),
                      ],
                    ),
                  )
                : _hata != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.cloud_off_rounded, size: 44, color: cs.error),
                              const SizedBox(height: 12),
                              Text(_hata!, textAlign: TextAlign.center),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _internettenYukle,
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(DilServisi.t('tekrar_dene')),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                        itemCount: _ayetler.length + 1,
                        itemBuilder: (context, idx) {
                          if (idx == _ayetler.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: HuzurKart(
                                child: Text(
                                  dil == 'en'
                                      ? 'Source: AlQuran Cloud (Uthmani text, Diyanet / Sahih International translation, Mishary Alafasy audio). Scholar verification before publication is recommended.'
                                      : (dil == 'ar'
                                          ? 'المصدر: AlQuran Cloud (الرسم العثماني وتلاوة مشاري العفاسي). يُنصح بمراجعة مختص قبل النشر.'
                                          : 'Kaynak: AlQuran Cloud (Osmanlı hattı Arapça metin, Diyanet İşleri Başkanlığı meali, Mishary Alafasy tilaveti). Yayına almadan önce ehil bir kişi tarafından kontrol edilmesi tavsiye edilir.'),
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.4),
                                ),
                              ),
                            );
                          }
                          final a = _ayetler[idx];
                          final key = _ayetKeyleri.putIfAbsent(a.no, () => GlobalKey());
                          final caliyorMu = _calanAyet == a.no;
                          final kalinanMi = _kalinanAyet == a.no;

                          return Container(
                            key: key,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: caliyorMu
                                  ? cs.primary.withValues(alpha: 0.12)
                                  : cs.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: caliyorMu
                                    ? cs.primary
                                    : (kalinanMi
                                        ? HuzurTema.altin
                                        : cs.outlineVariant.withValues(alpha: 0.45)),
                                width: caliyorMu ? 1.8 : 1.0,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: caliyorMu
                                            ? cs.primary
                                            : cs.primary.withValues(alpha: 0.14),
                                        child: Text(
                                          '${a.no}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: caliyorMu ? cs.onPrimary : cs.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (caliyorMu)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: cs.primary.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            dil == 'en'
                                                ? 'Now Playing'
                                                : (dil == 'ar' ? 'يُتلى الآن' : 'Okunuyor'),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: cs.primary,
                                            ),
                                          ),
                                        ),
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Kaldığım Yer İşaretle',
                                        onPressed: () => _kalinanKaydet(a.no, bildir: true),
                                        icon: Icon(
                                          kalinanMi ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                          color: kalinanMi ? HuzurTema.altin : cs.onSurfaceVariant,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Dinle',
                                        onPressed: () {
                                          if (caliyorMu && _oynatiliyor) {
                                            _oynatDuraklat();
                                          } else {
                                            _ayetiCal(a.no);
                                          }
                                        },
                                        icon: Icon(
                                          (caliyorMu && _oynatiliyor)
                                              ? Icons.pause_circle_filled_rounded
                                              : Icons.play_circle_fill_rounded,
                                          color: cs.primary,
                                          size: 24,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text(
                                      a.arapca,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontFamily: 'MushafNaskh',
                                        fontSize: _arapcaBoyut,
                                        height: 2.05,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (_okunusGoster && a.okunus.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      a.okunus,
                                      style: TextStyle(
                                        fontSize: (_arapcaBoyut * 0.56).clamp(13.0, 20.0),
                                        fontStyle: FontStyle.italic,
                                        color: cs.primary,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                  if (_mealGoster) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      dil == 'en' && a.mealEn.isNotEmpty ? a.mealEn : a.mealTr,
                                      style: TextStyle(
                                        fontSize: (_arapcaBoyut * 0.56).clamp(13.0, 20.0),
                                        color: cs.onSurfaceVariant,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          // Alt Ses Oynatıcı Çubuğu
          if (_ayetler.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4))),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _calanAyet != null
                            ? '${DilServisi.t('menu_yasin')} • $_calanAyet / 83'
                            : '${DilServisi.t('menu_yasin')} • 83 Ayet',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        final hedef = ((_calanAyet ?? _kalinanAyet) - 1).clamp(1, 83);
                        _ayetiCal(hedef);
                      },
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _oynatDuraklat,
                      icon: Icon(_oynatiliyor ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      label: Text(_oynatiliyor
                          ? (dil == 'en' ? 'Pause' : (dil == 'ar' ? 'إيقاف' : 'Duraklat'))
                          : (dil == 'en' ? 'Listen' : (dil == 'ar' ? 'استماع' : 'Dinle'))),
                    ),
                    IconButton(
                      onPressed: () {
                        final hedef = ((_calanAyet ?? _kalinanAyet) + 1).clamp(1, 83);
                        _ayetiCal(hedef);
                      },
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
