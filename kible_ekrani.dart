import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KibleEkrani extends StatefulWidget {
  const KibleEkrani({super.key});

  @override
  State<KibleEkrani> createState() => _KibleEkraniState();
}

class _KibleEkraniState extends State<KibleEkrani> {
  static const double _kabeLat = 21.4225;
  static const double _kabeLng = 39.8262;

  double _lat = 41.0082;
  double _lng = 28.9784;
  double _kibleAcisi = Qibla(Coordinates(41.0082, 28.9784)).direction;
  double _kabeMesafeKm = 2400;
  String _konumBilgisi = 'İstanbul';
  bool _oncekiHizali = false;

  @override
  void initState() {
    super.initState();
    _kayitliKonumuYukle();
  }

  void _hesapla(double lat, double lng, String etiket) {
    final mesafeM = Geolocator.distanceBetween(lat, lng, _kabeLat, _kabeLng);
    setState(() {
      _lat = lat;
      _lng = lng;
      _kibleAcisi = Qibla(Coordinates(lat, lng)).direction;
      _kabeMesafeKm = mesafeM / 1000.0;
      _konumBilgisi = etiket;
    });
  }

  Future<void> _kayitliKonumuYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('secili_lat') ?? _lat;
    final lng = prefs.getDouble('secili_lng') ?? _lng;
    final sehir = prefs.getString('secili_sehir') ?? 'İstanbul';
    if (mounted) _hesapla(lat, lng, sehir);

    final manuel = prefs.getBool('manuel_sehir_modu') ?? false;
    if (!manuel) {
      await _gpsIleGuncelle(sessiz: true);
    }
  }

  Future<void> _gpsIleGuncelle({bool sessiz = false}) async {
    try {
      final izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.always ||
          izin == LocationPermission.whileInUse) {
        final pos = await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition();
        if (!mounted) return;
        _hesapla(
          pos.latitude,
          pos.longitude,
          'GPS (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})',
        );
      } else if (!sessiz && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konum izni yok; seçili şehrinize göre kıble gösteriliyor.'),
          ),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kıble Pusulası'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => _gpsIleGuncelle(sessiz: false),
            icon: const Icon(Icons.my_location),
            tooltip: 'GPS ile güncelle',
          ),
        ],
      ),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (context, snapshot) {
          final pusula = snapshot.data?.heading;

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (pusula == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.explore_off, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      'Bu cihazda manyetik pusula sensörü bulunamadı.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_konumBilgisi için Kıble açısı: ${_kibleAcisi.toStringAsFixed(1)}°',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kâbe\'ye mesafe: ${_kabeMesafeKm.round()} km',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            );
          }

          final fark = ((_kibleAcisi - pusula + 540) % 360) - 180;
          final hizali = fark.abs() <= 5;
          if (hizali && !_oncekiHizali) {
            HapticFeedback.heavyImpact();
          }
          _oncekiHizali = hizali;

          final yonIpucu = hizali
              ? 'Kıble Yönündesiniz'
              : (fark > 0
                  ? 'Sağa ${fark.abs().round()}° dönün'
                  : 'Sola ${fark.abs().round()}° dönün');

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: hizali
                        ? const LinearGradient(
                            colors: [Color(0xFF0B5D4B), Color(0xFF138A6E)],
                          )
                        : null,
                    color: hizali ? null : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: hizali
                        ? [
                            BoxShadow(
                              color: const Color(0xFF0B5D4B).withValues(alpha: 0.4),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hizali ? Icons.check_circle : Icons.explore,
                        size: 20,
                        color: hizali
                            ? const Color(0xFFFFD54F)
                            : const Color(0xFFC59B27),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        yonIpucu,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: hizali ? Colors.white : cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Üst sabit referans üçgeni (telefonun baktığı yön)
                Icon(
                  Icons.arrow_drop_down,
                  size: 36,
                  color: hizali ? const Color(0xFF0B5D4B) : const Color(0xFFC59B27),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: koyu
                          ? [const Color(0xFF102A24), const Color(0xFF071512)]
                          : [const Color(0xFFFAF6EB), const Color(0xFFE7DFC8)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: hizali
                            ? const Color(0xFF0B5D4B).withValues(alpha: 0.45)
                            : Colors.black.withValues(alpha: 0.14),
                        blurRadius: hizali ? 28 : 16,
                        spreadRadius: hizali ? 4 : 1,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Dönen pusula kadranı
                      Transform.rotate(
                        angle: -pusula * math.pi / 180,
                        child: CustomPaint(
                          size: const Size(300, 300),
                          painter: _GelismisPusulaPainter(
                            koyu: koyu,
                            hizali: hizali,
                          ),
                        ),
                      ),
                      // Kıble yönünü gösteren ibre ve Kâbe işareti
                      Transform.rotate(
                        angle: fark * math.pi / 180,
                        child: CustomPaint(
                          size: const Size(250, 250),
                          painter: _KibleIbrePainter(hizali: hizali),
                        ),
                      ),
                      // Merkez zümrüt-altın düğme
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0B5D4B),
                          border: Border.all(
                            color: const Color(0xFFF0C75E),
                            width: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _BilgiKutusu(
                        etiket: 'Kıble Açısı',
                        deger: '${_kibleAcisi.toStringAsFixed(1)}°',
                        ikon: Icons.explore_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BilgiKutusu(
                        etiket: 'Kâbe Mesafesi',
                        deger: '${_kabeMesafeKm.round()} km',
                        ikon: Icons.mosque_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: cs.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Konum: $_konumBilgisi • En doğru sonuç için telefonu yere paralel tutun ve metal eşyalardan uzaklaşıp havada 8 çizerek kalibre edin.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BilgiKutusu extends StatelessWidget {
  final String etiket;
  final String deger;
  final IconData ikon;

  const _BilgiKutusu({
    required this.etiket,
    required this.deger,
    required this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(ikon, color: cs.primary, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etiket, style: Theme.of(context).textTheme.labelSmall),
              Text(
                deger,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GelismisPusulaPainter extends CustomPainter {
  final bool koyu;
  final bool hizali;

  _GelismisPusulaPainter({required this.koyu, required this.hizali});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 10;

    final disHalka = Paint()
      ..color = hizali ? const Color(0xFF0B5D4B) : const Color(0xFFC59B27)
      ..style = PaintingStyle.stroke
      ..strokeWidth = hizali ? 5 : 3;
    canvas.drawCircle(c, r, disHalka);

    final icHalka = Paint()
      ..color = (koyu ? Colors.white : const Color(0xFF0B5D4B))
          .withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(c, r - 34, icHalka);

    for (int d = 0; d < 360; d += 5) {
      final rad = d * math.pi / 180;
      final ana = d % 90 == 0;
      final orta = d % 30 == 0;
      final len = ana ? 14.0 : (orta ? 10.0 : 5.0);
      final p = Paint()
        ..color = ana
            ? const Color(0xFFC59B27)
            : (koyu ? Colors.white54 : Colors.black45)
        ..strokeWidth = ana ? 2.2 : (orta ? 1.5 : 1.0);
      canvas.drawLine(
        Offset(c.dx + (r - len) * math.sin(rad), c.dy - (r - len) * math.cos(rad)),
        Offset(c.dx + r * math.sin(rad), c.dy - r * math.cos(rad)),
        p,
      );
    }

    const yonler = [
      ('K', 0.0, Colors.redAccent),
      ('D', 90.0, null),
      ('G', 180.0, null),
      ('B', 270.0, null),
    ];
    for (final (harf, deg, ozelRenk) in yonler) {
      final rad = deg * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: harf,
          style: TextStyle(
            color: ozelRenk ?? (koyu ? Colors.white : const Color(0xFF15312A)),
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(
        c.dx + (r - 24) * math.sin(rad) - tp.width / 2,
        c.dy - (r - 24) * math.cos(rad) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(covariant _GelismisPusulaPainter old) =>
      old.hizali != hizali || old.koyu != koyu;
}

class _KibleIbrePainter extends CustomPainter {
  final bool hizali;
  _KibleIbrePainter({required this.hizali});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final ustY = 26.0;

    // İbre üst üçgeni (Kıble yönü)
    final ustOk = Path()
      ..moveTo(c.dx, ustY + 18)
      ..lineTo(c.dx - 11, c.dy)
      ..lineTo(c.dx + 11, c.dy)
      ..close();
    canvas.drawPath(
      ustOk,
      Paint()..color = hizali ? const Color(0xFF0B5D4B) : const Color(0xFFD4AF37),
    );

    // İbre alt kuyruğu
    final altOk = Path()
      ..moveTo(c.dx, size.height - 46)
      ..lineTo(c.dx - 8, c.dy)
      ..lineTo(c.dx + 8, c.dy)
      ..close();
    canvas.drawPath(
      altOk,
      Paint()..color = Colors.grey.withValues(alpha: 0.45),
    );

    // Kâbe sembolü (ibre ucunda siyah-altın kare)
    final kabeRect = Rect.fromCenter(
      center: Offset(c.dx, ustY + 6),
      width: 24,
      height: 24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabeRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF1A1A1A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabeRect, const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFFF0C75E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    // Kâbe altın şerit (Kisve kuşağı)
    canvas.drawLine(
      Offset(kabeRect.left + 2, kabeRect.top + 8),
      Offset(kabeRect.right - 2, kabeRect.top + 8),
      Paint()
        ..color = const Color(0xFFF0C75E)
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _KibleIbrePainter old) => old.hizali != hizali;
}
