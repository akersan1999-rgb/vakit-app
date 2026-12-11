import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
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
/// Sesli okuma sırasında sağdan sola akan canlı altın okuma çubuğu ve
/// kelime kelime hareket eden vurgulayıcı sunar.
class KitapMushafSayfasi extends StatefulWidget {
  final List<KitapAyetVerisi> ayetler;
  final String ustSolBaslik;
  final String ustSagBaslik;
  final String altSayfaEtiketi;
  final double yaziBoyutu;
  final bool tecvidRenkli;
  final int? calanIndex;
  final AudioPlayer? player;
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
    this.player,
    this.onOncekiSayfa,
    this.onSonrakiSayfa,
    this.onAyetDokun,
  });

  @override
  State<KitapMushafSayfasi> createState() => _KitapMushafSayfasiState();
}

class _KitapMushafSayfasiState extends State<KitapMushafSayfasi> {
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  Duration _pozisyon = Duration.zero;
  Duration _sure = Duration.zero;

  @override
  void initState() {
    super.initState();
    _dinleyiciBagla();
  }

  void _dinleyiciBagla() {
    _posSub?.cancel();
    _durSub?.cancel();
    final p = widget.player;
    if (p == null) return;
    _posSub = p.onPositionChanged.listen((d) {
      if (mounted && widget.calanIndex != null) {
        setState(() => _pozisyon = d);
      }
    });
    _durSub = p.onDurationChanged.listen((d) {
      if (mounted) {
        setState(() => _sure = d);
      }
    });
  }

  @override
  void didUpdateWidget(covariant KitapMushafSayfasi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player != widget.player) {
      _dinleyiciBagla();
    }
    if (oldWidget.calanIndex != widget.calanIndex) {
      _pozisyon = Duration.zero;
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    super.dispose();
  }

  double get _canliIlerleme {
    if (_sure.inMilliseconds <= 0) return 0.0;
    return (_pozisyon.inMilliseconds / _sure.inMilliseconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final kagitAcik = koyu ? const Color(0xFF1A1813) : const Color(0xFFFDF6E3);
    final kagitKenar = koyu ? const Color(0xFF12100C) : const Color(0xFFF3E5C2);
    final altin = koyu ? const Color(0xFFFFD54F) : const Color(0xFFB8891E);
    final zumrut = koyu ? const Color(0xFF5EEAD4) : const Color(0xFF0B5D4B);
    final metinRengi = koyu ? const Color(0xFFF6F2E9) : const Color(0xFF181D1A);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 260) return;
        if (v < 0 && widget.onSonrakiSayfa != null) {
          widget.onSonrakiSayfa!();
        } else if (v > 0 && widget.onOncekiSayfa != null) {
          widget.onOncekiSayfa!();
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
                        widget.ustSolBaslik,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: zumrut,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        widget.ustSagBaslik,
                        style: TextStyle(
                          fontSize: 12.5,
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
                  if (widget.calanIndex != null) ...[
                    const SizedBox(height: 10),
                    CanliOkumaCubugu(
                      ilerleme: _canliIlerleme,
                      koyuMod: koyu,
                    ),
                  ],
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
                        widget.altSayfaEtiketi,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: koyu ? const Color(0xFFFFD54F) : zumrut,
                        ),
                      ),
                    ),
                  ),
                  if (widget.onOncekiSayfa != null ||
                      widget.onSonrakiSayfa != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '‹ Sayfa çevirmek için sola/sağa kaydırın • Ayeti dinlemek için numarasına dokunun ›',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: metinRengi.withValues(alpha: 0.62),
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
              fontSize: widget.yaziBoyutu,
              height: 2.15,
              color: metinRengi,
            ),
            children: List<InlineSpan>.of(mevcutParagraf),
          ),
        ),
      );
      mevcutParagraf.clear();
    }

    for (int i = 0; i < widget.ayetler.length; i++) {
      final a = widget.ayetler[i];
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
                    color: Color(0xFFFFE082),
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

      final aktif = widget.calanIndex == i;
      final temizAyet = TecvidParser.basBesmeleTemizle(
        a.sureNo,
        a.ayetNo,
        a.tecvidliArapca,
      );

      if (aktif) {
        mevcutParagraf.addAll(
          TecvidParser.parseKelimeTakip(
            metin: temizAyet,
            ilerleme: _canliIlerleme,
            koyuMod: koyu,
          ),
        );
      } else {
        mevcutParagraf.addAll(
          TecvidParser.parse(
            metin: temizAyet,
            tecvidAktif: widget.tecvidRenkli,
            koyuMod: koyu,
            aktifVurgu: false,
          ),
        );
      }

      final idx = i;
      mevcutParagraf.add(
        TextSpan(
          text: ' ﴿${_kitapArapcaRakam(a.ayetNo)}﴾ ',
          recognizer: widget.onAyetDokun != null
              ? (TapGestureRecognizer()..onTap = () => widget.onAyetDokun!(idx))
              : null,
          style: TextStyle(
            fontSize: widget.yaziBoyutu * (aktif ? 0.88 : 0.78),
            color: aktif ? const Color(0xFFFFB300) : altin,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    paragrafiEkle();
    return widgetlar;
  }
}

/// Okuma sırasında sağdan sola (Arapça yönünde) parlayarak akan altın takip çubuğu.
class CanliOkumaCubugu extends StatelessWidget {
  final double ilerleme;
  final bool koyuMod;

  const CanliOkumaCubugu({
    super.key,
    required this.ilerleme,
    required this.koyuMod,
  });

  @override
  Widget build(BuildContext context) {
    final p = ilerleme.clamp(0.02, 1.0);
    final yuzde = (ilerleme * 100).round().clamp(0, 100);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: koyuMod
            ? const Color(0xFF0E382D).withValues(alpha: 0.92)
            : const Color(0xFF0B5D4B).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.65),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.graphic_eq_rounded,
                size: 16,
                color: Color(0xFFFFD54F),
              ),
              const SizedBox(width: 6),
              Text(
                'Canlı Okuma Takibi',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: koyuMod
                      ? const Color(0xFFFFE082)
                      : const Color(0xFF0B5D4B),
                ),
              ),
              const Spacer(),
              Text(
                '%$yuzde',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: koyuMod
                      ? const Color(0xFF5EEAD4)
                      : const Color(0xFF0B5D4B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final barW = (w * p).clamp(14.0, w);
              return Container(
                height: 7,
                decoration: BoxDecoration(
                  color: koyuMod
                      ? Colors.white.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                alignment: Alignment.centerRight,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: barW,
                  height: 7,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFFE57F),
                        Color(0xFFFFB300),
                        Color(0xFF10B981),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD54F).withValues(alpha: 0.7),
                        blurRadius: 8,
                        spreadRadius: 0.5,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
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
