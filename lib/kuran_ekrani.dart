import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'paylasim_karti.dart';
import 'sure_isimleri.dart';

const List<(String, String)> mealDilleri = [
  ('tr.diyanet', 'Türkçe (Diyanet)'),
  ('tr.yazir', 'Türkçe (Elmalılı)'),
  ('en.sahih', 'English (Sahih Intl)'),
  ('de.bubenheim', 'Deutsch'),
  ('fr.hamidullah', 'Français'),
];

const List<double> oynatmaHizlari = [0.75, 1.0, 1.25, 1.5, 2.0];

String _arapcaRakam(int n) {
  const rakamlar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d != null ? rakamlar[d] : c;
  }).join();
}

String _trNorm(String s) {
  return s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u')
      .replaceAll('\'', '');
}

class SureOzet {
  final int numara;
  final String arapcaAd;
  final String turkceAd;
  final int ayetSayisi;

  SureOzet({
    required this.numara,
    required this.arapcaAd,
    required this.turkceAd,
    required this.ayetSayisi,
  });
}

class KuranEkrani extends StatefulWidget {
  const KuranEkrani({super.key});

  @override
  State<KuranEkrani> createState() => _KuranEkraniState();
}

class _KuranEkraniState extends State<KuranEkrani> {
  static const _oneCikanlar = [
    (36, 'Yâsîn'),
    (67, 'Mülk'),
    (48, 'Fetih'),
    (55, 'Rahmân'),
    (56, 'Vâkıa'),
    (18, 'Kehf'),
  ];

  List<SureOzet> _sureler = [];
  bool _yukleniyor = true;
  String? _hata;
  String _arama = '';
  final Set<int> _tamamlananCuzler = {};
  int? _sonSureNo;
  String? _sonSureAd;
  int _hatimHedefGun = 30;

  @override
  void initState() {
    super.initState();
    _sureleriYukle();
    _kayitlariYukle();
  }

  Future<void> _kayitlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList('hatim_cuzler') ?? [];
    setState(() {
      _tamamlananCuzler
        ..clear()
        ..addAll(liste.map(int.parse));
      _sonSureNo = prefs.getInt('son_sure_no');
      _sonSureAd = _sonSureNo != null
          ? sureTurkceAdi(_sonSureNo!, prefs.getString('son_sure_ad') ?? '')
          : prefs.getString('son_sure_ad');
      _hatimHedefGun = prefs.getInt('hatim_hedef_gun') ?? 30;
    });
  }

  Future<void> _cuzDegistir(int cuzNo) async {
    setState(() {
      if (_tamamlananCuzler.contains(cuzNo)) {
        _tamamlananCuzler.remove(cuzNo);
      } else {
        _tamamlananCuzler.add(cuzNo);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'hatim_cuzler',
      _tamamlananCuzler.map((e) => e.toString()).toList(),
    );
  }

  Future<void> _sureleriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final res = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>;
        setState(() {
          _sureler = data.map((e) {
            final no = e['number'] as int;
            return SureOzet(
              numara: no,
              arapcaAd: e['name'] as String,
              turkceAd: sureTurkceAdi(no, e['englishName'] as String),
              ayetSayisi: e['numberOfAyahs'] as int,
            );
          }).toList();
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Sure listesi alınamadı (${res.statusCode}).';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantısı gerekli. Bağlanıp tekrar deneyin.';
        _yukleniyor = false;
      });
    }
  }

  Future<void> _sureAc(SureOzet s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('son_sure_no', s.numara);
    await prefs.setString('son_sure_ad', s.turkceAd);
    setState(() {
      _sonSureNo = s.numara;
      _sonSureAd = s.turkceAd;
    });
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SureDetayEkrani(sure: s)),
    );
  }

  void _numaraIleAc(int no, String ad) {
    final eslesen = _sureler.where((e) => e.numara == no);
    if (eslesen.isNotEmpty) {
      _sureAc(eslesen.first);
    } else {
      _sureAc(
        SureOzet(
          numara: no,
          arapcaAd: '',
          turkceAd: sureTurkceAdi(no, ad),
          ayetSayisi: 0,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = _trNorm(_arama.trim());
    final filtreli = _sureler
        .where(
          (s) =>
              q.isEmpty ||
              _trNorm(s.turkceAd).contains(q) ||
              s.numara.toString() == _arama.trim(),
        )
        .toList();
    final hatimOran = _tamamlananCuzler.length / 30.0;
    final kalanSayfa = (30 - _tamamlananCuzler.length) * 20;
    final gunlukSayfa =
        _hatimHedefGun > 0 ? (kalanSayfa / _hatimHedefGun).ceil() : 20;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Kur'an & Hatim"),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list_alt), text: 'Sureler'),
              Tab(icon: Icon(Icons.auto_stories), text: 'Mushaf'),
              Tab(icon: Icon(Icons.headphones), text: 'Hatim'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: SURELER
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: _oneCikanlar.map((item) {
                      final (no, ad) = item;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.play_arrow, size: 18),
                          label: Text(ad),
                          onPressed: () => _numaraIleAc(no, ad),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (_sonSureNo != null && _sonSureAd != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _numaraIleAc(_sonSureNo!, _sonSureAd!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bookmark, color: Color(0xFFFFD54F)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kaldığınız Yer: $_sonSureNo. $_sonSureAd Suresi',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.white70,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Sure adı veya numarası ara (örn. Bakara, 36)...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _arama = v),
                  ),
                ),
                Expanded(
                  child: _yukleniyor
                      ? const Center(child: CircularProgressIndicator())
                      : _hata != null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_hata!, textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: _sureleriYukle,
                                    child: const Text('Tekrar Dene'),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtreli.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final s = filtreli[i];
                                return Card(
                                  elevation: 0,
                                  color: cs.surfaceContainerHighest,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: cs.primaryContainer,
                                      child: Text(
                                        '${s.numara}',
                                        style: TextStyle(
                                          color: cs.onPrimaryContainer,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      '${s.turkceAd} Suresi',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text('${s.ayetSayisi} ayet • Sesli & Mealli'),
                                    trailing: Text(
                                      s.arapcaAd,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onTap: () => _sureAc(s),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),

            // TAB 2: TAM SAYFA MUSHAF (1-604 SAYFA)
            const _MushafSayfaSekmesi(),

            // TAB 3: HATİM & SESLİ CÜZLER
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${_tamamlananCuzler.length} / 30 Cüz Tamamlandı',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_hatimHedefGun gün hedefi • Günde ~$gunlukSayfa sayfa',
                          style: const TextStyle(
                            color: Color(0xFFE8D5A3),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: hatimOran,
                            minHeight: 10,
                            backgroundColor: Colors.white24,
                            color: const Color(0xFFFFD54F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [15, 30, 60, 90].map((gun) {
                      return ChoiceChip(
                        label: Text('$gun Gün'),
                        selected: _hatimHedefGun == gun,
                        onSelected: (_) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt('hatim_hedef_gun', gun);
                          setState(() => _hatimHedefGun = gun);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.2,
                      ),
                      itemCount: 30,
                      itemBuilder: (context, i) {
                        final cuzNo = i + 1;
                        final bitti = _tamamlananCuzler.contains(cuzNo);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: bitti
                                ? cs.primaryContainer
                                : cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: bitti ? cs.primary : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => _cuzDegistir(cuzNo),
                                child: Icon(
                                  bitti
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: bitti ? cs.primary : cs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _cuzDegistir(cuzNo),
                                  child: Text(
                                    '$cuzNo. Cüz',
                                    style: TextStyle(
                                      fontWeight: bitti
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CuzDetayEkrani(cuzNo: cuzNo),
                                    ),
                                  );
                                },
                                icon: Icon(
                                  Icons.play_circle_fill,
                                  color: cs.primary,
                                ),
                                tooltip: '$cuzNo. Cüzü sesli dinle',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- TAM SAYFA MUSHAF (1 - 604) ----------------

class _MushafAyet {
  final int globalNo;
  final int sureNo;
  final int ayetNo;
  final String arapca;
  final String meal;
  final int cuzNo;

  _MushafAyet({
    required this.globalNo,
    required this.sureNo,
    required this.ayetNo,
    required this.arapca,
    required this.meal,
    required this.cuzNo,
  });
}

class _MushafSayfaSekmesi extends StatefulWidget {
  const _MushafSayfaSekmesi();

  @override
  State<_MushafSayfaSekmesi> createState() => _MushafSayfaSekmesiState();
}

class _MushafSayfaSekmesiState extends State<_MushafSayfaSekmesi> {
  final AudioPlayer _player = AudioPlayer();
  int _sayfa = 1;
  bool _mealsizMod = true;
  String _mealKodu = 'tr.diyanet';
  double _yaziBoyutu = 24;
  double _hiz = 1.0;
  bool _yukleniyor = true;
  String? _hata;
  List<_MushafAyet> _ayetler = [];
  int? _calanIndex;

  @override
  void initState() {
    super.initState();
    _tercihleriYukle();
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      final sonraki = (_calanIndex ?? -1) + 1;
      if (_calanIndex != null && sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _tercihleriYukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _sayfa = (prefs.getInt('mushaf_son_sayfa') ?? 1).clamp(1, 604);
      _mealKodu = prefs.getString('kuran_meal_kodu') ?? 'tr.diyanet';
      _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0;
    });
    await _sayfayiYukle();
  }

  Future<void> _sayfayaGit(int yeniSayfa) async {
    final hedef = yeniSayfa.clamp(1, 604);
    await _durdur();
    setState(() => _sayfa = hedef);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mushaf_son_sayfa', hedef);
    await _sayfayiYukle();
  }

  Future<void> _sayfayiYukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final urlAr = 'https://api.alquran.cloud/v1/page/$_sayfa/quran-uthmani';
      final urlTr = 'https://api.alquran.cloud/v1/page/$_sayfa/$_mealKodu';
      final sonuclar = await Future.wait([
        http.get(Uri.parse(urlAr)).timeout(const Duration(seconds: 14)),
        http.get(Uri.parse(urlTr)).timeout(const Duration(seconds: 14)),
      ]);
      if (sonuclar[0].statusCode == 200 && sonuclar[1].statusCode == 200) {
        final arAyahs =
            (jsonDecode(sonuclar[0].body)['data']['ayahs'] as List<dynamic>);
        final trAyahs =
            (jsonDecode(sonuclar[1].body)['data']['ayahs'] as List<dynamic>);
        final liste = <_MushafAyet>[];
        for (int i = 0; i < arAyahs.length; i++) {
          final a = arAyahs[i] as Map<String, dynamic>;
          final mealText = i < trAyahs.length
              ? (trAyahs[i]['text'] as String? ?? '')
              : '';
          liste.add(
            _MushafAyet(
              globalNo: a['number'] as int,
              sureNo: (a['surah']['number'] as int),
              ayetNo: a['numberInSurah'] as int,
              arapca: a['text'] as String,
              meal: mealText,
              cuzNo: (a['juz'] as int?) ?? 1,
            ),
          );
        }
        if (mounted) {
          setState(() {
            _ayetler = liste;
            _yukleniyor = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hata = 'Sayfa yüklenemedi.';
            _yukleniyor = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hata = 'İnternet bağlantınızı kontrol edin.';
          _yukleniyor = false;
        });
      }
    }
  }

  Future<void> _indeksiCal(int index) async {
    if (index < 0 || index >= _ayetler.length) return;
    final globalNo = _ayetler[index].globalNo;
    try {
      setState(() => _calanIndex = index);
      await _player.play(
        UrlSource(
          'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNo.mp3',
        ),
      );
      await _player.setPlaybackRate(_hiz);
    } catch (_) {
      if (mounted) {
        setState(() => _calanIndex = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses oynatılamadı, interneti kontrol edin.')),
        );
      }
    }
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) {
      await _player.setPlaybackRate(yeni);
    }
  }

  void _sayfaSecDialog() {
    final ctrl = TextEditingController(text: '$_sayfa');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sayfaya Git (1 – 604)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Sayfa numarası',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final s = int.tryParse(ctrl.text.trim()) ?? _sayfa;
              Navigator.pop(ctx);
              _sayfayaGit(s);
            },
            child: const Text('Git'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final okumaIlerleme = _ayetler.isEmpty
        ? _sayfa / 604.0
        : (_calanIndex != null
            ? (_calanIndex! + 1) / _ayetler.length
            : _sayfa / 604.0);
    final ilkSureAdi =
        _ayetler.isNotEmpty ? sureTurkceAdi(_ayetler.first.sureNo) : '';
    final cuzNo = _ayetler.isNotEmpty ? _ayetler.first.cuzNo : 1;

    return Column(
      children: [
        // Renklendirilmiş okuma ilerleme çubuğu
        LinearProgressIndicator(
          value: okumaIlerleme.clamp(0.0, 1.0),
          minHeight: 5,
          backgroundColor: cs.surfaceContainerHighest,
          color: _calanIndex != null
              ? const Color(0xFFC59B27)
              : const Color(0xFF0B5D4B),
        ),
        // Üst kontrol şeridi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _sayfa > 1 ? () => _sayfayaGit(_sayfa - 1) : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Önceki sayfa',
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _sayfaSecDialog,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    children: [
                      Text(
                        'Sayfa $_sayfa / 604',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      if (ilkSureAdi.isNotEmpty)
                        Text(
                          '$ilkSureAdi • $cuzNo. Cüz',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _sayfa < 604 ? () => _sayfayaGit(_sayfa + 1) : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Sonraki sayfa',
              ),
              const Spacer(),
              // Hız butonu
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: Text('${_hiz}x', style: const TextStyle(fontSize: 12)),
                onPressed: _hizDegistir,
              ),
              const SizedBox(width: 4),
              // Oynat / Durdur
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                onPressed: _ayetler.isEmpty
                    ? null
                    : () => _calanIndex != null ? _durdur() : _indeksiCal(0),
                icon: Icon(
                  _calanIndex != null ? Icons.stop : Icons.play_arrow,
                ),
                tooltip: _calanIndex != null ? 'Durdur' : 'Sayfayı sesli dinle',
              ),
            ],
          ),
        ),
        // Mod & Dil & Boyut şeridi
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              FilterChip(
                avatar: Icon(
                  _mealsizMod ? Icons.auto_stories : Icons.translate,
                  size: 16,
                ),
                label: Text(_mealsizMod ? 'Mealsiz Mushaf' : 'Mealli Görünüm'),
                selected: _mealsizMod,
                onSelected: (v) => setState(() => _mealsizMod = v),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Meal dili seç',
                onSelected: (kod) async {
                  setState(() => _mealKodu = kod);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('kuran_meal_kodu', kod);
                  await _sayfayiYukle();
                },
                itemBuilder: (_) => mealDilleri
                    .map((d) => PopupMenuItem(value: d.$1, child: Text(d.$2)))
                    .toList(),
                child: Chip(
                  avatar: const Icon(Icons.language, size: 16),
                  label: Text(
                    mealDilleri
                        .firstWhere((e) => e.$1 == _mealKodu,
                            orElse: () => mealDilleri.first)
                        .$2,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(
                  () => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 36),
                ),
                icon: const Icon(Icons.text_decrease, size: 20),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(
                  () => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 36),
                ),
                icon: const Icon(Icons.text_increase, size: 20),
              ),
            ],
          ),
        ),
        Expanded(
          child: _yukleniyor
              ? const Center(child: CircularProgressIndicator())
              : _hata != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_hata!),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _sayfayiYukle,
                            child: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    )
                  : _mealsizMod
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: koyu
                                  ? const Color(0xFF14211D)
                                  : const Color(0xFFFDF8EC),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFC59B27).withValues(alpha: 0.55),
                                width: 1.5,
                              ),
                            ),
                            child: RichText(
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.justify,
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: _yaziBoyutu,
                                  height: 2.05,
                                  color: koyu
                                      ? const Color(0xFFF3EFE6)
                                      : const Color(0xFF1A221F),
                                ),
                                children: List.generate(_ayetler.length, (i) {
                                  final a = _ayetler[i];
                                  final aktif = _calanIndex == i;
                                  return TextSpan(
                                    children: [
                                      if (a.ayetNo == 1)
                                        TextSpan(
                                          text:
                                              '\n﴿ ${sureTurkceAdi(a.sureNo)} Suresi ﴾\n',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0B5D4B),
                                            backgroundColor:
                                                const Color(0xFFF0C75E)
                                                    .withValues(alpha: 0.25),
                                          ),
                                        ),
                                      TextSpan(
                                        text: '${a.arapca} ',
                                        style: aktif
                                            ? TextStyle(
                                                backgroundColor:
                                                    const Color(0xFFF0C75E)
                                                        .withValues(alpha: 0.35),
                                                color: koyu
                                                    ? Colors.white
                                                    : const Color(0xFF062E25),
                                              )
                                            : null,
                                      ),
                                      TextSpan(
                                        text: '﴿${_arapcaRakam(a.ayetNo)}﴾ ',
                                        style: TextStyle(
                                          fontSize: _yaziBoyutu * 0.78,
                                          color: const Color(0xFFC59B27),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: _ayetler.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final a = _ayetler[i];
                            final caliyor = _calanIndex == i;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: caliyor
                                    ? cs.primaryContainer
                                    : cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                                border: caliyor
                                    ? Border.all(
                                        color: const Color(0xFFC59B27),
                                        width: 1.8,
                                      )
                                    : null,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${sureTurkceAdi(a.sureNo)} • ${a.ayetNo}. Ayet',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: cs.primary,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => paylasimKartiGoster(
                                          context: context,
                                          kategori: '${sureTurkceAdi(a.sureNo)} Suresi',
                                          arapca: a.arapca,
                                          metin: a.meal,
                                          kaynak:
                                              '${sureTurkceAdi(a.sureNo)}, ${a.ayetNo}',
                                        ),
                                        icon: const Icon(Icons.share, size: 18),
                                      ),
                                      IconButton.filledTonal(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            caliyor ? _durdur() : _indeksiCal(i),
                                        icon: Icon(
                                          caliyor ? Icons.stop : Icons.volume_up,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    a.arapca,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontSize: _yaziBoyutu,
                                      height: 1.85,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    a.meal,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(height: 1.5),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

// ---------------- SURE DETAY EKRANI ----------------

class SureDetayEkrani extends StatefulWidget {
  final SureOzet sure;
  const SureDetayEkrani({super.key, required this.sure});

  @override
  State<SureDetayEkrani> createState() => _SureDetayEkraniState();
}

class _SureDetayEkraniState extends State<SureDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  List<(int, int, String, String)> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  double _yaziBoyutu = 24;
  double _hiz = 1.0;
  bool _mealsiz = false;
  String _mealKodu = 'tr.diyanet';
  int? _calanIndex;

  @override
  void initState() {
    super.initState();
    _baslat();
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      final sonraki = (_calanIndex ?? -1) + 1;
      if (_calanIndex != null && sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  Future<void> _baslat() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _mealKodu = prefs.getString('kuran_meal_kodu') ?? 'tr.diyanet';
      _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0;
    });
    await _yukle();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _indeksiCal(int index) async {
    if (index < 0 || index >= _ayetler.length) return;
    final globalNo = _ayetler[index].$1;
    try {
      setState(() => _calanIndex = index);
      await _player.play(
        UrlSource(
          'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNo.mp3',
        ),
      );
      await _player.setPlaybackRate(_hiz);
    } catch (_) {
      if (mounted) {
        setState(() => _calanIndex = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses oynatılamadı, interneti kontrol edin.')),
        );
      }
    }
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) {
      await _player.setPlaybackRate(yeni);
    }
  }

  Future<void> _yukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final url =
          'https://api.alquran.cloud/v1/surah/${widget.sure.numara}/editions/quran-uthmani,$_mealKodu';
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final editions = json['data'] as List<dynamic>;
        final arapca = editions[0]['ayahs'] as List<dynamic>;
        final meal = editions[1]['ayahs'] as List<dynamic>;
        final liste = <(int, int, String, String)>[];
        for (int i = 0; i < arapca.length; i++) {
          liste.add((
            arapca[i]['number'] as int,
            arapca[i]['numberInSurah'] as int,
            arapca[i]['text'] as String,
            meal[i]['text'] as String,
          ));
        }
        setState(() {
          _ayetler = liste;
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Sure yüklenemedi.';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantınızı kontrol edin.';
        _yukleniyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final sureAd = sureTurkceAdi(widget.sure.numara, widget.sure.turkceAd);
    final ilerleme = (_calanIndex != null && _ayetler.isNotEmpty)
        ? (_calanIndex! + 1) / _ayetler.length
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.sure.numara}. $sureAd Suresi'),
        actions: [
          if (!_yukleniyor && _ayetler.isNotEmpty) ...[
            TextButton(
              onPressed: _hizDegistir,
              child: Text(
                '${_hiz}x',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              onPressed: () =>
                  _calanIndex != null ? _durdur() : _indeksiCal(0),
              icon: Icon(
                _calanIndex != null
                    ? Icons.stop_circle
                    : Icons.play_circle_fill,
              ),
              tooltip: _calanIndex != null ? 'Durdur' : 'Tüm sureyi sırayla dinle',
            ),
          ],
          PopupMenuButton<String>(
            tooltip: 'Meal dili seç',
            icon: const Icon(Icons.language),
            onSelected: (kod) async {
              setState(() => _mealKodu = kod);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('kuran_meal_kodu', kod);
              await _yukle();
            },
            itemBuilder: (_) => mealDilleri
                .map((d) => PopupMenuItem(value: d.$1, child: Text(d.$2)))
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Renklendirilmiş okuma çubuğu
          LinearProgressIndicator(
            value: ilerleme,
            minHeight: 5,
            backgroundColor: cs.surfaceContainerHighest,
            color: const Color(0xFFC59B27),
          ),
          // Araç çubuğu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _mealsiz ? Icons.auto_stories : Icons.translate,
                    size: 16,
                  ),
                  label: Text(_mealsiz ? 'Mealsiz Mushaf' : 'Arapça + Meal'),
                  selected: _mealsiz,
                  onSelected: (v) => setState(() => _mealsiz = v),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                    () => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 38),
                  ),
                  icon: const Icon(Icons.text_decrease),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                    () => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 38),
                  ),
                  icon: const Icon(Icons.text_increase),
                ),
              ],
            ),
          ),
          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator())
                : _hata != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_hata!),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _yukle,
                              child: const Text('Tekrar Dene'),
                            ),
                          ],
                        ),
                      )
                    : _mealsiz
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.all(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: koyu
                                    ? const Color(0xFF14211D)
                                    : const Color(0xFFFDF8EC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFC59B27)
                                      .withValues(alpha: 0.55),
                                  width: 1.5,
                                ),
                              ),
                              child: RichText(
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.justify,
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: _yaziBoyutu,
                                    height: 2.05,
                                    color: koyu
                                        ? const Color(0xFFF3EFE6)
                                        : const Color(0xFF1A221F),
                                  ),
                                  children: List.generate(_ayetler.length, (i) {
                                    final (_, no, ar, _) = _ayetler[i];
                                    final aktif = _calanIndex == i;
                                    return TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '$ar ',
                                          style: aktif
                                              ? TextStyle(
                                                  backgroundColor:
                                                      const Color(0xFFF0C75E)
                                                          .withValues(alpha: 0.35),
                                                  color: koyu
                                                      ? Colors.white
                                                      : const Color(0xFF062E25),
                                                )
                                              : null,
                                        ),
                                        TextSpan(
                                          text: '﴿${_arapcaRakam(no)}﴾ ',
                                          style: TextStyle(
                                            fontSize: _yaziBoyutu * 0.78,
                                            color: const Color(0xFFC59B27),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _ayetler.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final (_, no, ar, tr) = _ayetler[i];
                              final caliyor = _calanIndex == i;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: caliyor
                                      ? cs.primaryContainer
                                      : cs.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: caliyor
                                      ? Border.all(
                                          color: const Color(0xFFC59B27),
                                          width: 1.8,
                                        )
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: cs.primary,
                                          child: Text(
                                            '$no',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: cs.onPrimary,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => paylasimKartiGoster(
                                            context: context,
                                            kategori: '$sureAd Suresi',
                                            arapca: ar,
                                            metin: tr,
                                            kaynak: '$sureAd, $no',
                                          ),
                                          icon: const Icon(Icons.share, size: 18),
                                          tooltip: 'Kart olarak paylaş',
                                        ),
                                        IconButton.filledTonal(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () =>
                                              caliyor ? _durdur() : _indeksiCal(i),
                                          icon: Icon(
                                            caliyor
                                                ? Icons.stop
                                                : Icons.volume_up,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      ar,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontSize: _yaziBoyutu,
                                        height: 1.85,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      tr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(height: 1.5),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

// ---------------- CÜZ DETAY EKRANI ----------------

class CuzDetayEkrani extends StatefulWidget {
  final int cuzNo;
  const CuzDetayEkrani({super.key, required this.cuzNo});

  @override
  State<CuzDetayEkrani> createState() => _CuzDetayEkraniState();
}

class _CuzDetayEkraniState extends State<CuzDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  List<(int, String, int, String)> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  int? _calanIndex;
  double _hiz = 1.0;

  @override
  void initState() {
    super.initState();
    _baslat();
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      final sonraki = (_calanIndex ?? -1) + 1;
      if (_calanIndex != null && sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  Future<void> _baslat() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0);
    await _yukle();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    try {
      final url =
          'https://api.alquran.cloud/v1/juz/${widget.cuzNo}/quran-uthmani';
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final ayahs = (json['data']['ayahs'] as List<dynamic>);
        setState(() {
          _ayetler = ayahs.map((a) {
            final sNo = a['surah']['number'] as int;
            return (
              a['number'] as int,
              sureTurkceAdi(sNo, a['surah']['englishName'] as String),
              a['numberInSurah'] as int,
              a['text'] as String,
            );
          }).toList();
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Cüz yüklenemedi.';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantınızı kontrol edin.';
        _yukleniyor = false;
      });
    }
  }

  Future<void> _indeksiCal(int index) async {
    final globalNo = _ayetler[index].$1;
    setState(() => _calanIndex = index);
    await _player.play(
      UrlSource(
        'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNo.mp3',
      ),
    );
    await _player.setPlaybackRate(_hiz);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) {
      await _player.setPlaybackRate(yeni);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ilerleme = (_calanIndex != null && _ayetler.isNotEmpty)
        ? (_calanIndex! + 1) / _ayetler.length
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.cuzNo}. Cüz (Sesli)'),
        actions: [
          if (!_yukleniyor && _ayetler.isNotEmpty) ...[
            TextButton(
              onPressed: _hizDegistir,
              child: Text(
                '${_hiz}x',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              onPressed: () async {
                if (_calanIndex != null) {
                  await _player.stop();
                  setState(() => _calanIndex = null);
                } else {
                  _indeksiCal(0);
                }
              },
              icon: Icon(
                _calanIndex != null
                    ? Icons.stop_circle
                    : Icons.play_circle_fill,
              ),
              tooltip: 'Cüzü baştan dinle',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: ilerleme,
            minHeight: 5,
            backgroundColor: cs.surfaceContainerHighest,
            color: const Color(0xFFC59B27),
          ),
          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator())
                : _hata != null
                    ? Center(child: Text(_hata!))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _ayetler.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final (_, sureAd, no, ar) = _ayetler[i];
                          final caliyor = _calanIndex == i;
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: caliyor
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                              border: caliyor
                                  ? Border.all(
                                      color: const Color(0xFFC59B27),
                                      width: 1.6,
                                    )
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '$sureAd • $no',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: cs.primary,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () async {
                                        if (caliyor) {
                                          await _player.stop();
                                          setState(() => _calanIndex = null);
                                        } else {
                                          _indeksiCal(i);
                                        }
                                      },
                                      icon: Icon(
                                        caliyor ? Icons.stop : Icons.volume_up,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  ar,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    height: 1.85,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
