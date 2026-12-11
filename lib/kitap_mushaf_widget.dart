import 'dart:async';
import 'dart:math' as math;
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

/// Ok Takipli Hatim (İz Takipli Mukabele) imleci:
/// TextPainter.getBoxesForSelection ile okunan kelimenin tam (x, y) piksel
/// konumunu hesaplar ve şık altın-yakut mukabele okunu satır satır, kelime kelime
/// yazının tam altından sağdan sola kaydırır.
class OkTakipliMetin extends StatelessWidget {
  final TextSpan textSpan;
  final TextAlign textAlign;
  final bool okAktif;
  final int aktifBaslangic;
  final int aktifUzunluk;
  final double ilerleme;
  final bool koyuMod;

  const OkTakipliMetin({
    super.key,
    required this.textSpan,
    this.textAlign = TextAlign.right,
    required this.okAktif,
    required this.aktifBaslangic,
    required this.aktifUzunluk,
    required this.ilerleme,
    required this.koyuMod,
  });

  @override
  Widget build(BuildContext context) {
    if (!okAktif || aktifUzunluk <= 0) {
      return RichText(
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        text: textSpan,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final textScaler = MediaQuery.textScalerOf(context);
        final tp = TextPainter(
          text: textSpan,
          textDirection: TextDirection.rtl,
          textAlign: textAlign,
          textScaler: textScaler,
        )..layout(maxWidth: maxW);

        final plain = textSpan.toPlainText();
        final totalLen = plain.length;
        Offset? okKonum;

        if (totalLen > 0) {
          final p = ilerleme.clamp(0.0, 0.999);
          final ayetBas = aktifBaslangic.clamp(0, totalLen - 1);
          final ayetSon = (aktifBaslangic + aktifUzunluk).clamp(ayetBas + 1, totalLen);
          int hedef = (ayetBas + (p * (ayetSon - ayetBas)).floor())
              .clamp(ayetBas, ayetSon - 1);

          // Boşluğa denk geldiyse en yakın harfe çek
          while (hedef > ayetBas && plain[hedef] == ' ') {
            hedef--;
          }
          while (hedef < ayetSon - 1 && plain[hedef] == ' ') {
            hedef++;
          }

          // Tek harf yerine TAM KELİME sınırlarını bul (harekeler yüzünden 0-genişlik sıçramasını %100 önler)
          int kelimeBas = hedef;
          while (kelimeBas > ayetBas && plain[kelimeBas - 1] != ' ') {
            kelimeBas--;
          }
          int kelimeSon = hedef + 1;
          while (kelimeSon < ayetSon && plain[kelimeSon] != ' ') {
            kelimeSon++;
          }

          final boxes = tp.getBoxesForSelection(
            TextSelection(
              baseOffset: kelimeBas,
              extentOffset: kelimeSon,
            ),
          );
          // Genişliği anlamlı (> 2px) ilk kelime kutusunu al
          final gecerli = boxes.where((b) => (b.right - b.left) > 2.0).toList();
          if (gecerli.isNotEmpty) {
            final b = gecerli.first;
            final kelimeIciOran = kelimeSon > kelimeBas
                ? ((hedef - kelimeBas) / (kelimeSon - kelimeBas)).clamp(0.0, 1.0)
                : 0.5;
            // Arapça sağdan sola (RTL): kelime sağından soluna pürüzsüz kayış
            final rawX = b.right - (b.right - b.left) * kelimeIciOran;
            final cx = rawX.clamp(14.0, maxW - 14.0);
            final cy = (b.bottom + 1.0).clamp(0.0, tp.height + 8.0);
            okKonum = Offset(cx, cy);
          }
        }

        return SizedBox(
          width: maxW,
          height: tp.height + 24,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              RichText(
                textDirection: TextDirection.rtl,
                textAlign: textAlign,
                text: textSpan,
              ),
              if (okKonum != null)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 110),
                  curve: Curves.easeOutCubic,
                  left: okKonum.dx - 13,
                  top: okKonum.dy,
                  child: IgnorePointer(
                    child: CustomPaint(
                      size: const Size(26, 26),
                      painter: _MukabeleOkPainter(koyuMod: koyuMod),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 3B gölgeli, altın-yakut şık Mukabele takip oku.
class _MukabeleOkPainter extends CustomPainter {
  final bool koyuMod;

  const _MukabeleOkPainter({required this.koyuMod});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Hafif parlayan gölge
    final shadowPath = Path()
      ..moveTo(w * 0.50, 2)
      ..lineTo(w * 0.88, h * 0.86)
      ..lineTo(w * 0.50, h * 0.66)
      ..lineTo(w * 0.12, h * 0.86)
      ..close();

    canvas.drawShadow(
      shadowPath,
      koyuMod ? const Color(0xFFFFD54F) : const Color(0xFFAD1457),
      4.5,
      true,
    );

    // Sol kanat (parlak altın / mercan)
    final solKanat = Path()
      ..moveTo(w * 0.50, 1)
      ..lineTo(w * 0.50, h * 0.66)
      ..lineTo(w * 0.12, h * 0.86)
      ..close();
    canvas.drawPath(
      solKanat,
      Paint()
        ..color = koyuMod ? const Color(0xFFFFE57F) : const Color(0xFFD97706)
        ..style = PaintingStyle.fill,
    );

    // Sağ kanat (derin yakut / zümrüt kontrast)
    final sagKanat = Path()
      ..moveTo(w * 0.50, 1)
      ..lineTo(w * 0.88, h * 0.86)
      ..lineTo(w * 0.50, h * 0.66)
      ..close();
    canvas.drawPath(
      sagKanat,
      Paint()
        ..color = koyuMod ? const Color(0xFF34D399) : const Color(0xFFAD1457)
        ..style = PaintingStyle.fill,
    );

    // İnce altın kenarlık
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = koyuMod ? const Color(0xFFFFF59D) : const Color(0xFF7A0D3D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _MukabeleOkPainter oldDelegate) =>
      oldDelegate.koyuMod != koyuMod;
}

/// Gerçek basılı Kur'an-ı Kerim (Mushaf) sayfası görünümü.
/// MushafNaskh hattı, çift altın tezhip çerçevesi, Ok Takipli Hatim imleci
/// ve canlı ekolayzırlı okuma çubuğu sunar.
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
    final kagitAcik = koyu ? const Color(0xFF171D19) : const Color(0xFFFDF6E3);
    final kagitKenar = koyu ? const Color(0xFF0E1310) : const Color(0xFFEDE0BC);
    final altin = koyu ? const Color(0xFFFFD54F) : const Color(0xFFB8891E);
    final zumrut = koyu ? const Color(0xFF5EEAD4) : const Color(0xFF0B5D4B);
    final metinRengi = koyu ? const Color(0xFFF8F4EA) : const Color(0xFF141917);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 240) return;
        if (v < 0 && widget.onSonrakiSayfa != null) {
          widget.onSonrakiSayfa!();
        } else if (v > 0 && widget.onOncekiSayfa != null) {
          widget.onOncekiSayfa!();
        }
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.03, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
        child: SingleChildScrollView(
          key: ValueKey(widget.altSayfaEtiketi),
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: koyu ? 0.55 : 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  kagitKenar,
                  kagitAcik,
                  kagitAcik,
                  kagitKenar,
                ],
                stops: const [0.0, 0.07, 0.93, 1.0],
              ),
              border: Border.all(
                color: altin.withValues(alpha: 0.9),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: zumrut.withValues(alpha: koyu ? 0.18 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            widget.ustSolBaslik,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: zumrut,
                            ),
                          ),
                        ),
                        Text(
                          widget.ustSagBaslik,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: altin,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            altin.withValues(alpha: 0.08),
                            altin.withValues(alpha: 0.85),
                            altin.withValues(alpha: 0.08),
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
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            altin.withValues(alpha: 0.08),
                            altin.withValues(alpha: 0.85),
                            altin.withValues(alpha: 0.08),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: zumrut.withValues(alpha: koyu ? 0.25 : 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: altin.withValues(alpha: 0.8),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          widget.altSayfaEtiketi,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: koyu ? const Color(0xFFFFD54F) : zumrut,
                          ),
                        ),
                      ),
                    ),
                    if (widget.onOncekiSayfa != null ||
                        widget.onSonrakiSayfa != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '‹ Sayfa çevirmek için sola/sağa kaydırın • Dinlemek için ayet numarasına dokunun ›',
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
    int paragrafMetinUzunlugu = 0;
    int? aktifBaslangic;
    int aktifUzunluk = 0;

    void paragrafiEkle() {
      if (mevcutParagraf.isEmpty) return;
      final rootSpan = TextSpan(
        style: TextStyle(
          fontFamily: 'MushafNaskh',
          fontSize: widget.yaziBoyutu,
          height: 2.35,
          color: metinRengi,
        ),
        children: List<InlineSpan>.of(mevcutParagraf),
      );
      widgetlar.add(
        OkTakipliMetin(
          textSpan: rootSpan,
          textAlign: TextAlign.justify,
          okAktif: aktifBaslangic != null && aktifUzunluk > 0,
          aktifBaslangic: aktifBaslangic ?? 0,
          aktifUzunluk: aktifUzunluk,
          ilerleme: _canliIlerleme,
          koyuMod: koyu,
        ),
      );
      mevcutParagraf.clear();
      paragrafMetinUzunlugu = 0;
      aktifBaslangic = null;
      aktifUzunluk = 0;
    }

    for (int i = 0; i < widget.ayetler.length; i++) {
      final a = widget.ayetler[i];
      if (a.ayetNo == 1) {
        paragrafiEkle();
        widgetlar.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: koyu
                    ? [const Color(0xFF0E4D3E), const Color(0xFF062920)]
                    : [const Color(0xFF0B5D4B), const Color(0xFF073A2F)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: altin, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B5D4B).withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  '﴿ ${a.sureAdi} Suresi ﴾',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                if (a.sureNo != 1 && a.sureNo != 9) ...[
                  const SizedBox(height: 5),
                  const Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'MushafNaskh',
                      color: Colors.white,
                      fontSize: 20,
                      height: 1.6,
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

      final List<TextSpan> ayetSpanlari;
      if (aktif) {
        ayetSpanlari = TecvidParser.parseKelimeTakip(
          metin: temizAyet,
          ilerleme: _canliIlerleme,
          koyuMod: koyu,
          tecvidAktif: widget.tecvidRenkli,
        );
      } else {
        ayetSpanlari = TecvidParser.parse(
          metin: temizAyet,
          tecvidAktif: widget.tecvidRenkli,
          koyuMod: koyu,
          aktifVurgu: false,
        );
      }

      final ayetMetinUzunlugu = ayetSpanlari.fold<int>(
        0,
        (sum, s) => sum + (s.text?.length ?? 0),
      );
      if (aktif) {
        aktifBaslangic = paragrafMetinUzunlugu;
        aktifUzunluk = ayetMetinUzunlugu;
      }
      mevcutParagraf.addAll(ayetSpanlari);
      paragrafMetinUzunlugu += ayetMetinUzunlugu;

      final idx = i;
      final rozetMetni = ' ﴿${_kitapArapcaRakam(a.ayetNo)}﴾ ';
      mevcutParagraf.add(
        TextSpan(
          text: rozetMetni,
          recognizer: widget.onAyetDokun != null
              ? (TapGestureRecognizer()..onTap = () => widget.onAyetDokun!(idx))
              : null,
          style: TextStyle(
            fontFamily: 'MushafNaskh',
            fontSize: widget.yaziBoyutu * (aktif ? 0.88 : 0.78),
            color: aktif ? const Color(0xFFAD1457) : altin,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      paragrafMetinUzunlugu += rozetMetni.length;
    }

    paragrafiEkle();
    return widgetlar;
  }
}

/// Okuma sırasında sağdan sola (Arapça yönünde) parlayan ışıklı imleçli ve
/// canlı ritmik ekolayzırlı okuma takip çubuğu.
class CanliOkumaCubugu extends StatefulWidget {
  final double ilerleme;
  final bool koyuMod;

  const CanliOkumaCubugu({
    super.key,
    required this.ilerleme,
    required this.koyuMod,
  });

  @override
  State<CanliOkumaCubugu> createState() => _CanliOkumaCubuguState();
}

class _CanliOkumaCubuguState extends State<CanliOkumaCubugu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.ilerleme.clamp(0.02, 1.0);
    final yuzde = (widget.ilerleme * 100).round().clamp(0, 100);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.koyuMod
              ? [const Color(0xFF0E3D31), const Color(0xFF08251D)]
              : [const Color(0xFF0B5D4B), const Color(0xFF084235)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.75),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) {
                  final t = _ctrl.value * math.pi * 2;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(4, (i) {
                      final h = 5.0 + 9.0 * (0.5 + 0.5 * math.sin(t + i * 1.1));
                      return Container(
                        width: 3,
                        height: h,
                        margin: const EdgeInsets.only(right: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD54F),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(width: 6),
              const Text(
                'Ok Takipli Hatim',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFE57F),
                ),
              ),
              const Spacer(),
              Text(
                '%$yuzde',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6EE7B7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final barW = (w * p).clamp(16.0, w);
              return SizedBox(
                height: 14,
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 110),
                      width: barW,
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFFF176),
                            Color(0xFFFFB300),
                            Color(0xFF34D399),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 110),
                      right: (barW - 7).clamp(0.0, w - 14),
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFF59D),
                          border: Border.all(
                            color: const Color(0xFFFFB300),
                            width: 2.2,
                          ),
                        ),
                      ),
                    ),
                  ],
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
      ..color = altin.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
      const Radius.circular(13),
    );
    canvas.drawRRect(rect, icCerceve);

    final koseBoya = Paint()
      ..color = zumrut.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final noktalar = [
      const Offset(13, 13),
      Offset(size.width - 13, 13),
      Offset(13, size.height - 13),
      Offset(size.width - 13, size.height - 13),
    ];

    for (final p in noktalar) {
      canvas.drawCircle(p, 5.5, koseBoya);
      canvas.drawCircle(
        p,
        2.5,
        Paint()..color = altin.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TezhipCercevePainter oldDelegate) =>
      oldDelegate.altin != altin || oldDelegate.zumrut != zumrut;
}
