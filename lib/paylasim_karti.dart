import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> paylasimKartiGoster({
  required BuildContext context,
  required String kategori,
  required String metin,
  required String kaynak,
  String? arapca,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _PaylasimKartiSheet(
      kategori: kategori,
      metin: metin,
      kaynak: kaynak,
      arapca: arapca,
    ),
  );
}

class _PaylasimKartiSheet extends StatefulWidget {
  final String kategori;
  final String metin;
  final String kaynak;
  final String? arapca;

  const _PaylasimKartiSheet({
    required this.kategori,
    required this.metin,
    required this.kaynak,
    this.arapca,
  });

  @override
  State<_PaylasimKartiSheet> createState() => _PaylasimKartiSheetState();
}

class _PaylasimKartiSheetState extends State<_PaylasimKartiSheet> {
  final GlobalKey _kartKey = GlobalKey();
  int _temaIndex = 0;
  bool _paylasiliyor = false;

  static const _temalar = [
    (
      'Hilal & Avlu',
      [Color(0xFF07211A), Color(0xFF041410)],
      Color(0xFFF0CB62),
      Colors.white,
      Color(0xFFF5E3A8),
      'assets/hero_cami_gece.jpg',
    ),
    (
      'Kâbe Gecesi',
      [Color(0xFF07211A), Color(0xFF041410)],
      Color(0xFFE5C158),
      Colors.white,
      Color(0xFFF3DF9E),
      'assets/kabe_banner.jpg',
    ),
    (
      'Mescid-i Aksa',
      [Color(0xFF072226), Color(0xFF041316)],
      Color(0xFFF2CC60),
      Colors.white,
      Color(0xFFF5E2A6),
      'assets/kudus_banner.jpg',
    ),
    (
      'Seher Vakti',
      [Color(0xFF082724), Color(0xFF041514)],
      Color(0xFFF4CE6A),
      Colors.white,
      Color(0xFFF5E5B2),
      'assets/seher_banner.jpg',
    ),
    (
      'Mescid-i Nebevî',
      [Color(0xFF08261E), Color(0xFF041511)],
      Color(0xFFE5C158),
      Colors.white,
      Color(0xFFF3DF9E),
      'assets/medine_banner.jpg',
    ),
    (
      'Osmanlı Camii',
      [Color(0xFF0B2E24), Color(0xFF041611)],
      Color(0xFFE5C158),
      Colors.white,
      Color(0xFFF3DF9E),
      'assets/cami_banner.jpg',
    ),
    (
      'Zümrüt & Altın',
      [Color(0xFF0B5D4B), Color(0xFF04221B)],
      Color(0xFFF0C75E),
      Colors.white,
      Color(0xFFE8D5A3),
      '',
    ),
    (
      'Sıcak Parşömen',
      [Color(0xFFFAF3E3), Color(0xFFEDE0C4)],
      Color(0xFF0B5D4B),
      Color(0xFF1E2A26),
      Color(0xFF5A4E3C),
      '',
    ),
  ];

  Future<void> _gorselPaylas() async {
    setState(() => _paylasiliyor = true);
    try {
      final boundary =
          _kartKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/huzur_vakti_kart_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Görsel paylaşılırken bir sorun oluştu.')),
        );
      }
    } finally {
      if (mounted) setState(() => _paylasiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (_, renkler, vurgu, yaziRenk, altRenk, gorselYol) =
        _temalar[_temaIndex];
    final acikTema = gorselYol.isEmpty && _temaIndex == _temalar.length - 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Paylaşım Kartı Tasarla',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          // Görsel önizlemeli yatay tema şeridi
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _temalar.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final (ad, tRenkler, tVurgu, _, _, tGorsel) = _temalar[i];
                final secili = _temaIndex == i;
                return GestureDetector(
                  onTap: () => setState(() => _temaIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 96,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: tRenkler,
                      ),
                      image: tGorsel.isNotEmpty
                          ? DecorationImage(
                              image: AssetImage(tGorsel),
                              fit: BoxFit.cover,
                              colorFilter: const ColorFilter.mode(
                                Color(0x66041410),
                                BlendMode.darken,
                              ),
                            )
                          : null,
                      border: Border.all(
                        color: secili
                            ? const Color(0xFFF5CF6B)
                            : Colors.white.withValues(alpha: 0.18),
                        width: secili ? 2.2 : 1.0,
                      ),
                    ),
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: secili ? tVurgu : Colors.white,
                          fontSize: 10.5,
                          fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          RepaintBoundary(
            key: _kartKey,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              clipBehavior: Clip.antiAlias,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: renkler,
                ),
                image: gorselYol.isNotEmpty
                    ? DecorationImage(
                        image: AssetImage(gorselYol),
                        fit: BoxFit.cover,
                      )
                    : null,
                border: Border.all(
                  color: vurgu.withValues(alpha: 0.72),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.38),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: acikTema
                      ? null
                      : LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: gorselYol.isNotEmpty
                              ? [
                                  const Color(0x99041410),
                                  const Color(0xB8041712),
                                  const Color(0xCC03100C),
                                ]
                              : [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.16),
                                ],
                        ),
                ),
                child: CustomPaint(
                  painter: _KartMotifPainter(vurgu),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: acikTema
                                ? vurgu.withValues(alpha: 0.12)
                                : Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: vurgu.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Text(
                            widget.kategori.toUpperCase(),
                            style: TextStyle(
                              color: vurgu,
                              fontSize: 11,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (widget.arapca != null &&
                            widget.arapca!.trim().isNotEmpty) ...[
                          Text(
                            widget.arapca!,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: yaziRenk,
                              fontSize: 22,
                              height: 1.85,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          '“${widget.metin}”',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: yaziRenk,
                            fontSize: 16.5,
                            height: 1.58,
                            fontWeight: FontWeight.w600,
                            shadows: acikTema
                                ? null
                                : const [
                                    Shadow(
                                      color: Color(0x99000000),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '— ${widget.kaynak}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: altRenk,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          height: 1,
                          width: 96,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                vurgu.withValues(alpha: 0.55),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mosque_rounded, size: 15, color: vurgu),
                            const SizedBox(width: 6),
                            Text(
                              'Huzur Vakti',
                              style: TextStyle(
                                color: vurgu,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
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
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: _paylasiliyor ? null : _gorselPaylas,
              icon: _paylasiliyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share_rounded),
              label: const Text(
                'Görsel Kart Olarak Paylaş',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartMotifPainter extends CustomPainter {
  final Color renk;
  _KartMotifPainter(this.renk);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = renk.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final c1 = Offset(size.width * 0.88, size.height * 0.15);
    for (int i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(
        Offset(c1.dx + 22 * math.cos(a), c1.dy + 22 * math.sin(a)),
        22,
        p,
      );
    }
    final c2 = Offset(size.width * 0.12, size.height * 0.87);
    canvas.drawCircle(c2, 34, p);
    canvas.drawCircle(c2, 20, p);

    // Dış 24dp köşe yarıçapı ile tam eş merkezli iç çerçeve (köşe kırpılması sıfır)
    final border = Paint()
      ..color = renk.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(9, 9, size.width - 18, size.height - 18),
        const Radius.circular(16),
      ),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant _KartMotifPainter old) => old.renk != renk;
}
