import 'package:flutter/material.dart';

/// AlQuran Cloud `quran-tajweed` etiketlerini renkli TextSpan listesine çevirir.
/// Format örneği: [h:1[ٱ]للَّهِ [q[قُ]لْ
class TecvidParser {
  static final RegExp _tagRegex = RegExp(r'\[([a-z])(?::\d+)?\[([^\]]*)\]');

  static Color _renkBul(String kod, bool koyuMod) {
    switch (kod) {
      // Okunmayan / Geçiş harfleri (Hemze-i Vasl, Sakin, Lam-ı Şemsiyye)
      case 'h':
      case 's':
      case 'l':
      case 'd':
      case 'b':
        return koyuMod ? const Color(0xFF9E9E9E) : const Color(0xFF8A8A8A);
      // Med (Uzatma) kuralları
      case 'n': // Medd-i Tabii (2 hareke)
        return koyuMod ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
      case 'p': // Medd-i Caiz / Munfasıl (2-4-6 hareke)
        return koyuMod ? const Color(0xFF818CF8) : const Color(0xFF3B5BDB);
      case 'o': // Medd-i Vacib / Muttasıl (4-5 hareke)
        return koyuMod ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
      case 'm': // Medd-i Lazım (6 hareke)
        return koyuMod ? const Color(0xFFA5B4FC) : const Color(0xFF1E3A8A);
      // Kalkale (Vurgulu yankı: ق ط ب ج د)
      case 'q':
        return koyuMod ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      // İhfa ve İhfa-i Şefevi (Genizden gizli okuma)
      case 'f':
      case 'c':
        return koyuMod ? const Color(0xFFE879F9) : const Color(0xFFA21CAF);
      // İdgam (Harfi sonraki harfe katma)
      case 'a':
      case 'w':
      case 'u':
        return koyuMod ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
      // İklab (Nûn'u Mim'e çevirme)
      case 'i':
        return koyuMod ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      // Gunne (Genizden tutma)
      case 'g':
        return koyuMod ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
      default:
        return koyuMod ? const Color(0xFFF3EFE6) : const Color(0xFF1A221F);
    }
  }

  /// Tecvid etiketlerini temizleyip düz Arapça metin döndürür (paylaşım/kopyalama için).
  static String temizle(String metin) {
    return metin.replaceAllMapped(_tagRegex, (m) => m.group(2) ?? '');
  }

  /// Tecvid etiketli Arapça metni renkli TextSpan listesine dönüştürür.
  static List<TextSpan> parse({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
    Color? arkaPlan,
  }) {
    if (!tecvidAktif) {
      return [
        TextSpan(
          text: temizle(metin),
          style: arkaPlan != null ? TextStyle(backgroundColor: arkaPlan) : null,
        ),
      ];
    }

    final spans = <TextSpan>[];
    int sonIndex = 0;

    for (final m in _tagRegex.allMatches(metin)) {
      if (m.start > sonIndex) {
        spans.add(
          TextSpan(
            text: metin.substring(sonIndex, m.start),
            style: arkaPlan != null ? TextStyle(backgroundColor: arkaPlan) : null,
          ),
        );
      }
      final kod = m.group(1) ?? '';
      final icerik = m.group(2) ?? '';
      spans.add(
        TextSpan(
          text: icerik,
          style: TextStyle(
            color: _renkBul(kod, koyuMod),
            backgroundColor: arkaPlan,
          ),
        ),
      );
      sonIndex = m.end;
    }

    if (sonIndex < metin.length) {
      spans.add(
        TextSpan(
          text: metin.substring(sonIndex),
          style: arkaPlan != null ? TextStyle(backgroundColor: arkaPlan) : null,
        ),
      );
    }
    return spans;
  }

  static void renkRehberiGoster(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final kurallar = [
      (
        'Kalkale',
        'ق ط ب ج د harfleri cezimli geldiğinde hafif yankılı okunur.',
        _renkBul('q', koyu),
      ),
      (
        'Med (Uzatma)',
        'Medd-i Tabîî, Muttasıl, Munfasıl ve Lâzım uzatmalarını gösterir.',
        _renkBul('n', koyu),
      ),
      (
        'İhfa (Gizleme)',
        'Sâkin nûn veya tenvin genizden hafif gizlenerek okunur.',
        _renkBul('f', koyu),
      ),
      (
        'İdgam (Katma)',
        'Harfin kendisinden sonraki harfe katılarak okunmasını gösterir.',
        _renkBul('a', koyu),
      ),
      (
        'Gunne (Geniz Sesi)',
        'Şeddeli nûn ve mim harflerinde ses genizde ~2 hareke tutulur.',
        _renkBul('g', koyu),
      ),
      (
        'İklab',
        'Sâkin nûn veya tenvin "ب" harfinden önce gelince mim sesiyle okunur.',
        _renkBul('i', koyu),
      ),
      (
        'Geçiş / Okunmayan Harf',
        'Hemze-i vasl veya şemsî lâm gibi okunmadan geçilen harfleri gösterir.',
        _renkBul('h', koyu),
      ),
    ];

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tecvid Renk Rehberi',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Renklendirilmiş Kur\'an modu, okurken tecvid kurallarını anında görmenizi kolaylaştırır.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ...kurallar.map((k) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: k.$3,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.$1,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            k.$2,
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
