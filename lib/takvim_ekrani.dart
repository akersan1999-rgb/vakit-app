import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'gunun_sozleri.dart';
import 'paylasim_karti.dart';

class _GunVakit {
  final DateTime tarih;
  final String imsak;
  final String gunes;
  final String ogle;
  final String ikindi;
  final String aksam;
  final String yatsi;

  const _GunVakit({
    required this.tarih,
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
  });

  Map<String, dynamic> toJson() => {
        't': tarih.toIso8601String(),
        'i': imsak,
        'g': gunes,
        'o': ogle,
        'ik': ikindi,
        'a': aksam,
        'y': yatsi,
      };

  factory _GunVakit.fromJson(Map<String, dynamic> m) => _GunVakit(
        tarih: DateTime.tryParse((m['t'] ?? '').toString()) ?? DateTime.now(),
        imsak: m['i'] as String,
        gunes: m['g'] as String,
        ogle: m['o'] as String,
        ikindi: m['ik'] as String,
        aksam: m['a'] as String,
        yatsi: m['y'] as String,
      );
}

class TakvimEkrani extends StatefulWidget {
  final double lat;
  final double lng;
  final String sehirAdi;

  const TakvimEkrani({
    super.key,
    required this.lat,
    required this.lng,
    required this.sehirAdi,
  });

  static const _trAylar = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const _trGunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static String hicriTarih(DateTime d) {
    const aylar = [
      'Muharrem',
      'Safer',
      'Rebiülevvel',
      'Rebiülahir',
      'Cemaziyelevvel',
      'Cemaziyelahir',
      'Recep',
      'Şaban',
      'Ramazan',
      'Şevval',
      'Zilkade',
      'Zilhicce',
    ];
    final jd = ((1461 * (d.year + 4800 + ((d.month - 14) ~/ 12))) ~/ 4) +
        ((367 * (d.month - 2 - 12 * ((d.month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((d.year + 4900 + ((d.month - 14) ~/ 12)) ~/ 100)) ~/ 4) +
        d.day -
        32075;
    int l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final ay = (24 * l) ~/ 709;
    final gun = l - (709 * ay) ~/ 24;
    final yil = 30 * n + j - 30;
    return '$gun ${aylar[(ay - 1).clamp(0, 11)]} $yil';
  }

  @override
  State<TakvimEkrani> createState() => _TakvimEkraniState();
}

class _TakvimEkraniState extends State<TakvimEkrani> {
  late int _seciliYil;
  late int _seciliAy;
  List<_GunVakit> _gunler = [];
  late _GunVakit _bugunVakit;
  bool _yukleniyor = true;
  bool _cevrimiciGuncel = false;

  @override
  void initState() {
    super.initState();
    final simdi = DateTime.now();
    _seciliYil = simdi.year;
    _seciliAy = simdi.month;
    _bugunVakit = _tekGunYerelHesapla(simdi);
    _gunler = _aylikYerelHesapla(_seciliYil, _seciliAy);
    _ayYukle(zorla: false);
  }

  _GunVakit _tekGunYerelHesapla(DateTime d) {
    final coordinates = Coordinates(widget.lat, widget.lng);
    final params = CalculationMethod.turkey.getParameters();
    final saatFmt = DateFormat('HH:mm');
    final pt = PrayerTimes(coordinates, DateComponents.from(d), params);
    return _GunVakit(
      tarih: DateTime(d.year, d.month, d.day),
      imsak: saatFmt.format(pt.fajr),
      gunes: saatFmt.format(pt.sunrise),
      ogle: saatFmt.format(pt.dhuhr),
      ikindi: saatFmt.format(pt.asr),
      aksam: saatFmt.format(pt.maghrib),
      yatsi: saatFmt.format(pt.isha),
    );
  }

  List<_GunVakit> _aylikYerelHesapla(int yil, int ay) {
    final gunSayisi = DateUtils.getDaysInMonth(yil, ay);
    final coordinates = Coordinates(widget.lat, widget.lng);
    final params = CalculationMethod.turkey.getParameters();
    final saatFmt = DateFormat('HH:mm');

    return List.generate(gunSayisi, (i) {
      final d = DateTime(yil, ay, i + 1);
      final pt = PrayerTimes(coordinates, DateComponents.from(d), params);
      return _GunVakit(
        tarih: d,
        imsak: saatFmt.format(pt.fajr),
        gunes: saatFmt.format(pt.sunrise),
        ogle: saatFmt.format(pt.dhuhr),
        ikindi: saatFmt.format(pt.asr),
        aksam: saatFmt.format(pt.maghrib),
        yatsi: saatFmt.format(pt.isha),
      );
    });
  }

  String _saatTemizle(String raw) {
    final parca = raw.trim().split(' ').first;
    return parca.length >= 5 ? parca.substring(0, 5) : parca;
  }

  Future<List<_GunVakit>> _ayCek(int yil, int ay) async {
    final uri = Uri.parse(
      'https://api.aladhan.com/v1/calendar/$yil/$ay'
      '?latitude=${widget.lat.toStringAsFixed(4)}'
      '&longitude=${widget.lng.toStringAsFixed(4)}&method=13',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final data = (body['data'] as List?) ?? [];
    final sonuc = <_GunVakit>[];
    for (final item in data) {
      final m = item as Map<String, dynamic>;
      final timings = m['timings'] as Map<String, dynamic>;
      final greg =
          (m['date'] as Map<String, dynamic>)['gregorian'] as Map<String, dynamic>;
      final dateStr = greg['date'] as String; // DD-MM-YYYY
      final parts = dateStr.split('-');
      if (parts.length != 3) continue;
      final dt = DateTime(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
      sonuc.add(
        _GunVakit(
          tarih: dt,
          imsak: _saatTemizle(timings['Fajr'] as String),
          gunes: _saatTemizle(timings['Sunrise'] as String),
          ogle: _saatTemizle(timings['Dhuhr'] as String),
          ikindi: _saatTemizle(timings['Asr'] as String),
          aksam: _saatTemizle(timings['Maghrib'] as String),
          yatsi: _saatTemizle(timings['Isha'] as String),
        ),
      );
    }
    return sonuc;
  }

  void _ayDegistir(int deltaAy) {
    final yeni = DateTime(_seciliYil, _seciliAy + deltaAy, 1);
    setState(() {
      _seciliYil = yeni.year;
      _seciliAy = yeni.month;
      _gunler = _aylikYerelHesapla(_seciliYil, _seciliAy);
    });
    _ayYukle(zorla: false);
  }

  void _buguneDon() {
    final simdi = DateTime.now();
    setState(() {
      _seciliYil = simdi.year;
      _seciliAy = simdi.month;
      _gunler = _aylikYerelHesapla(_seciliYil, _seciliAy);
    });
    _ayYukle(zorla: false);
  }

  void _ayYilSeciciAc() {
    final mevcutYil = DateTime.now().year;
    int geciciYil = _seciliYil;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: geciciYil > mevcutYil - 1
                        ? () => setModalState(() => geciciYil--)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    '$geciciYil Yıllık İmsakiye',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: geciciYil < mevcutYil + 5
                        ? () => setModalState(() => geciciYil++)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: List.generate(12, (idx) {
                  final ayNo = idx + 1;
                  final secili =
                      geciciYil == _seciliYil && ayNo == _seciliAy;
                  return ChoiceChip(
                    label: Text(TakvimEkrani._trAylar[idx]),
                    selected: secili,
                    onSelected: (_) {
                      Navigator.pop(ctx);
                      setState(() {
                        _seciliYil = geciciYil;
                        _seciliAy = ayNo;
                        _gunler = _aylikYerelHesapla(_seciliYil, _seciliAy);
                      });
                      _ayYukle(zorla: false);
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ayYukle({required bool zorla}) async {
    final hedefYil = _seciliYil;
    final hedefAy = _seciliAy;
    setState(() => _yukleniyor = true);

    final simdi = DateTime.now();
    final bugunKey = DateFormat('yyyy-MM-dd').format(simdi);
    final cacheAnahtar =
        'imsakiye_ay_v2_${widget.lat.toStringAsFixed(2)}_${widget.lng.toStringAsFixed(2)}_${hedefYil}_$hedefAy';
    final cacheGunAnahtar = '${cacheAnahtar}_gun';

    try {
      final prefs = await SharedPreferences.getInstance();
      if (!zorla && prefs.getString(cacheGunAnahtar) == bugunKey) {
        final kayitli = prefs.getString(cacheAnahtar);
        if (kayitli != null) {
          final liste = (jsonDecode(kayitli) as List)
              .map((e) => _GunVakit.fromJson(e as Map<String, dynamic>))
              .toList();
          if (liste.isNotEmpty) {
            if (mounted && _seciliYil == hedefYil && _seciliAy == hedefAy) {
              setState(() {
                _gunler = liste;
                _bugunGuncelle(liste, simdi);
                _cevrimiciGuncel = true;
                _yukleniyor = false;
              });
            }
            return;
          }
        }
      }

      final cekilen = await _ayCek(hedefYil, hedefAy);
      if (cekilen.isNotEmpty) {
        await prefs.setString(
          cacheAnahtar,
          jsonEncode(cekilen.map((e) => e.toJson()).toList()),
        );
        await prefs.setString(cacheGunAnahtar, bugunKey);
        if (mounted && _seciliYil == hedefYil && _seciliAy == hedefAy) {
          setState(() {
            _gunler = cekilen;
            _bugunGuncelle(cekilen, simdi);
            _cevrimiciGuncel = true;
            _yukleniyor = false;
          });
        }
        return;
      }
    } catch (_) {
      // Çevrimdışıysa yerel Diyanet yöntemi hesaplaması kullanılır
    }

    if (mounted && _seciliYil == hedefYil && _seciliAy == hedefAy) {
      setState(() {
        _gunler = _aylikYerelHesapla(hedefYil, hedefAy);
        _cevrimiciGuncel = false;
        _yukleniyor = false;
      });
    }
  }

  void _bugunGuncelle(List<_GunVakit> liste, DateTime simdi) {
    for (final g in liste) {
      if (g.tarih.year == simdi.year &&
          g.tarih.month == simdi.month &&
          g.tarih.day == simdi.day) {
        _bugunVakit = g;
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final simdi = DateTime.now();
    final yilinGunu = simdi.difference(DateTime(simdi.year, 1, 1)).inDays;
    final (soz, kaynak) = gununSozleri[yilinGunu % gununSozleri.length];
    final hicri = TakvimEkrani.hicriTarih(simdi);
    final buAydaMi = _seciliYil == simdi.year && _seciliAy == simdi.month;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Takvim & İmsakiye'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'İmsakiyeyi internetten yenile',
              onPressed: _yukleniyor ? null : () => _ayYukle(zorla: true),
              icon: _yukleniyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.today), text: 'Takvim Yaprağı'),
              Tab(
                icon: Icon(Icons.calendar_month_outlined),
                text: 'Yıllık İmsakiye',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Günlük Takvim Yaprağı
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF152420)
                        : const Color(0xFFFAF5E8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFC59B27).withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0B5D4B), Color(0xFF062E25)],
                          ),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${TakvimEkrani._trAylar[simdi.month - 1]} ${simdi.year}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              hicri,
                              style: const TextStyle(
                                color: Color(0xFFF0C75E),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              '${simdi.day}',
                              style: TextStyle(
                                fontSize: 64,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              TakvimEkrani._trGunler[simdi.weekday - 1],
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.sehirAdi,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            Divider(
                              color: const Color(0xFFC59B27)
                                  .withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                ('İmsak', _bugunVakit.imsak),
                                ('Güneş', _bugunVakit.gunes),
                                ('Öğle', _bugunVakit.ogle),
                                ('İkindi', _bugunVakit.ikindi),
                                ('Akşam', _bugunVakit.aksam),
                                ('Yatsı', _bugunVakit.yatsi),
                              ].map((v) {
                                return Container(
                                  width: 96,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primaryContainer
                                        .withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        v.$1,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        v.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Divider(
                              color: const Color(0xFFC59B27)
                                  .withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '“$soz”',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(height: 1.5),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '— $kaynak',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                paylasimKartiGoster(
                                  context: context,
                                  kategori:
                                      '${simdi.day} ${TakvimEkrani._trAylar[simdi.month - 1]} • $hicri',
                                  metin: soz,
                                  kaynak: kaynak,
                                );
                              },
                              icon: const Icon(Icons.share),
                              label:
                                  const Text('Günün Yaprağını Kart Olarak Paylaş'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // TAB 2: Yıllık (12 Ay Seçilebilir) Çevrimiçi + Çevrimdışı İmsakiye
            Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  color: cs.primaryContainer.withValues(alpha: 0.5),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _ayDegistir(-1),
                            icon: const Icon(Icons.chevron_left),
                            tooltip: 'Önceki ay',
                          ),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: _ayYilSeciciAc,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${TakvimEkrani._trAylar[_seciliAy - 1]} $_seciliYil',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.arrow_drop_down, size: 20),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _ayDegistir(1),
                            icon: const Icon(Icons.chevron_right),
                            tooltip: 'Sonraki ay',
                          ),
                          if (!buAydaMi)
                            TextButton(
                              onPressed: _buguneDon,
                              child: const Text('Bugün'),
                            ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _cevrimiciGuncel
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_off_outlined,
                            size: 14,
                            color: _cevrimiciGuncel
                                ? Colors.green.shade700
                                : cs.outline,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _cevrimiciGuncel
                                ? '${widget.sehirAdi} • İnternetten güncel (Diyanet yöntemi)'
                                : '${widget.sehirAdi} • Çevrimdışı hesaplama (Diyanet yöntemi)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: const [
                      SizedBox(
                        width: 58,
                        child: Text(
                          'Tarih',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'İmsak',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Güneş',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Öğle',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'İkindi',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Akşam',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Yatsı',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: _gunler.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final g = _gunler[i];
                      final bugun = g.tarih.year == simdi.year &&
                          g.tarih.month == simdi.month &&
                          g.tarih.day == simdi.day;
                      return Container(
                        color: bugun
                            ? cs.primaryContainer.withValues(alpha: 0.45)
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 58,
                              child: Text(
                                DateFormat('dd.MM').format(g.tarih),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight:
                                      bugun ? FontWeight.bold : FontWeight.w500,
                                  color: bugun ? cs.primary : null,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.imsak,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.gunes,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.ogle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.ikindi,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.aksam,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                g.yatsi,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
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
          ],
        ),
      ),
    );
  }
}
