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
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
      'Kâbe Gecesi',
      [Color(0xFF07211A), Color(0xFF041410)],
      Color(0xFFE5C158),
      Colors.white,
      Color(0xFFF3DF9E),
      'assets/kabe_banner.jpg',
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
    final (_, renkler, vurgu, yaziRenk, altRenk, gorselYol) = _temalar[_temaIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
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
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: List.generate(_temalar.length, (i) {
              return ChoiceChip(
                label: Text(_temalar[i].$1),
                selected: _temaIndex == i,
                onSelected: (_) => setState(() => _temaIndex = i),
              );
            }),
          ),
          const SizedBox(height: 14),
          RepaintBoundary(
            key: _kartKey,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: renkler,
                  ),
                  image: gorselYol.isNotEmpty
                      ? DecorationImage(
                          image: AssetImage(gorselYol),
                          fit: BoxFit.cover,
                          colorFilter: const ColorFilter.mode(
                            Color(0xAD041410),
                            BlendMode.darken,
                          ),
                        )
                      : null,
                  border: Border.all(
                    color: vurgu.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: CustomPaint(
                  painter: _KartMotifPainter(vurgu),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: vurgu.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: vurgu.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            widget.kategori.toUpperCase(),
                            style: TextStyle(
                              color: vurgu,
                              fontSize: 11,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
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
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          '“${widget.metin}”',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: yaziRenk,
                            fontSize: 16,
                            height: 1.55,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '— ${widget.kaynak}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: altRenk,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          height: 1,
                          width: 90,
                          color: vurgu.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mosque, size: 15, color: vurgu),
                            const SizedBox(width: 6),
                            Text(
                              'Huzur Vakti',
                              style: TextStyle(
                                color: vurgu,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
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
            child: FilledButton.icon(
              onPressed: _paylasiliyor ? null : _gorselPaylas,
              icon: _paylasiliyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share),
              label: const Text('Görsel Kart Olarak Paylaş'),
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
      ..color = renk.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final c1 = Offset(size.width * 0.88, size.height * 0.14);
    for (int i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(
        Offset(c1.dx + 24 * math.cos(a), c1.dy + 24 * math.sin(a)),
        24,
        p,
      );
    }
    final c2 = Offset(size.width * 0.12, size.height * 0.88);
    canvas.drawCircle(c2, 38, p);
    canvas.drawCircle(c2, 24, p);

    final border = Paint()
      ..color = renk.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
        const Radius.circular(18),
      ),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant _KartMotifPainter old) => old.renk != renk;
}
