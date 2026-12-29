import 'package:flutter/material.dart';
import 'tecvid_parser.dart';

class _VakifDurak {
  final String isaret;
  final String ad;
  final String hukum;
  final Color renk;
  final String aciklama;
  final String ornek;

  const _VakifDurak({
    required this.isaret,
    required this.ad,
    required this.hukum,
    required this.renk,
    required this.aciklama,
    required this.ornek,
  });
}

class _TecvidKural {
  final String ad;
  final String harfler;
  final String kategori;
  final String renkKodu;
  final String aciklama;
  final String sebep;
  final String ornekArapca;
  final String ornekOkunus;

  const _TecvidKural({
    required this.ad,
    required this.harfler,
    required this.kategori,
    required this.renkKodu,
    required this.aciklama,
    this.sebep = '',
    required this.ornekArapca,
    required this.ornekOkunus,
  });
}

class TecvidRehberiEkrani extends StatelessWidget {
  final int baslangicSekme;
  const TecvidRehberiEkrani({super.key, this.baslangicSekme = 0});

  static const _vakiflar = [
    _VakifDurak(
      isaret: 'مـ',
      ad: 'Vakf-ı Lâzım (Mîm)',
      hukum: 'Mutlaka Durulur',
      renk: Color(0xFFDC2626),
      aciklama:
          'Durulması mutlaka gerekli olan işarettir. Durulmadan geçilirse ayetin manası bozulur veya yanlış bir anlam ortaya çıkar.',
      ornek: 'En\'âm 36 • إِنَّمَا يَسْتَجِيبُ الَّذِينَ يَسْمَعُونَ ۘ وَالْمَوْتَىٰ يَبْعَثُهُمُ اللَّهُ',
    ),
    _VakifDurak(
      isaret: 'ط',
      ad: 'Vakf-ı Mutlak (Tı)',
      hukum: 'Durulması Evlâdır',
      renk: Color(0xFF059669),
      aciklama:
          'Cümlenin ve mananın tam olarak bittiğini gösterir. Burada durmak geçmekten çok daha güzel ve faziletlidir.',
      ornek: 'Bakara 5 • وَأُولَٰئِكَ هُمُ الْمُفْلِحُونَ',
    ),
    _VakifDurak(
      isaret: 'ج',
      ad: 'Vakf-ı Câiz (Cîm)',
      hukum: 'Durmak Evlâ, Geçmek Câiz',
      renk: Color(0xFF0284C7),
      aciklama:
          'Durmak da geçmek de câizdir; ancak durulması geçilmesinden daha evlâ ve uygundur.',
      ornek: 'Bakara 26 • فَأَمَّا الَّذِينَ آمَنُوا فَيَعْلَمُونَ أَنَّهُ الْحَقُّ مِن رَّبِّهِمْ ۖ',
    ),
    _VakifDurak(
      isaret: 'ز',
      ad: 'Vakf-ı Mücevvez (Ze)',
      hukum: 'Geçmek Evlâ, Durmak Câiz',
      renk: Color(0xFF2563EB),
      aciklama:
          'Durmak câiz olmakla birlikte durmadan geçip okumaya devam etmek daha uygundur.',
      ornek: 'Bakara 86 • أُولَٰئِكَ الَّذِينَ اشْتَرَوُا الْحَيَاةَ الدُّنْيَا بِالْآخِرَةِ',
    ),
    _VakifDurak(
      isaret: 'ص',
      ad: 'Vakf-ı Murahhas (Sâd)',
      hukum: 'Nefes Yetmezse Durulur',
      renk: Color(0xFF7C3AED),
      aciklama:
          'Ayet uzun olduğu için okuyucunun nefesi yetmezse burada durmasına ruhsat verilmiştir; sonra geriden almadan devam edilir.',
      ornek: 'Bakara 22 • الَّذِي جَعَلَ لَكُمُ الْأَرْضَ فِرَاشًا وَالسَّمَاءَ بِنَاءً',
    ),
    _VakifDurak(
      isaret: 'لا',
      ad: 'Vakf-ı Lâ (Lâ)',
      hukum: 'Durulmaz',
      renk: Color(0xFFB91C1C),
      aciklama:
          'Burada durulmaması gerektiğini bildirir. Nefes yetmezse mecburen durulduğunda bir önceki kelimeden geriden alınarak tekrar okunur (ayet sonlarında ise durulabilir).',
      ornek: 'Bakara 170 • بَلْ نَتَّبِعُ مَا أَلْفَيْنَا عَلَيْهِ آبَاءَنَا',
    ),
    _VakifDurak(
      isaret: 'قلى',
      ad: 'El-Vakfü Evlâ (Kılâ)',
      hukum: 'Durmak Daha İyidir',
      renk: Color(0xFF047857),
      aciklama:
          'Geçmek câiz olmakla beraber burada durmak daha faziletli ve manaya daha uygundur.',
      ornek: 'Mushaf\'ta sık geçen durak işaretidir.',
    ),
    _VakifDurak(
      isaret: 'صلى',
      ad: 'El-Vaslü Evlâ (Sılâ)',
      hukum: 'Geçmek Daha İyidir',
      renk: Color(0xFF0891B2),
      aciklama:
          'Durmak câiz olmakla birlikte durmadan birleştirerek geçmek daha faziletlidir.',
      ornek: 'Mushaf\'ta cümle akışının sürdüğü yerlerde görülür.',
    ),
    _VakifDurak(
      isaret: 'ق',
      ad: 'Kîle Aleyhil-Vakf (Kâf)',
      hukum: 'Geçmek Evlâdır',
      renk: Color(0xFF4F46E5),
      aciklama:
          'Bazı kıraat âlimleri burada durulabileceğini söylemiştir; ancak çoğunluğa göre geçmek daha uygundur.',
      ornek: 'Kıraat farklılığı bulunan geçiş noktaları.',
    ),
    _VakifDurak(
      isaret: 'قف',
      ad: 'Kıf (Dur)',
      hukum: 'Durulması Uygundur',
      renk: Color(0xFF0D9488),
      aciklama:
          'Okuyucuya burada durmasını tavsiye eden işarettir; mananın anlaşılması için durmak güzeldir.',
      ornek: 'Nefes ve mana bütünlüğü için durulur.',
    ),
    _VakifDurak(
      isaret: 'صل',
      ad: 'Kad Yûsal (Sıl)',
      hukum: 'Geçilebilir',
      renk: Color(0xFF6366F1),
      aciklama:
          'Durulabileceği gibi durmadan birleştirilerek de okunabileceğini belirtir.',
      ornek: 'Okuyucunun nefes durumuna göre geçilebilir.',
    ),
    _VakifDurak(
      isaret: 'سكتة / س',
      ad: 'Sekte',
      hukum: 'Nefessiz Kısa Duraklama',
      renk: Color(0xFFD97706),
      aciklama:
          'Sesi çok kısa bir an kesip nefes almadan okumaya devam etmektir. Asım kıraatinde Kur\'an\'da 4 yerde (Kehf 1, Yâsîn 52, Kıyâme 27, Mutaffifîn 14) bulunur.',
      ornek: 'Yâsîn 52 • مِن مَّرْقَدِنَا ۜ هَٰذَا مَا وَعَدَ الرَّحْمَٰنُ',
    ),
    _VakifDurak(
      isaret: 'ۛ  ۛ',
      ad: 'Muânaka (Üç Nokta)',
      hukum: 'İkisinden Yalnızca Birinde Durulur',
      renk: Color(0xFFC026D3),
      aciklama:
          'Birbirine yakın iki yerde bulunan üçer noktadır. Birincisinde durulursa ikincisinde geçilir; birincisinde geçilirse ikincisinde durulur. İkisinde birden durulmaz.',
      ornek: 'Bakara 2 • ذَٰلِكَ الْكِتَابُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ',
    ),
    _VakifDurak(
      isaret: 'ع',
      ad: 'Ayn (Rükû İşareti)',
      hukum: 'Konu Bitimi / Rükû',
      renk: Color(0xFFB45309),
      aciklama:
          'Bir kıssanın veya konunun sona erdiğini gösterir. Namazda veya mukabelede bu işarette durup rükûya gitmek güzeldir.',
      ornek: 'Sayfa kenarında ve ayet sonlarında görülür.',
    ),
    _VakifDurak(
      isaret: 'ك',
      ad: 'Kezâlik (Kâf)',
      hukum: 'Önceki Durak Hükmüyle Aynıdır',
      renk: Color(0xFF0F766E),
      aciklama:
          'Kendinden bir önce gelen durak işareti hangi hükümde ise (durulur veya geçilir), burada da aynı hükmün geçerli olduğunu gösterir.',
      ornek: 'Mushaf\'ta art arda gelen paralel cümlelerde görülür.',
    ),
    _VakifDurak(
      isaret: '۩',
      ad: 'Tilâvet Secdesi İşareti',
      hukum: 'Okuyana & Dinleyene Secde Vaciptir',
      renk: Color(0xFF9333EA),
      aciklama:
          'Kur\'an-ı Kerim\'de 14 yerde bulunan secde ayetlerinin sonunda yer alır. Bu ayet okunduğunda veya dinlendiğinde 1 kez tilâvet secdesi yapılır.',
      ornek: 'Alak 19 • وَاسْجُدْ وَاقْتَرِبْ ۩',
    ),
    _VakifDurak(
      isaret: 'وقف النبي',
      ad: 'Vakf-ı Nebî / Vakf-ı Gufrân',
      hukum: 'Durulması Müstehaptır',
      renk: Color(0xFF15803D),
      aciklama:
          'Peygamber Efendimiz\'in (s.a.v.) bizzat durarak dua ettiği veya mananın rahmetle noktalandığı özel durak yerleridir.',
      ornek: 'Rahmet ve mağfiret ayetlerinin geçtiği özel durak noktaları.',
    ),
    _VakifDurak(
      isaret: '۝',
      ad: 'Ayet Sonu Durağı',
      hukum: 'Durmak Sünnettir',
      renk: Color(0xFF0B5D4B),
      aciklama:
          'Her ayetin sonunda bulunan durak gülüdür. Peygamber Efendimiz (s.a.v.) ayet sonlarında durarak okuduğu için durmak sünnettir.',
      ornek: 'Fâtiha 1 • بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝',
    ),
  ];

  static const _tecvidler = [
    _TecvidKural(
      ad: 'İzhâr (Açık Okuma)',
      harfler: 'أ هـ ع ح غ خ',
      kategori: 'Sâkin Nûn & Tenvîn',
      renkKodu: 'h',
      aciklama:
          'Tenvin veya sâkin nûndan sonra altı boğaz harfinden biri gelirse nûn sesi gizlenmeden, tutmadan ve açıkça okunur.',
      sebep:
          'Sebebi: Sâkin nûn dil ucundan, boğaz harfleri (أ هـ ع ح غ خ) ise boğazdan çıkar; mahreçleri birbirine çok uzak olduğu için idgâm veya ihfâ yapılmaz, nûn açıkça okunur.',
      ornekArapca: 'مِنْ خَوْفٍ • سَمِيعٌ عَلِيمٌ',
      ornekOkunus: 'Min havfin • Semîun alîm',
    ),
    _TecvidKural(
      ad: 'İdgâm-ı Meal Gunne',
      harfler: 'ي م ن و (YEMNÛ)',
      kategori: 'Sâkin Nûn & Tenvîn',
      renkKodu: 'a',
      aciklama:
          'Tenvin veya sâkin nûndan sonra "y, m, n, v" harflerinden biri gelirse nûn sonraki harfe katılarak genizden (gunneli) 1,5–2 elif tutulur.',
      sebep:
          'Sebebi: Sâkin nûn ile \'yemnû\' (ي م ن و) harflerinin mahreç ve gunne sıfatları yakın olduğu için dil kolaylığı adına iki harf geniz sesiyle birleştirilir.',
      ornekArapca: 'مَنْ يَعْمَلْ • مِنْ وَلِيٍّ',
      ornekOkunus: 'Mey-ya\'mel • Miv-veliyyin',
    ),
    _TecvidKural(
      ad: 'İdgâm-ı Bilâ Gunne',
      harfler: 'ل ر',
      kategori: 'Sâkin Nûn & Tenvîn',
      renkKodu: 'u',
      aciklama:
          'Tenvin veya sâkin nûndan sonra "Lâm (ل)" veya "Râ (ر)" harfi gelirse nûn harfi tamamen katılarak gunnesiz (tutulmadan) şeddeli okunur.',
      sebep:
          'Sebebi: Lâm (ل) ve Râ (ر) harfleri nûn ile aynı dil ucu bölgesinden çıkar; telaffuzda ağırlık olmaması için nûn tamamen bu harflere katılır ve gunne yapılmaz.',
      ornekArapca: 'مِنْ رَبِّهِمْ • هُدًى لِلْمُتَّقِينَ',
      ornekOkunus: 'Mir-rabbihim • Hüdel-lilmüttekîn',
    ),
    _TecvidKural(
      ad: 'İklâb (Çevirme)',
      harfler: 'ب',
      kategori: 'Sâkin Nûn & Tenvîn',
      renkKodu: 'i',
      aciklama:
          'Tenvin veya sâkin nûndan sonra "Bâ (ب)" harfi gelirse nûn sesi halis "Mîm (م)" sesine çevrilerek dudaklar hafifçe kapatılıp gunne ile okunur.',
      sebep:
          'Sebebi: Dil ucundan çıkan nûn\'dan hemen dudaktan çıkan bâ (ب) harfine geçmek zordur; bu yüzden nûn, bâ ile aynı dudak mahrecinden çıkan mîm (م) sesine çevrilir.',
      ornekArapca: 'مِنْ بَعْدِ • سَمِيعٌ بَصِيرٌ',
      ornekOkunus: 'Mim-ba\'di • Semîum-basîr',
    ),
    _TecvidKural(
      ad: 'İhfâ (Gizleme)',
      harfler: 'ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك',
      kategori: 'Sâkin Nûn & Tenvîn',
      renkKodu: 'f',
      aciklama:
          'Tenvin veya sâkin nûndan sonra 15 ihfâ harfinden biri gelirse nûn sesi izhar ile idgam arası genizden gizlenerek 1,5 elif tutulur.',
      sebep:
          'Sebebi: 15 ihfâ harfinin mahreci nûn\'a ne izhâr kadar uzak ne de idgâm kadar yakındır; bu orta mesafe sebebiyle nûn sesi izhâr ile idgâm arası genizde gizlenir.',
      ornekArapca: 'مِنْ قَبْلِ • إِنْ كُنْتُمْ',
      ornekOkunus: 'Min-kabli • İn-küntüm',
    ),
    _TecvidKural(
      ad: 'Med-di Tabiî (Doğal Uzatma)',
      harfler: 'ا و ي (Harf-i Med)',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'n',
      aciklama:
          'Harf-i med (elif, vâv, yâ) bulunup sonrasında sebeb-i med (hemze veya sükûn) yoksa harf 1 elif (2 hareke) miktarı uzatılır.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'قَالَ • يَقُولُ • قِيلَ',
      ornekOkunus: 'Kâle • Yekûlü • Kîle',
    ),
    _TecvidKural(
      ad: 'Med-di Muttasıl (Bitişik Med)',
      harfler: 'Harf-i Med + ء (Aynı Kelimede)',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'p',
      aciklama:
          'Harf-i medden sonra sebeb-i med olan hemze aynı kelime içinde gelirse 4–5 hareke uzatmak vaciptir.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'جَاءَ • السَّمَاءِ • سُوءٌ',
      ornekOkunus: 'Câââe • Es-semâââi',
    ),
    _TecvidKural(
      ad: 'Med-di Munfasıl (Ayrı Med)',
      harfler: 'Harf-i Med + ء (Ayrı Kelimede)',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'o',
      aciklama:
          'Harf-i med bir kelimenin sonunda, hemze ise sonraki kelimenin başında gelirse 4 hareke uzatmak câizdir.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'يَا أَيُّهَا • إِنَّا أَعْطَيْنَاكَ',
      ornekOkunus: 'Yâââ eyyühâ • İnnâââ a\'taynâke',
    ),
    _TecvidKural(
      ad: 'Med-di Lâzım (Gerekli Med)',
      harfler: 'Harf-i Med + Şedde veya Sükûn-u Lâzım',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'm',
      aciklama:
          'Harf-i medden sonra sükûn-u lâzım (şedde veya cezim) gelirse 4 elif (6 hareke) uzatmak vaciptir.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'وَلَا الضَّالِّينَ • الحَاقَّةُ',
      ornekOkunus: 'Ve leddââââllîn • El-hâââkkah',
    ),
    _TecvidKural(
      ad: 'Med-di Ârız (Durak Meddi)',
      harfler: 'Harf-i Med + Durak Sebebiyle Sükûn',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'p',
      aciklama:
          'Ayet veya cümle sonunda durulduğunda ortaya çıkan geçici sükûndan önce harf-i med varsa 2, 4 veya 6 hareke uzatılır.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'الْعَالَمِينَ • نَسْتَعِينُ',
      ornekOkunus: 'El-âlemîîîn • Nesteîîîn',
    ),
    _TecvidKural(
      ad: 'Med-di Lîn (Yumuşak Med)',
      harfler: 'وْ • يْ (Öncesi Üstünlü)',
      kategori: 'Med (Uzatma) Kuralları',
      renkKodu: 'n',
      aciklama:
          'Kendisi cezimli, önceki harfi üstün olan vâv veya yâ harfinden sonra durak sebebiyle sükûn gelirse yumuşakça 2–4 hareke uzatılır.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'قُرَيْشٍ • خَوْفٍ • الصَّيْفِ',
      ornekOkunus: 'Kurayş • Havf • Es-sayf',
    ),
    _TecvidKural(
      ad: 'Kalkale (Yankılı Okuma)',
      harfler: 'ق ط ب ج د (Kutbu Ced)',
      kategori: 'Harf Sıfatları',
      renkKodu: 'q',
      aciklama:
          'Bu beş harften biri kelime ortasında veya sonunda cezimli (sâkin) geldiğinde mahrecinden hafif bir yankı/vuruşla çıkarılır.',
      sebep:
          'Sebebi: \'Kutbu ced\' (ق ط ب ج د) harflerinde hem şiddet (ses kesilmesi) hem cehr (nefes kesilmesi) sıfatı vardır; sâkin olduklarında sesin tamamen kapanmaması için hafif yankı yapılır.',
      ornekArapca: 'قُلْ هُوَ اللَّهُ أَحَدٌ • الْفَلَقِ',
      ornekOkunus: 'Ehad(e) • El-felak(ı)',
    ),
    _TecvidKural(
      ad: 'Gunne (Geniz Sesi)',
      harfler: 'نّ • مّ (Şeddeli Nûn ve Mîm)',
      kategori: 'Harf Sıfatları',
      renkKodu: 'g',
      aciklama:
          'Şeddeli Nûn (نّ) ve şeddeli Mîm (مّ) harfleri okunurken ses genizden tınlatılarak 2 hareke (1 elif) tutulur.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'إِنَّ • ثُمَّ • عَمَّ',
      ornekOkunus: 'İnne • Sümme • Amme',
    ),
    _TecvidKural(
      ad: 'İdgâm-ı Misleyn',
      harfler: 'Aynı İki Harf (İlki Cezimli)',
      kategori: 'İdgâm Çeşitleri',
      renkKodu: 'a',
      aciklama:
          'Mahreç ve sıfatları aynı olan iki harf yan yana gelir ve ilki cezimli olursa ikisi tek şeddeli harf gibi okunur (Mîm ve Nûn\'da gunne yapılır).',
      sebep:
          'Sebebi: Aynı mahreç ve sıfata sahip iki özdeş harf (ilki sâkin, ikincisi harekeli) yan yana geldiğinde ayrı ayrı telaffuz zorlaştığı için tek şeddeli harf gibi okunur.',
      ornekArapca: 'لَكُمْ مَا • اضْرِبْ بِعَصَاكَ',
      ornekOkunus: 'Leküm-mâ • Idrib-bi-asâk',
    ),
    _TecvidKural(
      ad: 'İdgâm-ı Mütecâniseyn',
      harfler: '(ت د ط) • (ث ذ ظ) • (ب م)',
      kategori: 'İdgâm Çeşitleri',
      renkKodu: 'w',
      aciklama:
          'Çıkış yerleri (mahreçleri) aynı, sıfatları farklı harflerden ilki cezimli gelirse birincisi ikinciye katılarak okunur.',
      sebep:
          'Sebebi: Mahreçleri aynı fakat sıfatları farklı iki harf yan yana geldiğinde akıcı telaffuz için ilki ikincisine katılır.',
      ornekArapca: 'قَدْ تَبَيَّنَ • ارْكَبْ مَعَنَا',
      ornekOkunus: 'Kat-tebeyyene • İrkem-meanâ',
    ),
    _TecvidKural(
      ad: 'İdgâm-ı Mütekâribeyn',
      harfler: '(ل ر) • (ق ك)',
      kategori: 'İdgâm Çeşitleri',
      renkKodu: 'w',
      aciklama:
          'Mahreç veya sıfatları birbirine çok yakın iki harf yan yana gelip ilki cezimli olursa ilk harf ikinciye katılır.',
      sebep:
          'Sebebi: Mahreçleri veya sıfatları birbirine çok yakın iki harf (ör. ل-ر, ق-ك) art arda geldiğinde dil kolaylığı için birleştirilir.',
      ornekArapca: 'قُلْ رَبِّ • أَلَمْ نَخْلُقْكُمْ',
      ornekOkunus: 'Kur-rabbi • Elem nahlükküm',
    ),
    _TecvidKural(
      ad: 'Râ (ر) Harfinin Hükümleri',
      harfler: 'ر',
      kategori: 'Özel Kurallar',
      renkKodu: 'o',
      aciklama:
          'Râ harfi üstün veya ötreli ise kalın; esreli ise ince okunur. Cezimli olduğunda önceki harfin harekesine bakılır.',
      sebep:
          'Sebebi: Harflerin çıkış yeri (mahreç), sıfat uyumu veya sebep-i med (hemze/sükûn) gereği tilâvetin doğru ve akıcı okunması için uygulanır.',
      ornekArapca: 'رَبَّنَا (Kalın) • رِزْقًا (İnce)',
      ornekOkunus: 'Rabbenâ • Rizkan',
    ),
    _TecvidKural(
      ad: 'Lafzatullah (اللَّه) Hükmü',
      harfler: 'اللَّه',
      kategori: 'Özel Kurallar',
      renkKodu: 'm',
      aciklama:
          'Allah (c.c.) lafzından önceki harfin harekesi üstün veya ötre ise kalın ("Allâh"); esre ise ince ("illâh") okunur.',
      sebep:
          'Sebebi: \'Allah\' lafzındaki lâm harfine tazim (yüceltme) için önceki harf üstün veya ötreli ise kalın, esreli ise dil kolaylığı için ince okunur.',
      ornekArapca: 'هُوَ اللَّهُ (Kalın) • بِسْمِ اللَّهِ (İnce)',
      ornekOkunus: 'Hüvallâh • Bismillâh',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;

    return DefaultTabController(
      length: 2,
      initialIndex: baslangicSekme.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tecvid & Vakıf Durakları'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.pause_circle_outline_rounded),
                text: 'Vakıf Durakları (15)',
              ),
              Tab(
                icon: Icon(Icons.palette_outlined),
                text: 'Tecvid Kuralları (18)',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: VAKIF (SECÂVEND) DURAKLARI
            ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _vakiflar.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                if (idx == 0) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D5C4A), Color(0xFF062E25)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Secâvend (Vakıf) İşaretleri Nedir?',
                          style: TextStyle(
                            color: Color(0xFFF6D97A),
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Kur\'an-ı Kerim okurken ayetlerin manasının bozulmaması için nerede durulup nerede geçileceğini gösteren işaretlerdir. Tüm durak işaretleri aşağıda eksiksiz sıralanmıştır.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final v = _vakiflar[idx - 1];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: v.renk.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: v.renk.withValues(alpha: koyu ? 0.24 : 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: v.renk.withValues(alpha: 0.65),
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          v.isaret,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'MushafNaskh',
                            fontSize: v.isaret.length > 3 ? 16 : 26,
                            fontWeight: FontWeight.bold,
                            color: koyu ? Colors.white : v.renk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    v.ad,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: v.renk.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                v.hukum,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: koyu ? const Color(0xFFFFE082) : v.renk,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              v.aciklama,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(height: 1.45),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              v.ornek,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontFamily: 'MushafNaskh',
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // TAB 2: TECVİD KURALLARI İSİMLERİ VE AÇIKLAMALARI
            ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _tecvidler.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                if (idx == 0) {
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D5C4A), Color(0xFF062E25)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Text(
                      'İpucu: Kur\'an Mushaf ekranında tecvidli mod açıkken herhangi bir renkli harfe dokunduğunuzda da o harfin tecvid kuralı ve açıklaması anında ekranda görünür.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  );
                }
                final t = _tecvidler[idx - 1];
                final renk = TecvidParser.renkKoduRengi(t.renkKodu, koyu);
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: renk.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: renk,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.ad,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: renk.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              t.kategori,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: koyu ? Colors.white : renk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Harfler: ${t.harfler}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: renk,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.aciklama,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.48),
                      ),
                      const SizedBox(height: 8),
                      if (t.sebep.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5C158).withValues(alpha: koyu ? 0.12 : 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.42),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 16,
                                  color: Color(0xFFD4A024),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  t.sebep,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.38,
                                    fontWeight: FontWeight.w600,
                                    color: koyu ? const Color(0xFFF3E7C9) : const Color(0xFF2C2514),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: renk.withValues(alpha: koyu ? 0.14 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              t.ornekArapca,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'MushafNaskh',
                                fontSize: 21,
                                color: koyu ? Colors.white : const Color(0xFF141917),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Okunuşu: ${t.ornekOkunus}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontStyle: FontStyle.italic,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
