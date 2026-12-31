import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// AlQuran Cloud `quran-tajweed` etiketlerini canlı, yüksek kontrastlı
/// ve dokununca kural açıklaması veren renkli TextSpan listesine çevirir.
/// - Yazı kalınlığını (fontWeight) asla değiştirmez -> %0 harf titremesi.
/// - Okunan aktif kelimeye stilize yumuşak zümrüt/altın gölgeli vurgu verir.
/// - Renkli tecvid harfine dokununca kuralın adı ve açıklaması bildirilir.
class TecvidParser {
  static final RegExp _tagRegex = RegExp(r'\[([a-z])(?::\d+)?\[([^\]]*)\]');
  static final RegExp _artikEtiketRegex = RegExp(r'\[[a-z](?::\d+)?\[|\]');

  static Color renkKoduRengi(String kod, bool koyuMod) => _renkBul(kod, koyuMod);

  static (String ad, String aciklama) kuralBilgisi(String kod) {
    switch (kod) {
      case 'h':
      case 's':
      case 'l':
      case 'd':
      case 'b':
        return (
          'Okunmayan / Geçiş Harfi',
          'Hemze-i Vasl veya geçişte okunmayan sükûnlu harf.',
        );
      case 'n':
        return (
          'Med-di Tabiî (Doğal Uzatma)',
          'Harf-i med 1 elif (2 hareke) miktarı uzatılır.',
        );
      case 'p':
        return (
          'Med-di Muttasıl / Ârız',
          'Hemze veya durak sebebiyle 4–5 hareke uzatılır.',
        );
      case 'o':
        return (
          'Med-di Munfasıl',
          'Ayrı kelimede hemze geldiği için 4 hareke uzatılır.',
        );
      case 'm':
        return (
          'Med-di Lâzım (6 Hareke)',
          'Şedde veya sükûn-u lâzım sebebiyle 4 elif (6 hareke) uzatılır.',
        );
      case 'q':
        return (
          'Kalkale (ق ط ب ج د)',
          'Harf mahrecinden hafif yankılı ve vurgulu çıkarılır.',
        );
      case 'f':
      case 'c':
        return (
          'İhfâ (Gizleme)',
          'Nûn sesi genizden gizlenerek 1,5 elif tutulur.',
        );
      case 'a':
      case 'w':
      case 'u':
        return (
          'İdgâm (Katma)',
          'Önceki harf sonraki harfe katılarak (şeddeli gibi) okunur.',
        );
      case 'i':
        return (
          'İklâb (Çevirme)',
          'Sâkin Nûn veya tenvin, Bâ (ب) harfinden önce Mîm sesine çevrilir.',
        );
      case 'g':
        return (
          'Gunne (Geniz Sesi)',
          'Şeddeli Nûn veya Mîm genizden tınlatılarak 2 hareke tutulur.',
        );
      default:
        return ('Tecvid Kuralı', 'Harfin tecvid kurallarına göre okunuşu.');
    }
  }

  /// Yaşlı ve her yaştan okuyucu için yüksek kontrastlı, birbirinden net ayrılan tecvid renkleri.
  static Color _renkBul(String kod, bool koyuMod) {
    switch (kod) {
      case 'h':
      case 's':
      case 'l':
      case 'd':
      case 'b':
        // Okunmayan / geçiş harfleri: belirgin açık gri-slate
        return koyuMod ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);
      case 'n':
      case 'p':
        // Med-i Tabii / Muttasıl (Uzatma): parlak canlı kırmızı
        return koyuMod ? const Color(0xFFFF4D5A) : const Color(0xFFC81E1E);
      case 'o':
      case 'm':
        // Med-i Lazım / Munfasıl (Uzun Uzatma): canlı parlak mor-eflatun
        return koyuMod ? const Color(0xFFE879F9) : const Color(0xFF7E22CE);
      case 'q':
        // Kalkale (Yankılı Harfler): parlak camgöbeği / açık mavi
        return koyuMod ? const Color(0xFF38E8FF) : const Color(0xFF0369A1);
      case 'f':
      case 'c':
        // İhfa (Genizden Gizleme): parlak zümrüt yeşili
        return koyuMod ? const Color(0xFF22E58B) : const Color(0xFF047857);
      case 'a':
      case 'w':
      case 'u':
        // İdğam (Birleştirme): canlı altın sarısı / koyu kehribar
        return koyuMod ? const Color(0xFFFFD23F) : const Color(0xFFB45309);
      case 'i':
        // İklab (Mîm'e Çevirme): parlak turkuaz
        return koyuMod ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
      case 'g':
        // Gunne (Geniz Sesi): canlı turuncu
        return koyuMod ? const Color(0xFFFF8C2E) : const Color(0xFFC2410C);
      default:
        return koyuMod ? const Color(0xFFFFFFFF) : const Color(0xFF0F1714);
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

  /// Ham tecvidli metni güvenli `(temizMetin, renk?, kod?)` parçalarına böler.
  static List<(String, Color?, String?)> _parcala({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
  }) {
    if (!tecvidAktif) {
      final t = temizle(metin);
      return t.isEmpty ? const [] : [(t, null, null)];
    }

    final parcalar = <(String, Color?, String?)>[];
    int sonIndex = 0;

    for (final m in _tagRegex.allMatches(metin)) {
      if (m.start > sonIndex) {
        final ara = metin
            .substring(sonIndex, m.start)
            .replaceAll(_artikEtiketRegex, '');
        if (ara.isNotEmpty) parcalar.add((ara, null, null));
      }
      final kod = m.group(1) ?? '';
      final ic = (m.group(2) ?? '').replaceAll(_artikEtiketRegex, '');
      if (ic.isNotEmpty) {
        parcalar.add((ic, _renkBul(kod, koyuMod), kod));
      }
      sonIndex = m.end;
    }

    if (sonIndex < metin.length) {
      final kalan = metin
          .substring(sonIndex)
          .replaceAll(_artikEtiketRegex, '');
      if (kalan.isNotEmpty) parcalar.add((kalan, null, null));
    }

    return parcalar;
  }

  static TapGestureRecognizer? _dokunmaOlustur(
    String? kod,
    Color? renk,
    void Function(String ad, String aciklama, Color renk)? onTecvidDokun,
  ) {
    if (kod == null || renk == null || onTecvidDokun == null) return null;
    final (ad, aciklama) = kuralBilgisi(kod);
    return TapGestureRecognizer()..onTap = () => onTecvidDokun(ad, aciklama, renk);
  }

  static List<TextSpan> parse({
    required String metin,
    required bool tecvidAktif,
    required bool koyuMod,
    bool aktifVurgu = false,
    void Function(String ad, String aciklama, Color renk)? onTecvidDokun,
  }) {
    final parcalar = _parcala(
      metin: metin,
      tecvidAktif: tecvidAktif,
      koyuMod: koyuMod,
    );
    final aktifRenk =
        koyuMod ? const Color(0xFFFFD54F) : const Color(0xFF0A5443);

    final allahRenk =
        koyuMod ? const Color(0xFFFF6B6B) : const Color(0xFFC62828);
    final allahRegex = RegExp(
      r'(?:[وفبتكل][\u064B-\u065F\u0670]*)?(?:ا[\u064B-\u065F\u0670]*)?ل[\u064B-\u065F\u0670]*ل[\u064B-\u065F\u0670\u0651]*[\u0670]?ه[\u064B-\u065F\u0670]*',
    );
    final sonuc = <TextSpan>[];
    for (final p in parcalar) {
      if (p.$2 != null) {
        sonuc.add(TextSpan(
          text: p.$1,
          style: TextStyle(color: p.$2),
          recognizer: _dokunmaOlustur(p.$3, p.$2, onTecvidDokun),
        ));
        continue;
      }
      final txt = p.$1;
      int idx = 0;
      for (final m in allahRegex.allMatches(txt)) {
        if (m.start > idx) {
          sonuc.add(TextSpan(
            text: txt.substring(idx, m.start),
            style: aktifVurgu ? TextStyle(color: aktifRenk) : null,
          ));
        }
        sonuc.add(TextSpan(
          text: m.group(0),
          style: TextStyle(color: allahRenk, fontWeight: FontWeight.w600),
        ));
        idx = m.end;
      }
      if (idx < txt.length) {
        sonuc.add(TextSpan(
          text: txt.substring(idx),
          style: aktifVurgu ? TextStyle(color: aktifRenk) : null,
        ));
      }
    }
    return sonuc;
  }

  /// Stilize gölgeli kelime vurgusu (oksuz, sıfır titreme).
  /// - Aktif okunan kelimeye şık yarı saydam zümrüt/altın vurgu gölgesi verir.
  /// - Okunmuş kelimeleri yumuşak vurgu tonuna geçirir.
  /// - Renkli tecvid harflerine dokunulduğunda anında kural açıklaması gösterir.
  static List<TextSpan> parseKelimeTakip({
    required String metin,
    required double ilerleme,
    required bool koyuMod,
    bool tecvidAktif = true,
    void Function(String ad, String aciklama, Color renk)? onTecvidDokun,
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

    // Aktif kelimenin [kelimeBas, kelimeSon] sınırlarını bul
    int hedef = (ilerleme.clamp(0.0, 0.999) * toplamUzunluk)
        .floor()
        .clamp(0, toplamUzunluk - 1);
    while (hedef > 0 && duzMetin[hedef] == ' ') {
      hedef--;
    }
    int kelimeBas = hedef;
    while (kelimeBas > 0 && duzMetin[kelimeBas - 1] != ' ') {
      kelimeBas--;
    }
    int kelimeSon = hedef + 1;
    while (kelimeSon < toplamUzunluk && duzMetin[kelimeSon] != ' ') {
      kelimeSon++;
    }

    final okunanRenk =
        koyuMod ? const Color(0xFFFFD54F) : const Color(0xFF0B5D4B);
    final aktifGolge = koyuMod
        ? const Color(0x42FFD54F)
        : const Color(0x2A0E7A62);

    final spans = <TextSpan>[];
    int imlec = 0;

    void ekle(String parca, int pBas, Color? tecvidRenk, String? kod) {
      if (parca.isEmpty) return;
      final pSon = pBas + parca.length;
      final rec = _dokunmaOlustur(kod, tecvidRenk, onTecvidDokun);

      if (pSon <= kelimeBas) {
        // Okunmuş kelime
        spans.add(
          TextSpan(
            text: parca,
            style: TextStyle(color: tecvidRenk ?? okunanRenk),
            recognizer: rec,
          ),
        );
      } else if (pBas >= kelimeSon) {
        // Henüz okunmamış kelime
        spans.add(
          TextSpan(
            text: parca,
            style: tecvidRenk != null ? TextStyle(color: tecvidRenk) : null,
            recognizer: rec,
          ),
        );
      } else {
        // Aktif kelimenin içinde -> stilize yumuşak gölgeli vurgu
        spans.add(
          TextSpan(
            text: parca,
            style: TextStyle(
              color: tecvidRenk ?? okunanRenk,
              backgroundColor: aktifGolge,
            ),
            recognizer: rec,
          ),
        );
      }
    }

    for (final (yazi, tecvidRenk, kod) in parcalar) {
      final bas = imlec;
      final son = imlec + yazi.length;
      imlec = son;

      // Sadece kelime sınırlarından (boşluklardan) kes -> Arapça harfler asla kopmaz
      final kesimler = <int>{bas, son};
      if (kelimeBas > bas && kelimeBas < son) kesimler.add(kelimeBas);
      if (kelimeSon > bas && kelimeSon < son) kesimler.add(kelimeSon);
      final sirali = kesimler.toList()..sort();

      for (int k = 0; k < sirali.length - 1; k++) {
        final a = sirali[k];
        final b = sirali[k + 1];
        ekle(yazi.substring(a - bas, b - bas), a, tecvidRenk, kod);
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
            const SizedBox(height: 6),
            Text(
              'Mushaf\'ta herhangi bir renkli harfe dokunarak da kuralını anında görebilirsiniz.',
              style: Theme.of(ctx).textTheme.bodySmall,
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
