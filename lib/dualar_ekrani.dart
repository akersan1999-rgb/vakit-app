import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DuaItem {
  final String id;
  final String kategori;
  final String baslik;
  final String arapca;
  final String okunus;
  final String anlam;
  final String kaynak;

  const DuaItem({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.arapca,
    required this.okunus,
    required this.anlam,
    required this.kaynak,
  });
}

class DualarEkrani extends StatefulWidget {
  const DualarEkrani({super.key});

  @override
  State<DualarEkrani> createState() => _DualarEkraniState();
}

class _DualarEkraniState extends State<DualarEkrani> {
  static const _dualar = [
    DuaItem(
      id: 'rabbena',
      kategori: 'Namaz',
      baslik: 'Rabbena Atina Duası',
      arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      okunus: 'Rabbenâ âtinâ fid-dünyâ haseneten ve fil-âhireti haseneten ve kınâ azâben-nâr.',
      anlam: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
      kaynak: 'Bakara, 201',
    ),
    DuaItem(
      id: 'sabah',
      kategori: 'Sabah-Akşam',
      baslik: 'Sabah Korunma Duası',
      arapca: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      okunus: 'Bismillâhillezî lâ yedurru measmihî şey\'ün fil-ardı velâ fis-semâi ve hüves-semîul alîm.',
      anlam: 'İsmiyle yerde ve gökte hiçbir şeyin zarar veremeyeceği Allah\'ın adıyla. O, hakkıyla işiten ve bilendir.',
      kaynak: 'Ebû Dâvûd, Edeb 110',
    ),
    DuaItem(
      id: 'sifa',
      kategori: 'Şifa & Huzur',
      baslik: 'Şifa Duası',
      arapca: 'اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَأْسَ اشْفِ أَنْتَ الشَّافِي لَا شِفَاءَ إِلَّا شِفَاؤُكَ',
      okunus: 'Allâhümme rabben-nâsi ezhibil-be\'se, işfi enteş-şâfî, lâ şifâe illâ şifâüke.',
      anlam: 'Ey insanların Rabbi olan Allah\'ım! Sıkıntıyı gider, şifa ver. Şifa veren ancak Sensin.',
      kaynak: 'Buhârî, Tıb 38',
    ),
    DuaItem(
      id: 'sikinti',
      kategori: 'Şifa & Huzur',
      baslik: 'Sıkıntı ve Ferahlık Duası',
      arapca: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
      okunus: 'Lâ ilâhe illâ ente sübhâneke innî küntü minez-zâlimîn.',
      anlam: 'Senden başka ilah yoktur. Seni tüm noksanlardan tenzih ederim. Gerçekten ben nefsime zulmedenlerden oldum.',
      kaynak: 'Enbiyâ, 87',
    ),
    DuaItem(
      id: 'ilim',
      kategori: 'Rızık & İlim',
      baslik: 'İlim ve Bereket Duası',
      arapca: 'رَبِّ زِدْنِي عِلْمًا',
      okunus: 'Rabbi zidnî ilmen.',
      anlam: 'Rabbim! İlmimi artır.',
      kaynak: 'Tâhâ, 114',
    ),
    DuaItem(
      id: 'yolculuk',
      kategori: 'Yolculuk',
      baslik: 'Yolculuk Duası',
      arapca: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ',
      okunus: 'Sübhânellezî sahhara lenâ hâzâ ve mâ künnâ lehû mukrinîn ve innâ ilâ rabbinâ lemünkalibûn.',
      anlam: 'Bunu bizim hizmetimize veren Allah\'ı tesbih ederiz. Biz buna güç yetiremezdik. Şüphesiz biz Rabbimize döneceğiz.',
      kaynak: 'Zuhruf, 13-14',
    ),
  ];

  static const _hazirZikirler = [
    ('Sübhanallah', 33),
    ('Elhamdülillah', 33),
    ('Allahu Ekber', 33),
    ('Lâ ilâhe illallah', 100),
    ('Estağfirullah', 100),
  ];

  final Set<String> _favoriler = {};
  String _seciliKategori = 'Tümü';

  // Zikirmatik state
  int _seciliZikir = 0;
  int _sayac = 0;
  int _toplam = 0;
  bool _basili = false;
  bool _sesAcik = true;
  bool _titresimAcik = true;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _favoriler
        ..clear()
        ..addAll(prefs.getStringList('favori_dualar') ?? []);
      _sayac = prefs.getInt('zikir_sayac') ?? 0;
      _toplam = prefs.getInt('zikir_toplam') ?? 0;
      _sesAcik = prefs.getBool('zikir_ses') ?? true;
      _titresimAcik = prefs.getBool('zikir_titresim') ?? true;
    });
  }

  Future<void> _favoriDegistir(String id) async {
    setState(() {
      if (_favoriler.contains(id)) {
        _favoriler.remove(id);
      } else {
        _favoriler.add(id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favori_dualar', _favoriler.toList());
  }

  Future<void> _zikirKaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('zikir_sayac', _sayac);
    await prefs.setInt('zikir_toplam', _toplam);
    await prefs.setBool('zikir_ses', _sesAcik);
    await prefs.setBool('zikir_titresim', _titresimAcik);
  }

  Future<void> _zikirArtir() async {
    final hedef = _hazirZikirler[_seciliZikir].$2;
    setState(() {
      _sayac++;
      _toplam++;
      _basili = true;
    });
    if (_sesAcik) SystemSound.play(SystemSoundType.click);
    if (_titresimAcik) {
      if (_sayac % hedef == 0) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    await _zikirKaydet();
    await Future.delayed(const Duration(milliseconds: 85));
    if (mounted) setState(() => _basili = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final kategoriler = ['Tümü', 'Favoriler', 'Namaz', 'Sabah-Akşam', 'Şifa & Huzur', 'Rızık & İlim', 'Yolculuk'];
    final filtreliDualar = _dualar.where((d) {
      if (_seciliKategori == 'Tümü') return true;
      if (_seciliKategori == 'Favoriler') return _favoriler.contains(d.id);
      return d.kategori == _seciliKategori;
    }).toList();

    final (zAd, hedef) = _hazirZikirler[_seciliZikir];
    final ilerleme = ((_sayac % hedef) / hedef).clamp(0.0, 1.0);
    final tur = _sayac ~/ hedef;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dualar & Zikirmatik'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Dualar'),
              Tab(icon: Icon(Icons.fingerprint), text: 'Zikirmatik'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: kategoriler.map((k) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(k),
                          selected: _seciliKategori == k,
                          onSelected: (_) => setState(() => _seciliKategori = k),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Expanded(
                  child: filtreliDualar.isEmpty
                      ? const Center(child: Text('Bu kategoride dua yok.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtreliDualar.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final d = filtreliDualar[i];
                            final fav = _favoriler.contains(d.id);
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          d.baslik,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _favoriDegistir(d.id),
                                        icon: Icon(
                                          fav ? Icons.favorite : Icons.favorite_border,
                                          color: fav ? Colors.redAccent : null,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text: '${d.baslik}\n${d.arapca}\n${d.okunus}\nAnlamı: ${d.anlam} (${d.kaynak})',
                                            ),
                                          );
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Dua kopyalandı.')),
                                          );
                                        },
                                        icon: const Icon(Icons.copy, size: 19),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    d.arapca,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 22, height: 1.7),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    d.okunus,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontStyle: FontStyle.italic),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(d.anlam),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Kaynak: ${d.kaynak}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_hazirZikirler.length, (i) {
                        final (ad, h) = _hazirZikirler[i];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('$ad ($h)'),
                            selected: _seciliZikir == i,
                            onSelected: (_) {
                              setState(() {
                                _seciliZikir = i;
                                _sayac = 0;
                              });
                              _zikirKaydet();
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilterChip(
                        avatar: Icon(_sesAcik ? Icons.volume_up : Icons.volume_off, size: 18),
                        label: const Text('Ses'),
                        selected: _sesAcik,
                        onSelected: (v) {
                          setState(() => _sesAcik = v);
                          _zikirKaydet();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(Icons.vibration, size: 18),
                        label: const Text('Titreşim'),
                        selected: _titresimAcik,
                        onSelected: (v) {
                          setState(() => _titresimAcik = v);
                          _zikirKaydet();
                        },
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(Icons.refresh, size: 18),
                        label: const Text('Sıfırla'),
                        onPressed: () {
                          setState(() => _sayac = 0);
                          _zikirKaydet();
                        },
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    zAd,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text('Hedef: $hedef  •  Tur: $tur'),
                  const SizedBox(height: 22),
                  GestureDetector(
                    onTap: _zikirArtir,
                    child: AnimatedScale(
                      scale: _basili ? 0.93 : 1.0,
                      duration: const Duration(milliseconds: 85),
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 220,
                              height: 220,
                              child: CircularProgressIndicator(
                                value: ilerleme == 0 && _sayac > 0 ? 1.0 : ilerleme,
                                strokeWidth: 11,
                                backgroundColor: cs.surfaceContainerHighest,
                              ),
                            ),
                            Container(
                              width: 182,
                              height: 182,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: cs.primary.withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$_sayac',
                                    style: const TextStyle(
                                      fontSize: 52,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    'DOKUN',
                                    style: TextStyle(
                                      color: Color(0xFFE8D5A3),
                                      letterSpacing: 2,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Toplam zikir: $_toplam',
                    style: Theme.of(context).textTheme.titleMedium,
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
