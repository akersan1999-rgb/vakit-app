import 'package:flutter/material.dart';

/// AlQuran Cloud `quran-tajweed` etiketlerini renkli TextSpan listesine çevirir.
/// Arapça harflerin bitişmesini (ligature) bozmamak için kelime içine
/// kesinlikle boşluk eklemez ve harflerin üstünü kapatan arka plan kutusu çizmez.
class TecvidParser {
  static final RegExp _tagRegex = RegExp(r'\[([a-z])(?::\d+)?\[([^\]]*)\]');

  static Color _renkBul(String kod, bool koyuMod) {
    switch (kod) {
      // Okunmayan / Geçiş harfleri (Hemze-i Vasl, Sakin, Lam-ı Şemsiyye)
      // Soluk gri leke yerine sıcak, zarif parşömen/kum tonu
      case 'h':
      case 's':
      case 'l':
      case 'd':
      case 'b':
        return koyuMod ? const Color(0xFFB7AFA0) : const Color(0xFF7D7463);
      // Med (Uzatma) kuralları
      case 'n': // Medd-i Tabîî (2 hareke)
        return koyuMod ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      case 'p': // Medd-i Câiz / Munfasıl (2-4-6 hareke)
        return koyuMod ? const Color(0xFF818CF8) : const Color(0xFF3730A3);
      case 'o': // Medd-i Vâcib / Muttasıl (4-5 hareke)
        return koyuMod ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);
      case 'm': // Medd-i Lâzım (6 hareke)
        return koyuMod ? const Color(0xFFA5B4FC) : const Color(0xFF1E3A8A);
      // Kalkale (Vurgulu yankı: ق ط ب ج د)
      case 'q':
        return koyuMod ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      // İhfâ ve İhfâ-i Şefevî (Genizden gizli okuma)
      case 'f':
      case 'c':
        return koyuMod ? const Color(0xFFE879F9) : const Color(0xFFA21CAF);
      // İdgâm (Harfi sonraki harfe katma)
      case 'a':
      case 'w':
      case 'u':
        return koyuMod ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
      // İklâb (Nûn'u Mim'e çevirme)
      case 'i':
        return koyuMod ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);
      // Gunne (Genizden tutma)
      case 'g':
        return koyuMod ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
      default:
        return koyuMod ? const Color(0xFFF4EFE4) : const Color(0xFF181D1A);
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
        // Tecvidli ham metinden ilk 4 kelimeyi (Besmele) güvenle kes
        final parcalar = metin.trim().split(RegExp(r'\s+'));
        if (parcalar.length > 4) {
          return parcalar.sublist(4).join(' ');
        }
      }
    }
    return metin;
  }

  /// Tecvid etiketli Arapça metni renkli TextSpan listesine dönüştürür.
  /// Aktif ayet vurgusunda harflerin üstüne gri kutu koymak yerine
  /// sıcak altın-zümrüt metin parlaklığı uygular.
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
                  fontWeight: FontWeight.w600,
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
                    fontWeight: FontWeight.w600,
                  )
                : null,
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
            fontWeight: aktifVurgu ? FontWeight.w600 : null,
          ),
        ),
      );
      sonIndex = m.end;
    }

    if (sonIndex < metin.length) {
      spans.add(
        TextSpan(
          text: metin.substring(sonIndex),
          style: aktifVurgu
              ? TextStyle(
                  color: aktifRenk,
                  fontWeight: FontWeight.w600,
                )
              : null,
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
        'İhfâ (Gizleme)',
        'Sâkin nûn veya tenvin genizden hafif gizlenerek okunur.',
        _renkBul('f', koyu),
      ),
      (
        'İdgâm (Katma)',
        'Harfin kendisinden sonraki harfe katılarak okunmasını gösterir.',
        _renkBul('a', koyu),
      ),
      (
        'Gunne (Geniz Sesi)',
        'Şeddeli nûn ve mim harflerinde ses genizde ~2 hareke tutulur.',
        _renkBul('g', koyu),
      ),
      (
        'İklâb',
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

  /// Sesli okuma sırasında kelime kelime sağdan sola akan altın işaretçi vurgusu.
  /// Arapça harfleri asla kelime içinden bölmez; yalnızca boşluklardan ayırır.
  static List<TextSpan> parseKelimeTakip({
    required String metin,
    required double ilerleme,
    required bool koyuMod,
  }) {
    final temiz = temizle(metin);
    if (temiz.isEmpty) return const [];
    final kelimeler = temiz.split(' ');
    final p = ilerleme.clamp(0.0, 0.9999);
    final aktifIdx = (p * kelimeler.length).floor().clamp(0, kelimeler.length - 1);

    final okunanRenk =
        koyuMod ? const Color(0xFF6EE7B7) : const Color(0xFF0A6650);
    final aktifArka =
        koyuMod ? const Color(0xE0F5B82E) : const Color(0xCCFFD54F);
    const aktifYazi = Color(0xFF071E17);

    final spans = <TextSpan>[];
    for (int i = 0; i < kelimeler.length; i++) {
      final kelime = kelimeler[i];
      final sonMu = i == kelimeler.length - 1;
      if (i == aktifIdx) {
        spans.add(
          TextSpan(
            text: kelime,
            style: TextStyle(
              backgroundColor: aktifArka,
              color: aktifYazi,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
              decorationColor: const Color(0xFFFFE57F),
              decorationThickness: 2.0,
            ),
          ),
        );
        if (!sonMu) spans.add(const TextSpan(text: ' '));
      } else if (i < aktifIdx) {
        spans.add(
          TextSpan(
            text: sonMu ? kelime : '$kelime ',
            style: TextStyle(
              color: okunanRenk,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(text: sonMu ? kelime : '$kelime '),
        );
      }
    }
    return spans;
  }

}
