/// Cami Forumu, Profil ve tüm metin alanları için sıfır toleranslı Türkçe + İngilizce moderasyon motoru.
/// - Küfür, ağır argo, hakaret, aşağılama, dini değerlere saygısızlık/kötüleme,
///   cinsel/müstehcen (+18), siyasi propaganda/parti, kumar/bahis, para isteme/IBAN,
///   reklam, harici link ve telefon numarası paylaşımını tüm kombinasyonlarıyla engeller.
/// - Harf oyunlarını (leetspeak: 4/@->a, 3->e, 1/!/|->i, 0->o, 5/$->s, 7/+->t, 8->b, 6/9->g, 2->z,
///   yıldızlı sansür: s*k, a*k, o*ç, Kiril/tam genişlik homoglyphs, nokta/boşluk/altçizgi
///   gizleme, tekrarlı harf, görünmez Unicode ve Türkçe ek çekimleri) yakalar.
/// - Masum Türkçe ve İslami kelimeleri geniş beyaz liste ile korur.
class ModerasyonSonuc {
  final bool izinli;
  final String? sebep;
  final String kategori; // 'temiz', 'kufur', 'dini_hakaret', 'asagilama', 'cinsel', 'siyaset', 'spam', 'link', 'finans', 'gizlilik'
  final bool ihlalSayilir; // true ise otomatik ban sayacını artırır

  const ModerasyonSonuc({
    required this.izinli,
    this.sebep,
    required this.kategori,
    this.ihlalSayilir = true,
  });

  static const temiz = ModerasyonSonuc(
    izinli: true,
    kategori: 'temiz',
    ihlalSayilir: false,
  );
}

class ModerasyonServisi {
  static final List<DateTime> _sonGonderimZamanlari = [];
  static String _sonMesajMetni = '';

  // Üst Yönetici Filtreleme Modülü (Firestore sistem_ayarlari/moderasyon ile canlı senkron)
  static bool cinselFiltreAktif = true;
  static bool siyasetFiltreAktif = true;
  static bool finansLinkFiltreAktif = true;
  static bool kufurFiltreAktif = true;
  static bool orgutTarikatFiltreAktif = true;
  static final Set<String> ekYasakliKelimeler = {};

  static void ayarlariUygula(Map<String, dynamic> m) {
    cinselFiltreAktif = m['cinsel'] != false;
    siyasetFiltreAktif = m['siyaset'] != false;
    finansLinkFiltreAktif = m['finansLink'] != false;
    kufurFiltreAktif = m['kufur'] != false;
    orgutTarikatFiltreAktif = m['orgutTarikat'] != false;
    ekYasakliKelimeler.clear();
    final raw = m['ekKelimeler'];
    if (raw is List) {
      for (final item in raw) {
        final norm = normalizeEt(item.toString().trim());
        if (norm.isNotEmpty) ekYasakliKelimeler.add(norm);
      }
    }
  }

  // Masum Türkçe ve İslami kelimeler (yanlış pozitifleri önler)
  static const Set<String> _beyazListe = {
    'salatalik', 'salata', 'kasaba', 'ambalaj', 'amber', 'amca', 'amel',
    'ameli', 'ameller', 'amin', 'aman', 'amac', 'amaci', 'sikke', 'sikinti',
    'sikintili', 'sikintisi', 'sikayet', 'sikayetci', 'sikma', 'sikmak',
    'siki', 'malatya', 'malik', 'maliyet', 'malzeme', 'mali', 'malum',
    'malumat', 'gotur', 'goturmek', 'goturdu', 'goturelim', 'goturur',
    'picak', 'piknik', 'pide', 'boksor', 'boks', 'itibar', 'itibari',
    'itaat', 'itina', 'itiraz', 'itfaiye', 'ittifak', 'oruc', 'orucu',
    'orucumuz', 'cami', 'camii', 'camisi', 'camide', 'cemaat', 'cemaati',
    'zekat', 'sadaka', 'fitre', 'infak', 'hayir', 'hayirli', 'yardim',
    'namaz', 'namazi', 'namazini', 'kuran', 'kurani', 'dua', 'dualar',
    'hutbe', 'hutbesi', 'cuma', 'cumalar', 'teravih', 'mevlid', 'imam',
    'imami', 'imamet', 'muezzin', 'hafiz', 'ramazan', 'bayram', 'kandil',
    'tesbih', 'zikir', 'demek', 'demis', 'secmek', 'secim', 'betimleme',
    'sohbet', 'muhabbet', 'elbet', 'elbette', 'gurbet', 'heybet', 'nisbet',
    'sabit', 'tabiat', 'kible', 'tipki', 'tiyatro', 'siddetli', 'rahmet',
    'bereket', 'hizmet', 'iman', 'imani', 'imanli', 'din', 'dini', 'dinimiz',
    'dinle', 'dinlemek', 'dinliyorum', 'selam', 'aleykum', 'selamunaleykum',
    'insallah', 'masallah', 'subhanallah', 'elhamdulillah', 'estagfirullah',
    'tesekkur', 'mubarek', 'kardesim', 'kardeslerim', 'hocam', 'abim',
    'ablam', 'peygamber', 'peygamberimiz', 'allah', 'rabbim', 'resulullah',
    'efendimiz', 'hazreti', 'sure', 'suresi', 'ayet', 'ayeti', 'hadis',
    'tefsir', 'fikih', 'siyer', 'ilmihal', 'ihlas', 'fatiha', 'yasin',
    'hatim', 'mukabele', 'secdede', 'secde', 'ruku', 'abdest', 'gusul',
    'teyemmum', 'kaza', 'vakit', 'vakti', 'imsak', 'aksam', 'yatsi',
    'ogle', 'ikindi', 'sabah', 'ezan', 'ezani', 'salavat', 'istigfar',
    'tovbe', 'sukur', 'sabir', 'huzur', 'merhamet', 'adalet', 'ahlak',
    'edep', 'saygi', 'sevgi', 'hosgoru', 'komsu', 'aile', 'anne', 'baba',
    'cocuk', 'yetim', 'oksuz', 'fakir', 'muhtac', 'hasta', 'sifa', 'cenaze',
    'rahmetli', 'basiniz', 'sagolsun', 'mekani', 'cennet', 'olsun', 'kabul',
    'etsin', 'versin', 'eylesin', 'korusun', 'bagislasin', 'affetsin',
  };

  // 0. Tarikat / İzinsiz Oluşum / Örgütlenme / Bağış-IBAN / Propaganda Koruması
  static const Set<String> _orgutTarikatKelimeler = {
    'tarikat', 'tarikati', 'tarikatina', 'tarikatci', 'murit', 'murid',
    'seyhimiz', 'gavsimiz', 'biat', 'biatedin', 'tekfir', 'tekfirci',
    'orgut', 'orgutlen', 'orgutlenme', 'orgutlenelim', 'yapilanma',
    'gizlitoplanti', 'gizligrup', 'dergahimiza', 'cemaatimize', 'katilin',
    'bagistopla', 'iban', 'hesapno', 'papara', 'paratopla', 'aidat',
    'feto', 'fetocu', 'pkk', 'daes', 'isid', 'elkadide', 'teror', 'terorist',
    'cihatci', 'silahlan', 'ayaklan', 'isyan', 'darbe', 'propaganda',
  };

  static final List<RegExp> _orgutTarikatKaliplari = [
    RegExp(r'(?:t\.me|telegram\.me|chat\.whatsapp\.com|wa\.me|discord\.gg|signal\.group)', caseSensitive: false),
    RegExp(r'\btr\s*\d{2}(?:\s*\d{4}){5}\s*\d{2}\b', caseSensitive: false),
    RegExp(r'\b(papara|usdt|trc20|erc20|kripto\s*bagis|gizli\s*grup)\b', caseSensitive: false),
    RegExp(r'tr\d{2}[\s\-]?\d{4}', caseSensitive: false), // IBAN
    RegExp(r'(t\.me/|telegram\.me/|chat\.whatsapp\.com/|discord\.gg/)', caseSensitive: false),
    RegExp(r'(gizli\s+toplant|ozel\s+gruba\s+gel|bize\s+katil|biat\s+et|bagis\s+topla|para\s+gonder)', caseSensitive: false),
  ];

  // 1. Cinsel / Müstehcen / +18 içerik
  static const Set<String> _cinselKelimeler = {
    'porno', 'porn', 'seks', 'sex', 'sexy', 'seksi', 'nude', 'nud',
    'onlyfans', 'xxx', 'erotik', 'erotic', 'mustehcen', 'ciplak',
    'eskort', 'escort', 'jigolo', 'fahise', 'fuhus', 'genelev',
    'azgin', 'azdir', 'azdim', 'orgazm', 'masturbasyon', 'penis',
    'vajina', 'klitoris', 'gogus', 'meme', 'memeler', 'kalca',
    'sikis', 'sikismek', 'sevismek', 'seviselim', 'yataga',
    'fetis', 'bdsm', 'hentai', 'yetiskin', '18yas', 'brazzers',
    'xvideos', 'pornhub', 'xnxx', 'camgirl', 'striptiz', 'travesti',
    'ensest', 'taciz', 'tecavuz', 'sapik', 'sapiklik', 'abaza', 'abazan',
    'bosal', 'bosaldim', 'sperm', 'dildo', 'vibrator', 'oral', 'anal',
    'grupseks', 'swinger', 'lezbiyen', 'gayporno', 'kamasutra',
  };

  // 2. Siyaset / Parti / Propaganda / İdeoloji / Bölücülük
  static const Set<String> _siyasetKelimeler = {
    'siyaset', 'siyasi', 'propaganda', 'akp', 'akparti', 'chp', 'mhp',
    'hdp', 'demparti', 'iyiparti', 'zaferpartisi', 'yenidenrefah',
    'saadetpartisi', 'devapartisi', 'gelecekpartisi', 'bbp', 'hudapar',
    'vatanpartisi', 'memleketpartisi', 'milletvekili', 'cumhurbaskani',
    'basbakan', 'belediyebaskani', 'hukumet', 'iktidar', 'muhalefet',
    'miting', 'oyver', 'oyverin', 'oyunuzu', 'sandik', 'secmen',
    'referandum', 'darbe', 'rejim', 'ideoloji', 'komunist', 'fasist',
    'solcu', 'sagci', 'ulkucu', 'kemalist', 'laikci', 'erdogan',
    'kilicdaroglu', 'imamoglu', 'yavas', 'bahceli', 'ozdag', 'akpeli',
    'akpli', 'chpli', 'mhpli', 'hdpli', 'teror', 'terorist', 'pkk',
    'feto', 'fetocu', 'isid', 'deas', 'orgut', 'silah', 'bomba',
    'ayaklanma', 'protesto', 'boykot', 'istifa', 'secimler', 'koalisyon',
    'partizan', 'yandas', 'trol', 'aktrol', 'oktrol', 'diktator',
  };

  // 3. Para İsteme / Dolandırıcılık / Kumar / Bahis / Kripto Spam
  static const Set<String> _finansKumarKelimeler = {
    'iban', 'papara', 'ininal', 'tosla', 'kumar', 'bahis', 'casino',
    'slot', 'rulet', 'poker', 'iddaa', 'nesine', 'bilyoner', 'betting',
    'kripto', 'bitcoin', 'usdt', 'binance', 'forex', 'kaldirac',
    'parayolla', 'paragonder', 'paraver', 'borcver', 'kredikarti',
    'faizli', 'tefeci', 'bahissitesi', 'denemebonusu', 'freespin',
    'yatirimtavsiyesi', 'hizlipara', 'kolaypara', 'carkifelek',
    'kacakbahis', 'canlibahis', 'kupon', 'bankomaci', 'kazancsistemi',
  };

  // 4. Küfür, Ağır Argo (Türkçe + İngilizce tam eşleşme & kısaltmalar)
  static const Set<String> _kufurKelimeler = {
    'amk', 'aq', 'amq', 'mk', 'mq', 'oc', 'sg', 'bsg', 'sktr', 'skm',
    'skym', 's2m', 's2k', 's2tir', 'amg', 'amc', 'siktir', 'sikik',
    'sikeyim', 'sikerim', 'sikiy', 'siktim', 'sikti', 'siktigim',
    'sikmis', 'sikmisim', 'sikerler', 'sikiyim', 'sikiyorum', 'siksen',
    'sikem', 'siktirgit', 'amcik', 'amina', 'amini', 'aminda', 'amindan',
    'aminiza', 'amlar', 'orospu', 'oruspu', 'orospucocugu',
    'orospular', 'kahpe', 'kaltak', 'surtuk', 'pezevenk', 'gavat',
    'ibne', 'pust', 'gotveren', 'gotune', 'gotun', 'gotunu', 'gotum',
    'gotu', 'got', 'gotlek', 'yarrak', 'yarak', 'yarram', 'yarrami',
    'tasak', 'tassak', 'dasak', 'dassak', 'pic', 'picler', 'piclik',
    'yavsak', 'kodumun', 'kodugum', 'koyayim', 'koyim', 'koyayım',
    'ananin', 'anani', 'bacini', 'avradini', 'ebeni', 'ceddini',
    'sulaleni', 'bok', 'boktan', 'boklu', 'zikkim', 'geber', 'gebersin',
    'defol', 'defolun', 'uyusturucu', 'esrar', 'eroin', 'kokain',
    'metamfetamin', 'bonzai', 'itoglu', 'itogluit', 'sik', 'sikiş',
    // İngilizce küfürler
    'fuck', 'fck', 'fuk', 'fucker', 'fucking', 'motherfucker', 'mf',
    'shit', 'bullshit', 'bitch', 'asshole', 'bastard', 'dick', 'cock',
    'pussy', 'whore', 'slut', 'cunt', 'wtf', 'stfu', 'moron', 'idiot',
    'retard', 'stupid', 'dumbass', 'jackass', 'prick', 'wanker',
  };

  // 5. Aşağılayıcı, Hakaret, Saygısız İfadeler
  static const Set<String> _asagilamaKelimeler = {
    'serefsiz', 'haysiyetsiz', 'namussuz', 'alcak', 'kopek', 'hayvan',
    'gerizekali', 'gerizekal', 'salak', 'aptal', 'mal', 'malim', 'malsin',
    'mallar', 'embesil', 'ahmak', 'dangalak', 'hiyar', 'kafasiz',
    'beyinsiz', 'akilsiz', 'soysuz', 'zibidi', 'pislik', 'karaktersiz',
    'kisiliksiz', 'omurgasiz', 'ahlaksiz', 'edepsiz', 'terbiyesiz',
    'saygisiz', 'utanmaz', 'arsiz', 'yuzsuz', 'capsiz', 'kalitesiz',
    'seviyesiz', 'zavalli', 'ezik', 'rezil', 'kepaze', 'igrenc',
    'tiksinc', 'ucube', 'mahluk', 'soytari', 'palyaco', 'sarlatan',
    'sahtekar', 'dolandirici', 'hirsiz', 'yalanci', 'duzenbaz', 'namert',
    'kalles', 'kansiz', 'vicdansiz', 'merhametsiz', 'esek', 'okuz',
    'domuz', 'maymun', 'sirtlan', 'cakal', 'hasere', 'suluk', 'parazit',
    'kudur', 'havla', 'comar', 'hain', 'vatanhaini', 'cahil', 'lanet',
    'lanetli', 'kahrol', 'kahrolsun', 'cehenneme', 'surungen', 'cop',
    'manyak', 'deli', 'ruhsuz', 'alcaklar', 'serefsizler', 'haysiyetsizler',
  };

  // 6. Dini Kötüleyici / Saygısızlık / Tekfir / Hakaret
  static const Set<String> _diniHakaretKelimeler = {
    'yobaz', 'gerici', 'dinci', 'allahsiz', 'kitapsiz', 'peygambersiz',
    'dinsiz', 'imansiz', 'zindik', 'munafik', 'kafir', 'musrik', 'murted',
    'dintuccari', 'dinsomurucusu', 'dinistismarcisi', 'dindusmani',
    'islamdusmani', 'seriatci', 'tarikatci', 'cemaatci', 'hurafeci',
    'sahtehoca', 'sahteseyh', 'cehennemlik', 'lanetolsun', 'belaniversin',
    'allahbelani', 'allahkahretsin', 'canincehenneme', 'dinsizler',
    'kafirler', 'munafiklar', 'yobazlar', 'gericiler', 'dinciler',
  };

  // Kutsala yönelik bağlamsal saygısızlık tespiti
  static const Set<String> _kutsalTerimler = {
    'allah', 'tanri', 'rab', 'peygamber', 'muhammed', 'kuran', 'islam',
    'din', 'namaz', 'cami', 'ezan', 'imam', 'hoca', 'ayet', 'hadis',
    'sahabe', 'kabe', 'mekke', 'medine', 'oruc', 'ramazan',
  };

  static const Set<String> _kotulemeKelimeleri = {
    'sacma', 'sacmalik', 'yalan', 'uydurma', 'masal', 'aptalca', 'komik',
    'berbat', 'nefret', 'igrenc', 'bos', 'gereksiz', 'kandirmaca',
    'aldatmaca', 'somuru', 'fasa', 'fiso', 'batil', 'ilkel', 'gerikafali',
    'beyinyikama', 'uyduruk', 'hikaye', 'safsata', 'palavra', 'zırva', 'zirva',
  };

  // Türkçe eklerle türetilen kökler (startsWith ile yakalanır; en az 4 harf!)
  static const List<String> _kufurKokleri = [
    'siktir', 'sikeyim', 'sikerim', 'sikiyor', 'sikti', 'sikmis', 'sikik',
    'sikis', 'amcik', 'amina', 'amini', 'aminda', 'orospu', 'oruspu',
    'kahpe', 'kaltak', 'surtuk', 'pezevenk', 'gavat', 'ibne', 'pust',
    'gotver', 'gotun', 'gotum', 'yarrak', 'yarak', 'tasak', 'tassak',
    'dasak', 'dassak', 'yavsak', 'kodumun', 'kodugum', 'boktan', 'geber',
    'defol', 'serefsiz', 'haysiyetsiz', 'namussuz', 'gerizekal', 'salak',
    'aptal', 'embesil', 'ahmak', 'dangalak', 'beyinsiz', 'akilsiz',
    'kafasiz', 'karaktersiz', 'kisiliksiz', 'omurgasiz', 'ahlaksiz',
    'edepsiz', 'terbiyesiz', 'saygisiz', 'utanmaz', 'yuzsuz', 'capsiz',
    'kalitesiz', 'seviyesiz', 'zavalli', 'rezil', 'kepaze', 'pislik',
    'igrenc', 'soytari', 'sarlatan', 'sahtekar', 'dolandiric', 'hirsiz',
    'yalanci', 'duzenbaz', 'namert', 'kalles', 'kansiz', 'vicdansiz',
    'soysuz', 'zibidi', 'kopek', 'hayvan', 'domuz', 'maymun', 'kudur',
    'havla', 'comar', 'hain', 'yobaz', 'gerici', 'dinci', 'allahsiz',
    'kitapsiz', 'dinsiz', 'imansiz', 'munafik', 'kafir', 'zindik',
    'musrik', 'murted', 'fuck', 'bitch', 'asshole', 'bastard', 'whore',
  ];

  static const List<String> _siyasetKokleri = [
    'siyaset', 'propaganda', 'akpart', 'chpli', 'mhpli', 'hdpli', 'akpli',
    'milletvekil', 'cumhurbaskan', 'basbakan', 'belediyebaskan', 'hukumet',
    'iktidar', 'muhalefet', 'miting', 'referandum', 'ideoloj', 'komunist',
    'fasist', 'ulkucu', 'kemalist', 'erdogan', 'kilicdarogl', 'imamogl',
    'bahceli', 'ozdag', 'teror', 'fetocu', 'partizan', 'diktator',
  ];

  static const List<String> _cinselKokleri = [
    'porno', 'erotik', 'mustehcen', 'ciplak', 'eskort', 'escort', 'fahise',
    'fuhus', 'genelev', 'azgin', 'orgazm', 'masturbas', 'penis', 'vajina',
    'klitoris', 'sevis', 'fetis', 'hentai', 'striptiz', 'ensest', 'taciz',
    'tecavuz', 'sapik', 'abaza', 'onlyfans', 'pornhub', 'xvideos',
  ];

  // Parçalı / boşluklu / noktalı gizleme kontrolü ("s.i.k.t.i.r", "a m k", "o r o s p u", "a.q", "o.ç")
  static const List<String> _kritikSikistirilmis = [
    'siktir', 'sikeyim', 'sikerim', 'sikiyorum', 'siktigim', 'sikik',
    'orospu', 'oruspu', 'pezevenk', 'amcik', 'aminakoy', 'yarrak',
    'gotveren', 'serefsiz', 'haysiyetsiz', 'namussuz', 'gerizekali',
    'karaktersiz', 'ahlaksiz', 'beyinsiz', 'yavsak', 'kahpe', 'kaltak',
    'surtuk', 'gavat', 'allahsiz', 'kitapsiz', 'peygambersiz', 'dindusmani',
    'islamdusmani', 'dintuccari', 'dinsomurucusu', 'allahbelani',
    'allahkahretsin', 'canincehenneme', 'lanetolsun', 'belaniversin',
    'porno', 'onlyfans', 'pornhub', 'xvideos', 'eskort', 'escort',
    'masturbasyon', 'tecavuz', 'fuhus', 'kumarhane', 'denemebonusu',
    'akparti', 'zaferpartisi', 'yenidenrefah', 'iyiparti', 'demparti',
    'saadetpartisi', 'devapartisi', 'gelecekpartisi', 'hukumetistifa',
    'motherfucker', 'fuckyou', 'bullshit', 'asshole',
  ];

  // Yıldızlı/sembollü sansürlenmiş küfür kalıpları ("s*k", "a*k", "o*ç", "g*t", "p*ç", "a.m.k", "a.q", "o.ç", "s.g")
  static final List<RegExp> _sansurluKufurKaliplari = [
    RegExp(r'\ba[\s\.\-\_\*\/]+m[\s\.\-\_\*\/]+[kq]\b', caseSensitive: false),
    RegExp(r'\ba[\s\.\-\_\*\/]+[qk]\b', caseSensitive: false),
    RegExp(r'\bo[\s\.\-\_\*\/]+[cç]\b', caseSensitive: false),
    RegExp(r'\bs[\s\.\-\_\*\/]+g\b', caseSensitive: false),
    RegExp(r'\bm[\s\.\-\_\*\/]+[kq]\b', caseSensitive: false),
    RegExp(r'\bs[\*\.\-\_]+[kq]', caseSensitive: false),
    RegExp(r'\ba[\*\.\-\_]+[kq]', caseSensitive: false),
    RegExp(r'\bo[\*\.\-\_]+[cç]', caseSensitive: false),
    RegExp(r'\bg[\*\.\-\_]+t\b', caseSensitive: false),
    RegExp(r'\bp[\*\.\-\_]+[cç]\b', caseSensitive: false),
    RegExp(r'\bs[\*\.\-\_]{2,}', caseSensitive: false),
    RegExp(r'\bo[\*\.\-\_]{3,}', caseSensitive: false),
    RegExp(r'\by[\*\.\-\_]{2,}k\b', caseSensitive: false),
    RegExp(r'\bf[\*\.\-\_]+ck\b', caseSensitive: false),
  ];

  /// Metni görünmez karakterlerden, Kiril/tam genişlik homoglyphlerden ve leetspeak'ten arındırır.
  static String normalizeEt(String ham) {
    final gorunmezTemiz = ham.replaceAll(
      RegExp(r'[\u200B-\u200F\u202A-\u202E\uFEFF\u00AD\u0300-\u036F]'),
      '',
    );
    final buf = StringBuffer();
    for (final rune in gorunmezTemiz.runes) {
      // Fullwidth Latin (Ａ-Ｚ, ａ-ｚ) -> ASCII
      int r = rune;
      if (r >= 0xFF21 && r <= 0xFF3A) r = r - 0xFF21 + 0x41;
      if (r >= 0xFF41 && r <= 0xFF5A) r = r - 0xFF41 + 0x61;
      final ch = String.fromCharCode(r);
      switch (ch) {
        // Türkçe + Leetspeak + Kiril homoglyphs
        case 'İ': case 'I': case 'ı': case 'i': case '1': case '!': case '|':
        case 'î': case 'Î': case 'і': case 'І': case 'ї': case 'l':
          buf.write(ch == 'l' ? 'l' : 'i'); break;
        case 'A': case 'a': case '4': case '@': case 'â': case 'Â':
        case 'а': case 'А':
          buf.write('a'); break;
        case 'E': case 'e': case '3': case 'е': case 'Е':
          buf.write('e'); break;
        case 'O': case 'o': case 'Ö': case 'ö': case '0': case 'о': case 'О':
          buf.write('o'); break;
        case 'U': case 'u': case 'Ü': case 'ü': case 'û': case 'Û':
          buf.write('u'); break;
        case 'S': case 's': case 'Ş': case 'ş': case '5': case r'$':
          buf.write('s'); break;
        case 'G': case 'g': case 'Ğ': case 'ğ': case '9': case '6':
          buf.write('g'); break;
        case 'C': case 'c': case 'Ç': case 'ç': case 'с': case 'С':
          buf.write('c'); break;
        case 'T': case 't': case '7': case '+': case 'т': case 'Т':
          buf.write('t'); break;
        case 'B': case 'b': case '8':
          buf.write('b'); break;
        case 'Z': case 'z': case '2':
          buf.write('z'); break;
        case 'P': case 'p': case 'р': case 'Р':
          buf.write('p'); break;
        case 'K': case 'k': case 'к': case 'К': case 'Q': case 'q':
          buf.write('k'); break;
        case 'M': case 'm': case 'м': case 'М':
          buf.write('m'); break;
        case 'H': case 'h': case 'н': case 'Н':
          buf.write('h'); break;
        case 'Y': case 'y': case 'у': case 'У':
          buf.write('y'); break;
        case 'W': case 'w':
          buf.write('v'); break;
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

  static bool _kokEslesirMi(String kelime, List<String> kokler) {
    for (final kok in kokler) {
      if (kelime == kok || (kelime.length >= kok.length + 1 && kelime.startsWith(kok))) {
        return true;
      }
    }
    return false;
  }

  static ModerasyonSonuc kontrolEt(String metin, {bool hizKontrolu = true}) {
    // Onaylı kart etiketlerini ([GORSEL:kabe]) analiz dışı bırakıp sadece kullanıcı yazısını incele
    final temiz = metin.replaceAll(RegExp(r'\[GORSEL:[^\]]+\]'), '').trim();
    if (temiz.isEmpty) {
      // Sadece onaylı kart gönderildiyse temizdir
      if (RegExp(r'\[GORSEL:[a-z]+\]').hasMatch(metin.trim())) {
        return ModerasyonSonuc.temiz;
      }
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Boş metin gönderilemez.',
        kategori: 'spam',
        ihlalSayilir: false,
      );
    }

    if (temiz.length > 600) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Mesajınız 600 karakteri geçemez.',
        kategori: 'spam',
        ihlalSayilir: false,
      );
    }

    // 0. Tarikat / İzinsiz Örgütlenme / Propaganda / Dış Grup Çekme Koruması
    if (orgutTarikatFiltreAktif) {
      final normKontrol = normalizeEt(temiz);
      for (final r in _orgutTarikatKaliplari) {
        if (r.hasMatch(temiz) || r.hasMatch(normKontrol)) {
          return const ModerasyonSonuc(
            izinli: false,
            sebep:
                'Güvenlik politikası gereği Cami Forumu\'nda tarikat/izinsiz örgütlenme çağrısı, IBAN/bağış toplama veya harici Telegram/WhatsApp grup daveti paylaşmak kesinlikle yasaktır.',
            kategori: 'guvenlik',
          );
        }
      }
      final parcalar = normKontrol.split(RegExp(r'\s+'));
      for (final k in parcalar) {
        if (k.isEmpty || _beyazListe.contains(k)) continue;
        final tek = tekrarIndirge(k);
        if (_orgutTarikatKelimeler.contains(k) || _orgutTarikatKelimeler.contains(tek)) {
          return const ModerasyonSonuc(
            izinli: false,
            sebep:
                'Cami Forumu yalnızca resmi mahalle cami duyuruları ve hayırlı komşuluk içindir. Tarikat, izinsiz oluşum, örgütlenme veya bağış toplama içerikleri otomatik engellenir.',
            kategori: 'guvenlik',
          );
        }
      }
    }

    // 1. Harici link, sosyal medya ve reklam engeli
    final linkRegex = RegExp(
      r'(https?://|www\.|t\.me/|wa\.me/|bit\.ly/|tinyurl\.com|instagram\.com|tiktok\.com|discord\.gg|onlyfans\.com|\.(com|net|org|xyz|bet|club|tv|io)\b)',
      caseSensitive: false,
    );
    if (finansLinkFiltreAktif && linkRegex.hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Güvenlik gereği sohbet kanallarında harici bağlantı veya site adresi paylaşımı yasaktır.',
        kategori: 'link',
      );
    }

    // 2. IBAN / Para toplama / dolandırıcılık engeli
    final ibanRegex = RegExp(
      r'\bTR\s*\d{2}([\s\-]*\d{4}){5}[\s\-]*\d{2}\b',
      caseSensitive: false,
    );
    if (finansLinkFiltreAktif && ibanRegex.hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Güvenlik gereği forumda IBAN veya hesap numarası paylaşımı yasaktır.',
        kategori: 'finans',
      );
    }

    // 3. Telefon numarası / özel iletişim avcılığı engeli
    final telRegex = RegExp(r'(\+?90|0)?\s*5\d{2}[\s\-\.\)]*\d{3}[\s\-\.]*\d{2}[\s\-\.]*\d{2}');
    if (hizKontrolu && telRegex.hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Güvenlik ve mahremiyet gereği forumda telefon numarası paylaşımı yasaktır.',
        kategori: 'gizlilik',
      );
    }

    // 4. Aşırı tekrar / spam kontrolü
    if (RegExp(r'(.)\1{6,}').hasMatch(temiz)) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep: 'Aynı karakteri art arda tekrar eden spam mesajlar engellenir.',
        kategori: 'spam',
        ihlalSayilir: false,
      );
    }

    // 5. Hız ve tekrar kontrolü (flood koruması)
    if (hizKontrolu) {
      final simdi = DateTime.now();
      _sonGonderimZamanlari
          .removeWhere((t) => simdi.difference(t).inSeconds > 15);
      if (_sonGonderimZamanlari.length >= 4) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep: 'Çok hızlı mesaj gönderiyorsunuz. Lütfen birkaç saniye bekleyin.',
          kategori: 'spam',
          ihlalSayilir: false,
        );
      }
      if (_sonMesajMetni.isNotEmpty &&
          _sonMesajMetni.toLowerCase() == temiz.toLowerCase()) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep: 'Aynı mesajı art arda tekrar gönderemezsiniz.',
          kategori: 'spam',
          ihlalSayilir: false,
        );
      }
    }

    // 6. Yıldızlı/noktalı/altçizgili sansürlü küfür kalıpları ("s*k", "a.m.k", "o.ç", "a*q")
    if (kufurFiltreAktif) {
      for (final rx in _sansurluKufurKaliplari) {
        if (rx.hasMatch(temiz)) {
          return const ModerasyonSonuc(
            izinli: false,
            sebep:
                'Sansürlü veya sembollerle gizlenmiş küfür tespit edildi! Mesajınız engellendi.',
            kategori: 'kufur',
          );
        }
      }
    }

    // 7. Kelime + Türkçe ek çekimi (stemming) bazlı çok katmanlı kontrol
    final norm = normalizeEt(temiz);
    final kelimeler = norm
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();

    bool kutsalVar = false;
    bool kotulemeVar = false;

    for (final k in kelimeler) {
      if (_kutsalTerimler.contains(k)) kutsalVar = true;
      if (_kotulemeKelimeleri.contains(k)) kotulemeVar = true;
      if (_beyazListe.contains(k)) continue;
      final tekil = tekrarIndirge(k);
      if (_beyazListe.contains(tekil)) continue;

      if (ekYasakliKelimeler.contains(k) || ekYasakliKelimeler.contains(tekil)) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep: 'Mesajınızda üst yönetici filtresi tarafından engellenen bir ifade bulunuyor.',
          kategori: 'kufur',
        );
      }
      if (cinselFiltreAktif &&
          (_cinselKelimeler.contains(k) ||
              _cinselKelimeler.contains(tekil) ||
              _kokEslesirMi(k, _cinselKokleri) ||
              _kokEslesirMi(tekil, _cinselKokleri))) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Müstehcen veya cinsel içerikli ifadeler Cami Topluluğunda kesinlikle yasaktır.',
          kategori: 'cinsel',
        );
      }
      if (siyasetFiltreAktif &&
          (_siyasetKelimeler.contains(k) ||
              _siyasetKelimeler.contains(tekil) ||
              _kokEslesirMi(k, _siyasetKokleri) ||
              _kokEslesirMi(tekil, _siyasetKokleri))) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Cami Topluluğunda siyasi paylaşım, parti propagandası ve ideolojik tartışma kesinlikle yasaktır.',
          kategori: 'siyaset',
        );
      }
      if (finansLinkFiltreAktif &&
          (_finansKumarKelimeler.contains(k) ||
              _finansKumarKelimeler.contains(tekil))) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Forumda para talebi, IBAN, bahis, kumar ve ticari reklam paylaşımı yasaktır.',
          kategori: 'finans',
        );
      }
      if (_diniHakaretKelimeler.contains(k) ||
          _diniHakaretKelimeler.contains(tekil)) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Dini değerlere saygısızlık, kötüleme veya ayrıştırıcı ifadeler kesinlikle yasaktır.',
          kategori: 'dini_hakaret',
        );
      }
      if (kufurFiltreAktif &&
          (_kufurKelimeler.contains(k) ||
              _kufurKelimeler.contains(tekil) ||
              _kokEslesirMi(k, _kufurKokleri) ||
              _kokEslesirMi(tekil, _kufurKokleri))) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Mesajınızda küfür veya ağır argo tespit edildi! Tekrarında otomatik ban uygulanır.',
          kategori: 'kufur',
        );
      }
      if (kufurFiltreAktif &&
          (_asagilamaKelimeler.contains(k) ||
              _asagilamaKelimeler.contains(tekil))) {
        return const ModerasyonSonuc(
          izinli: false,
          sebep:
              'Saygısız, hakaret veya aşağılayıcı ifadeler kesinlikle yasaktır! Lütfen edepli bir dil kullanın.',
          kategori: 'asagilama',
        );
      }
    }

    // 8. Bağlamsal dini saygısızlık / kötüleme kontrolü
    if (kutsalVar && kotulemeVar) {
      return const ModerasyonSonuc(
        izinli: false,
        sebep:
            'Dini değerlere yönelik saygısız, kötüleyici veya alaycı ifadeler kesinlikle yasaktır.',
        kategori: 'dini_hakaret',
      );
    }

    // 9. Harf arası nokta/boşluk/sembol gizleme kontrolü ("s.i.k.t.i.r", "p o r n o", "a k p a r t i")
    final sadeceHarf = norm.replaceAll(RegExp(r'[^a-z]'), '');
    final tekilSikisik = tekrarIndirge(sadeceHarf);
    final tumuMasum =
        kelimeler.isNotEmpty && kelimeler.every((k) => _beyazListe.contains(k));
    if (!tumuMasum) {
      for (final kok in _kritikSikistirilmis) {
        if (sadeceHarf.contains(kok) || tekilSikisik.contains(kok)) {
          return const ModerasyonSonuc(
            izinli: false,
            sebep:
                'Harf oyunuyla veya boşluk/sembolle gizlenmiş yasaklı ifade tespit edildi! Mesajınız engellendi.',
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
