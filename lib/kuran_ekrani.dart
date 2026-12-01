import 'dart:convert';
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
  List<SureOzet> _sureler = [];
  bool _yukleniyor = true;
  String? _hata;
  String _arama = '';
  final Set<int> _tamamlananCuzler = {};

  @override
  void initState() {
    super.initState();
    _sureleriYukle();
    _hatimYukle();
  }

  Future<void> _hatimYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList('hatim_cuzler') ?? [];
    setState(() {
      _tamamlananCuzler
        ..clear()
        ..addAll(liste.map(int.parse));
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

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Kur'an & Hatim"),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book), text: 'Sureler'),
              Tab(icon: Icon(Icons.track_changes), text: 'Hatim (30 Cüz)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                                    subtitle: Text('${s.ayetSayisi} ayet'),
                                    trailing: Text(
                                      s.arapcaAd,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              SureDetayEkrani(sure: s),
                                        ),
                                      );
                                    },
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
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [cs.primary, cs.secondary],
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
                  const SizedBox(height: 14),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.5,
                      ),
                      itemCount: 30,
                      itemBuilder: (context, i) {
                        final cuzNo = i + 1;
                        final bitti = _tamamlananCuzler.contains(cuzNo);
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _cuzDegistir(cuzNo),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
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
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (bitti)
                                    Icon(
                                      Icons.check_circle,
                                      size: 18,
                                      color: cs.primary,
                                    ),
                                  if (bitti) const SizedBox(width: 4),
                                  Text(
                                    '$cuzNo. Cüz',
                                    style: TextStyle(
                                      fontWeight: bitti
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
  List<(int, String, String)> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  double _yaziBoyutu = 24;

  @override
  void initState() {
    super.initState();
    _yukle();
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
        final liste = <(int, String, String)>[];
        for (int i = 0; i < arapca.length; i++) {
          liste.add((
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
                    final (no, ar, tr) = _ayetler[i];
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            ar,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: _yaziBoyutu,
                              height: 1.8,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '$no. $tr',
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
