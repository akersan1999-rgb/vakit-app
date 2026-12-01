import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SureOzet {
  final int numara;
  final String arapcaAd;
  final String latinAd;
  final int ayetSayisi;

  SureOzet({
    required this.numara,
    required this.arapcaAd,
    required this.latinAd,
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
    (36, 'Yasin'),
    (67, 'Mülk'),
    (48, 'Fetih'),
    (55, 'Rahman'),
    (56, 'Vakıa'),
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
      _sonSureAd = prefs.getString('son_sure_ad');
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
          _sureler = data
              .map(
                (e) => SureOzet(
                  numara: e['number'] as int,
                  arapcaAd: e['name'] as String,
                  latinAd: e['englishName'] as String,
                  ayetSayisi: e['numberOfAyahs'] as int,
                ),
              )
              .toList();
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
    await prefs.setString('son_sure_ad', s.latinAd);
    setState(() {
      _sonSureNo = s.numara;
      _sonSureAd = s.latinAd;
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
      _sureAc(SureOzet(numara: no, arapcaAd: '', latinAd: ad, ayetSayisi: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtreli = _sureler
        .where(
          (s) =>
              s.latinAd.toLowerCase().contains(_arama.toLowerCase()) ||
              s.numara.toString() == _arama.trim(),
        )
        .toList();
    final hatimOran = _tamamlananCuzler.length / 30.0;
    final kalanSayfa = (30 - _tamamlananCuzler.length) * 20;
    final gunlukSayfa =
        _hatimHedefGun > 0 ? (kalanSayfa / _hatimHedefGun).ceil() : 20;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Kur'an & Hatim"),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book), text: 'Sureler & Yasin'),
              Tab(icon: Icon(Icons.headphones), text: 'Hatim (Sesli Cüz)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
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
                                'Kaldığın Yer: $_sonSureNo. $_sonSureAd Suresi',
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
                      hintText: 'Sure adı veya numarası ara...',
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
                                      s.latinAd,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text('${s.ayetSayisi} ayet • Sesli'),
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
  int? _calanIndex;

  @override
  void initState() {
    super.initState();
    _yukle();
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

  Future<void> _yukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final url =
          'https://api.alquran.cloud/v1/surah/${widget.sure.numara}/editions/quran-uthmani,tr.diyanet';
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
        _hata = 'İnternet bağlantısı kontrol edin.';
        _yukleniyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.sure.numara}. ${widget.sure.latinAd}'),
        actions: [
          if (!_yukleniyor && _ayetler.isNotEmpty)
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
          IconButton(
            onPressed: () =>
                setState(() => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 38)),
            icon: const Icon(Icons.text_decrease),
          ),
          IconButton(
            onPressed: () =>
                setState(() => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 38)),
            icon: const Icon(Icons.text_increase),
          ),
        ],
      ),
      body: _yukleniyor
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
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _ayetler.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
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
                            ? Border.all(color: cs.primary, width: 1.5)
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
                              IconButton.filledTonal(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    caliyor ? _durdur() : _indeksiCal(i),
                                icon: Icon(
                                  caliyor ? Icons.stop : Icons.volume_up,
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
    );
  }
}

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

  @override
  void initState() {
    super.initState();
    _yukle();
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
          _ayetler = ayahs
              .map(
                (a) => (
                  a['number'] as int,
                  (a['surah']['englishName'] as String),
                  a['numberInSurah'] as int,
                  a['text'] as String,
                ),
              )
              .toList();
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
        _hata = 'İnternet bağlantısı kontrol edin.';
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
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.cuzNo}. Cüz (Sesli)'),
        actions: [
          if (!_yukleniyor && _ayetler.isNotEmpty)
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
      ),
      body: _yukleniyor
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
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                '$sureAd • Ayet $no',
                                style: Theme.of(context).textTheme.labelMedium,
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
                            style: const TextStyle(fontSize: 22, height: 1.8),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
