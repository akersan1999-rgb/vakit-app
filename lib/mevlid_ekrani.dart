import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'dua_ses_servisi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tema.dart';

class _MevlidBolum {
  final String baslik;
  final String altBaslik;
  final String arapca;
  final String metin;
  final String? sesUrl;
  final String? notBilgi;

  const _MevlidBolum({
    required this.baslik,
    required this.altBaslik,
    this.arapca = '',
    required this.metin,
    this.sesUrl,
    this.notBilgi,
  });
}

/// Mevlid-i Şerîf, Merasim Duaları, Cenaze İş & İşlemleri ve Hocalar Rehberi.
/// - Süleyman Çelebi Mevlid-i Şerîf tüm 5 bahir + gerçek Türkçe sesli okuma (MP3)
/// - Mevlid Duası (sesli), Hatim Duası, Yemek Duası, Nikâh Duası
/// - Adım adım Cenaze İş ve İşlemleri (Resmi süreç, Gusül/Kefen, Cenaze Namazı, Defin & Telkin)
/// - Çocuk Modu aktifken Cenaze sekmesi psikolojik koruma gereği otomatik gizlenir
class MevlidEkrani extends StatefulWidget {
  final int baslangicSekme;
  final bool cocukModu;
  const MevlidEkrani({
    super.key,
    this.baslangicSekme = 0,
    this.cocukModu = false,
  });

  @override
  State<MevlidEkrani> createState() => _MevlidEkraniState();
}

class _MevlidEkraniState extends State<MevlidEkrani> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  String? _calanUrl;
  bool _caliyor = false;
  double _yaziBoyutu = 16.5;

  static const _sesTaban =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler';

  static const List<_MevlidBolum> _mevlidBahirleri = [
    _MevlidBolum(
      baslik: '1. Münâcât Bahri (Başlangıç)',
      altBaslik: 'Süleyman Çelebi • Vesîletü\'n-Necât',
      arapca: 'بِسْمِ اللَّهِ الرَّحْمٰنِ الرَّحِيمِ',
      sesUrl: '$_sesTaban/mevlid_munacat.mp3',
      metin:
          'Allah adın zikredelim evvelâ\nVâcib oldur cümle işte her kula\n\n'
          'Allah adın her kim ol evvel ana\nHer işi âsân eder Allah ana\n\n'
          'Allah adı olsa her işin önü\nHergiz ebter olmaya anın sonu\n\n'
          'Her nefeste Allah adın de müdâm\nAllah adıyla olur her iş tamâm\n\n'
          'Bir kez Allah dese aşk ile lisân\nDökülür cümle günâh misl-i hazân\n\n'
          'İsmi pâkin pâk olur zikreyleyen\nHer murâda erişir Allah diyen\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
      notBilgi:
          'Bahir sonunda birlikte: "Allâhümme salli alâ seyyidinâ Muhammedin ve alâ âli seyyidinâ Muhammed."',
    ),
    _MevlidBolum(
      baslik: '2. Velâdet Bahri',
      altBaslik: 'Peygamber Efendimiz\'in (s.a.v.) Dünyayı Teşrifleri',
      arapca: 'وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِلْعَالَمِينَ',
      sesUrl: '$_sesTaban/mevlid_veladet.mp3',
      metin:
          'Âmine Hâtun Muhammed ânesi\nOl sadeften doğdu ol dür dânesi\n\n'
          'Çünki Abdullah\'tan oldu hâmile\nVakt erişti hafta vü eyyâm ile\n\n'
          'Hem Muhammed gelmesi oldu yakîn\nÇok alâmetler belirdi gelmedin\n\n'
          'Ol rebîülevvel ayın nicesi\nOn ikinci gice isneyn gicesi\n\n'
          'Ol gice kim doğdu ol hayrü\'l-beşer\nAnesi anda neler gördü neler\n\n'
          'Doğdu ol sâatte ol sultân-ı dîn\nNûra gark oldu semâvât ü zemîn\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
      notBilgi:
          '"Doğdu ol sâatte..." beytinde hürmeten kıyama (ayağa) kalkılıp salavat getirilir.',
    ),
    _MevlidBolum(
      baslik: '3. Merhaba Bahri',
      altBaslik: 'Resûlullah\'a (s.a.v.) Tazim ve Selamlama',
      arapca: 'اَلصَّلَاةُ وَالسَّلَامُ عَلَيْكَ يَا رَسُولَ اللَّهِ',
      sesUrl: '$_sesTaban/mevlid_merhaba.mp3',
      metin:
          'Hoş geldin ey âlî sultân merhabâ\nEy kerem kânı güzel hân merhabâ\n\n'
          'Merhabâ ey âlî sultân merhabâ\nMerhabâ ey kân-ı irfân merhabâ\n\n'
          'Merhabâ ey sırr-ı Fürkân merhabâ\nMerhabâ ey derde dermân merhabâ\n\n'
          'Merhabâ ey bülbül-i bâğ-ı cemâl\nMerhabâ ey âşinâ-yı Zülcelâl\n\n'
          'Merhabâ ey rahmeten lil-âlemîn\nMerhabâ sensin şefî-i müznibîn\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
    ),
    _MevlidBolum(
      baslik: '4. Mi\'râc Bahri',
      altBaslik: 'İsrâ ve Mi\'râc Mucizesi',
      arapca: 'سُبْحَانَ الَّذِي أَسْرَىٰ بِعَبْدِهِ لَيْلًا',
      sesUrl: '$_sesTaban/mevlid_mirac.mp3',
      metin:
          'Söyleşürken Cebrâîl ile kelâm\nGeldi Refref önüne verdi selâm\n\n'
          'Aldı ol şâh-ı cihânı ol zamân\nSidre\'den gitti ve götürdü hemân\n\n'
          'Bî-hurûf u lafz u savt ol pâdişâh\nMustafâ\'ya söyledi bî-iştibâh\n\n'
          'Dedi kim: Mahbûbum ey şâh-ı cihân\nÜmmetin için ne dilersen hemân\n\n'
          'Ümmetim dedi Resûl-i Kibriyâ\nBağışladı cümlesin Rabb-i Hudâ\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
    ),
    _MevlidBolum(
      baslik: '5. Münâcât & Duâ Bahri (Kapanış)',
      altBaslik: 'Bağışlanma ve Şefaat Niyazı',
      arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً',
      sesUrl: '$_sesTaban/mevlid_kapanis.mp3',
      metin:
          'Yâ İlâhî ol Muhammed hürmeti\nKim anınla bağışlarsın ümmeti\n\n'
          'İki cihânda azîz eyle bizi\nMahşer içinde yüzü ak et bizi\n\n'
          'Rahmetinle yarlıga cümlemizi\nCennetinle şâd kıl her birimizi\n\n'
          'Hem Süleymân-ı fakîre rahmet et\nYoldaşı îmân mekânın cennet et\n\n'
          'Ümmetinden râzı olsun ol Muîn\nRahmetullâhi aleyhim ecmaîn!',
    ),
    _MevlidBolum(
      baslik: '6. Tevhîd & Salavât Bahri',
      altBaslik: 'Allah\'ın Birliği ve Aşk ile Salavât',
      arapca: 'لَا إِلٰهَ إِلَّا اللّٰهُ مُحَمَّدٌ رَسُولُ اللّٰهِ',
      sesUrl: '$_sesTaban/mevlid_tevhid.mp3',
      metin:
          'Birdir Allah andan artık Tanrı yok\nYaradılmış cümle âlem şeksiz O\'ndan gayrı yok\n\n'
          'Kudretiyle yarattı yerleri ve gökleri\nRahmetiyle donattı inanmış gönülleri\n\n'
          'Cümle mahlûkat O\'nu zikreder her an\nHamd ü senâ yalnız O\'nadır ey cân\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
    ),
    _MevlidBolum(
      baslik: '7. Vefât-ı Nebî & Hatim Kapanışı',
      altBaslik: 'Resûlullah\'a Özlem ve Toplu Bağışlama',
      arapca: 'إِنَّ اللّٰهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ',
      sesUrl: '$_sesTaban/mevlid_vefat_hatim.mp3',
      metin:
          'Ey âlemlere rahmet olarak gönderilen Resûlullah!\nÜmmetin senin sünnetine sarılır, şefaatini umar.\n\n'
          'Bu mübarek mecliste okunan Mevlid-i Şerîf\'i, aşr-ı şerîfleri, salavat ve hatimleri dergâh-ı izzetinde kabul eyle Ya Rabbi!\n\n'
          'Hasıl olan sevabı Peygamber Efendimiz\'in (s.a.v.), âlinin, ashabının, şehitlerimizin ve cümle geçmişlerimizin ruhlarına hediye eyledik, vasıl eyle Ya Rabbi! El-Fâtiha.',
    ),
  ];

  static const List<_MevlidBolum> _dualarVeMerasim = [
    _MevlidBolum(
      baslik: 'Mevlid Duası (Tam Metin)',
      altBaslik: 'Sesli Dinle • Hocalar ve Üyeler İçin',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ وَالصَّلَاةُ وَالسَّلَامُ عَلٰى رَسُولِنَا مُحَمَّدٍ وَعَلٰى اٰلِهٖ وَصَحْبِهٖ اَجْمَعِينَ',
      sesUrl: '$_sesTaban/mevlid_duasi.mp3',
      metin:
          'Ey âlemlerin Rabbi olan Yüce Allah\'ım!\n'
          'Okunan Kur\'an-ı Kerim\'den, Mevlid-i Şerîf\'ten, salavat-ı şerifelerden, tehlil ve zikirlerden hasıl olan sevabı; evvelen bizzat Sevgili Peygamberimiz Hz. Muhammed Mustafa (s.a.v.) Efendimiz\'in aziz, latif ve mübarek ruhuna hediye eyledik, vasıl eyle Ya Rabbi!\n\n'
          'Bütün peygamberlerin, sahabe-i kiramın, şehitlerimizin, gazilerimizin, hocalarımızın ve bu meclisin kurulmasına vesile olan hane sahiplerinin ahirete irtihal etmiş tüm geçmişlerinin ruhlarına bağışladık, kabul eyle Ya Rabbi!\n\n'
          'Ya Rabbi! Hastalarımıza şifa, dertlilerimize deva, borçlularımıza eda nasip eyle. Evlerimize bereket, gönüllerimize huzur, ülkemize ve tüm İslam âlemine birlik ve selamet ihsan eyle.\n\n'
          'Dualarımızı Kâbe-i Muazzama\'da ve Ravza-i Mutahhara\'da yapılan makbul dualara ilhak eyle Ya Rabbi! Sübhâne Rabbike Rabbil-izzeti ammâ yasifûn ve selâmün alel-mürselîn vel-hamdü lillâhi Rabbil-âlemîn. El-Fâtiha!',
    ),
    _MevlidBolum(
      baslik: 'Mevlid Merasimi Akış Sırası (Hocalar İçin)',
      altBaslik: 'Standart Diyanet / Geleneksel Tertip',
      metin:
          '1. Açılış ve Fâtiha-i Şerîfe (Niyet ve hoş geldiniz konuşması)\n'
          '2. Aşr-ı Şerîf Tilaveti (Örn: Ahzâb 40-48 veya Bakara 285-286)\n'
          '3. Münâcât Bahri ("Allah adın zikredelim evvelâ...") + Salavat\n'
          '4. Velâdet Bahri + Kıyamda Salavat-ı Şerîfe\n'
          '5. Kısa İlahi veya Kasîde (İsteğe bağlı)\n'
          '6. Merhaba ve Mi\'râc Bahirleri + Salavat\n'
          '7. Kapanış Kur\'an Tilaveti: İhlâs (3 kez), Felâk, Nâs, Fâtiha ve Bakara 1-5\n'
          '8. Mevlid Duası ve El-Fâtiha',
    ),
    _MevlidBolum(
      baslik: 'Hatim Duası (Kısa & Makbul)',
      altBaslik: 'Sesli Dinle • Hatim Merasimleri İçin',
      sesUrl: '$_sesTaban/dua_hoca_hatim_bereket.mp3',
      arapca:
          'اَللّٰهُمَّ ارْحَمْنَا بِالْقُرْاٰنِ وَاجْعَلْهُ لَنَا اِمَامًا وَنُورًا وَهُدًى وَرَحْمَةً',
      metin:
          'Allah\'ım! Kur\'an-ı Kerim ile bize merhamet eyle. Onu bizim için önder, nur, hidayet ve rahmet kıl. Allah\'ım! Kur\'an\'dan unuttuklarımızı bize hatırlat, bilmediklerimizi öğret; gece ve gündüz vakitlerinde onu okumayı bize nasip eyle ve onu bizim için lehimize şahit kıl Ya Rabbel âlemîn.\n\n'
          'Okunan bu hatm-i şerifin sevabını Peygamber Efendimiz\'in (s.a.v.) ve tüm geçmişlerimizin ruhlarına bağışladık, kabul eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Yemek & İkram Duası',
      altBaslik: 'Sesli Dinle • Mevlid ve Davet Sofraları İçin',
      sesUrl: '$_sesTaban/dua_hoca_yemek_bereket.mp3',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ الَّذٖى اَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مِنَ الْمُسْلِمٖينَ',
      metin:
          'Bizi yediren, içiren ve Müslümanlardan kılan Allah\'a hamd olsun.\n'
          'Ya Rabbi! Bu sofrayı hazırlayan, ikramda bulunan kardeşlerimizin hanelerine bereket, kazançlarına helal bolluk, geçmişlerine rahmet eyle. Nimetin şükrünü eda etmeyi cümlemize nasip eyle. El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Nikâh Duası (Hocalar İçin)',
      altBaslik: 'Sesli Dinle • Dini Nikâh Akdi Sonrası',
      sesUrl: '$_sesTaban/dua_hoca_nikah.mp3',
      arapca:
          'بَارَكَ اللّٰهُ لَكَ وَبَارَكَ عَلَيْكَ وَجَمَعَ بَيْنَكُمَا فٖى خَيْرٍ',
      metin:
          'Allah\'ım! Bu akdi mübarek eyle. Bu iki gencin arasına Hz. Âdem ile Hz. Havvâ, Hz. Peygamber Efendimiz (s.a.v.) ile Hz. Hatice-i Kübrâ, Hz. Ali ile Hz. Fâtıma arasındaki muhabbet, ülfet ve sadakatten ihsan eyle.\n'
          'Kendilerine hayırlı, salih evlatlar, huzurlu bir yuva ve iki cihan saadeti nasip eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Yeni Ev & İşyeri Açılış Duası',
      altBaslik: 'Sesli Dinle • Bereket ve Helâl Kazanç',
      sesUrl: '$_sesTaban/dua_hoca_hatim_bereket.mp3',
      arapca: 'رَبِّ اَنْزِلْنٖى مُنْزَلًا مُبَارَكًا وَاَنْتَ خَيْرُ الْمُنْزِلٖينَ',
      metin:
          'Rabbim! Beni bereketli bir yere indir; Sen konuk edenlerin en hayırlısısın (Mü\'minûn, 29).\n\n'
          'Allah\'ım! Bu haneyi ve işyerini hayırla, helâl rızıkla, huzur ve bereketle doldur. Görünür görünmez her türlü kaza, bela, nazar ve zarardan muhafaza eyle. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Bebek / Ad Koyma & Aile Duası',
      altBaslik: 'Sesli Dinle • Salih Evlat Niyazı',
      sesUrl: '$_sesTaban/dua_hoca_aile_huzuru.mp3',
      arapca: 'رَبَّنَا هَبْ لَنَا مِنْ اَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ اَعْيُنٍ',
      metin:
          'Ey Rabbimiz! Bize eşlerimizden ve nesillerimizden göz aydınlığı olacak hayırlı evlatlar ihsan eyle (Furkân, 74).\n\n'
          'Allah\'ım! Bu yavruyu imanlı, ahlaklı, anne babasına hayırlı, vatana ve ümmete faydalı bir kul eyle; ömrünü sıhhat ve bereketle doldur. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Hasta Ziyareti & Şifa Duası',
      altBaslik: 'Sesli Dinle • Beden ve Ruh Afiyeti',
      sesUrl: '$_sesTaban/dua_hoca_sifa_ve_huzur.mp3',
      arapca: 'اَذْهِبِ الْبَأْسَ رَبَّ النَّاسِ وَاشْفِ اَنْتَ الشَّافٖى',
      metin:
          'Ey insanların Rabbi olan Allah\'ım! Bu sıkıntıyı gider ve şifa ver. Şifa veren ancak Sensin; Senin şifandan başka şifa yoktur. Öyle bir şifa ver ki hiçbir hastalık izi kalmasın. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Kabir & Geçmişlere Rahmet Duası',
      altBaslik: 'Sesli Dinle • Mezarlık ve Taziye Ziyaretleri',
      sesUrl: '$_sesTaban/dua_hoca_cenaze_rahmet.mp3',
      arapca: 'اَللّٰهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَشَاهِدِنَا وَغَائِبِنَا',
      metin:
          'Allah\'ım! Dirilerimizi, ölülerimizi, hazır bulunanlarımızı ve bulunmayanlarımızı bağışla. Ahirete irtihal etmiş anne babalarımıza, yakınlarımıza ve tüm mümin geçmişlerimize rahmet eyle; kabirlerini pür-nur, makamlarını cennet eyle. El-Fâtiha.',
    ),
  ];

  static const List<_MevlidBolum> _cenazeRehberi = [
    _MevlidBolum(
      baslik: '1. Vefat Anı & Resmi İşlemler (Türkiye)',
      altBaslik: 'İlk Saatlerde Yapılacak Adım Adım Süreç',
      arapca: 'إِنَّا لِلّٰهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
      metin:
          '1. Evde vefat gerçekleştiyse: 112 Acil veya bağlı olunan belediyenin **Alo 188 Cenaze Hizmetleri** / **153 Beyaz Masa** hattı aranır. Belediye tabibi gelerek **Ölüm Belgesi (Defin Ruhsatı)** düzenler.\n'
          '2. Hastanede vefat gerçekleştiyse: Ölüm Belgesi hastane başhekimliğince düzenlenir; merhumun T.C. Kimlik Kartı ile birlikte belediye cenaze hizmetlerine teslim edilir.\n'
          '3. Belediye hizmetleri (ücretsiz): Cenaze nakil aracı, gasilhane (yıkama), kefen, tabut, mezar yeri tahsisi ve defin işlemleri belediye mezarlıklar müdürlüğü tarafından ücretsiz koordine edilir.\n'
          '4. Cami ve Salâ: Cenaze namazının kılınacağı cami ve vakit (genellikle öğle veya ikindi) cami imamına bildirilir; salâ okunur.\n'
          '5. Vefat anında dini adab: Merhumun gözleri yumulur, çenesi bezle bağlanır, ayakları kıbleye doğru çevrilir ve üzerine temiz bir örtü örtülür.',
    ),
    _MevlidBolum(
      baslik: '2. Gusül (Yıkama) ve Kefenleme Esasları',
      altBaslik: 'Gasilhane Süreci • Hocalar ve Yakınlar İçin',
      metin:
          '• Erkek cenazeyi erkek gassal/hoca, kadın cenazeyi kadın gassal yıkar (mahremiyet esastır).\n'
          '• Cenazenin avret mahalli örtülü tutularak önce abdest aldırılır, ardından ılık ve temiz suyla (gül suyu/sabun ile) baştan ayağa üç kez yıkanır.\n'
          '• Kefen: Erkekler için 3 parça (kamis, izâr, lifâfe), kadınlar için 5 parça (hımâr/başörtüsü ve göğüs örtüsü ilaveli) temiz beyaz bezden oluşur.\n'
          '• Kefenlendikten sonra tabuta konur ve namaz vaktine kadar serin, temiz bir yerde muhafaza edilir.',
    ),
    _MevlidBolum(
      baslik: '3. Cenaze Namazı Kılınışı & Tekbirleri',
      altBaslik: '4 Tekbirli, Rükû ve Secdesiz Farz-ı Kifâye',
      arapca: 'اَللّٰهُ اَكْبَرُ',
      metin:
          'Niyet: "Niyet ettim Allah rızası için namaza, meyyit için duaya, uydum hazır olan imama (Er kişi / Hatun kişi niyetine)."\n\n'
          '• 1. Tekbir: Eller kulak hizasına kaldırılır, bağlanır ve **"Ve celle senâük"** ilavesiyle **Sübhaneke** okunur.\n'
          '• 2. Tekbir: Eller kaldırılmadan tekbir alınır, **Allâhümme Salli** ve **Allâhümme Bârik** okunur.\n'
          '• 3. Tekbir: Eller kaldırılmadan tekbir alınır, **Cenaze Duası** okunur (bilmeyenler **Rabbenâ âtinâ...** veya dua niyetiyle **Fâtiha** okur).\n'
          '• 4. Tekbir: Tekbir alınır, kısa durulup önce sağa sonra sola **"Esselâmü aleyküm ve rahmetullah"** diyerek selam verilir.\n\n'
          'Namaz sonrası imam cemaatten merhum için **helallik** ve **hüsn-ü şehadet** alır.',
    ),
    _MevlidBolum(
      baslik: '4. Defin, Kabir Duası ve Telkin',
      altBaslik: 'Mezarlık Süreci • İmam / Hoca Rehberi',
      metin:
          '1. Merhum kabre kıbleye dönük sağ yanı üzerine "Bismillâhi ve alâ milleti Resûlillâh" diyerek indirilir.\n'
          '2. Toprak örtüldükten sonra kabir üzerine su serpilir; Bakara 1-5, İhlâs, Felâk, Nâs ve Fâtiha okunup dua edilir.\n'
          '3. Cemaat ayrıldıktan sonra hoca kabir başında durarak telkin verir:\n'
          '   • "Ey Allah\'ın kulu! Dünyadan ahirete giderken üzerinde bulunduğun şehadeti hatırla: Eşhedü en lâ ilâhe illallah ve eşhedü enne Muhammeden abdühû ve Resûlüh."\n'
          '   • "Rabbim Allah, dinim İslam, peygamberim Hz. Muhammed (s.a.v.), kitabım Kur\'an, kıblem Kâbe de."\n'
          '   • "Allah\'ım, onu yalnız bırakma; Sen vârislerin en hayırlısısın."',
    ),
    _MevlidBolum(
      baslik: '5. Taziye Adabı ve Sonrası',
      altBaslik: 'Cenaze Yakınlarına Destek ve Dua',
      metin:
          '• Taziye süresi sünnette 3 gündür; cenaze evine yemek götürmek ve aileyi yormamak sünnettir.\n'
          '• Taziyede: "Allah rahmet eylesin, mekânı cennet olsun, Rabbim sizlere sabır ve metanet versin" denir.\n'
          '• Merhum adına sadaka-i câriye (su hayratı, fidan, ihtiyaç sahiplerine yardım), Kur\'an hatmi ve dua en faydalı ikramdır.',
    ),
  ];

  static const List<_MevlidBolum> _hutbeVeAsir = [
    _MevlidBolum(
      baslik: 'Cuma & Bayram Hutbesi — 1. Hutbe Girişi',
      altBaslik: 'Arapça Hamdele & Salvele Metni',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ نَحْمَدُهُ وَنَسْتَعِينُهُ وَنَسْتَغْفِرُهُ وَنُؤْمِنُ بِهِ وَنَتَوَكَّلُ عَلَيْهِ. وَنَشْهَدُ اَنْ لَا اِلٰهَ اِلَّا اللّٰهُ وَحْدَهُ لَا شَرِيكَ لَهُ وَنَشْهَدُ اَنَّ سَيِّدَنَا مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ. اَمَّا بَعْدُ فَيَا عِبَادَ اللّٰهِ اِتَّقُوا اللّٰهَ وَاَطِيعُوهُ.',
      metin:
          'Okunuşu: Elhamdü lillâhi nahmedühû ve nesteînühû ve nestağfirühû ve nü\'minü bihî ve netevekkelü aleyh. Ve neşhedü en lâ ilâhe illallâhü vahdehû lâ şerîke leh, ve neşhedü enne seyyidenâ Muhammeden abdühû ve Resûlüh. Emmâ ba\'dü feyâ ibâdallâh! İttekullâhe ve etîûh.',
    ),
    _MevlidBolum(
      baslik: 'Cuma Hutbesi — 2. Hutbe & Nahl 90 Kapanışı',
      altBaslik: 'Hutbe Kapanış Duası ve Ayeti',
      arapca:
          'اِنَّ اللّٰهَ يَأْمُرُ بِالْعَدْلِ وَالْاِحْسَانِ وَاِيتَاءِ ذِي الْقُرْبٰى وَيَنْهٰى عَنِ الْفَحْشَاءِ وَالْمُنْكَرِ وَالْبَغْيِ يَعِظُكُمْ لَعَلَّكُمْ تَذَكَّرُونَ',
      metin:
          'Anlamı (Nahl, 90): "Şüphesiz Allah adaleti, iyilik yapmayı ve yakınlara yardım etmeyi emreder; hayasızlığı, fenalık ve azgınlığı da yasaklar. O, düşünüp tutasınız diye size öğüt verir."\n\n'
          'Not: Hoca minberden inerken müezzin kamet getirir ve Cuma namazının 2 rekât farzı kılınır.',
    ),
    _MevlidBolum(
      baslik: 'Mevlidlerde En Çok Okunan Aşr-ı Şerîfler',
      altBaslik: 'Hocalar İçin Hızlı Referans Listesi',
      metin:
          '• Bakara Suresi 285-286 (Âmenerrasûlü) — Yatsı ve akşam mevlidlerinde en çok tercih edilir.\n'
          '• Haşr Suresi 22-24 (Hüvallâhüllezî) — Sabah ve öğle mevlidlerinde okunur.\n'
          '• Ahzâb Suresi 40-48 ve 56. Ayet — Peygamber Efendimiz\'e salavat ve övgü içerir, Mevlid açılışına çok uygundur.\n'
          '• Yâsîn Suresi ve Mülk (Tebâreke) Suresi — Vefat ve sene-i devriye mevlidlerinde okunur.\n'
          '• Fâtiha + Bakara 1-5 (Elif-Lâm-Mîm) — Duadan hemen önce kapanış aşrı olarak okunur.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _caliyor = false;
          _calanUrl = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _bitisSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _sesOynatDuraklat(String url) async {
    if (_caliyor && _calanUrl == url) {
      await _player.pause();
      if (mounted) setState(() => _caliyor = false);
      return;
    }
    try {
      await _player.stop();
      await DuaSesServisi.durdur();
      await _player.stop();
      await _player.play(UrlSource(url));
      if (mounted) {
        setState(() {
          _calanUrl = url;
          _caliyor = true;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ses kaydı oynatılamadı; internet bağlantınızı kontrol edin.'),
          ),
        );
      }
    }
  }

  Widget _bolumListesi(List<_MevlidBolum> liste, ColorScheme cs, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: liste.length,
      itemBuilder: (context, i) {
        final b = liste[i];
        final buCaliyor = _caliyor && _calanUrl == b.sesUrl;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: HuzurKart(
            vurgulu: b.sesUrl != null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.baslik,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.altBaslik,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Metni Kopyala',
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: '${b.baslik}\n\n${b.arapca.isNotEmpty ? '${b.arapca}\n\n' : ''}${b.metin}',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Metin kopyalandı.')),
                        );
                      },
                    ),
                  ],
                ),
                if (b.sesUrl != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _sesOynatDuraklat(b.sesUrl!),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: buCaliyor
                              ? [const Color(0xFF144D3E), const Color(0xFF0A2E25)]
                              : [const Color(0xFF0B2E25), const Color(0xFF071E18)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE5C158).withValues(alpha: buCaliyor ? 0.85 : 0.45),
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFFF6D97A), Color(0xFFD4A024)],
                              ),
                            ),
                            child: Icon(
                              buCaliyor ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: const Color(0xFF062820),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              buCaliyor ? 'Hoca Tilaveti Çalıyor • Duraklat' : 'Hoca Sesinden Dinle',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Icon(
                            buCaliyor ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                            color: const Color(0xFFF6D97A),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (b.arapca.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0B241E)
                          : const Color(0xFFF3EFE4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      b.arapca,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'MushafNaskh',
                        fontSize: _yaziBoyutu + 6,
                        height: 1.9,
                        color: isDark
                            ? const Color(0xFFF6E6B4)
                            : const Color(0xFF0B3D2E),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  b.metin,
                  style: TextStyle(
                    fontSize: _yaziBoyutu,
                    height: 1.6,
                  ),
                ),
                if (b.notBilgi != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 16, color: cs.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            b.notBilgi!,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sekmeSayisi = widget.cocukModu ? 3 : 4;
    final baslangic = widget.baslangicSekme.clamp(0, sekmeSayisi - 1);

    return DefaultTabController(
      length: sekmeSayisi,
      initialIndex: baslangic,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            children: [
              const Text(
                'Mevlid & Hocalar Rehberi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17.5),
              ),
              Text(
                widget.cocukModu
                    ? 'Sesli Mevlid-i Şerîf & Güzel Dualar'
                    : 'Sesli Mevlid • Dualar • Cenaze • Hutbe',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
              ),
            ],
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Yazıyı Küçült',
              onPressed: () =>
                  setState(() => _yaziBoyutu = (_yaziBoyutu - 1.5).clamp(14.0, 26.0)),
              icon: const Icon(Icons.text_decrease_rounded),
            ),
            IconButton(
              tooltip: 'Yazıyı Büyüt',
              onPressed: () =>
                  setState(() => _yaziBoyutu = (_yaziBoyutu + 1.5).clamp(14.0, 26.0)),
              icon: const Icon(Icons.text_increase_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: widget.cocukModu
                ? const [
                    Tab(icon: Icon(Icons.auto_stories_rounded, size: 18), text: 'Mevlid'),
                    Tab(icon: Icon(Icons.volunteer_activism_rounded, size: 18), text: 'Dualar'),
                    Tab(icon: Icon(Icons.mosque_rounded, size: 18), text: 'Hutbe & Aşr'),
                  ]
                : const [
                    Tab(icon: Icon(Icons.auto_stories_rounded, size: 18), text: 'Mevlid'),
                    Tab(icon: Icon(Icons.volunteer_activism_rounded, size: 18), text: 'Dualar'),
                    Tab(icon: Icon(Icons.article_rounded, size: 18), text: 'Cenaze'),
                    Tab(icon: Icon(Icons.mosque_rounded, size: 18), text: 'Hutbe & Aşr'),
                  ],
          ),
        ),
        body: TabBarView(
          children: widget.cocukModu
              ? [
                  _bolumListesi(_mevlidBahirleri, cs, isDark),
                  _bolumListesi(_dualarVeMerasim, cs, isDark),
                  _bolumListesi(_hutbeVeAsir, cs, isDark),
                ]
              : [
                  _bolumListesi(_mevlidBahirleri, cs, isDark),
                  _bolumListesi(_dualarVeMerasim, cs, isDark),
                  _bolumListesi(_cenazeRehberi, cs, isDark),
                  _bolumListesi(_hutbeVeAsir, cs, isDark),
                ],
        ),
      ),
    );
  }
}
