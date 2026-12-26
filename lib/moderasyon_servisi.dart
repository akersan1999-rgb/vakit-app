/// Cami Forumu için Türkçe küfür, argo, hakaret ve spam moderasyon motoru.
/// - Harf oyunlarını (leetspeak: 4/@->a, 3->e, 1/!->i, 0->o, 5/$->s, nokta/boşluk/tekrarlı harf) yakalar.
/// - Masum Türkçe kelimeleri (beyaz liste + kelime sınırı kontrolü) yanlışlıkla engellemez.
/// - İsteğe bağlı sunucu tarafı yapay zeka moderasyon ucuyla uyumludur (APK içine API anahtarı gömülmez).
class ModerasyonSonuc {
  final bool izinli;
  final String? sebep;
  final String kategori; // 'temiz', 'kufur', 'spam', 'link'

  const ModerasyonSonuc({
    required this.izinli,
    this.sebep,
    required this.kategori,
  });

  static const temiz = ModerasyonSonuc(izinli: true, kategori: 'temiz');
}

class ModerasyonServisi {
  static final List<DateTime> _sonGonderimZamanlari = [];
  static String _sonMesajMetni = '';

  // Masum Türkçe kelimeler (alt-dize çakışmalarını önlemek için beyaz liste)
  static const Set<String> _beyazListe = {
    'salatalik',
    'salata',
    'kasaba',
    'ambalaj',
    'amber',
    'amca',
    'amel',
    'amin',
    'aman',
    'amac',
    'sikke',
    'sikinti',
    'sikintili',
    'sikayet',
    'sikma',
    'sikmak',
    'siki',
    'sıkı',
    'malatya',
    'malik',
    'maliyet',
    'malzeme',
    'mali',
    'malum',
    'gotur',
    'goturmek',
    'goturdu',
    'goturelim',
    'picak',
    'piknik',
    'pide',
    'piskopat',
    'aptalca',
    'boksor',
    'boks',
    'itibar',
    'itaat',
    'itina',
    'itiraz',
    'itfaiye',
    'ittifak',
    'kafasiz',
    'yavsak',
    'oruc',
    'orucu',
    'camii',
    'cemaat',
  };

  // Kök / tam kelime bazlı ağır küfür, argo ve hakaret listesi (normalize edilmiş)
  static const Set<String> _yasakliTamKelimeler = {
    'amk',
    'aq',
    'amq',
    'mk',
    'mq',
    'oc',
    'oç',
    'sg',
    'siktir',
    'sikik',
    'sikeyim',
    'sikerim',
    'sikis',
    'sikiy',
    'amcik',
    'amina',
    'amini',
    'aminda',
    'orospu',
    'oruspu',
    'orospucocugu',
    'kahpe',
    'kaltak',
    'surtuk',
    'pezevenk',
    'gavat',
    'ibne',
    'puşt',
    'pust',
    'gotveren',
    'gotune',
    'gotun',
    'got',
    'yarrak',
    'yarak',
    'tasak',
    'tassak',
    'pic',
    'pıc',
    'piç',
    'serefsiz',
    'haysiyetsiz',
    'namussuz',
    'alcak',
    'kopek',
    'hayvan',
    'gerizekali',
    'salak',
    'aptal',
    'mal',
    'embesil',
    'ahmak',
    'dangalak',
    'hıyar',
    'hiyar',
    'bok',
    'boktan',
    'zikkim',
    'lanet',
        'geber',
    'defol',
    'teror',
    'terorist',
    'pkk',
    'feto',
    'uyusturucu',
    'kumar',
    'bahis',
    'silah',
    'bomba',
    'siddet',
    'orgut',
    'siyaset',
    'parti',
    'secim',
    'propaganda',
    'malim',
    'gerizekal',
  };

  // Parçalı gizleme (araya nokta/boşluk koyma: "a.m.k", "s i k t i r", "o r o s p u") için kritik kalıplar
  static const List<String> _kritikSikistirilmis = [
    'siktir',
    'sikeyim',
    'sikerim',
    'orospu',
    'oruspu',
    'pezevenk',
    'amcik',
    'yarrak',
    'gotveren',
    'serefsiz',
    'gerizekali',
  ];

  /// Metni Türkçe + leetspeak kurallarıyla normalize eder.
  static String normalizeEt(String ham) {
    final buf = StringBuffer();
    for (final rune in ham.runes) {
      final ch = String.fromCharCode(rune);
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
        case 'i':
        case '1':
        case '!':
        case '|':
        case 'î':
        case 'Î':
          buf.write('i');
          break;
        case 'A':
        case 'a':
        case '4':
        case '@':
        case 'â':
        case 'Â':
          buf.write('a');
          break;
        case 'E':
        case 'e':
        case '3':
          buf.write('e');
          break;
        case 'O':
        case 'o':
        case 'Ö':
        case 'ö':
        case '0':
          buf.write('o');
          break;
        case 'U':
        case 'u':
        case 'Ü':
        case 'ü':
        case 'û':
        case 'Û':
          buf.write('u');
          break;
        case 'S':
        case 's':
        case 'Ş':
        case 'ş':
        case '5':
        case r'$':
          buf.write('s');
          break;
        case 'G':
        case 'g':
        case 'Ğ':
        case 'ğ':
        case '9':
          buf.write('g');
          break;
        case 'C':
        case 'c':
        case 'Ç':
        case 'ç':
          buf.write('c');
          break;
        case 'T':
        case 't':
        case '7':
          buf.write('t');
          break;
        case '\u0307':
          // Birleştirici nokta karakterini yoksay
          break;
        default:
          buf.write(ch.toLowerCase());
      }
    }
    return buf.toString();
  }

  /// Ardışık tekrar eden harfleri teke indirger (örn: "saaalaaak" -> "salak").
  static String tekrarIndirge(String s) {
    if (s.isEmpty) return s;
    final out = StringBuffer();
    String? onceki;
    for (int i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch != onceki) {
        out.write(ch);
        onceki = ch;
      }
    }
    return out.toString();
  }

  static ModerasyonSonuc kontrolEt(String metin, {bool hizKontrolu = true}) {
    final temiz = metin.trim();
    if (temiz.isEmpty) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Boş mesaj gönderilemez.',
        kategori: 'spam',
      );
    }

    if (temiz.length > 600) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Mesajınız 600 karakteri geçemez.',
        kategori: 'spam',
      );
    }

    // 1. Spam: link / telefon numarası / reklam tespiti
    final linkRegex = RegExp(
      r'(https?://|www\.|t\.me/|wa\.me/|bit\.ly/|tinyurl\.com)',
      caseSensitive: false,
    );
    if (linkRegex.hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Güvenlik gereği sohbet kanallarında harici bağlantı paylaşımı engellenmiştir.',
        kategori: 'link',
      );
    }

    // 1b. Telefon numarası / özel iletişim avcılığı engeli
    final telRegex = RegExp(r'(\+?90|0)?\s*5\d{2}[\s\-\.\)]*\d{3}[\s\-\.]*\d{2}[\s\-\.]*\d{2}');
    if (hizKontrolu && telRegex.hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Güvenlik ve mahremiyet gereği forumda telefon numarası paylaşımı yasaktır.',
        kategori: 'gizlilik',
      );
    }

    // 2. Spam: aşırı büyük harf veya aynı karakter tekrarı (örn: "AAAAAAAAA")
    if (RegExp(r'(.)\1{6,}').hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Aynı karakteri art arda tekrar eden spam mesajlar engellenir.',
        kategori: 'spam',
      );
    }

    // 3. Hız ve tekrar kontrolü (flood koruması)
    if (hizKontrolu) {
      final simdi = DateTime.now();
      _sonGonderimZamanlari
          .removeWhere((t) => simdi.difference(t).inSeconds > 15);
      if (_sonGonderimZamanlari.length >= 4) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep: 'Çok hızlı mesaj gönderiyorsunuz. Lütfen birkaç saniye bekleyin.',
          kategori: 'spam',
        );
      }
      if (_sonMesajMetni.isNotEmpty &&
          _sonMesajMetni.toLowerCase() == temiz.toLowerCase()) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep: 'Aynı mesajı art arda tekrar gönderemezsiniz.',
          kategori: 'spam',
        );
      }
    }

    // 4. Kelime bazlı küfür / hakaret / harf oyunu kontrolü
    final norm = normalizeEt(temiz);
    final kelimeler = norm
        .split(RegExp(r'[^a-z]+'))
        .where((w) => w.isNotEmpty)
        .toList();

    for (final k in kelimeler) {
      if (_beyazListe.contains(k)) continue;
      final tekil = tekrarIndirge(k);
      if (_beyazListe.contains(tekil)) continue;

      if (_yasakliTamKelimeler.contains(k) ||
          _yasakliTamKelimeler.contains(tekil)) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Mesajınızda topluluk kurallarına aykırı ifade tespit edildi. Lütfen saygılı bir dil kullanın.',
          kategori: 'kufur',
        );
      }
    }

    // 5. Harf arası nokta/boşluk gizleme kontrolü (örn: "s.i.k.t.i.r", "a m k")
    final sadeceHarf = norm.replaceAll(RegExp(r'[^a-z]'), '');
    final tekilSikisik = tekrarIndirge(sadeceHarf);
    // Sadece kısa/gizlenmiş dizilerde veya ağır köklerde uygula (masum kelimeler hariç)
    final tumuMasum = kelimeler.isNotEmpty &&
        kelimeler.every((k) => _beyazListe.contains(k));
    if (!tumuMasum) {
      for (final kok in _kritikSikistirilmis) {
        if (sadeceHarf.contains(kok) || tekilSikisik.contains(kok)) {
          return const ModerasyonSonuc(
            izinli: false,
            sebep:
                'Harf oyunuyla gizlenmiş uygunsuz ifade tespit edildi. Mesaj gönderilmedi.',
            kategori: 'kufur',
          );
        }
      }
    }

    if (hizKontrolu) {
      _sonGonderimZamanlari.add(DateTime.now());
      _sonMesajMetni = temiz;
    }

    return ModerasyonSonuc.temiz;
  }

  static void testSifirla() {
    _sonGonderimZamanlari.clear();
    _sonMesajMetni = '';
  }
}
