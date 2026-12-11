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
  bool _yukleniyor = true;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _camileriGetir();
  }

  Future<List<CamiBilgisi>> _overpassDene(String endpoint) async {
    final sorgu = '''
[out:json][timeout:10];
(
  node["amenity"="place_of_worship"](around:5000,${widget.lat},${widget.lng});
  way["amenity"="place_of_worship"](around:5000,${widget.lat},${widget.lng});
  node["building"="mosque"](around:5000,${widget.lat},${widget.lng});
  way["building"="mosque"](around:5000,${widget.lat},${widget.lng});
);
out center 35;
''';
    final res = await http
        .post(
          Uri.parse(endpoint),
          headers: {'User-Agent': 'HuzurVaktiApp/1.0 (Android)'},
          body: {'data': sorgu},
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) return [];
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final elements = (json['elements'] as List<dynamic>?) ?? [];
    final liste = <CamiBilgisi>[];

    for (final item in elements) {
      final map = item as Map<String, dynamic>;
      final tags = (map['tags'] as Map<String, dynamic>?) ?? {};
      final din = (tags['religion'] as String?)?.toLowerCase();
      if (din != null && din.isNotEmpty && din != 'muslim') continue;

      final ad = (tags['name'] as String?)?.trim();
      double? cLat = (map['lat'] as num?)?.toDouble();
      double? cLng = (map['lon'] as num?)?.toDouble();
      if (cLat == null || cLng == null) {
        final center = map['center'] as Map<String, dynamic>?;
        cLat = (center?['lat'] as num?)?.toDouble();
        cLng = (center?['lon'] as num?)?.toDouble();
      }
      if (cLat == null || cLng == null) continue;

      final mesafe = Geolocator.distanceBetween(
        widget.lat,
        widget.lng,
        cLat,
        cLng,
      );
      liste.add(
        CamiBilgisi(
          ad: (ad != null && ad.isNotEmpty) ? ad : 'Cami / Mescit',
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
        '&viewbox=${widget.lng - d},${widget.lat + d},${widget.lng + d},${widget.lat - d}';
    final res = await http.get(
      Uri.parse(url),
      headers: {'User-Agent': 'HuzurVaktiApp/1.0 (Android)'},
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
      final mesafe = Geolocator.distanceBetween(
        widget.lat,
        widget.lng,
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

    List<CamiBilgisi> sonuc = [];
    for (final url in [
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
      setState(() {
        _camiler = sonuc;
        _yukleniyor = false;
      });
    }
  }

  String _mesafeYaz(double metre) {
    if (metre < 1000) return '${metre.round()} m';
    return '${(metre / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _yolTarifiAc(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _haritadaTumunuAc() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/cami/@${widget.lat},${widget.lng},15z',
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
            onPressed: _camileriGetir,
            icon: const Icon(Icons.refresh),
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: _haritadaTumunuAc,
                icon: const Icon(Icons.map_outlined),
                label: const Text("Google Haritalar'da Tüm Camileri Gör"),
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
                        Text('5 km çevredeki camiler taranıyor...'),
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
                              const Icon(Icons.mosque_outlined, size: 56),
                              const SizedBox(height: 12),
                              Text(_hata!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _camileriGetir,
                                child: const Text('Tekrar Dene'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _camiler.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final c = _camiler[i];
                          final yuruyusDk =
                              (c.mesafeMetre / 80).ceil().clamp(1, 999);
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(
                              milliseconds: 220 + (i * 35).clamp(0, 350),
                            ),
                            builder: (context, val, child) => Opacity(
                              opacity: val,
                              child: Transform.translate(
                                offset: Offset(0, 14 * (1 - val)),
                                child: child,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? cs.primaryContainer
                                    : cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                                border: i == 0
                                    ? Border.all(color: cs.primary, width: 1.5)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: i == 0
                                        ? cs.primary
                                        : cs.secondaryContainer,
                                    child: Icon(
                                      Icons.mosque,
                                      color: i == 0
                                          ? cs.onPrimary
                                          : cs.onSecondaryContainer,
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
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            if (i == 0)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: cs.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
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
                                          '${_mesafeYaz(c.mesafeMetre)}  •  ~$yuruyusDk dk yürüyüş',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.filledTonal(
                                    onPressed: () => _yolTarifiAc(c.lat, c.lng),
                                    icon: const Icon(Icons.directions),
                                    tooltip: 'Yol tarifi',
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
