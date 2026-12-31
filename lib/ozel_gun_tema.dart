import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'icerik_servisi.dart';
import 'tema.dart';

enum OzelGunTemaTipi {
  normal('Otomatik (Takvime Göre)'),
  cuma('Hayırlı Cumalar'),
  ramazan('Ramazan-ı Şerif'),
  kadir('Kadir Gecesi'),
  kandil('Kandil Gecesi'),
  bayram('Ramazan / Kurban Bayramı');

  final String etiket;
  const OzelGunTemaTipi(this.etiket);
}

class OzelGunTemaStili {
  final OzelGunTemaTipi tip;
  final List<Color> gradient;
  final Color vurgu;
  final String? rozet;
  final IconData rozetIkon;

  const OzelGunTemaStili({
    required this.tip,
    required this.gradient,
    required this.vurgu,
    this.rozet,
    this.rozetIkon = Icons.nights_stay_rounded,
  });

  static const String _prefKey = 'ozel_gun_tema_onizleme';

  static Future<String> onizlemeKoduOku() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey) ?? 'oto';
  }

  static Future<void> onizlemeKoduKaydet(String kod) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, kod);
  }

  static OzelGunTemaStili aktifStiliBul({String onizlemeKodu = 'oto'}) {
    String? anahtar;
    String? ozelRozet;

    if (onizlemeKodu != 'oto') {
      anahtar = onizlemeKodu;
    } else {
      final bugun = IcerikServisi.bugununOzelGunu();
      anahtar = bugun?.anahtar;
      ozelRozet = bugun?.altNot;
    }

    switch (anahtar) {
      case 'ramazan':
        return OzelGunTemaStili(
          tip: OzelGunTemaTipi.ramazan,
          gradient: const [Color(0xFF142D61), Color(0xFF071430)],
          vurgu: const Color(0xFFFFD86B),
          rozet: ozelRozet ?? 'Hoş Geldin Ya Şehr-i Ramazan',
          rozetIkon: Icons.nightlight_round,
        );
      case 'kadir':
        return OzelGunTemaStili(
          tip: OzelGunTemaTipi.kadir,
          gradient: const [Color(0xFF281654), Color(0xFF0B1638)],
          vurgu: const Color(0xFFFFDE7A),
          rozet: ozelRozet ?? 'Kadir Geceniz Mübarek Olsun',
          rozetIkon: Icons.nights_stay_rounded,
        );
      case 'regaib':
      case 'mirac':
      case 'berat':
      case 'mevlid':
      case 'kandil':
      case 'uc_aylar':
        return OzelGunTemaStili(
          tip: OzelGunTemaTipi.kandil,
          gradient: const [Color(0xFF113847), Color(0xFF061B24)],
          vurgu: const Color(0xFFF6C958),
          rozet: ozelRozet ?? 'Kandiliniz Mübarek Olsun',
          rozetIkon: Icons.light_mode_outlined,
        );
      case 'ramazan_bayrami':
      case 'kurban_bayrami':
      case 'bayram':
      case 'asure':
      case 'hicri_yilbasi':
        return OzelGunTemaStili(
          tip: OzelGunTemaTipi.bayram,
          gradient: const [Color(0xFF6B162C), Color(0xFF330814)],
          vurgu: const Color(0xFFFFD86B),
          rozet: ozelRozet ?? 'Bayramınız Mübarek Olsun',
          rozetIkon: Icons.celebration_outlined,
        );
      case 'cuma':
        return OzelGunTemaStili(
          tip: OzelGunTemaTipi.cuma,
          gradient: const [Color(0xFF0F6B54), Color(0xFF06372A)],
          vurgu: const Color(0xFFFFDC73),
          rozet: ozelRozet ?? 'Hayırlı Cumalar',
          rozetIkon: Icons.mosque_outlined,
        );
      default:
        return const OzelGunTemaStili(
          tip: OzelGunTemaTipi.normal,
          gradient: [Color(0xFF0B5D4B), Color(0xFF062E25)],
          vurgu: Color(0xFFFFD54F),
        );
    }
  }
}

/// Ana kart üzerinde normal günlerde İslami geometrik desen,
/// Ramazan/Kandil/Bayram/Cuma günlerinde ise altın hilal, fener (kandil),
/// yıldızlar ve cami silüeti çizen özel görsel katman.
class OzelGunHeroPainter extends CustomPainter {
  final OzelGunTemaTipi tip;
  final Color vurgu;

  const OzelGunHeroPainter({required this.tip, required this.vurgu});

  @override
  void paint(Canvas canvas, Size size) {
    if (tip == OzelGunTemaTipi.normal) {
      _geometrikDesenCiz(canvas, size);
      return;
    }

    // Tüm özel günlerde ince yıldızlar
    _yildizlarCiz(canvas, size);

    if (tip == OzelGunTemaTipi.ramazan || tip == OzelGunTemaTipi.kadir) {
      _hilalCiz(canvas, Offset(size.width * 0.86, size.height * 0.22), 24);
      _fenerCiz(canvas, Offset(size.width * 0.12, 0), 54, 13);
      _fenerCiz(canvas, Offset(size.width * 0.22, 0), 34, 9);
      _camiSiluetiCiz(canvas, size);
    } else if (tip == OzelGunTemaTipi.kandil) {
      _fenerCiz(canvas, Offset(size.width * 0.13, 0), 56, 13);
      _fenerCiz(canvas, Offset(size.width * 0.87, 0), 56, 13);
      _hilalCiz(canvas, Offset(size.width * 0.82, size.height * 0.78), 18);
    } else if (tip == OzelGunTemaTipi.bayram) {
      _hilalCiz(canvas, Offset(size.width * 0.15, size.height * 0.22), 20);
      _fenerCiz(canvas, Offset(size.width * 0.86, 0), 52, 13);
      _fenerCiz(canvas, Offset(size.width * 0.76, 0), 34, 9);
      _camiSiluetiCiz(canvas, size);
    } else if (tip == OzelGunTemaTipi.cuma) {
      _geometrikDesenCiz(canvas, size);
      _hilalCiz(canvas, Offset(size.width * 0.14, size.height * 0.22), 18);
      _camiSiluetiCiz(canvas, size);
    }
  }

  void _geometrikDesenCiz(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = vurgu.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final merkez = Offset(size.width * 0.85, size.height * 0.25);
    for (int i = 0; i < 8; i++) {
      final aci = i * math.pi / 4;
      canvas.drawCircle(
        Offset(
          merkez.dx + math.cos(aci) * 28,
          merkez.dy + math.sin(aci) * 28,
        ),
        34,
        paint,
      );
    }

    final merkez2 = Offset(size.width * 0.12, size.height * 0.8);
    for (int i = 0; i < 6; i++) {
      final aci = i * math.pi / 3;
      canvas.drawCircle(
        Offset(
          merkez2.dx + math.cos(aci) * 22,
          merkez2.dy + math.sin(aci) * 22,
        ),
        26,
        paint,
      );
    }
  }

  void _hilalCiz(Canvas canvas, Offset merkez, double r) {
    final dis = Path()
      ..addOval(Rect.fromCircle(center: merkez, radius: r));
    final ic = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(merkez.dx - r * 0.34, merkez.dy - r * 0.12),
          radius: r * 0.82,
        ),
      );
    final hilal = Path.combine(PathOperation.difference, dis, ic);
    canvas.drawPath(
      hilal,
      Paint()..color = vurgu.withValues(alpha: 0.32),
    );
  }

  void _fenerCiz(Canvas canvas, Offset ust, double ipUzunluk, double genislik) {
    final ipPaint = Paint()
      ..color = vurgu.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    final altY = ust.dy + ipUzunluk;
    canvas.drawLine(ust, Offset(ust.dx, altY), ipPaint);

    // Parlama halesi
    canvas.drawCircle(
      Offset(ust.dx, altY + genislik),
      genislik * 1.9,
      Paint()..color = vurgu.withValues(alpha: 0.12),
    );

    // Fener gövdesi
    final body = Path()
      ..moveTo(ust.dx, altY)
      ..lineTo(ust.dx + genislik, altY + genislik * 0.75)
      ..lineTo(ust.dx + genislik * 0.7, altY + genislik * 2.0)
      ..lineTo(ust.dx - genislik * 0.7, altY + genislik * 2.0)
      ..lineTo(ust.dx - genislik, altY + genislik * 0.75)
      ..close();

    canvas.drawPath(
      body,
      Paint()..color = vurgu.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = vurgu.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  void _yildizlarCiz(Canvas canvas, Size size) {
    final p = Paint()..color = vurgu.withValues(alpha: 0.35);
    final noktalar = [
      Offset(size.width * 0.08, size.height * 0.45),
      Offset(size.width * 0.18, size.height * 0.30),
      Offset(size.width * 0.30, size.height * 0.14),
      Offset(size.width * 0.72, size.height * 0.14),
      Offset(size.width * 0.80, size.height * 0.36),
      Offset(size.width * 0.92, size.height * 0.48),
      Offset(size.width * 0.14, size.height * 0.72),
      Offset(size.width * 0.88, size.height * 0.70),
    ];
    for (int i = 0; i < noktalar.length; i++) {
      final r = i.isEven ? 2.2 : 1.5;
      canvas.drawCircle(noktalar[i], r, p);
    }
  }

  void _camiSiluetiCiz(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black.withValues(alpha: 0.14);
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 18)
      ..quadraticBezierTo(w * 0.10, h - 46, w * 0.20, h - 18)
      ..lineTo(w * 0.26, h - 18)
      ..lineTo(w * 0.26, h - 42)
      ..lineTo(w * 0.28, h - 54)
      ..lineTo(w * 0.30, h - 42)
      ..lineTo(w * 0.30, h - 18)
      ..lineTo(w * 0.70, h - 18)
      ..lineTo(w * 0.70, h - 42)
      ..lineTo(w * 0.72, h - 54)
      ..lineTo(w * 0.74, h - 42)
      ..lineTo(w * 0.74, h - 18)
      ..lineTo(w * 0.80, h - 18)
      ..quadraticBezierTo(w * 0.90, h - 46, w, h - 18)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant OzelGunHeroPainter oldDelegate) =>
      oldDelegate.tip != tip || oldDelegate.vurgu != vurgu;
}


/// Özel günlerde (Cuma, Ramazan, Kadir, Kandil, Bayram) ana kart üzerinde
/// pırıldayan yıldızlar, süzülen altın nur zerreleri ve hafifçe salınan Osmanlı
/// feneri efekti oluşturan pil dostu canlı animasyon katmanı.
class OzelGunCanliEfektKatmani extends StatefulWidget {
  final OzelGunTemaTipi tip;
  final Color vurgu;

  const OzelGunCanliEfektKatmani({
    super.key,
    required this.tip,
    required this.vurgu,
  });

  @override
  State<OzelGunCanliEfektKatmani> createState() =>
      _OzelGunCanliEfektKatmaniState();
}

class _OzelGunCanliEfektKatmaniState extends State<OzelGunCanliEfektKatmani>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    animasyonlarAktifNotifier.addListener(_animDurumuGuncelle);
    _animDurumuGuncelle();
  }

  bool get _kisMevsimi {
    final ay = DateTime.now().month;
    return ay == 12 || ay == 1 || ay == 2;
  }

  bool get _canliCalismali =>
      animasyonlarAktifNotifier.value &&
      (widget.tip != OzelGunTemaTipi.normal || _kisMevsimi);

  void _animDurumuGuncelle() {
    if (!mounted) return;
    if (_canliCalismali) {
      if (!_ctrl.isAnimating) _ctrl.repeat();
    } else {
      if (_ctrl.isAnimating) _ctrl.stop();
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant OzelGunCanliEfektKatmani oldWidget) {
    super.didUpdateWidget(oldWidget);
    _animDurumuGuncelle();
  }

  @override
  void dispose() {
    animasyonlarAktifNotifier.removeListener(_animDurumuGuncelle);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_canliCalismali) {
      return CustomPaint(
        painter: OzelGunHeroPainter(tip: widget.tip, vurgu: widget.vurgu),
      );
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CustomPaint(
          painter: _OzelGunCanliPainter(
            tip: widget.tip,
            vurgu: widget.vurgu,
            t: _ctrl.value,
            karAktif: _kisMevsimi,
          ),
        ),
      ),
    );
  }
}

class _OzelGunCanliPainter extends CustomPainter {
  final OzelGunTemaTipi tip;
  final Color vurgu;
  final double t;
  final bool karAktif;

  const _OzelGunCanliPainter({
    required this.tip,
    required this.vurgu,
    required this.t,
    this.karAktif = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Temel cami silüeti, hilal ve fener çizimi
    OzelGunHeroPainter(tip: tip, vurgu: vurgu).paint(canvas, size);

    final faz = t * 2 * math.pi;

    // 1. Yumuşak altın nur haleleri (nefes alan parıltı)
    final nabiz = 0.06 + 0.05 * (0.5 + 0.5 * math.sin(faz));
    final halePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          vurgu.withValues(alpha: nabiz * 2.2),
          vurgu.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.84, size.height * 0.24),
          radius: size.width * 0.36,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.24),
      size.width * 0.36,
      halePaint,
    );

    // 2. Pırıldayan altın yıldızlar & yukarı süzülen nur zerreleri
    const noktalar = [
      (0.14, 0.26, 2.2, 0.0),
      (0.28, 0.16, 1.8, 1.1),
      (0.45, 0.22, 2.5, 2.3),
      (0.62, 0.14, 1.9, 3.4),
      (0.76, 0.32, 2.4, 4.2),
      (0.90, 0.42, 1.7, 5.1),
      (0.36, 0.48, 1.6, 1.8),
      (0.55, 0.38, 2.0, 2.9),
      (0.18, 0.62, 1.5, 4.7),
      (0.70, 0.58, 1.8, 0.6),
    ];

    for (final p in noktalar) {
      final parilti = 0.20 + 0.72 * (0.5 + 0.5 * math.sin(faz + p.$4));
      final yukariKayma = ((t + p.$4 / 6.28) % 1.0) * 18.0;
      final cx = size.width * p.$1 + math.sin(faz + p.$4) * 4.0;
      final cy = (size.height * p.$2) - yukariKayma;
      final starPaint = Paint()..color = vurgu.withValues(alpha: parilti * 0.75);
      canvas.drawCircle(Offset(cx, cy), p.$3, starPaint);

      // İnce dört köşe ışıltı haçı
      final cizgiPaint = Paint()
        ..color = vurgu.withValues(alpha: parilti * 0.45)
        ..strokeWidth = 0.9;
      final kol = p.$3 * 2.4;
      canvas.drawLine(Offset(cx - kol, cy), Offset(cx + kol, cy), cizgiPaint);
      canvas.drawLine(Offset(cx, cy - kol), Offset(cx, cy + kol), cizgiPaint);
    }

    // 3. Ramazan / Kadir / Kandil için fener ışığı parıltısı
    if (tip == OzelGunTemaTipi.ramazan ||
        tip == OzelGunTemaTipi.kadir ||
        tip == OzelGunTemaTipi.kandil) {
      final salinim = math.sin(faz) * 4.5;
      final fenerMerkez = Offset(size.width * 0.12 + salinim, 62);
      final fenerIsik = Paint()
        ..shader = RadialGradient(
          colors: [
            vurgu.withValues(alpha: 0.28 + 0.12 * math.sin(faz * 2).abs()),
            vurgu.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: fenerMerkez, radius: 34));
      canvas.drawCircle(fenerMerkez, 34, fenerIsik);
    }

    // 4. Kış aylarında (Aralık–Şubat) yumuşak derinlikli ve pürüzsüz kar taneleri
    if (karAktif) {
      const taneler = [
        (0.07, 0.10, 2.3, 0.0, 0.55),
        (0.16, 0.38, 1.6, 1.2, 0.40),
        (0.25, 0.72, 2.6, 2.1, 0.65),
        (0.35, 0.22, 1.8, 3.0, 0.45),
        (0.47, 0.55, 2.4, 0.8, 0.60),
        (0.58, 0.15, 1.5, 4.1, 0.38),
        (0.68, 0.64, 2.8, 2.7, 0.70),
        (0.79, 0.30, 1.9, 5.0, 0.48),
        (0.88, 0.80, 2.2, 1.6, 0.55),
        (0.94, 0.45, 1.7, 3.6, 0.42),
        (0.31, 0.88, 2.1, 4.5, 0.50),
        (0.74, 0.05, 1.6, 0.4, 0.36),
      ];
      for (final f in taneler) {
        final yOran = (f.$2 + t) % 1.0;
        final xKayma = math.sin(faz + f.$4) * 9.0;
        final cx = (size.width * f.$1 + xKayma).clamp(0.0, size.width);
        final cy = size.height * yOran;
        final r = f.$3;
        final glow = Paint()..color = Colors.white.withValues(alpha: f.$5 * 0.28);
        canvas.drawCircle(Offset(cx, cy), r * 2.1, glow);
        final core = Paint()..color = Colors.white.withValues(alpha: f.$5);
        canvas.drawCircle(Offset(cx, cy), r, core);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OzelGunCanliPainter old) =>
      old.t != t || old.tip != tip || old.vurgu != vurgu || old.karAktif != karAktif;
}
