import 'package:flutter/material.dart';
import 'tecvid_parser.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tema.dart';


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


class _ElifBaHarf {
  final String harf;
  final String ad;
  final String sesDosya;
  final String mahrec;
  final String basta;
  final String ortada;
  final String sonda;

  const _ElifBaHarf({
    required this.harf,
    required this.ad,
    required this.sesDosya,
    required this.mahrec,
    required this.basta,
    required this.ortada,
    required this.sonda,
  });

  String get sesUrl =>
      'https://cdn.jsdelivr.net/gh/adnan/Arabic-Alphabet@master/sounds/$sesDosya';
}

class _ElifBaSoru {
  final String soru;
  final String arapca;
  final String sesUrl;
  final List<String> secenekler;
  final int dogruIndex;

  const _ElifBaSoru({
    required this.soru,
    required this.arapca,
    required this.sesUrl,
    required this.secenekler,
    required this.dogruIndex,
  });
}

/// Adım adım Elif Bâ öğrenme modülü (%100 gerçek insan & hâfız sesli, sıfır robotik TTS):
/// 1) Harfler (29 harf, gerçek insan sesi MP3 ve öğrenildi işareti)
/// 2) Harekeler (Üstün, Esre, Ötre, Cezim, Şedde, Tenvin)
/// 3) Birleştirme (Başta-Ortada-Sonda yazılışlar ve hece birleştirme)
/// 4) Okuma Alıştırmaları (Mishary Alafasy) & Etkileşimli Küçük Test + İlerleme Takibi
class ElifBaEkrani extends StatefulWidget {
  const ElifBaEkrani({super.key});

  @override
  State<ElifBaEkrani> createState() => _ElifBaEkraniState();
}

class _ElifBaEkraniState extends State<ElifBaEkrani> with SingleTickerProviderStateMixin {
  static const String _harfPrefKey = 'elifba_ogrenilen_harfler_v1';
  static const String _dersPrefKey = 'elifba_tamamlanan_dersler_v1';
  static const String _quizPrefKey = 'elifba_quiz_en_iyi_v1';
  static const String _harfCdn = 'https://cdn.jsdelivr.net/gh/adnan/Arabic-Alphabet@master/sounds';
  static const String _hafizCdn = 'https://cdn.islamic.network/quran/audio/128/ar.alafasy';

  final AudioPlayer _player = AudioPlayer();
  late final TabController _tabCtrl;
  Set<String> _ogrenilenHarfler = {};
  Set<String> _tamamlananDersler = {};
  int _enIyiSkor = 0;

  // Test durumu
  int _soruIndex = 0;
  int _dogruSayisi = 0;
  int? _secilenCevap;
  bool _testBitti = false;

  static const List<_ElifBaHarf> _harfler = [
    _ElifBaHarf(harf: 'ا', ad: 'Elif', sesDosya: '1_alif.mp3', mahrec: 'Boğazın boşluğundan ince çıkar', basta: 'ا', ortada: 'ـا', sonda: 'ـا'),
    _ElifBaHarf(harf: 'ب', ad: 'Be', sesDosya: '2_baa.mp3', mahrec: 'İki dudağın kapanmasıyla çıkar', basta: 'بـ', ortada: 'ـبـ', sonda: 'ـب'),
    _ElifBaHarf(harf: 'ت', ad: 'Te', sesDosya: '3_taa.mp3', mahrec: 'Dil ucu üst ön diş köküne değer', basta: 'تـ', ortada: 'ـتـ', sonda: 'ـت'),
    _ElifBaHarf(harf: 'ث', ad: 'Se (Peltek)', sesDosya: '4_thaa.mp3', mahrec: 'Dil ucu üst ön dişlerin ucuna dokunur', basta: 'ثـ', ortada: 'ـثـ', sonda: 'ـث'),
    _ElifBaHarf(harf: 'ج', ad: 'Cîm', sesDosya: '5_jeem.mp3', mahrec: 'Dil ortası üst damağa değer', basta: 'جـ', ortada: 'ـجـ', sonda: 'ـج'),
    _ElifBaHarf(harf: 'ح', ad: 'Hâ (Boğaz)', sesDosya: '6_haa.mp3', mahrec: 'Boğazın ortasından pürüzsüz çıkar', basta: 'حـ', ortada: 'ـحـ', sonda: 'ـح'),
    _ElifBaHarf(harf: 'خ', ad: 'Hı (Kalın)', sesDosya: '7_khaa.mp3', mahrec: 'Boğazın üstünden hafif hırıltılı çıkar', basta: 'خـ', ortada: 'ـخـ', sonda: 'ـخ'),
    _ElifBaHarf(harf: 'د', ad: 'Dâl', sesDosya: '8_daal.mp3', mahrec: 'Dil ucu üst diş etine dokunur', basta: 'د', ortada: 'ـد', sonda: 'ـد'),
    _ElifBaHarf(harf: 'ذ', ad: 'Zel (Peltek)', sesDosya: '9_zaal.mp3', mahrec: 'Dil ucu üst dişlerin ucundan çıkar', basta: 'ذ', ortada: 'ـذ', sonda: 'ـذ'),
    _ElifBaHarf(harf: 'ر', ad: 'Râ', sesDosya: '10_raa.mp3', mahrec: 'Dil ucu üst damağa yakın titreşir', basta: 'ر', ortada: 'ـر', sonda: 'ـر'),
    _ElifBaHarf(harf: 'ز', ad: 'Ze (Keskin)', sesDosya: '11_zaa.mp3', mahrec: 'Dil ucu alt ön dişlerin içinden çıkar', basta: 'ز', ortada: 'ـز', sonda: 'ـز'),
    _ElifBaHarf(harf: 'س', ad: 'Sîn', sesDosya: '12_seen.mp3', mahrec: 'İnce ve keskin s sesi', basta: 'سـ', ortada: 'ـسـ', sonda: 'ـس'),
    _ElifBaHarf(harf: 'ش', ad: 'Şîn', sesDosya: '13_sheen.mp3', mahrec: 'Dil ortasından yayılan ş sesi', basta: 'شـ', ortada: 'ـشـ', sonda: 'ـش'),
    _ElifBaHarf(harf: 'ص', ad: 'Sâd (Kalın)', sesDosya: '14_saad.mp3', mahrec: 'Kalın ve dolgun s sesi', basta: 'صـ', ortada: 'ـصـ', sonda: 'ـص'),
    _ElifBaHarf(harf: 'ض', ad: 'Dâd (Kalın)', sesDosya: '15_daad.mp3', mahrec: 'Dil kenarı üst azı dişlere yaslanır', basta: 'ضـ', ortada: 'ـضـ', sonda: 'ـض'),
    _ElifBaHarf(harf: 'ط', ad: 'Tı (Kalın)', sesDosya: '16_taah.mp3', mahrec: 'Kalın t sesi, dil kökü yükselir', basta: 'طـ', ortada: 'ـطـ', sonda: 'ـط'),
    _ElifBaHarf(harf: 'ظ', ad: 'Zı (Kalın Peltek)', sesDosya: '17_zhaa.mp3', mahrec: 'Kalın ve peltek z sesi', basta: 'ظـ', ortada: 'ـظـ', sonda: 'ـظ'),
    _ElifBaHarf(harf: 'ع', ad: 'Ayn', sesDosya: '18_ain.mp3', mahrec: 'Boğazın ortasından sıkıştırılarak çıkar', basta: 'عـ', ortada: 'ـعـ', sonda: 'ـع'),
    _ElifBaHarf(harf: 'غ', ad: 'Gayn', sesDosya: '19_ghain.mp3', mahrec: 'Boğazın üstünden yumuşak g/ğ sesi', basta: 'غـ', ortada: 'ـغـ', sonda: 'ـغ'),
    _ElifBaHarf(harf: 'ف', ad: 'Fe', sesDosya: '20_faa.mp3', mahrec: 'Üst dişler alt dudağın içine değer', basta: 'فـ', ortada: 'ـفـ', sonda: 'ـف'),
    _ElifBaHarf(harf: 'ق', ad: 'Kâf (Kalın)', sesDosya: '21_qaaf.mp3', mahrec: 'Dil kökü küçük dile doğru kalın çıkar', basta: 'قـ', ortada: 'ـقـ', sonda: 'ـق'),
    _ElifBaHarf(harf: 'ك', ad: 'Kef (İnce)', sesDosya: '22_kaaf.mp3', mahrec: 'İnce k sesi, dil ortasından', basta: 'كـ', ortada: 'ـكـ', sonda: 'ـك'),
    _ElifBaHarf(harf: 'ل', ad: 'Lâm', sesDosya: '23_laam.mp3', mahrec: 'Dil ucu ön üst diş etine değer', basta: 'لـ', ortada: 'ـلـ', sonda: 'ـل'),
    _ElifBaHarf(harf: 'م', ad: 'Mîm', sesDosya: '24_meem.mp3', mahrec: 'İki dudak kapanarak genizden', basta: 'مـ', ortada: 'ـمـ', sonda: 'ـم'),
    _ElifBaHarf(harf: 'ن', ad: 'Nûn', sesDosya: '25_noon.mp3', mahrec: 'Dil ucu üst diş etinden genizli', basta: 'نـ', ortada: 'ـنـ', sonda: 'ـن'),
    _ElifBaHarf(harf: 'و', ad: 'Vâv', sesDosya: '27_waw.mp3', mahrec: 'Dudaklar ileri uzatılarak yuvarlanır', basta: 'و', ortada: 'ـو', sonda: 'ـو'),
    _ElifBaHarf(harf: 'ه', ad: 'He', sesDosya: '26_haah.mp3', mahrec: 'Boğazın en dibinden ince nefesle', basta: 'هـ', ortada: 'ـهـ', sonda: 'ـه'),
    _ElifBaHarf(harf: 'لا', ad: 'Lâmelif', sesDosya: '29_laaa.mp3', mahrec: 'Lâm ve Elif harflerinin birleşimi', basta: 'لا', ortada: 'ـلا', sonda: 'ـلا'),
    _ElifBaHarf(harf: 'ي', ad: 'Ye', sesDosya: '30_yaa.mp3', mahrec: 'Dil ortasından ince y sesi', basta: 'يـ', ortada: 'ـيـ', sonda: 'ـي'),
  ];

  static const List<Map<String, dynamic>> _harekeDersleri = [
    {
      'id': 'hareke_ustun',
      'baslik': 'Üstün (Fetha)',
      'aciklama': 'Harfin üzerine konur. İnce harfleri "e", kalın harfleri "a" sesiyle okutur.',
      'ornekler': [
        {'ar': 'بَ', 'ok': 'Be', 'url': '$_harfCdn/2_baa.mp3'},
        {'ar': 'تَ', 'ok': 'Te', 'url': '$_harfCdn/3_taa.mp3'},
        {'ar': 'قَ', 'ok': 'Ka', 'url': '$_harfCdn/21_qaaf.mp3'},
        {'ar': 'كَتَبَ', 'ok': 'Ke-te-be', 'url': '$_harfCdn/22_kaaf.mp3'},
      ],
    },
    {
      'id': 'hareke_esre',
      'baslik': 'Esre (Kesre)',
      'aciklama': 'Harfin altına konur. İnce harfleri "i", kalın harfleri "ı/i" arası okutur.',
      'ornekler': [
        {'ar': 'بِ', 'ok': 'Bi', 'url': '$_harfCdn/2_baa.mp3'},
        {'ar': 'تِ', 'ok': 'Ti', 'url': '$_harfCdn/3_taa.mp3'},
        {'ar': 'قِ', 'ok': 'Kı', 'url': '$_harfCdn/21_qaaf.mp3'},
        {'ar': 'عَلِمَ', 'ok': 'A-li-me', 'url': '$_harfCdn/18_ain.mp3'},
      ],
    },
    {
      'id': 'hareke_otre',
      'baslik': 'Ötre (Damme)',
      'aciklama': 'Harfin üzerine konur. İnce harfleri "ü/u", kalın harfleri "u" sesiyle okutur.',
      'ornekler': [
        {'ar': 'بُ', 'ok': 'Bü', 'url': '$_harfCdn/2_baa.mp3'},
        {'ar': 'نُ', 'ok': 'Nü', 'url': '$_harfCdn/25_noon.mp3'},
        {'ar': 'قُ', 'ok': 'Ku', 'url': '$_harfCdn/21_qaaf.mp3'},
        {'ar': 'كُتِبَ', 'ok': 'Kü-ti-be', 'url': '$_harfCdn/22_kaaf.mp3'},
      ],
    },
    {
      'id': 'hareke_cezim',
      'baslik': 'Cezim (Sükûn)',
      'aciklama': 'Üzerinde bulunduğu harfi harekesiz bırakır ve önceki harfe bağlar.',
      'ornekler': [
        {'ar': 'اَبْ', 'ok': 'Eb', 'url': '$_harfCdn/1_alif.mp3'},
        {'ar': 'مِنْ', 'ok': 'Min', 'url': '$_harfCdn/24_meem.mp3'},
        {'ar': 'قُلْ', 'ok': 'Kul', 'url': '$_hafizCdn/6222.mp3'},
        {'ar': 'اَلْحَمْدُ', 'ok': 'El-ham-dü', 'url': '$_hafizCdn/2.mp3'},
      ],
    },
    {
      'id': 'hareke_sedde',
      'baslik': 'Şedde',
      'aciklama': 'Harfi iki defa (önce cezimli, sonra harekeli) vurgulu okutur.',
      'ornekler': [
        {'ar': 'رَبِّ', 'ok': 'Rab-bi', 'url': '$_hafizCdn/2.mp3'},
        {'ar': 'اِنَّ', 'ok': 'İn-ne', 'url': '$_hafizCdn/6205.mp3'},
        {'ar': 'تَبَّتْ', 'ok': 'Teb-bet', 'url': '$_hafizCdn/6217.mp3'},
        {'ar': 'اِيَّاكَ', 'ok': 'İy-yâ-ke', 'url': '$_hafizCdn/5.mp3'},
      ],
    },
    {
      'id': 'hareke_tenvin',
      'baslik': 'Tenvin (İki Üstün / Esre / Ötre)',
      'aciklama': 'Kelime sonuna gizli "n" sesi (en/an, in, ün/un) ekler.',
      'ornekler': [
        {'ar': 'اَحَدٌ', 'ok': 'E-ha-dün', 'url': '$_hafizCdn/6222.mp3'},
        {'ar': 'كُفُوًا', 'ok': 'Kü-fü-ven', 'url': '$_hafizCdn/6225.mp3'},
        {'ar': 'غَاسِقٍ', 'ok': 'Gâ-si-kın', 'url': '$_hafizCdn/6228.mp3'},
        {'ar': 'حَاسِدٍ', 'ok': 'Hâ-si-din', 'url': '$_hafizCdn/6230.mp3'},
      ],
    },
  ];

  static const List<Map<String, String>> _birlestirmeOrnekleri = [
    {'id': 'bir_1', 'parcalar': 'كَ + تَ + بَ', 'kelime': 'كَتَبَ', 'okunus': 'Ke-te-be', 'url': '$_harfCdn/22_kaaf.mp3'},
    {'id': 'bir_2', 'parcalar': 'حَ + مِ + دَ', 'kelime': 'حَمِدَ', 'okunus': 'Ha-mi-de', 'url': '$_harfCdn/6_haa.mp3'},
    {'id': 'bir_3', 'parcalar': 'قَ + رَ + اَ', 'kelime': 'قَرَاَ', 'okunus': 'Ka-ra-e', 'url': '$_harfCdn/21_qaaf.mp3'},
    {'id': 'bir_4', 'parcalar': 'سَ + مِ + عَ', 'kelime': 'سَمِعَ', 'okunus': 'Se-mi-a', 'url': '$_harfCdn/12_seen.mp3'},
    {'id': 'bir_5', 'parcalar': 'نَ + صَ + رَ', 'kelime': 'نَصَرَ', 'okunus': 'Ne-sa-ra', 'url': '$_harfCdn/25_noon.mp3'},
    {'id': 'bir_6', 'parcalar': 'شَ + كَ + رَ', 'kelime': 'شَكَرَ', 'okunus': 'Şe-ke-ra', 'url': '$_harfCdn/13_sheen.mp3'},
    {'id': 'bir_7', 'parcalar': 'ذَ + كَ + رَ', 'kelime': 'ذَكَرَ', 'okunus': 'Ze-ke-ra', 'url': '$_harfCdn/9_zaal.mp3'},
    {'id': 'bir_8', 'parcalar': 'عَ + لِ + مَ', 'kelime': 'عَلِمَ', 'okunus': 'A-li-me', 'url': '$_harfCdn/18_ain.mp3'},
  ];

  static const List<Map<String, String>> _okumaPratikleri = [
    {'ar': 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ', 'ok': 'Bismillâhirrahmânirrahîm', 'aciklama': 'Besmele (Hâfız Alafasy)', 'url': '$_hafizCdn/1.mp3'},
    {'ar': 'اَلْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ', 'ok': 'Elhamdü lillâhi rabbil-âlemîn', 'aciklama': 'Fâtiha 1. Ayet (Hâfız Alafasy)', 'url': '$_hafizCdn/2.mp3'},
    {'ar': 'قُلْ هُوَ اللّٰهُ اَحَدٌ', 'ok': 'Kul hüvallâhü ehad', 'aciklama': 'İhlâs 1. Ayet (Hâfız Alafasy)', 'url': '$_hafizCdn/6222.mp3'},
    {'ar': 'اَللّٰهُ الصَّمَدُ', 'ok': 'Allâhüs-samed', 'aciklama': 'İhlâs 2. Ayet (Hâfız Alafasy)', 'url': '$_hafizCdn/6223.mp3'},
    {'ar': 'اِنَّا اَعْطَيْنَاكَ الْكَوْثَرَ', 'ok': 'İnnâ a’taynâkel-kevser', 'aciklama': 'Kevser 1. Ayet (Hâfız Alafasy)', 'url': '$_hafizCdn/6205.mp3'},
  ];

  static const List<_ElifBaSoru> _sorular = [
    _ElifBaSoru(soru: 'Bu harfin adı nedir?', arapca: 'ج', sesUrl: '$_harfCdn/5_jeem.mp3', secenekler: ['Hâ', 'Cîm', 'Hı', 'Dâl'], dogruIndex: 1),
    _ElifBaSoru(soru: 'Bu harfin adı nedir?', arapca: 'ش', sesUrl: '$_harfCdn/13_sheen.mp3', secenekler: ['Sîn', 'Sâd', 'Şîn', 'Dâd'], dogruIndex: 2),
    _ElifBaSoru(soru: 'Bu harfin adı nedir?', arapca: 'ع', sesUrl: '$_harfCdn/18_ain.mp3', secenekler: ['Ayn', 'Gayn', 'Fe', 'Kâf'], dogruIndex: 0),
    _ElifBaSoru(soru: 'Üstün harekeli bu harf nasıl okunur?', arapca: 'بَ', sesUrl: '$_harfCdn/2_baa.mp3', secenekler: ['Bi', 'Bü', 'Be', 'Eb'], dogruIndex: 2),
    _ElifBaSoru(soru: 'Esre harekeli bu harf nasıl okunur?', arapca: 'تِ', sesUrl: '$_harfCdn/3_taa.mp3', secenekler: ['Te', 'Ti', 'Tü', 'Et'], dogruIndex: 1),
    _ElifBaSoru(soru: 'Ötre harekeli bu harf nasıl okunur?', arapca: 'نُ', sesUrl: '$_harfCdn/25_noon.mp3', secenekler: ['Ne', 'Ni', 'Nü', 'En'], dogruIndex: 2),
    _ElifBaSoru(soru: 'Cezimli bu hece nasıl okunur?', arapca: 'قُلْ', sesUrl: '$_hafizCdn/6222.mp3', secenekler: ['Ka-le', 'Kul', 'Kı-le', 'Kü-lü'], dogruIndex: 1),
    _ElifBaSoru(soru: 'Şeddeli bu kelime nasıl okunur?', arapca: 'رَبِّ', sesUrl: '$_hafizCdn/2.mp3', secenekler: ['Ra-bi', 'Rab-bi', 'Ra-be', 'Rüb-bi'], dogruIndex: 1),
    _ElifBaSoru(soru: 'Birleştirilmiş bu kelime nasıl okunur?', arapca: 'كَتَبَ', sesUrl: '$_harfCdn/22_kaaf.mp3', secenekler: ['Ke-te-be', 'Kü-ti-be', 'Ka-ra-e', 'Ha-mi-de'], dogruIndex: 0),
    _ElifBaSoru(soru: 'Tenvinli bu kelime nasıl okunur?', arapca: 'اَحَدٌ', sesUrl: '$_hafizCdn/6222.mp3', secenekler: ['E-ha-de', 'E-ha-din', 'E-ha-dün', 'E-ha-den'], dogruIndex: 2),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _ilerlemeYukle();
  }

  @override
  void dispose() {
    _player.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _ilerlemeYukle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _ogrenilenHarfler = (prefs.getStringList(_harfPrefKey) ?? []).toSet();
      _tamamlananDersler = (prefs.getStringList(_dersPrefKey) ?? []).toSet();
      _enIyiSkor = prefs.getInt(_quizPrefKey) ?? 0;
    });
  }

  double get _genelIlerleme {
    final toplam = _harfler.length + _harekeDersleri.length + _birlestirmeOrnekleri.length;
    final biten = _ogrenilenHarfler.length + _tamamlananDersler.length;
    if (toplam == 0) return 0;
    return (biten / toplam).clamp(0.0, 1.0);
  }

  Future<void> _harfOgrenildiToggle(String harf) async {
    setState(() {
      if (_ogrenilenHarfler.contains(harf)) {
        _ogrenilenHarfler.remove(harf);
      } else {
        _ogrenilenHarfler.add(harf);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_harfPrefKey, _ogrenilenHarfler.toList());
  }

  Future<void> _dersTamamlaToggle(String id) async {
    setState(() {
      if (_tamamlananDersler.contains(id)) {
        _tamamlananDersler.remove(id);
      } else {
        _tamamlananDersler.add(id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dersPrefKey, _tamamlananDersler.toList());
  }

  Future<void> _sesCal(String url) async {
    if (url.isEmpty) return;
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (_) {}
  }

  Future<void> _cevapSec(int idx) async {
    if (_secilenCevap != null) return;
    final soru = _sorular[_soruIndex];
    final dogru = idx == soru.dogruIndex;
    setState(() {
      _secilenCevap = idx;
      if (dogru) _dogruSayisi++;
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (_soruIndex + 1 < _sorular.length) {
      setState(() {
        _soruIndex++;
        _secilenCevap = null;
      });
    } else {
      final yeniEnIyi = _dogruSayisi > _enIyiSkor ? _dogruSayisi : _enIyiSkor;
      setState(() {
        _testBitti = true;
        _enIyiSkor = yeniEnIyi;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_quizPrefKey, yeniEnIyi);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final yuzde = (_genelIlerleme * 100).round();
    final dil = DilServisi.kod;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          DilServisi.t('menu_elifba'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabs: [
            Tab(text: dil == 'en' ? '1. Letters' : (dil == 'ar' ? '١. الحروف' : '1. Harfler')),
            Tab(text: dil == 'en' ? '2. Vowels' : (dil == 'ar' ? '٢. الحركات' : '2. Harekeler')),
            Tab(text: dil == 'en' ? '3. Joining' : (dil == 'ar' ? '٣. الوصل' : '3. Birleştirme')),
            Tab(text: dil == 'en' ? '4. Read & Quiz' : (dil == 'ar' ? '٤. القراءة والاختبار' : '4. Okuma & Test')),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: HuzurKart(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.school_rounded, size: 18, color: cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dil == 'en'
                              ? 'Elif Ba Progress: %$yuzde (Best Quiz: $_enIyiSkor/10)'
                              : (dil == 'ar'
                                  ? 'تقدم ألف باء: %$yuzde (أفضل اختبار: $_enIyiSkor/10)'
                                  : 'Elif Bâ İlerlemen: %$yuzde • En İyi Test: $_enIyiSkor/10'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: _genelIlerleme,
                      minHeight: 7,
                      backgroundColor: cs.primary.withValues(alpha: 0.14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _harflerSekmesi(cs),
                _harekelerSekmesi(cs),
                _birlestirmeSekmesi(cs),
                _okumaVeTestSekmesi(cs),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _harflerSekmesi(ColorScheme cs) {
    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.86,
      ),
      itemCount: _harfler.length,
      itemBuilder: (context, i) {
        final h = _harfler[i];
        final ogrenildi = _ogrenilenHarfler.contains(h.harf);
        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            _sesCal(h.sesUrl);
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (_) => Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      h.harf,
                      style: TextStyle(
                        fontFamily: 'MushafNaskh',
                        fontSize: 64,
                        color: cs.primary,
                      ),
                    ),
                    Text(h.ad, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(h.mahrec, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _formKutu('Başta', h.basta, cs),
                        _formKutu('Ortada', h.ortada, cs),
                        _formKutu('Sonda', h.sonda, cs),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _sesCal(h.sesUrl),
                            icon: const Icon(Icons.volume_up_rounded),
                            label: const Text('Dinle'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              _harfOgrenildiToggle(h.harf);
                              Navigator.pop(context);
                            },
                            icon: Icon(ogrenildi ? Icons.check_circle_rounded : Icons.check_rounded),
                            label: Text(ogrenildi ? 'Öğrenildi' : 'Öğrendim'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: ogrenildi ? cs.primary.withValues(alpha: 0.12) : cs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ogrenildi ? cs.primary : cs.outlineVariant.withValues(alpha: 0.45),
                width: ogrenildi ? 1.6 : 1,
              ),
            ),
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Icon(
                    ogrenildi ? Icons.check_circle_rounded : Icons.volume_up_rounded,
                    size: 16,
                    color: ogrenildi ? cs.primary : cs.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  h.harf,
                  style: TextStyle(
                    fontFamily: 'MushafNaskh',
                    fontSize: 34,
                    color: cs.onSurface,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  h.ad,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _formKutu(String etiket, String metin, ColorScheme cs) {
    return Container(
      width: 82,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(etiket, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(metin, style: const TextStyle(fontFamily: 'MushafNaskh', fontSize: 28)),
        ],
      ),
    );
  }

  Widget _harekelerSekmesi(ColorScheme cs) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _harekeDersleri.length,
      itemBuilder: (context, i) {
        final d = _harekeDersleri[i];
        final id = d['id'] as String;
        final bitti = _tamamlananDersler.contains(id);
        final ornekler = (d['ornekler'] as List).cast<Map<String, String>>();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: HuzurKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        d['baslik'] as String,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _dersTamamlaToggle(id),
                      icon: Icon(
                        bitti ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: bitti ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Text(
                  d['aciklama'] as String,
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.4),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ornekler.map((o) {
                    return ActionChip(
                      onPressed: () => _sesCal(o['url'] ?? ''),
                      avatar: const Icon(Icons.volume_up_rounded, size: 16),
                      label: Text(
                        '${o['ar']}  (${o['ok']})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _birlestirmeSekmesi(ColorScheme cs) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _birlestirmeOrnekleri.length,
      itemBuilder: (context, i) {
        final o = _birlestirmeOrnekleri[i];
        final id = o['id']!;
        final bitti = _tamamlananDersler.contains(id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: HuzurKart(
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _sesCal(o['url'] ?? ''),
                  icon: Icon(Icons.play_circle_fill_rounded, color: cs.primary, size: 32),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o['parcalar']!,
                        style: TextStyle(fontFamily: 'MushafNaskh', fontSize: 20, color: cs.onSurfaceVariant),
                      ),
                      Text(
                        o['okunus']!,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Text(
                  o['kelime']!,
                  style: TextStyle(fontFamily: 'MushafNaskh', fontSize: 30, color: cs.primary),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => _dersTamamlaToggle(id),
                  icon: Icon(
                    bitti ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: bitti ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _okumaVeTestSekmesi(ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('Kısa Okuma Alıştırmaları (Gerçek Hâfız Sesli)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        ..._okumaPratikleri.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HuzurKart(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Text(
                              p['ar']!,
                              style: const TextStyle(fontFamily: 'MushafNaskh', fontSize: 24, height: 1.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(p['ok']!, style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary, fontSize: 13)),
                          Text(p['aciklama']!, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _sesCal(p['url'] ?? ''),
                      icon: Icon(Icons.volume_up_rounded, color: cs.primary),
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 16),
        const Text('Elif Bâ Küçük Test (10 Soru)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        HuzurKart(
          vurgulu: true,
          child: _testBitti
              ? Column(
                  children: [
                    Icon(Icons.emoji_events_rounded, size: 46, color: HuzurTema.altin),
                    const SizedBox(height: 8),
                    Text(
                      'Test Tamamlandı: $_dogruSayisi / ${_sorular.length}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text('En yüksek skorun: $_enIyiSkor / ${_sorular.length}'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => setState(() {
                        _soruIndex = 0;
                        _dogruSayisi = 0;
                        _secilenCevap = null;
                        _testBitti = false;
                      }),
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Testi Tekrar Çöz'),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Soru ${_soruIndex + 1} / ${_sorular.length}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('Doğru: $_dogruSayisi', style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(_sorular[_soruIndex].soru, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () => _sesCal(_sorular[_soruIndex].sesUrl),
                      child: Text(
                        _sorular[_soruIndex].arapca,
                        style: TextStyle(fontFamily: 'MushafNaskh', fontSize: 48, color: cs.primary),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_sorular[_soruIndex].secenekler.length, (idx) {
                      final sec = _sorular[_soruIndex].secenekler[idx];
                      final secildi = _secilenCevap == idx;
                      final dogruMu = idx == _sorular[_soruIndex].dogruIndex;
                      Color? bg;
                      if (_secilenCevap != null) {
                        if (dogruMu) {
                          bg = Colors.green.withValues(alpha: 0.22);
                        } else if (secildi) {
                          bg = Colors.red.withValues(alpha: 0.22);
                        }
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: bg,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () => _cevapSec(idx),
                            child: Text(sec, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        Text(
          'Ses Kaynağı: Gerçek insan sesli Arapça harf kayıtları ve Hâfız Mishary Alafasy tilaveti (sıfır yapay TTS). Yayına almadan önce ehil bir Kur’an öğreticisi tarafından kontrol edilmesi tavsiye edilir.',
          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant, height: 1.4),
        ),
      ],
    );
  }
}
