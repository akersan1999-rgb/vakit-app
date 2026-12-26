import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

/// Samsung Galaxy Watch (Wear OS) uyumlu AMOLED Saat Modu &
/// Akıllı Saat Kurulum / Senkronizasyon Ekranı (Ayarlar içinden erişilir).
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

  static const _saatPlayMarketUri =
      'market://details?id=com.ersanak.huzurvakti.wear';
  static const _saatPlayWebUrl =
      'https://play.google.com/store/apps/details?id=com.ersanak.huzurvakti.wear';
  static const _saatApkUrl =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/huzur-vakti-saat.apk';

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

  Future<void> _saatApkIndir() async {
    final uri = Uri.parse(_saatApkUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
    final ekranW = MediaQuery.of(context).size.width;
    final kadranBoyut = (ekranW * 0.72).clamp(230.0, 300.0);

    return Scaffold(
      backgroundColor: const Color(0xFF040A08),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Akıllı Saat (Wear OS)'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Center(
              child: Container(
                width: kadranBoyut,
                height: kadranBoyut,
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
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.sehirAdi.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7CE8C4),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            DateFormat('HH:mm').format(_simdi),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 46,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFF0C75E).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '$hedefAd • $saat:$dk:$sn',
                            style: const TextStyle(
                              color: Color(0xFFFFE082),
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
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
                              ],
                            ),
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
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF0C75E),
                  foregroundColor: const Color(0xFF05261F),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saatApkIndir,
                icon: const Icon(Icons.download_rounded),
                label: const Text(
                  'Samsung Galaxy Watch (Wear OS) APK İndir',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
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
                      Expanded(
                        child: Text(
                          'Samsung Galaxy Watch & Wear OS Bağlantısı',
                          style: TextStyle(
                            color: Color(0xFFF6D97A),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    '1. Bildirim Eşleme: Galaxy Wearable uygulamasından Bildirimler > Uygulama Bildirimleri bölümüne girip "Huzur Vakti"ni açın.\n'
                    '2. Bağımsız Saat Uygulaması: Yukarıdan Wear OS APK dosyasını telefonunuza indirip Wear Installer 2 ile Wi-Fi üzerinden saatinize kurabilirsiniz.\n'
                    '3. Bu ekranı ayrıca telefonunuzda gece başucu AMOLED saat modu olarak da kullanabilirsiniz.',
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
      default:
        return 'İmsak';
    }
  }
}

class _SaatHalkaPainter extends CustomPainter {
  final double oran;
  const _SaatHalkaPainter({required this.oran});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final arka = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final on = Paint()
      ..color = const Color(0xFFF0C75E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, arka);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * oran,
      false,
      on,
    );
  }

  @override
  bool shouldRepaint(covariant _SaatHalkaPainter oldDelegate) =>
      oldDelegate.oran != oran;
}
