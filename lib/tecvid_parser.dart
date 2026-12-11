import 'package:flutter/material.dart';

/// AlQuran Cloud `quran-tajweed` etiketlerini canlı, yüksek kontrastlı
/// renkli TextSpan listesine çevirir.
/// Kelimeler arası taşan `[a:5175[عًا و]` gibi tecvid etiketlerini bölmeden
/// önce tamamen ayrıştırır; ekranda asla ham köşeli parantez/sayı bırakmaz.
class TecvidParser {
  static final RegExp _tagRegex = RegExp(r'\[([a-z])(?::\d+)?\[([^\]]*)\]');
  static final RegExp _artikEtiketRegex = RegExp(r'\[[a-z](?::\d+)?\[|\]');

  static Color _renkBul(String kod, bool koyuMod) {
    switch (kod) {
      case 'h':
      case 's':
      case 'l':
      case 'd':
      case 'b':
        return koyuMod ? const Color(0xFF94A3B8) : const Color(0xFF8A8175);
      case 'n':
        return koyuMod ? const Color(0xFF60A5FA) : const Color(0xFF0055FF);
      case 'p':
        return koyuMod ? const Color(0xFF818CF8) : const Color(0xFF4338CA);
      case 'o':
        return koyuMod ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);
      case 'm':
        return koyuMod ? const Color(0xFFA78BFA) : const Color(0xFF5B21B6);
      case 'q':
        return koyuMod ? const Color(0xFFFF5A5F) : const Color(0xFFDC2626);
      case 'f':
      case 'c':
        return koyuMod ? const Color(0xFFF472B6) : const Color(0xFFC026D3);
      case 'a':
      case 'w':
      case 'u':
        return koyuMod ? const Color(0xFF34D399) : const Color(0xFF059669);
      case 'i':
        return koyuMod ? const Color(0xFF22D3EE) : const Color(0xFF0891B2);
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
        .replaceAll(_artikEtiketRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Sure 1. ayetinin başında API'den fazladan gelen Besmele varsa temizler.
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
        return duz.substring(b.length).trim();
      }
    }
    return metin;
  }

  /// Ham tecvidli metni güvenli `(temizMetin, renk?)` parçalarına böler.
  static List<(String, Color?)> _parcala({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
  }) {
    if (!tecvidAktif) {
      final t = temizle(metin);
      return t.isEmpty ? const [] : [(t, null)];
    }

    final parcalar = <(String, Color?)>[];
    int sonIndex = 0;

    for (final m in _tagRegex.allMatches(metin)) {
      if (m.start > sonIndex) {
        final ara = metin
            .substring(sonIndex, m.start)
            .replaceAll(_artikEtiketRegex, '');
        if (ara.isNotEmpty) parcalar.add((ara, null));
      }
      final kod = m.group(1) ?? '';
      final ic = (m.group(2) ?? '').replaceAll(_artikEtiketRegex, '');
      if (ic.isNotEmpty) {
        parcalar.add((ic, _renkBul(kod, koyuMod)));
      }
      sonIndex = m.end;
    }

    if (sonIndex < metin.length) {
      final kalan = metin
          .substring(sonIndex)
          .replaceAll(_artikEtiketRegex, '');
      if (kalan.isNotEmpty) parcalar.add((kalan, null));
    }

    return parcalar;
  }

  static List<TextSpan> parse({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
    bool aktifVurgu = false,
  }) {
    final parcalar = _parcala(
      metin: metin,
      tecvidAktif: tecvidAktif,
      koyuMod: koyuMod,
    );
    final aktifRenk =
        koyuMod ? const Color(0xFFFFD54F) : const Color(0xFF0A5443);

    return parcalar.map((p) {
      if (p.$2 != null) {
        return TextSpan(
          text: p.$1,
          style: TextStyle(color: p.$2),
        );
      }
      return TextSpan(
        text: p.$1,
        style: aktifVurgu ? TextStyle(color: aktifRenk) : null,
      );
    }).toList();
  }

  /// Ok Takipli Hatim kelime sınırına hizalı ilerleme boyaması.
  /// - Yazı kalınlığını (fontWeight) ASLA değiştirmez -> satır kayması ve harf titremesi %0.
  /// - Arapça harfleri kelime ortasından bölmez -> harf birleşmeleri (ligatür) bozulmaz.
  /// - Ham tecvid etiketlerini önceden tamamen temizler -> ekrana asla kod sızmaz.
  static List<TextSpan> parseKelimeTakip({
    required String metin,
    required double ilerleme,
    required bool koyuMod,
    bool tecvidAktif = true,
  }) {
    final parcalar = _parcala(
      metin: metin,
      tecvidAktif: tecvidAktif,
      koyuMod: koyuMod,
    );
    if (parcalar.isEmpty) return const [];

    final duzMetin = parcalar.map((p) => p.$1).join();
    final toplamUzunluk = duzMetin.length;
    if (toplamUzunluk == 0) return const [];

    // İlerlemeyi en yakın kelime sonuna (boşluğa) sabitle -> Arapça harfler ortadan bölünmez
    int hamEsik =
        (ilerleme.clamp(0.0, 1.0) * toplamUzunluk).round().clamp(0, toplamUzunluk);
    int esik = hamEsik;
    if (esik > 0 && esik < toplamUzunluk) {
      final sonrakiBosluk = duzMetin.indexOf(' ', esik);
      esik = sonrakiBosluk == -1 ? toplamUzunluk : sonrakiBosluk;
    }

    final okunanRenk =
        koyuMod ? const Color(0xFFFFD54F) : const Color(0xFFAD1457);

    final spans = <TextSpan>[];
    int imlec = 0;

    for (final (yazi, tecvidRenk) in parcalar) {
      final bas = imlec;
      final son = imlec + yazi.length;
      imlec = son;

      if (son <= esik) {
        spans.add(
          TextSpan(
            text: yazi,
            style: TextStyle(color: tecvidRenk ?? okunanRenk),
          ),
        );
      } else if (bas >= esik) {
        spans.add(
          TextSpan(
            text: yazi,
            style: tecvidRenk != null ? TextStyle(color: tecvidRenk) : null,
          ),
        );
      } else {
        // Sınır boşlukta olduğu için güvenle ikiye ayrılır
        final kes = esik - bas;
        final sol = yazi.substring(0, kes);
        final sag = yazi.substring(kes);
        if (sol.isNotEmpty) {
          spans.add(
            TextSpan(
              text: sol,
              style: TextStyle(color: tecvidRenk ?? okunanRenk),
            ),
          );
        }
        if (sag.isNotEmpty) {
          spans.add(
            TextSpan(
              text: sag,
              style: tecvidRenk != null ? TextStyle(color: tecvidRenk) : null,
            ),
          );
        }
      }
    }

    return spans;
  }

  static List<(String, String, Color)> renkAciklamalari(bool koyuMod) => [
        ('Med (Uzatma)', '2 ila 6 hareke uzatılan harfler', _renkBul('n', koyuMod)),
        ('Kalkale', 'ق ط ب ج د harflerinde yankılı okuma', _renkBul('q', koyuMod)),
        ('İhfâ', 'Nûn sesini genizden gizleyerek okuma', _renkBul('f', koyuMod)),
        ('İdgâm', 'Harfi sonraki harfe katarak okuma', _renkBul('a', koyuMod)),
        ('Gunne', 'Genizden tınlatarak 2 hareke tutma', _renkBul('g', koyuMod)),
        ('İklâb', 'Sakin Nûn veya tenvini Mîm\'e çevirme', _renkBul('i', koyuMod)),
        ('Okunmayan / Geçiş', 'Hemze-i Vasl ve okunmayan geçiş harfleri', _renkBul('h', koyuMod)),
      ];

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
