import 'package:shared_preferences/shared_preferences.dart';
import 'cami_forum_ekrani.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class CamiBilgisi {
  final String ad;
  final double lat;
  final double lng;
  final double mesafeMetre;

  CamiBilgisi({
    required this.ad,
    required this.lat,
    required this.lng,
    required this.mesafeMetre,
  });
}

class CamilerEkrani extends StatefulWidget {
  final double lat;
  final double lng;

  const CamilerEkrani({super.key, required this.lat, required this.lng});

  @override
  State<CamilerEkrani> createState() => _CamilerEkraniState();
}

class _CamilerEkraniState extends State<CamilerEkrani> {
  List<CamiBilgisi> _camiler = [];
  int _yaricapKm = 5;
  Set<String> _aboneCamiler = {};
  bool _yukleniyor = true;
  bool _canliGpsKullanildi = false;
  String? _hata;
  late double _aktifLat;
  late double _aktifLng;

  @override
  void initState() {
    super.initState();
    _aktifLat = widget.lat;
    _aktifLng = widget.lng;
    _abonelikleriYukle();
    _camileriGetir();
  }


  Future<void> _abonelikleriYukle() async {
    final p = await SharedPreferences.getInstance();
    final liste = p.getStringList('abone_camiler_v1') ?? const [];
    if (mounted) setState(() => _aboneCamiler = liste.toSet());
  }

  Future<void> _camiProfilSheetAc(CamiBilgisi c) async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: cs.primary,
                    child: Icon(Icons.mosque_rounded, color: cs.onPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.ad,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_mesafeYaz(c.mesafeMetre)} • ${_yurumeSuresi(c.mesafeMetre)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CamiForumEkrani(
                              sehirAdi: c.ad,
                              baslangicCami: c.ad,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.forum_rounded),
                      label: const Text('Cami Forumu'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _yolTarifiAc(c.lat, c.lng),
                      icon: const Icon(Icons.directions),
                      label: const Text('Yol Tarifi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _canliKonumuAl() async {
    try {
      final servisAcik = await Geolocator.isLocationServiceEnabled();
      if (!servisAcik) {
        _canliGpsKullanildi = false;
        return;
      }
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.whileInUse ||
          izin == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        _aktifLat = pos.latitude;
        _aktifLng = pos.longitude;
        _canliGpsKullanildi = true;
        return;
      }
    } catch (_) {
      try {
        final son = await Geolocator.getLastKnownPosition();
        if (son != null) {
          _aktifLat = son.latitude;
          _aktifLng = son.longitude;
          _canliGpsKullanildi = true;
          return;
        }
      } catch (_) {}
    }
    _canliGpsKullanildi = false;
  }

  static bool _sadeceCamiMi(String ad, Map<String, dynamic> tags) {
    final din = (tags['religion'] as String?)?.toLowerCase().trim() ?? '';
    if (din.isNotEmpty && din != 'muslim') return false;
    final mezhep = (tags['denomination'] as String?)?.toLowerCase().trim() ?? '';
    if (mezhep.contains('alevi') ||
        mezhep.contains('bektasi') ||
        mezhep.contains('christian') ||
        mezhep.contains('orthodox') ||
        mezhep.contains('catholic') ||
        mezhep.contains('protestant') ||
        mezhep.contains('jewish')) {
      return false;
    }
    final low = ad
        .toLowerCase()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u');
    const yasakli = [
      'cemevi',
      'cem evi',
      'alevi',
      'bektaşi',
      'bektasi',
      'kilise',
      'church',
      'chapel',
      'şapel',
      'sapel',
      'katedral',
      'cathedral',
      'bazilika',
      'sinagog',
      'synagogue',
      'havra',
      'manastır',
      'manastir',
      'monastery',
      'tapınak',
      'tapinak',
      'temple',
      'türbe',
      'turbe',
      'dernek',
      'vakıf',
      'vakif',
      'kültür merkezi',
      'kultur merkezi',
      'tekke',
      'mezarlık',
      'mezarlik',
    ];
    for (final y in yasakli) {
      if (low.contains(y)) return false;
    }
    return true;
  }

  Future<List<CamiBilgisi>> _overpassDene(String endpoint) async {
    final sorgu = '''
[out:json][timeout:10];
(
  node["amenity"="place_of_worship"]["religion"="muslim"](around:${_yaricapKm * 1000},$_aktifLat,$_aktifLng);
  way["amenity"="place_of_worship"]["religion"="muslim"](around:${_yaricapKm * 1000},$_aktifLat,$_aktifLng);
  node["building"="mosque"](around:${_yaricapKm * 1000},$_aktifLat,$_aktifLng);
  way["building"="mosque"](around:${_yaricapKm * 1000},$_aktifLat,$_aktifLng);
);
out center 40;
''';
    final res = await http
        .post(
          Uri.parse(endpoint),
          headers: {'User-Agent': 'HuzurVaktiApp/3.0 (Android)'},
          body: {'data': sorgu},
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) return [];
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final elements = (json['elements'] as List<dynamic>?) ?? [];
    final liste = <CamiBilgisi>[];
    final gorulen = <String>{};

    for (final item in elements) {
      final map = item as Map<String, dynamic>;
      final tags = (map['tags'] as Map<String, dynamic>?) ?? {};
      final ad = (tags['name'] as String?)?.trim();
      if (!_sadeceCamiMi(ad ?? '', tags)) continue;
      double? cLat = (map['lat'] as num?)?.toDouble();
      double? cLng = (map['lon'] as num?)?.toDouble();
      if (cLat == null || cLng == null) {
        final center = map['center'] as Map<String, dynamic>?;
        cLat = (center?['lat'] as num?)?.toDouble();
        cLng = (center?['lon'] as num?)?.toDouble();
      }
      if (cLat == null || cLng == null) continue;

      final camiAdi = (ad != null && ad.isNotEmpty) ? ad : 'Cami / Mescit';
      final anahtar = '${camiAdi.toLowerCase()}_${cLat.toStringAsFixed(4)}';
      if (!gorulen.add(anahtar)) continue;

      final mesafe = Geolocator.distanceBetween(
        _aktifLat,
        _aktifLng,
        cLat,
        cLng,
      );
      liste.add(
        CamiBilgisi(
          ad: camiAdi,
          lat: cLat,
          lng: cLng,
          mesafeMetre: mesafe,
        ),
      );
    }
    return liste;
  }

  Future<List<CamiBilgisi>> _nominatimDene() async {
    const d = 0.06;
    final url =
        'https://nominatim.openstreetmap.org/search?format=json&q=cami&bounded=1&limit=25'
        '&viewbox=${_aktifLng - d},${_aktifLat + d},${_aktifLng + d},${_aktifLat - d}';
    final res = await http.get(
      Uri.parse(url),
      headers: {'User-Agent': 'HuzurVaktiApp/3.0 (Android)'},
    ).timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) return [];
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    final liste = <CamiBilgisi>[];
    for (final item in data) {
      final map = item as Map<String, dynamic>;
      final cLat = double.tryParse(map['lat'].toString());
      final cLng = double.tryParse(map['lon'].toString());
      if (cLat == null || cLng == null) continue;
      final tamAd = (map['display_name'] as String? ?? 'Cami').split(',').first;
      if (!_sadeceCamiMi(tamAd, const {})) continue;
      final mesafe = Geolocator.distanceBetween(
        _aktifLat,
        _aktifLng,
        cLat,
        cLng,
      );
      liste.add(
        CamiBilgisi(ad: tamAd.trim(), lat: cLat, lng: cLng, mesafeMetre: mesafe),
      );
    }
    return liste;
  }

  Future<void> _camileriGetir() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });

    await _canliKonumuAl();

    List<CamiBilgisi> sonuc = [];
    for (final url in [
      'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
      'https://overpass-api.de/api/interpreter',
      'https://overpass.kumi.systems/api/interpreter',
    ]) {
      try {
        sonuc = await _overpassDene(url);
        if (sonuc.isNotEmpty) break;
      } catch (_) {}
    }

    if (sonuc.isEmpty) {
      try {
        sonuc = await _nominatimDene();
      } catch (_) {}
    }

    if (!mounted) return;
    if (sonuc.isEmpty) {
      setState(() {
        _hata =
            'Yakındaki cami verisi şu an alınamadı. Aşağıdan Google Haritalar ile anında görebilirsiniz.';
        _yukleniyor = false;
      });
    } else {
      sonuc.sort((a, b) => a.mesafeMetre.compareTo(b.mesafeMetre));
      // Cami Forumu ile %100 aynı sırayı paylaşması için ortak önbelleğe yaz
      try {
        final prefs = await SharedPreferences.getInstance();
        final ortakAdlar = sonuc
            .map((e) => e.ad.trim())
            .where((a) => a.isNotEmpty && a != 'Cami / Mescit')
            .toSet()
            .toList();
        if (ortakAdlar.isNotEmpty) {
          await prefs.setStringList('gps_camiler_v1', ortakAdlar);
        }
      } catch (_) {}
      setState(() {
        _camiler = sonuc;
        _yukleniyor = false;
      });
    }
  }

  String _mesafeYaz(double metre) {
    if (metre < 1000) return '${metre.round()} m (kuş uçuşu)';
    return '${(metre / 1000).toStringAsFixed(1)} km';
  }

  String _yurumeSuresi(double metre) {
    // Gerçek yol kıvrımı için ~1.25 çarpanı ve 75 m/dk yürüyüş hızı
    final dk = ((metre * 1.25) / 75).ceil().clamp(1, 999);
    return '~$dk dk yürüyüş';
  }

  Future<void> _yolTarifiAc(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _haritadaTumunuAc() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/cami/@$_aktifLat,$_aktifLng,15z',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yakındaki Camiler'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Canlı GPS ile Yenile',
            onPressed: _camileriGetir,
            icon: const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 118,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/cami_banner.jpg', fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x33061C16), Color(0xD9061C16)],
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'CANLI GPS KONUM',
                                  style: TextStyle(
                                    color: Color(0xFFE5C158),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                                Text(
                                  'Çevrenizdeki Camiler & Mescitler',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.mosque_rounded,
                            color: Color(0xFFE5C158),
                            size: 28,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _canliGpsKullanildi
                    ? const Color(0xFF0B5D4B).withValues(alpha: 0.16)
                    : Colors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _canliGpsKullanildi
                      ? const Color(0xFF34D399).withValues(alpha: 0.5)
                      : Colors.amber.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _canliGpsKullanildi
                        ? Icons.gps_fixed_rounded
                        : Icons.location_city_rounded,
                    size: 18,
                    color: _canliGpsKullanildi
                        ? const Color(0xFF34D399)
                        : Colors.amber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _canliGpsKullanildi
                          ? 'Canlı GPS konumunuz kullanılıyor'
                          : 'Seçili şehir merkezi kullanılıyor (kesin mesafe için GPS açın)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: _haritadaTumunuAc,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Google Haritalar\'da Tüm Camileri Gör'),
              ),
            ),
          ),
          Expanded(
            child: _yukleniyor
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Canlı GPS ile yakındaki camiler aranıyor...'),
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
                              Icon(Icons.mosque, size: 52, color: cs.primary),
                              const SizedBox(height: 12),
                              Text(_hata!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _camileriGetir,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Tekrar Dene'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        itemCount: _camiler.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final c = _camiler[i];
                          final enYakin = i == 0;
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _camiProfilSheetAc(c),
                            child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: enYakin
                                  ? cs.primaryContainer.withValues(alpha: 0.45)
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                              border: enYakin
                                  ? Border.all(color: cs.primary, width: 1.4)
                                  : null,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: enYakin
                                      ? cs.primary
                                      : cs.primary.withValues(alpha: 0.16),
                                  child: Icon(
                                    Icons.mosque,
                                    color: enYakin ? cs.onPrimary : cs.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              c.ad,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                          ),
                                          if (enYakin)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: cs.primary,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                'En Yakın',
                                                style: TextStyle(
                                                  color: cs.onPrimary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_mesafeYaz(c.mesafeMetre)} • ${_yurumeSuresi(c.mesafeMetre)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  tooltip: 'Cami Forumu',
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CamiForumEkrani(
                                        sehirAdi: c.ad,
                                        baslangicCami: c.ad,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.forum_rounded),
                                ),
                                const SizedBox(width: 6),
                                IconButton.filledTonal(
                                  tooltip: 'Yol Tarifi',
                                  onPressed: () => _yolTarifiAc(c.lat, c.lng),
                                  icon: const Icon(Icons.directions),
                                ),
                              ],
                            ),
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
