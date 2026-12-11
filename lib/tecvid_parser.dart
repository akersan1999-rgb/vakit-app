import 'package:flutter/material.dart';

/// AlQuran Cloud `quran-tajweed` etiketlerini canlı, yüksek kontrastlı
/// renkli TextSpan listesine çevirir.
/// Arapça harf bitişmelerini (ligature) bozmaz ve sesli okumada çirkin sarı kutu
/// yerine tecvid renklerini koruyan zarif altın-zümrüt parlayan alt çizgi uygular.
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
        return koyuMod ? const Color(0xFF94A3B8) : const Color(0xFF8A8175);
      // Med (Uzatma) kuralları — Parlak Kraliyet Mavisi & Çivit
      case 'n': // Medd-i Tabîî (2 hareke)
        return koyuMod ? const Color(0xFF60A5FA) : const Color(0xFF0055FF);
      case 'p': // Medd-i Câiz / Munfasıl (2-4-6 hareke)
        return koyuMod ? const Color(0xFF818CF8) : const Color(0xFF4338CA);
      case 'o': // Medd-i Vâcib / Muttasıl (4-5 hareke)
        return koyuMod ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);
      case 'm': // Medd-i Lâzım (6 hareke)
        return koyuMod ? const Color(0xFFA78BFA) : const Color(0xFF5B21B6);
      // Kalkale (Vurgulu yankı: ق ط ب ج د) — Canlı Kızıl
      case 'q':
        return koyuMod ? const Color(0xFFFF5A5F) : const Color(0xFFDC2626);
      // İhfâ ve İhfâ-i Şefevî — Canlı Eflatun / Fuşya
      case 'f':
      case 'c':
        return koyuMod ? const Color(0xFFF472B6) : const Color(0xFFC026D3);
      // İdgâm — Canlı Zümrüt Yeşili
      case 'a':
      case 'w':
      case 'u':
        return koyuMod ? const Color(0xFF34D399) : const Color(0xFF059669);
      // İklâb — Parlak Turkuaz
      case 'i':
        return koyuMod ? const Color(0xFF22D3EE) : const Color(0xFF0891B2);
      // Gunne (Genizden tutma) — Canlı Turuncu
      case 'g':
        return koyuMod ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
      default:
        return koyuMod ? const Color(0xFFF8F4EA) : const Color(0xFF141917);
    }
  }

  /// Tecvid etiketlerini temizleyip bozulmamış saf Arapça metin döndürür.
  static String temizle(String metin) {
    return metin
        .replaceAllMapped(_tagRegex, (m) => m.group(2) ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Sure 1. ayetinin başında API'den fazladan gelen Besmele varsa (Fatiha ve Tevbe hariç)
  /// sure başlık kartuşuyla çift yazılmaması için temizler.
  static String basBesmeleTemizle(int sureNo, int ayetNo, String metin) {
    if (ayetNo != 1 || sureNo == 1 || sureNo == 9) return metin;
    final duz = temizle(metin);
    const besmeleler = [
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَـٰنِ ٱلرَّحِیمِ',
    ];
    for (final b in besmeleler) {
      if (duz.startsWith(b) && duz.length > b.length + 2) {
        final parcalar = metin.trim().split(RegExp(r'\s+'));
        if (parcalar.length > 4) {
          return parcalar.sublist(4).join(' ');
        }
      }
    }
    return metin;
  }

  /// Tecvid etiketli Arapça metni canlı renkli TextSpan listesine dönüştürür.
  static List<TextSpan> parse({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
    bool aktifVurgu = false,
  }) {
    final aktifRenk =
        koyuMod ? const Color(0xFFFFE082) : const Color(0xFF0A5443);

    if (!tecvidAktif) {
      return [
        TextSpan(
          text: temizle(metin),
          style: aktifVurgu
              ? TextStyle(
                  color: aktifRenk,
                  fontWeight: FontWeight.w700,
                )
              : null,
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
            style: aktifVurgu
                ? TextStyle(
                    color: aktifRenk,
                    fontWeight: FontWeight.w700,
                  )
                : null,
          ),
        );
      }
      final kod = m.group(1) ?? '';
      final parca = m.group(2) ?? '';
      if (parca.isNotEmpty) {
        spans.add(
          TextSpan(
            text: parca,
            style: TextStyle(
              color: _renkBul(kod, koyuMod),
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }
      sonIndex = m.end;
    }

    if (sonIndex < metin.length) {
      spans.add(
        TextSpan(
          text: metin.substring(sonIndex),
          style: aktifVurgu
              ? TextStyle(
                  color: aktifRenk,
                  fontWeight: FontWeight.w700,
                )
              : null,
        ),
      );
    }

    return spans;
  }

  /// Ok Takipli Hatim (İz Takipli Mukabele) kelime boyaması.
  /// Okunan kelimeleri zarif bordo-yakut (koyu modda altın) tona çevirir;
  /// Tecvid aktifse tüm tecvid renklerini korur; sarı kutu kesinlikle kullanmaz.
  static List<TextSpan> parseKelimeTakip({
    required String metin,
    required double ilerleme,
    required bool koyuMod,
    bool tecvidAktif = true,
  }) {
    final rawKelimeler =
        metin.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (rawKelimeler.isEmpty) return const [];

    final p = ilerleme.clamp(0.0, 0.9999);
    final aktifIdx =
        (p * rawKelimeler.length).floor().clamp(0, rawKelimeler.length - 1);

    final okunanRenk =
        koyuMod ? const Color(0xFFFFD54F) : const Color(0xFFAD1457);
    final aktifAltCizgi =
        koyuMod ? const Color(0xFF5EEAD4) : const Color(0xFFAD1457);

    final spans = <TextSpan>[];
    for (int i = 0; i < rawKelimeler.length; i++) {
      final rawKelime = rawKelimeler[i];
      final sonMu = i == rawKelimeler.length - 1;
      final altSpanlar = parse(
        metin: rawKelime,
        tecvidAktif: tecvidAktif,
        koyuMod: koyuMod,
        aktifVurgu: false,
      );

      if (i <= aktifIdx) {
        for (final sp in altSpanlar) {
          final mevcutRenk = sp.style?.color;
          spans.add(
            TextSpan(
              text: sp.text,
              style: (sp.style ?? const TextStyle()).copyWith(
                color: tecvidAktif && mevcutRenk != null
                    ? mevcutRenk
                    : okunanRenk,
                fontWeight: i == aktifIdx ? FontWeight.w800 : FontWeight.w600,
                decoration: i == aktifIdx
                    ? TextDecoration.underline
                    : TextDecoration.none,
                decorationColor: aktifAltCizgi.withValues(alpha: 0.7),
                decorationThickness: 2.0,
              ),
            ),
          );
        }
      } else {
        spans.addAll(altSpanlar);
      }

      if (!sonMu) {
        spans.add(const TextSpan(text: ' '));
      }
    }
    return spans;
  }

  /// Tecvid renk açıklamaları (kullanıcı kılavuzu diyalogu için).
  static List<(String, String, Color)> renkAciklamalari(bool koyuMod) => [
        ('Med (Uzatma)', '2 ila 6 hareke uzatılan harfler', _renkBul('n', koyuMod)),
        ('Kalkale', 'ق ط ب ج د harflerinde yankılı okuma', _renkBul('q', koyuMod)),
        ('İhfâ', 'Nûn sesini genizden gizleyerek okuma', _renkBul('f', koyuMod)),
        ('İdgâm', 'Harfi sonraki harfe katarak okuma', _renkBul('a', koyuMod)),
        ('Gunne', 'Genizden tınlatarak 2 hareke tutma', _renkBul('g', koyuMod)),
        ('İklâb', 'Sakin Nûn veya tenvini Mîm\'e çevirme', _renkBul('i', koyuMod)),
        ('Okunmayan / Geçiş', 'Hemze-i Vasl ve okunmayan geçiş harfleri', _renkBul('h', koyuMod)),
      ];

  /// Tecvid renk haritası penceresini gösterir.
  static void renkRehberiGoster(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final kalemler = renkAciklamalari(koyu);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tecvid Renk Rehberi',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...kalemler.map(
              (k) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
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
              ),
            ),
          ],
        ),
      ),
    );
  }

}
