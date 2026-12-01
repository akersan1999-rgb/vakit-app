import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

class KibleEkrani extends StatefulWidget {
  const KibleEkrani({super.key});

  @override
  State<KibleEkrani> createState() => _KibleEkraniState();
}

class _KibleEkraniState extends State<KibleEkrani> {
  double _kibleAcisi = Qibla(Coordinates(41.0082, 28.9784)).direction;
  String _konumBilgisi = 'Varsayılan konum (İstanbul)';
  bool _oncekiHizali = false;

  @override
  void initState() {
    super.initState();
    _konumuAl();
  }

  Future<void> _konumuAl() async {
    try {
      final izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.always ||
          izin == LocationPermission.whileInUse) {
        final pos = await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition();
        if (!mounted) return;
        setState(() {
          _kibleAcisi = Qibla(Coordinates(pos.latitude, pos.longitude)).direction;
          _konumBilgisi =
              'GPS: ${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)}';
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kıble Pusulası'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _konumuAl,
            icon: const Icon(Icons.my_location),
            tooltip: 'Konumu güncelle',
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
                      'Bu cihazda pusula sensörü bulunamadı.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Konumunuz için Kıble açısı: ${_kibleAcisi.toStringAsFixed(1)}°',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            );
          }

          final fark = ((_kibleAcisi - pusula + 540) % 360) - 180;
          final hizali = fark.abs() <= 5;
          if (hizali && !_oncekiHizali) {
            HapticFeedback.mediumImpact();
          }
          _oncekiHizali = hizali;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: hizali
                          ? const Color(0xFF0B5D4B)
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      hizali
                          ? 'Kıble yönündesiniz'
                          : 'Telefonu altın oka doğru çevirin',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: hizali ? Colors.white : cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 270,
                    height: 270,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.rotate(
                          angle: -pusula * math.pi / 180,
                          child: CustomPaint(
                            size: const Size(270, 270),
                            painter: _PusulaKadranPainter(
                              renk: cs.outline,
                              metinRenk: cs.onSurface,
                              hizali: hizali,
                            ),
                          ),
                        ),
                        Transform.rotate(
                          angle: fark * math.pi / 180,
                          child: Icon(
                            Icons.navigation,
                            size: 110,
                            color: hizali
                                ? const Color(0xFF0B5D4B)
                                : const Color(0xFFD4AF37),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Kıble: ${_kibleAcisi.toStringAsFixed(1)}°  •  Pusula: ${pusula.toStringAsFixed(0)}°',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _konumBilgisi,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'En iyi doğruluk için telefonu yere paralel tutun ve 8 çizerek kalibre edin.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PusulaKadranPainter extends CustomPainter {
  final Color renk;
  final Color metinRenk;
  final bool hizali;

  _PusulaKadranPainter({
    required this.renk,
    required this.metinRenk,
    required this.hizali,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final merkez = Offset(size.width / 2, size.height / 2);
    final yaricap = size.width / 2 - 8;

    final cemberPaint = Paint()
      ..color = hizali ? const Color(0xFF0B5D4B) : renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = hizali ? 4 : 2;
    canvas.drawCircle(merkez, yaricap, cemberPaint);

    final cizgiPaint = Paint()
      ..color = renk.withValues(alpha: 0.6)
      ..strokeWidth = 1.5;

    for (int i = 0; i < 36; i++) {
      final aci = i * 10 * math.pi / 180;
      final uzunluk = i % 9 == 0 ? 14.0 : 7.0;
      final p1 = Offset(
        merkez.dx + (yaricap - uzunluk) * math.sin(aci),
        merkez.dy - (yaricap - uzunluk) * math.cos(aci),
      );
      final p2 = Offset(
        merkez.dx + yaricap * math.sin(aci),
        merkez.dy - yaricap * math.cos(aci),
      );
      canvas.drawLine(p1, p2, cizgiPaint);
    }

    const yonler = [('K', 0.0), ('D', 90.0), ('G', 180.0), ('B', 270.0)];
    for (final (harf, derece) in yonler) {
      final aci = derece * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: harf,
          style: TextStyle(
            color: harf == 'K' ? Colors.redAccent : metinRenk,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(
        merkez.dx + (yaricap - 28) * math.sin(aci) - tp.width / 2,
        merkez.dy - (yaricap - 28) * math.cos(aci) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(covariant _PusulaKadranPainter old) =>
      old.hizali != hizali || old.renk != renk;
}
