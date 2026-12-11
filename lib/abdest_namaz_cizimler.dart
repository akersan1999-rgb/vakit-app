import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Abdest adımları için %100 çevrimdışı, zarif ve anlaşılır vektör çizimleri.
enum AbdestGorselTipi {
  niyet,
  eller,
  agiz,
  burun,
  yuz,
  kollar,
  basMesh,
  kulakEnse,
  ayaklar,
  dua,
}

/// Namaz kılınışı duruşları için %100 çevrimdışı vektör çizimleri.
enum NamazDurusTipi {
  niyetKible,
  tekbir,
  kiyam,
  ruku,
  kavme,
  secde,
  kade,
  selam,
}

class AbdestGorselKarti extends StatelessWidget {
  final AbdestGorselTipi tip;
  final bool farzMi;

  const AbdestGorselKarti({
    super.key,
    required this.tip,
    required this.farzMi,
  });

  @override
  Widget build(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: farzMi
              ? (koyu
                  ? [const Color(0xFF0E4D3E), const Color(0xFF072A21)]
                  : [const Color(0xFFE3F5EE), const Color(0xFFC8EADF)])
              : (koyu
                  ? [const Color(0xFF1F2D3A), const Color(0xFF111B24)]
                  : [const Color(0xFFEBF4FA), const Color(0xFFD6E9F5)]),
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: farzMi
              ? const Color(0xFF0B5D4B).withValues(alpha: koyu ? 0.8 : 0.45)
              : const Color(0xFF2B7BB9).withValues(alpha: koyu ? 0.7 : 0.35),
          width: 1.3,
        ),
      ),
      child: CustomPaint(
        painter: _AbdestPainter(tip: tip, koyu: koyu, farzMi: farzMi),
      ),
    );
  }
}

class _AbdestPainter extends CustomPainter {
  final AbdestGorselTipi tip;
  final bool koyu;
  final bool farzMi;

  const _AbdestPainter({
    required this.tip,
    required this.koyu,
    required this.farzMi,
  });

  void _suDamlasi(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 1.4)
      ..quadraticBezierTo(c.dx + r, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r, c.dy, c.dx, c.dy - r * 1.4)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ana = koyu ? const Color(0xFF9CE3CE) : const Color(0xFF0B5D4B);
    final altin = koyu ? const Color(0xFFF6D97A) : const Color(0xFFC59B27);
    final su = koyu ? const Color(0xFF60C5FF) : const Color(0xFF1E88E5);

    final cizgi = Paint()
      ..color = ana
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dolgu = Paint()
      ..color = ana.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;

    final suBoya = Paint()
      ..color = su
      ..style = PaintingStyle.fill;

    final altinCizgi = Paint()
      ..color = altin
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    switch (tip) {
      case AbdestGorselTipi.niyet:
        // Kalp + Hilal (Niyet ve Besmele)
        final kalp = Path()
          ..moveTo(w * 0.5, h * 0.72)
          ..cubicTo(w * 0.2, h * 0.52, w * 0.24, h * 0.26, w * 0.5, h * 0.38)
          ..cubicTo(w * 0.76, h * 0.26, w * 0.8, h * 0.52, w * 0.5, h * 0.72);
        canvas.drawPath(kalp, dolgu);
        canvas.drawPath(kalp, cizgi);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.2), radius: 8),
          0.5,
          4.2,
          false,
          altinCizgi,
        );
        break;

      case AbdestGorselTipi.eller:
        // İki el bileğe kadar + su damlaları
        final el1 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.24, h * 0.38, w * 0.22, h * 0.36),
          const Radius.circular(8),
        );
        final el2 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.54, h * 0.38, w * 0.22, h * 0.36),
          const Radius.circular(8),
        );
        canvas.drawRRect(el1, dolgu);
        canvas.drawRRect(el1, cizgi);
        canvas.drawRRect(el2, dolgu);
        canvas.drawRRect(el2, cizgi);
        // Bilek çizgisi
        canvas.drawLine(Offset(w * 0.22, h * 0.74), Offset(w * 0.48, h * 0.74), altinCizgi);
        canvas.drawLine(Offset(w * 0.52, h * 0.74), Offset(w * 0.78, h * 0.74), altinCizgi);
        _suDamlasi(canvas, Offset(w * 0.35, h * 0.22), 5.5, suBoya);
        _suDamlasi(canvas, Offset(w * 0.65, h * 0.22), 5.5, suBoya);
        break;

      case AbdestGorselTipi.agiz:
        // Yüz profili + ağız bölgesine su
        canvas.drawCircle(Offset(w * 0.5, h * 0.44), w * 0.24, dolgu);
        canvas.drawCircle(Offset(w * 0.5, h * 0.44), w * 0.24, cizgi);
        // Ağız vurgusu
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.55), width: 22, height: 12),
          0.1,
          math.pi - 0.2,
          false,
          altinCizgi,
        );
        _suDamlasi(canvas, Offset(w * 0.5, h * 0.77), 6.5, suBoya);
        _suDamlasi(canvas, Offset(w * 0.34, h * 0.72), 4.0, suBoya);
        _suDamlasi(canvas, Offset(w * 0.66, h * 0.72), 4.0, suBoya);
        break;

      case AbdestGorselTipi.burun:
        // Yüz + burun vurgusu + su damlaları
        canvas.drawCircle(Offset(w * 0.5, h * 0.46), w * 0.24, dolgu);
        canvas.drawCircle(Offset(w * 0.5, h * 0.46), w * 0.24, cizgi);
        final burun = Path()
          ..moveTo(w * 0.5, h * 0.36)
          ..lineTo(w * 0.46, h * 0.50)
          ..lineTo(w * 0.54, h * 0.50);
        canvas.drawPath(burun, altinCizgi);
        _suDamlasi(canvas, Offset(w * 0.5, h * 0.76), 6.5, suBoya);
        break;

      case AbdestGorselTipi.yuz:
        // Tam yüz çevresi altın halka (saç bitiminden çeneye) + su damlaları
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.50), width: w * 0.48, height: h * 0.58),
          dolgu,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.50), width: w * 0.48, height: h * 0.58),
          altinCizgi,
        );
        _suDamlasi(canvas, Offset(w * 0.22, h * 0.26), 5.0, suBoya);
        _suDamlasi(canvas, Offset(w * 0.78, h * 0.26), 5.0, suBoya);
        _suDamlasi(canvas, Offset(w * 0.50, h * 0.14), 5.0, suBoya);
        break;

      case AbdestGorselTipi.kollar:
        // Kol + dirsek vurgusu + su damlaları
        final kol = Path()
          ..moveTo(w * 0.22, h * 0.68)
          ..lineTo(w * 0.56, h * 0.68)
          ..lineTo(w * 0.78, h * 0.36);
        canvas.drawPath(kol, cizgi..strokeWidth = 5.5);
        // Dirsek altın halkası
        canvas.drawCircle(Offset(w * 0.56, h * 0.68), 9, altinCizgi);
        _suDamlasi(canvas, Offset(w * 0.35, h * 0.42), 5.5, suBoya);
        _suDamlasi(canvas, Offset(w * 0.56, h * 0.34), 5.5, suBoya);
        break;

      case AbdestGorselTipi.basMesh:
        // Baş + üstten 1/4 altın mesh yayı
        canvas.drawCircle(Offset(w * 0.5, h * 0.56), w * 0.24, dolgu);
        canvas.drawCircle(Offset(w * 0.5, h * 0.56), w * 0.24, cizgi);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.56), radius: w * 0.28),
          -math.pi * 0.82,
          math.pi * 0.64,
          false,
          altinCizgi..strokeWidth = 3.2,
        );
        _suDamlasi(canvas, Offset(w * 0.5, h * 0.16), 5.0, suBoya);
        break;

      case AbdestGorselTipi.kulakEnse:
        // Baş + iki yan kulak vurgusu + ense oku
        canvas.drawCircle(Offset(w * 0.5, h * 0.46), w * 0.22, dolgu);
        canvas.drawCircle(Offset(w * 0.5, h * 0.46), w * 0.22, cizgi);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.26, h * 0.46), radius: 7),
          math.pi * 0.5,
          math.pi,
          false,
          altinCizgi,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.74, h * 0.46), radius: 7),
          -math.pi * 0.5,
          math.pi,
          false,
          altinCizgi,
        );
        canvas.drawLine(Offset(w * 0.36, h * 0.76), Offset(w * 0.64, h * 0.76), altinCizgi);
        break;

      case AbdestGorselTipi.ayaklar:
        // Ayak silueti + topuk/aşık kemiği vurgusu + su damlaları
        final ayak = Path()
          ..moveTo(w * 0.40, h * 0.24)
          ..lineTo(w * 0.40, h * 0.62)
          ..lineTo(w * 0.74, h * 0.70)
          ..quadraticBezierTo(w * 0.78, h * 0.78, w * 0.68, h * 0.78)
          ..lineTo(w * 0.28, h * 0.78)
          ..quadraticBezierTo(w * 0.24, h * 0.72, w * 0.28, h * 0.60)
          ..lineTo(w * 0.28, h * 0.24);
        canvas.drawPath(ayak, dolgu);
        canvas.drawPath(ayak, cizgi);
        // Topuk/bilek çizgisi
        canvas.drawLine(Offset(w * 0.24, h * 0.52), Offset(w * 0.44, h * 0.52), altinCizgi);
        _suDamlasi(canvas, Offset(w * 0.62, h * 0.36), 5.5, suBoya);
        _suDamlasi(canvas, Offset(w * 0.72, h * 0.48), 4.5, suBoya);
        break;

      case AbdestGorselTipi.dua:
        // Dua için açılmış iki avuç + yukarı doğru parıltı çizgileri
        final sol = Path()
          ..moveTo(w * 0.48, h * 0.72)
          ..quadraticBezierTo(w * 0.22, h * 0.66, w * 0.22, h * 0.42);
        final sag = Path()
          ..moveTo(w * 0.52, h * 0.72)
          ..quadraticBezierTo(w * 0.78, h * 0.66, w * 0.78, h * 0.42);
        canvas.drawPath(sol, cizgi..strokeWidth = 3.2);
        canvas.drawPath(sag, cizgi..strokeWidth = 3.2);
        canvas.drawLine(Offset(w * 0.5, h * 0.18), Offset(w * 0.5, h * 0.32), altinCizgi);
        canvas.drawLine(Offset(w * 0.36, h * 0.24), Offset(w * 0.41, h * 0.34), altinCizgi);
        canvas.drawLine(Offset(w * 0.64, h * 0.24), Offset(w * 0.59, h * 0.34), altinCizgi);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AbdestPainter oldDelegate) =>
      oldDelegate.tip != tip || oldDelegate.koyu != koyu;
}

class NamazDurusKarti extends StatelessWidget {
  final NamazDurusTipi tip;

  const NamazDurusKarti({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: koyu
              ? [const Color(0xFF0E4D3E), const Color(0xFF06251E)]
              : [const Color(0xFFE7F5EF), const Color(0xFFCDE9DE)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFC59B27).withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: CustomPaint(
        painter: _NamazDurusPainter(tip: tip, koyu: koyu),
      ),
    );
  }
}

class _NamazDurusPainter extends CustomPainter {
  final NamazDurusTipi tip;
  final bool koyu;

  const _NamazDurusPainter({required this.tip, required this.koyu});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ana = koyu ? const Color(0xFFEAF7F2) : const Color(0xFF0B5D4B);
    final altin = koyu ? const Color(0xFFF6D97A) : const Color(0xFFC59B27);

    final govde = Paint()
      ..color = ana
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bas = Paint()
      ..color = ana
      ..style = PaintingStyle.fill;

    final seccade = Paint()
      ..color = altin
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    // Seccade taban çizgisi
    canvas.drawLine(Offset(w * 0.14, h * 0.84), Offset(w * 0.86, h * 0.84), seccade);

    switch (tip) {
      case NamazDurusTipi.niyetKible:
        // Kıble oku + ayakta duruş
        canvas.drawCircle(Offset(w * 0.44, h * 0.24), 7, bas);
        canvas.drawLine(Offset(w * 0.44, h * 0.33), Offset(w * 0.44, h * 0.60), govde);
        canvas.drawLine(Offset(w * 0.44, h * 0.60), Offset(w * 0.44, h * 0.82), govde);
        // Kıble yön oku
        canvas.drawLine(Offset(w * 0.62, h * 0.42), Offset(w * 0.82, h * 0.42), seccade);
        canvas.drawLine(Offset(w * 0.76, h * 0.36), Offset(w * 0.82, h * 0.42), seccade);
        canvas.drawLine(Offset(w * 0.76, h * 0.48), Offset(w * 0.82, h * 0.42), seccade);
        break;

      case NamazDurusTipi.tekbir:
        // İftitah tekbiri: iki el kulak/omuz hizasında yukarı kalkık
        canvas.drawCircle(Offset(w * 0.50, h * 0.23), 7, bas);
        canvas.drawLine(Offset(w * 0.50, h * 0.32), Offset(w * 0.50, h * 0.60), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.44, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.56, h * 0.82), govde);
        // Kalkık kollar
        canvas.drawLine(Offset(w * 0.50, h * 0.38), Offset(w * 0.34, h * 0.34), govde);
        canvas.drawLine(Offset(w * 0.34, h * 0.34), Offset(w * 0.34, h * 0.22), seccade);
        canvas.drawLine(Offset(w * 0.50, h * 0.38), Offset(w * 0.66, h * 0.34), govde);
        canvas.drawLine(Offset(w * 0.66, h * 0.34), Offset(w * 0.66, h * 0.22), seccade);
        break;

      case NamazDurusTipi.kiyam:
        // Kıyam: ayakta eller bağlı
        canvas.drawCircle(Offset(w * 0.50, h * 0.23), 7, bas);
        canvas.drawLine(Offset(w * 0.50, h * 0.32), Offset(w * 0.50, h * 0.60), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.45, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.55, h * 0.82), govde);
        // Bağlı eller
        canvas.drawLine(Offset(w * 0.50, h * 0.38), Offset(w * 0.38, h * 0.47), govde);
        canvas.drawLine(Offset(w * 0.38, h * 0.47), Offset(w * 0.56, h * 0.47), seccade);
        break;

      case NamazDurusTipi.ruku:
        // Rükû: sırt düz 90 derece, eller dizlerde
        canvas.drawCircle(Offset(w * 0.68, h * 0.44), 6.5, bas);
        canvas.drawLine(Offset(w * 0.34, h * 0.46), Offset(w * 0.60, h * 0.46), govde); // düz sırt
        canvas.drawLine(Offset(w * 0.34, h * 0.46), Offset(w * 0.34, h * 0.82), govde); // bacaklar
        canvas.drawLine(Offset(w * 0.54, h * 0.46), Offset(w * 0.38, h * 0.64), seccade); // el dizde
        break;

      case NamazDurusTipi.kavme:
        // Kavme: rükûdan doğrulup dik durma
        canvas.drawCircle(Offset(w * 0.50, h * 0.23), 7, bas);
        canvas.drawLine(Offset(w * 0.50, h * 0.32), Offset(w * 0.50, h * 0.60), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.45, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.60), Offset(w * 0.55, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.37), Offset(w * 0.41, h * 0.54), govde);
        canvas.drawLine(Offset(w * 0.50, h * 0.37), Offset(w * 0.59, h * 0.54), govde);
        break;

      case NamazDurusTipi.secde:
        // Secde: alın, eller ve dizler seccadede
        canvas.drawCircle(Offset(w * 0.74, h * 0.75), 6.2, bas);
        final sirt = Path()
          ..moveTo(w * 0.24, h * 0.82)
          ..lineTo(w * 0.40, h * 0.82)
          ..lineTo(w * 0.44, h * 0.56)
          ..lineTo(w * 0.68, h * 0.74);
        canvas.drawPath(sirt, govde);
        canvas.drawLine(Offset(w * 0.62, h * 0.72), Offset(w * 0.66, h * 0.82), seccade);
        break;

      case NamazDurusTipi.kade:
        // Ka'de (Oturuş): dizler üstünde dik oturuş, eller uylukta
        canvas.drawCircle(Offset(w * 0.46, h * 0.32), 6.8, bas);
        canvas.drawLine(Offset(w * 0.46, h * 0.40), Offset(w * 0.46, h * 0.68), govde);
        canvas.drawLine(Offset(w * 0.46, h * 0.68), Offset(w * 0.66, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.66, h * 0.82), Offset(w * 0.34, h * 0.82), govde);
        canvas.drawLine(Offset(w * 0.46, h * 0.48), Offset(w * 0.60, h * 0.72), seccade);
        break;

      case NamazDurusTipi.selam:
        // Selam: oturuşta sağa ve sola baş çevirme okları
        canvas.drawCircle(Offset(w * 0.50, h * 0.34), 6.8, bas);
        canvas.drawLine(Offset(w * 0.50, h * 0.42), Offset(w * 0.50, h * 0.70), govde);
        canvas.drawLine(Offset(w * 0.32, h * 0.82), Offset(w * 0.68, h * 0.82), govde);
        // Sol ve sağ selam okları
        canvas.drawLine(Offset(w * 0.22, h * 0.34), Offset(w * 0.36, h * 0.34), seccade);
        canvas.drawLine(Offset(w * 0.27, h * 0.29), Offset(w * 0.22, h * 0.34), seccade);
        canvas.drawLine(Offset(w * 0.64, h * 0.34), Offset(w * 0.78, h * 0.34), seccade);
        canvas.drawLine(Offset(w * 0.73, h * 0.29), Offset(w * 0.78, h * 0.34), seccade);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _NamazDurusPainter oldDelegate) =>
      oldDelegate.tip != tip || oldDelegate.koyu != koyu;
}
