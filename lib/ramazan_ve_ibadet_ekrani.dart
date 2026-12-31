import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'diyanet_vakit_servisi.dart';
import 'tema.dart';

/// Ramazan Modu (Sahur/İftar, İmsakiye, Mukabele), Namaz Takibi + Seri + Kaza Planlayıcı,
/// Cuma Hatırlatması ve Seyahat (Seferî) Modu ekranı.
class RamazanVeIbadetEkrani extends StatefulWidget {
  final double lat;
  final double lng;
  final String sehirAdi;

  const RamazanVeIbadetEkrani({
    super.key,
    required this.lat,
    required this.lng,
    required this.sehirAdi,
  });

  @override
  State<RamazanVeIbadetEkrani> createState() => _RamazanVeIbadetEkraniState();
}

class _RamazanVeIbadetEkraniState extends State<RamazanVeIbadetEkrani>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Ramazan
  bool _sahurAlarmi = true;
  bool _iftarAlarmi = true;
  Set<int> _mukabeleGunleri = {};

  // Namaz Takibi & Seri
  static const _vakitler = ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
  Map<String, List<String>> _namazKayitlari = {};
  int _toplamKaza = 365;
  int _hedefGun = 365;

  // Cuma & Seferî
  bool _cumaHatirlatma = true;
  bool _seferiMod = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _yukle();
    _ramazanDiyanetSenkronla();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _bugunAnahtar([DateTime? t]) {
    final d = t ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _ramazanDiyanetSenkronla() async {
    final ok1 = await DiyanetVakitServisi.ayVakitleriniSenkronla(
      lat: widget.lat,
      lng: widget.lng,
      yil: 2027,
      ay: 2,
    );
    final ok2 = await DiyanetVakitServisi.ayVakitleriniSenkronla(
      lat: widget.lat,
      lng: widget.lng,
      yil: 2027,
      ay: 3,
    );
    if ((ok1 || ok2) && mounted) {
      setState(() {});
    }
  }

  Future<void> _yukle() async {
    final p = await SharedPreferences.getInstance();
    final mukabele = (p.getStringList('ramazan_mukabele_v1') ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final namazJson = p.getString('namaz_takip_v1');
    final kayitlar = <String, List<String>>{};
    if (namazJson != null && namazJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(namazJson) as Map<String, dynamic>;
        for (final e in decoded.entries) {
          if (e.value is List) {
            kayitlar[e.key] = e.value.map((x) => x.toString()).toList();
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _sahurAlarmi = p.getBool('ramazan_sahur_alarm') ?? true;
      _iftarAlarmi = p.getBool('ramazan_iftar_alarm') ?? true;
      _mukabeleGunleri = mukabele;
      _namazKayitlari = kayitlar;
      _cumaHatirlatma = p.getBool('cuma_hatirlatma_v1') ?? true;
      _seferiMod = p.getBool('seferi_mod_v1') ?? false;
      _toplamKaza = p.getInt('kaza_plan_toplam') ?? 365;
      _hedefGun = p.getInt('kaza_plan_gun') ?? 365;
    });
  }

  Future<void> _mukabeleDegistir(int gun) async {
    setState(() {
      if (_mukabeleGunleri.contains(gun)) {
        _mukabeleGunleri.remove(gun);
      } else {
        _mukabeleGunleri.add(gun);
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
      'ramazan_mukabele_v1',
      _mukabeleGunleri.map((e) => e.toString()).toList(),
    );
  }

  Future<void> _namazIsaretle(String vakit) async {
    final key = _bugunAnahtar();
    final bugun = List<String>.from(_namazKayitlari[key] ?? const []);
    if (bugun.contains(vakit)) {
      bugun.remove(vakit);
    } else {
      bugun.add(vakit);
    }
    setState(() => _namazKayitlari[key] = bugun);
    final p = await SharedPreferences.getInstance();
    await p.setString('namaz_takip_v1', jsonEncode(_namazKayitlari));
  }

  int _seriHesapla() {
    int seri = 0;
    final simdi = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final gun = simdi.subtract(Duration(days: i));
      final liste = _namazKayitlari[_bugunAnahtar(gun)] ?? const [];
      if (liste.length >= 5) {
        seri++;
      } else if (i > 0) {
        break;
      }
    }
    return seri;
  }

  int _sonYediGunYuzdesi() {
    int kilinan = 0;
    final simdi = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final gun = simdi.subtract(Duration(days: i));
      kilinan += (_namazKayitlari[_bugunAnahtar(gun)] ?? const []).length;
    }
    return ((kilinan / 35) * 100).round().clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final saatFmt = DateFormat('HH:mm');
    final bugunVakit = DiyanetVakitServisi.senkronVakitGetir(
      lat: widget.lat,
      lng: widget.lng,
      tarih: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ramazan ve İbadet Takibi'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Ramazan'),
            Tab(text: 'Namaz & Seri'),
            Tab(text: 'Cuma & Seferî'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ramazanSekmesi(bugunVakit, saatFmt),
          _namazSekmesi(),
          _cumaVeSeferiSekmesi(),
        ],
      ),
    );
  }

  Widget _ramazanSekmesi(GunlukVakitKaydi bugun, DateFormat fmt) {
    final simdi = DateTime.now();
    final bugunSade = DateTime(simdi.year, simdi.month, simdi.day);
    // 2027 Diyanet Ramazan Takvimi: 1 Ramazan = 8 Şubat 2027, 29 Ramazan (Arife) = 8 Mart 2027 (29 gün)
    final ramazanBaslangic = DateTime(2027, 2, 8);
    final ramazanBitis = DateTime(2027, 3, 8);
    final ramazanGunSayisi = ramazanBitis.difference(ramazanBaslangic).inDays + 1;
    final ramazanIcinde = !bugunSade.isBefore(ramazanBaslangic) &&
        !bugunSade.isAfter(ramazanBitis);
    final kalanGun = ramazanBaslangic.difference(bugunSade).inDays;

    // İmsakiye her zaman 1. Ramazan'dan 29. Ramazan'a kadar doğru gün numarasıyla listelenir
    final imsakiye = List.generate(ramazanGunSayisi, (i) {
      final tarih = ramazanBaslangic.add(Duration(days: i));
      final v = DiyanetVakitServisi.senkronVakitGetir(
        lat: widget.lat,
        lng: widget.lng,
        tarih: tarih,
      );
      return (gun: i + 1, tarih: tarih, vakit: v);
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 142,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/medine_banner.jpg', fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x26061C16), Color(0xD6061C16)],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ramazanIcinde ? 'MÜBAREK RAMAZAN AYI' : 'RAMAZAN-I ŞERİF HAZIRLIĞI',
                        style: const TextStyle(
                          color: Color(0xFFE5C158),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ramazanIcinde
                            ? 'İmsakiye, İftar & Sahur Takibi'
                            : 'Ramazan 2027\'ye $kalanGun Gün Kaldı',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!ramazanIcinde) ...[
          HuzurKart(
            vurgulu: true,
            child: Row(
              children: [
                Icon(
                  Icons.nights_stay_rounded,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kalanGun > 0
                            ? "Ramazan-ı Şerif'e $kalanGun Gün Kaldı"
                            : 'Ramazan-ı Şerif Hazırlığı',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bir sonraki Ramazan başlangıcı: 8 Şubat 2027 (1 Ramazan 1448). Aşağıdaki imsakiye 2027 Ramazan tarihlerine göre hazırlanmıştır.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        HuzurKart(
          vurgulu: ramazanIcinde,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ramazanIcinde
                    ? '${widget.sehirAdi} • Bugünkü Sahur & İftar'
                    : '${widget.sehirAdi} • Bugünkü İmsak & Akşam Vakitleri',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ramazanIcinde ? 'İmsak (Sahur)' : 'Bugün İmsak'),
                        Text(
                          fmt.format(bugun.imsak),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ramazanIcinde ? 'Akşam (İftar)' : 'Bugün Akşam'),
                        Text(
                          fmt.format(bugun.aksam),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sahur Alarmı (İmsaktan 45 dk önce)'),
                value: _sahurAlarmi,
                onChanged: (v) async {
                  setState(() => _sahurAlarmi = v);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('ramazan_sahur_alarm', v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('İftar Hatırlatması (15 dk önce)'),
                value: _iftarAlarmi,
                onChanged: (v) async {
                  setState(() => _iftarAlarmi = v);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('ramazan_iftar_alarm', v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HuzurKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mukabele Takibi (${_mukabeleGunleri.length}/30 Cüz)',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(30, (i) {
                  final gun = i + 1;
                  final secili = _mukabeleGunleri.contains(gun);
                  return FilterChip(
                    label: Text('$gun. Cüz'),
                    selected: secili,
                    onSelected: (_) => _mukabeleDegistir(gun),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HuzurKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '30 Günlük İmsakiye',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ...imsakiye.take(15).map(
                    (satir) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 68,
                            child: Text(
                              DateFormat('dd.MM').format(satir.tarih),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Expanded(
                            child: Text('İmsak ${fmt.format(satir.vakit.imsak)}'),
                          ),
                          Expanded(
                            child: Text(
                              'İftar ${fmt.format(satir.vakit.aksam)}',
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _namazSekmesi() {
    final bugun = _namazKayitlari[_bugunAnahtar()] ?? const [];
    final seri = _seriHesapla();
    final yuzde = _sonYediGunYuzdesi();
    final gunlukKaza =
        _hedefGun <= 0 ? 1 : (_toplamKaza / _hedefGun).ceil().clamp(1, 50);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: HuzurKart(
                vurgulu: true,
                child: Column(
                  children: [
                    const Text('Tam Gün Serisi'),
                    const SizedBox(height: 4),
                    Text(
                      '$seri Gün',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HuzurKart(
                child: Column(
                  children: [
                    const Text('7 Günlük Oran'),
                    const SizedBox(height: 4),
                    Text(
                      '%$yuzde',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        HuzurKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bugünün 5 Vakit Takibi (${bugun.length}/5)',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ..._vakitler.map(
                (v) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(v),
                  value: bugun.contains(v),
                  onChanged: (_) => _namazIsaretle(v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HuzurKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kaza Planlayıcı',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text('Toplam kaza vakti: $_toplamKaza'),
              Slider(
                min: 10,
                max: 3650,
                divisions: 72,
                value: _toplamKaza.toDouble().clamp(10, 3650),
                onChanged: (v) async {
                  setState(() => _toplamKaza = v.round());
                  final p = await SharedPreferences.getInstance();
                  await p.setInt('kaza_plan_toplam', _toplamKaza);
                },
              ),
              Text('Hedef süre: $_hedefGun gün'),
              Slider(
                min: 30,
                max: 1095,
                divisions: 35,
                value: _hedefGun.toDouble().clamp(30, 1095),
                onChanged: (v) async {
                  setState(() => _hedefGun = v.round());
                  final p = await SharedPreferences.getInstance();
                  await p.setInt('kaza_plan_gun', _hedefGun);
                },
              ),
              Text(
                'Önerilen günlük plan: Her gün $gunlukKaza vakit kaza namazı.',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cumaVeSeferiSekmesi() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        HuzurKart(
          vurgulu: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Cuma Hatırlatması'),
                subtitle: const Text(
                  'Cuma günleri Kehf Suresi, salavat ve cuma namazı hazırlığı hatırlatılır.',
                ),
                value: _cumaHatirlatma,
                onChanged: (v) async {
                  setState(() => _cumaHatirlatma = v);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('cuma_hatirlatma_v1', v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HuzurKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Seyahat (Seferî) Modu'),
                subtitle: const Text(
                  '90 km ve üzeri yolculukta 4 rekatlık farz namazların (Öğle, İkindi, Yatsı) 2 rekat kılınacağını hatırlatır.',
                ),
                value: _seferiMod,
                onChanged: (v) async {
                  setState(() => _seferiMod = v);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('seferi_mod_v1', v);
                },
              ),
              if (_seferiMod)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Seferî Modu aktif: Öğle 2, İkindi 2, Yatsı 2 rekat (cemaate uyulursa imama tabi olunur).',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
