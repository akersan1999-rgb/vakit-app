import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Samsung Galaxy Watch (Wear OS) tarzı yuvarlak AMOLED Saat Modu &
/// Akıllı Saat Eşleştirme Ekranı.
class SaatModuEkrani extends StatefulWidget {
  final double lat;
  final double lng;
  final String sehirAdi;

  const SaatModuEkrani({
    super.key,
    required this.lat,
    required this.lng,
    required this.sehirAdi,
  });

  @override
  State<SaatModuEkrani> createState() => _SaatModuEkraniState();
}

class _SaatModuEkraniState extends State<SaatModuEkrani> {
  Timer? _timer;
  DateTime _simdi = DateTime.now();
  int _hizliZikir = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _simdi = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coords = Coordinates(widget.lat, widget.lng);
    final params = CalculationMethod.turkey.getParameters();
    params.madhab = Madhab.shafi;
    final vakitler = PrayerTimes.today(coords, params);
    final kible = Qibla(coords).direction;

    final siradaki = vakitler.nextPrayer();
    DateTime? hedefZaman = vakitler.timeForPrayer(siradaki);
    String hedefAd = _vakitAdi(siradaki);
    if (hedefZaman == null) {
      final yarin = PrayerTimes(
        coords,
        DateComponents.from(_simdi.add(const Duration(days: 1))),
        params,
      );
      hedefZaman = yarin.fajr;
      hedefAd = 'İmsak';
    }

    final kalan = hedefZaman.difference(_simdi);
    final saat = kalan.inHours.clamp(0, 23).toString().padLeft(2, '0');
    final dk = (kalan.inMinutes % 60).clamp(0, 59).toString().padLeft(2, '0');
    final sn = (kalan.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
    final oran = (1.0 - (kalan.inSeconds / (6 * 3600)).clamp(0.0, 1.0));

    return Scaffold(
      backgroundColor: const Color(0xFF040A08),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Akıllı Saat & Watch Modu'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Samsung Galaxy Watch Yuvarlak AMOLED Kadran
            Center(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFF0E382D), Color(0xFF040D0B)],
                  ),
                  border: Border.all(
                    color: const Color(0xFFF0C75E).withValues(alpha: 0.75),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0E7A62).withValues(alpha: 0.35),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: CustomPaint(
                  painter: _SaatHalkaPainter(oran: oran),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.sehirAdi.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF7CE8C4),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('HH:mm').format(_simdi),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0C75E).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '$hedefAd • $saat:$dk:$sn',
                          style: const TextStyle(
                            color: Color(0xFFFFE082),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            color: Color(0xFF7CE8C4),
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Kıble ${kible.round()}°',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 14),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() => _hizliZikir++);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E7A62),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Zikir: $_hizliZikir',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1F1A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.35),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.watch_rounded,
                        color: Color(0xFFF6D97A),
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Samsung Galaxy Watch & Wear OS Bağlantısı',
                        style: TextStyle(
                          color: Color(0xFFF6D97A),
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    '1. Telefonunuzdaki Galaxy Wearable uygulamasından Bildirimler > Uygulama Bildirimleri bölümüne girip "Huzur Vakti"ni açın.\n'
                    '2. Her ezan vaktinde ve vakit öncesi hatırlatmalarda saatinize otomatik zengin vakit kartı ve titreşim gelir.\n'
                    '3. Bu ekranı gece başucu veya AMOLED saat modu olarak da kullanabilirsiniz.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.5,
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

  String _vakitAdi(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'İmsak';
      case Prayer.sunrise:
        return 'Güneş';
      case Prayer.dhuhr:
        return 'Öğle';
      case Prayer.asr:
        return 'İkindi';
      case Prayer.maghrib:
        return 'Akşam';
      case Prayer.isha:
        return 'Yatsı';
      case Prayer.none:
        return 'İmsak';
    }
  }
}

class _SaatHalkaPainter extends CustomPainter {
  final double oran;
  _SaatHalkaPainter({required this.oran});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 12;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );

    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * oran.clamp(0.02, 1.0),
      false,
      Paint()
        ..color = const Color(0xFFF0C75E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SaatHalkaPainter old) => old.oran != oran;
}
