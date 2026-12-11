import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'tecvid_parser.dart';

class KitapAyetVerisi {
  final int sureNo;
  final String sureAdi;
  final int ayetNo;
  final String tecvidliArapca;

  const KitapAyetVerisi({
    required this.sureNo,
    required this.sureAdi,
    required this.ayetNo,
    required this.tecvidliArapca,
  });
}

String _kitapArapcaRakam(int n) {
  const rakamlar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d != null ? rakamlar[d] : c;
  }).join();
}

/// Gerçek basılı Kur'an-ı Kerim (Mushaf) sayfası görünümü.
/// Çift altın tezhip çerçevesi, köşe rozetleri, parşömen kağıt dokusu,
/// sure kartuşu, saf Arapça bitişme (harf aralığı bozulmadan) ve dokunarak ayet çalma sunar.
class KitapMushafSayfasi extends StatelessWidget {
  final List<KitapAyetVerisi> ayetler;
  final String ustSolBaslik;
  final String ustSagBaslik;
  final String altSayfaEtiketi;
  final double yaziBoyutu;
  final bool tecvidRenkli;
  final int? calanIndex;
  final VoidCallback? onOncekiSayfa;
  final VoidCallback? onSonrakiSayfa;
  final void Function(int index)? onAyetDokun;

  const KitapMushafSayfasi({
    super.key,
    required this.ayetler,
    required this.ustSolBaslik,
    required this.ustSagBaslik,
    required this.altSayfaEtiketi,
    required this.yaziBoyutu,
    required this.tecvidRenkli,
    this.calanIndex,
    this.onOncekiSayfa,
    this.onSonrakiSayfa,
    this.onAyetDokun,
  });

  @override
  Widget build(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final kagitAcik = koyu ? const Color(0xFF1A1813) : const Color(0xFFFDF6E3);
    final kagitKenar = koyu ? const Color(0xFF12100C) : const Color(0xFFF3E5C2);
    final altin = koyu ? const Color(0xFFD8B24C) : const Color(0xFFB8891E);
    final zumrut = koyu ? const Color(0xFF2B7A65) : const Color(0xFF0B5D4B);
    final metinRengi = koyu ? const Color(0xFFF4EFE4) : const Color(0xFF181D1A);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 260) return;
        if (v < 0 && onSonrakiSayfa != null) {
          onSonrakiSayfa!();
        } else if (v > 0 && onOncekiSayfa != null) {
          onOncekiSayfa!();
        }
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: koyu ? 0.45 : 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [kagitKenar, kagitAcik, kagitAcik, kagitKenar],
              stops: const [0.0, 0.08, 0.92, 1.0],
            ),
            border: Border.all(
              color: altin.withValues(alpha: 0.85),
              width: 2.2,
            ),
          ),
          child: CustomPaint(
            painter: _TezhipCercevePainter(
              altin: altin,
              zumrut: zumrut,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        ustSolBaslik,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: zumrut,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        ustSagBaslik,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: altin,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 1.2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          altin.withValues(alpha: 0.1),
                          altin.withValues(alpha: 0.8),
                          altin.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._bolumleriOlustur(
                    koyu: koyu,
                    altin: altin,
                    zumrut: zumrut,
                    metinRengi: metinRengi,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 1.2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          altin.withValues(alpha: 0.1),
                          altin.withValues(alpha: 0.8),
                          altin.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: zumrut.withValues(alpha: koyu ? 0.25 : 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: altin.withValues(alpha: 0.7),
                          width: 1.1,
                        ),
                      ),
                      child: Text(
                        altSayfaEtiketi,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: koyu ? const Color(0xFFF0C75E) : zumrut,
                        ),
                      ),
                    ),
                  ),
                  if (onOncekiSayfa != null || onSonrakiSayfa != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '‹ Sayfa çevirmek için sola/sağa kaydırın • Ayeti dinlemek için numarasına dokunun ›',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: metinRengi.withValues(alpha: 0.48),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _bolumleriOlustur({
    required bool koyu,
    required Color altin,
    required Color zumrut,
    required Color metinRengi,
  }) {
    final widgetlar = <Widget>[];
    final mevcutParagraf = <InlineSpan>[];

    void paragrafiEkle() {
      if (mevcutParagraf.isEmpty) return;
      widgetlar.add(
        RichText(
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
          text: TextSpan(
            style: TextStyle(
              fontSize: yaziBoyutu,
              height: 2.15,
              color: metinRengi,
            ),
            children: List<InlineSpan>.of(mevcutParagraf),
          ),
        ),
      );
      mevcutParagraf.clear();
    }

    for (int i = 0; i < ayetler.length; i++) {
      final a = ayetler[i];
      if (a.ayetNo == 1) {
        paragrafiEkle();
        widgetlar.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: koyu
                    ? [const Color(0xFF0E4739), const Color(0xFF072B22)]
                    : [const Color(0xFF0B5D4B), const Color(0xFF083F33)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: altin, width: 1.3),
            ),
            child: Column(
              children: [
                Text(
                  '﴿ ${a.sureAdi} Suresi ﴾',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFF6D97A),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
                if (a.sureNo != 1 && a.sureNo != 9) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      final aktif = calanIndex == i;
      final temizAyet = TecvidParser.basBesmeleTemizle(
        a.sureNo,
        a.ayetNo,
        a.tecvidliArapca,
      );

      mevcutParagraf.addAll(
        TecvidParser.parse(
          metin: temizAyet,
          tecvidAktif: tecvidRenkli,
          koyuMod: koyu,
          aktifVurgu: aktif,
        ),
      );

      final idx = i;
      mevcutParagraf.add(
        TextSpan(
          text: ' ﴿${_kitapArapcaRakam(a.ayetNo)}﴾ ',
          recognizer: onAyetDokun != null
              ? (TapGestureRecognizer()..onTap = () => onAyetDokun!(idx))
              : null,
          style: TextStyle(
            fontSize: yaziBoyutu * (aktif ? 0.86 : 0.78),
            color: aktif ? const Color(0xFFD97706) : altin,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    paragrafiEkle();
    return widgetlar;
  }
}

class _TezhipCercevePainter extends CustomPainter {
  final Color altin;
  final Color zumrut;

  const _TezhipCercevePainter({required this.altin, required this.zumrut});

  @override
  void paint(Canvas canvas, Size size) {
    final icCerceve = Paint()
      ..color = altin.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
      const Radius.circular(13),
    );
    canvas.drawRRect(rect, icCerceve);

    final koseBoya = Paint()
      ..color = zumrut.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final noktalar = [
      const Offset(12, 12),
      Offset(size.width - 12, 12),
      Offset(12, size.height - 12),
      Offset(size.width - 12, size.height - 12),
    ];

    for (final p in noktalar) {
      canvas.drawCircle(p, 4.5, koseBoya);
      canvas.drawCircle(
        p,
        2.0,
        Paint()..color = altin.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TezhipCercevePainter oldDelegate) =>
      oldDelegate.altin != altin || oldDelegate.zumrut != zumrut;
}
