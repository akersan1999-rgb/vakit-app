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
  final String? ilahiBaslik;
  final String? ilahiMetin;
  final String metin;
  final String? sesUrl;
  final String? yedekSesUrl;
  final String? icraci;
  final String? notBilgi;

  const _MevlidBolum({
    required this.baslik,
    required this.altBaslik,
    this.arapca = '',
    this.ilahiBaslik,
    this.ilahiMetin,
    required this.metin,
    this.sesUrl,
    this.yedekSesUrl,
    this.icraci,
    this.notBilgi,
  });
}

/// Mevlid-i Şerîf, Merasim Duaları, Cenaze İş & İşlemleri ve Hocalar Rehberi.
/// - Süleyman Çelebi Vesîletü'n-Necât: Tevhîd, Mevlid Ara Duası, Velâdet, Merhaba, Mi'râc, Münâcât, Hatim Duası
/// - Her bahir başında makamına uygun ilahi sözleri (Sabâ, Hicaz, Rast, Hüseynî, Segâh)
/// - Geleneksel Mevlid Merasimi Akışı ve Dualar
/// - Cenaze Namazı Niyeti, Kabirde Kur'an Okuma Sırası, Defin & Telkin
/// - Sahih 1. & 2. Cuma Hutbesi ve Mevlid Aşr-ı Şerîfleri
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
      baslik: 'Tevhîd Bahri',
      altBaslik: 'Sabâ Makamı • Süleyman Çelebi (Vesîletü\'n-Necât)',
      ilahiBaslik: 'Sabâ Makamı İlahi • Seyreyleyip Yandım Mâh Cemâline',
      ilahiMetin:
          'Seyreyleyip yandım mâh cemâline\n'
          'Ben de hayrân oldum ol gül yüzüne\n'
          'Şefâat kıl yâ Resûlallah bana\n'
          'Yüzüm kara geldim senin kapına\n\n'
          'Âşıkların ağlar senin derdinden\n'
          'Bülbüller zâr eyler gül-i rûyundan\n'
          'Şefâat kıl yâ Resûlallah bana\n'
          'Yüzüm kara geldim senin kapına',
      sesUrl: 'https://archive.org/download/veladet-bahri-ara-duasi-ismail-bulbul-mevlid-i-serif-albumu/Allah%20Ad%C4%B1n%20Bahri%20-%20Tevhid%20Bahri%20-%20%C4%B0smail%20B%C3%BClb%C3%BCl%20%28Mevlid-i%20%C5%9Eerif%20Alb%C3%BCm%C3%BC%29.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_tevhid.mp3',
      icraci: 'Hafız İsmail Bülbül (Makamlı İcra)',
      metin:
          'Allah adın zikredelim evvelâ\n'
          'Vâcib oldur cümle işte her kula\n\n'
          'Allah adın her kim ol evvel ana\n'
          'Her işi âsân eder Allah ana\n\n'
          'Allah adı olsa her işin önü\n'
          'Hergiz ebter olmaya anın sonu\n\n'
          'Her nefeste Allah adın de müdâm\n'
          'Allah adıyla olur her iş tamâm\n\n'
          'Bir kez Allah dese aşk ile lisân\n'
          'Dökülür cümle günâh misl-i hazân\n\n'
          'İsmi pâkin pâk olur zikreyleyen\n'
          'Her murâda erişir Allah diyen\n\n'
          'Aşk ile gel imdi Allah diyelim\n'
          'Derd ile göz yaş ile âh edelim\n\n'
          'Ola kim rahmet kıla ol pâdişâh\n'
          'Ol Kerîm ü ol Rahîm ü ol İlâh\n\n'
          'Birdir Allah andan artık Tanrı yok\n'
          'Fikredersen cümle âlem şeksiz O\'ndan gayrı yok\n\n'
          'Cümle âlem yoğ iken ol var idi\n'
          'Yaradılmıştan ganî Cebbâr idi\n\n'
          'Kudret izhâr edip ol Celîl\n'
          'Birliğine bunları kıldı delîl\n\n'
          'Ger dileseniz bulasız oddan necât\n'
          'Aşk ile derd ile edin es-salât!',
      notBilgi:
          'Tevhîd Bahri mevlidin ilk bahridir ve geleneksel olarak Sabâ makamında icra edilir. Mevlid bahirlerinin başında besmele çekilmez.',
    ),
    _MevlidBolum(
      baslik: 'Mevlid Ara Duası',
      altBaslik: 'Bahirler Arasında Okunan Kısa Niyaz',
      arapca:
          'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ وَعَلٰى اٰلِ سَيِّدِنَا مُحَمَّدٍ',
      sesUrl: 'https://archive.org/download/veladet-bahri-ara-duasi-ismail-bulbul-mevlid-i-serif-albumu/Veladet%20Bahri%20Ara%20Duas%C4%B1%20-%20%C4%B0smail%20B%C3%BClb%C3%BCl%20%28Mevlid-i%20%C5%9Eerif%20Alb%C3%BCm%C3%BC%29.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_duasi.mp3',
      icraci: 'Hafız İsmail Bülbül (Makamlı İcra)',
      metin:
          'Elhamdü lillâhi Rabbil-âlemîn. Ves-salâtü ves-selâmü alâ Resûlinâ Muhammedin ve alâ âlihî ve sahbihî ecmaîn.\n\n'
          'Ey yüce Rabbimiz! Bu mübarek mecliste okunan aşr-ı şerîfleri, ilahileri ve Tevhîd Bahrini dergâh-ı izzetinde kabul eyle.\n\n'
          'Sevgili Peygamberimiz Hz. Muhammed Mustafa (s.a.v.) Efendimiz\'in şefaatine cümlemizi nail eyle. Gönüllerimizi iman ve Kur\'an nuru ile aydınlat, geçmişlerimize rahmet, kalanlarımıza sıhhat ve afiyet ihsan eyle Ya Rabbi!\n\n'
          'Sübhâne Rabbike Rabbil-izzeti ammâ yasifûn ve selâmün alel-mürselîn vel-hamdü lillâhi Rabbil-âlemîn. El-Fâtiha.',
      notBilgi:
          'Tevhîd Bahri sonrasında kısa bir ara duası yapılarak Velâdet Bahrine geçilir.',
    ),
    _MevlidBolum(
      baslik: 'Velâdet Bahri',
      altBaslik: 'Hicaz Makamı • Peygamber Efendimiz\'in (s.a.v.) Dünyayı Teşrifleri',
      ilahiBaslik: 'Hicaz Makamı İlahi • Aşkın ile Âşıklar',
      ilahiMetin:
          'Aşkın ile âşıklar yansın yâ Resûlallah\n'
          'İçip aşkın şarâbın kansın yâ Resûlallah\n\n'
          'Şol seni seven kişi verir yoluna başı\n'
          'İki cihân güneşi sensin yâ Resûlallah\n\n'
          'Âşık Yunus\'un cânı ilm ü şefâat kânı\n'
          'Âlemlerin sultânı sensin yâ Resûlallah',
      sesUrl: 'https://archive.org/download/ser-mevlidhan-grubu-mevlid-i-serif-veladet-bahri/Ser%20Mevlidhan%20Grubu%20-%20Mevlid-i%20%C5%9Eerif%20-%20Vel%C3%A2det%20Bahri.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_veladet.mp3',
      icraci: 'Ser Mevlidhan Grubu (Makamlı İcra)',
      metin:
          'Âmine Hâtun Muhammed ânesi\n'
          'Ol sadeften doğdu ol dür dânesi\n\n'
          'Çünki Abdullah\'tan oldu hâmile\n'
          'Vakt erişti hafta vü eyyâm ile\n\n'
          'Hem Muhammed gelmesi oldu yakîn\n'
          'Çok alâmetler belirdi gelmedin\n\n'
          'Ol rebîülevvel ayın nicesi\n'
          'On ikinci gice isneyn gicesi\n\n'
          'Ol gice kim doğdu ol hayrü\'l-beşer\n'
          'Anesi anda neler gördü neler\n\n'
          'Dedi gördüm ol habîbin ânesi\n'
          'Bir acep nûr kim güneş pervânesi\n\n'
          'Berk urup çıktı evimden nâgehân\n'
          'Göklere dek nûr ile doldu cihân\n\n'
          'Gökler açıldı ve feth oldu zulem\n'
          'Üç melek gördüm elinde üç alem\n\n'
          'Biri meşrık biri mağribde anın\n'
          'Biri damında dikildi Kâbe\'nin\n\n'
          'Bildim anlardan ki ol halkın yeği\n'
          'Kim yakîn oldu cihâna gelmeği\n\n'
          'İndiler gökten melekler sâf sâf\n'
          'Kâbe gibi kıldılar evim tavâf\n\n'
          'Hem havâ üzre döşendi bir döşek\n'
          'Adı Sündüs, döşeyen anı melek\n\n'
          'Susadım gâyet harâretten katı\n'
          'Sundular bir câm dolusu şerbeti\n\n'
          'Kardan ak idi ve hem soğuk idi\n'
          'Lezzeti dahi şekerde yoğ idi\n\n'
          'İçtim anı oldu cismim nûra gark\n'
          'Edemezdim kendimi nûrdan fark\n\n'
          'Geldi bir ak kuş kanâdıyla revân\n'
          'Arkamı sığadı kuvvetle hemân\n\n'
          'Doğdu ol sâatte ol sultân-ı dîn\n'
          'Nûra gark oldu semâvât ü zemîn\n\n'
          'Ger dileseniz bulasız oddan necât\n'
          'Aşk ile derd ile edin es-salât!',
      notBilgi:
          '"Doğdu ol sâatte ol sultân-ı dîn..." beytinde sadece hürmeten ayağa kalkılır. Mevlid devam ettiği için salavât mevlidin en sonunda getirilir.',
    ),
    _MevlidBolum(
      baslik: 'Merhaba Bahri',
      altBaslik: 'Rast Makamı • Resûlullah\'a (s.a.v.) Tazim ve Selamlama',
      ilahiBaslik: 'Rast Makamı İlahi • Canım Kurban Olsun Senin Yoluna',
      ilahiMetin:
          'Canım kurban olsun senin yoluna\n'
          'Adı güzel kendi güzel Muhammed\n'
          'Şefâat eyle bu kemter kuluna\n'
          'Adı güzel kendi güzel Muhammed\n\n'
          'Mü\'min olanların çoktur cefâsı\n'
          'Âhirette olur zevk u safâsı\n'
          'On sekiz bin âlemin Mustafâ\'sı\n'
          'Adı güzel kendi güzel Muhammed',
      sesUrl: 'https://archive.org/download/veladet-bahri-ara-duasi-ismail-bulbul-mevlid-i-serif-albumu/Bu%CC%88lbu%CC%88l%20Kasidesi%20ve%20Merhaba%20Bahri%20-%20%C4%B0smail%20B%C3%BClb%C3%BCl%20%28Mevlid-i%20%C5%9Eerif%20Alb%C3%BCm%C3%BC%29.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_merhaba.mp3',
      icraci: 'Hafız İsmail Bülbül (Makamlı İcra)',
      metin:
          'Yaradılmış cümle oldu şâdumân\n'
          'Gam gidip âlem yeniden buldu cân\n\n'
          'Cümle zerrât-ı cihân edip sadâ\n'
          'Çağrışuban dediler kim merhabâ\n\n'
          'Merhabâ ey âlî sultân merhabâ\n'
          'Merhabâ ey kân-ı irfân merhabâ\n\n'
          'Merhabâ ey sırr-ı Fürkân merhabâ\n'
          'Merhabâ ey derde dermân merhabâ\n\n'
          'Merhabâ ey bülbül-i bâğ-ı cemâl\n'
          'Merhabâ ey âşinâ-yı Zülcelâl\n\n'
          'Merhabâ ey mâh u hurşîd-i Hüdâ\n'
          'Merhabâ ey Hak\'tan olmayan cüdâ\n\n'
          'Merhabâ ey âsî ümmet melcei\n'
          'Merhabâ ey çâresizler eşfei\n\n'
          'Merhabâ ey cân-ı bâkî merhabâ\n'
          'Merhabâ uşşâka sâkî merhabâ\n\n'
          'Merhabâ ey kurretü\'l-ayn-ı Halîl\n'
          'Merhabâ ey hâss-ı mahbûb-ı Celîl\n\n'
          'Merhabâ ey rahmeten lil-âlemîn\n'
          'Merhabâ sensin şefî-i müznibîn\n\n'
          'Ger dileseniz bulasız oddan necât\n'
          'Aşk ile derd ile edin es-salât!',
      notBilgi:
          'Merhaba Bahri genellikle Rast makamında, coşkulu ve berrak bir üslupla okunur.',
    ),
    _MevlidBolum(
      baslik: 'Mi\'râc Bahri',
      altBaslik: 'Hüseynî Makamı • İsrâ ve Mi\'râc Mucizesi',
      ilahiBaslik: 'Hüseynî Makamı İlahi • Şol Cennetin Irmakları',
      ilahiMetin:
          'Şol cennetin ırmakları\n'
          'Akar Allah deyu deyu\n'
          'Çıkmış İslâm bülbülleri\n'
          'Öter Allah deyu deyu\n\n'
          'Salınır tûbâ dalları\n'
          'Kur\'an okur hem dilleri\n'
          'Cennet bâğının gülleri\n'
          'Kokar Allah deyu deyu',
      sesUrl: 'https://archive.org/download/veladet-bahri-ara-duasi-ismail-bulbul-mevlid-i-serif-albumu/So%CC%88yles%CC%A7irken%20Cebrail%20ile%20-%20%C4%B0smail%20B%C3%BClb%C3%BCl%20%28Mevlid-i%20%C5%9Eerif%20Alb%C3%BCm%C3%BC%29.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_mirac.mp3',
      icraci: 'Hafız İsmail Bülbül (Makamlı İcra)',
      metin:
          'Dinle imdi Mustafâ mi\'râcını\n'
          'Nice urundu saâdet tâcını\n\n'
          'Gökler ehli cümle karşı geldiler\n'
          'Mustafâ\'ya çok ta\'zîmler kıldılar\n\n'
          'Söyleşürken Cebrâîl ile kelâm\n'
          'Geldi Refref önüne verdi selâm\n\n'
          'Aldı ol şâh-ı cihânı ol zamân\n'
          'Sidre\'den gitti ve götürdü hemân\n\n'
          'Bir fezâ oldu o demde rû-nümâ\n'
          'Ne mekân var anda ne arz u semâ\n\n'
          'Bî-hurûf u lafz u savt ol pâdişâh\n'
          'Mustafâ\'ya söyledi bî-iştibâh\n\n'
          'Dedi kim: Mahbûbum ey şâh-ı cihân\n'
          'Ümmetin için ne dilersen hemân\n\n'
          'Dedi yâ Rab, ümmetimdir maksadım\n'
          'Ümmetimi bağışla ey Mâbudum\n\n'
          'Hak Teâlâ dedi ey Hayrü\'l-enâm\n'
          'Ümmetini sana kıldım bağış tamâm\n\n'
          'Her ne hâcet dilesen makbûldür\n'
          'Ümmetin cümle bana makbûldür\n\n'
          'Ger dileseniz bulasız oddan necât\n'
          'Aşk ile derd ile edin es-salât!',
      notBilgi:
          'Mi\'râc Bahri geleneksel olarak Hüseynî makamında icra edilir.',
    ),
    _MevlidBolum(
      baslik: 'Münâcât Bahri',
      altBaslik: 'Segâh Makamı • Bağışlanma ve Şefaat Niyazı',
      ilahiBaslik: 'Segâh Makamı İlahi • Ben Yürürüm Yâne Yâne',
      ilahiMetin:
          'Ben yürürüm yâne yâne\n'
          'Aşk boyadı beni kane\n'
          'Ne âkılem ne dîvâne\n'
          'Gel gör beni aşk neyledi\n\n'
          'Miskîn Yunus bî-çâreyem\n'
          'Baştan ayağa yâreyem\n'
          'Dost ilinden âvâreyem\n'
          'Gel gör beni aşk neyledi',
      sesUrl: 'https://archive.org/download/veladet-bahri-ara-duasi-ismail-bulbul-mevlid-i-serif-albumu/Mu%CC%88nacaat%20-%20B%C3%BCy%C3%BCk%20Dua%20-%20%C4%B0smail%20B%C3%BClb%C3%BCl%20%28Mevlid-i%20%C5%9Eerif%20Alb%C3%BCm%C3%BC%29.mp3',
      yedekSesUrl: '$_sesTaban/mevlid_munacat.mp3',
      icraci: 'Hafız İsmail Bülbül (Makamlı İcra)',
      metin:
          'Yâ İlâhî ol Muhammed hürmeti\n'
          'Kim anınla bağışlarsın ümmeti\n\n'
          'İki cihânda azîz eyle bizi\n'
          'Mahşer içinde yüzü ak et bizi\n\n'
          'Kılma mahrum bizleri dîdârına\n'
          'Yakma yâ Rab bizleri hicrânına\n\n'
          'Rahmetinle yarlıga cümlemizi\n'
          'Cennetinle şâd kıl her birimizi\n\n'
          'Âhir ömrümüzde îmânımızla\n'
          'Göçmeyi nasîb eyle ihsânınla\n\n'
          'Hem Süleymân-ı fakîre rahmet et\n'
          'Yoldaşı îmân mekânın cennet et\n\n'
          'Ümmetinden râzı olsun ol Muîn\n'
          'Rahmetullâhi aleyhim ecmaîn!',
      notBilgi:
          'Münâcât Bahri ile mevlid tamamlanır; hemen ardından toplu Salavât-ı Şerîfe getirilir ve kapanış tilavetine geçilir.',
    ),
    _MevlidBolum(
      baslik: 'Hatim Duası',
      altBaslik: 'Mevlid ve Hatim Merasimleri Kapanış Duası',
      arapca:
          'اَللّٰهُمَّ ارْحَمْنَا بِالْقُرْاٰنِ وَاجْعَلْهُ لَنَا اِمَامًا وَنُورًا وَهُدًى وَرَحْمَةً ۝ صَدَقَ اللّٰهُ الْعَظِيمُ',
      sesUrl: '$_sesTaban/dua_hoca_hatim_bereket.mp3',
      metin:
          'Elhamdü lillâhi Rabbil-âlemîn. Ves-salâtü ves-selâmü alâ Resûlinâ Muhammedin ve alâ âlihî ve sahbihî ecmaîn.\n\n'
          'Allah\'ım! Kur\'an-ı Kerim ile bize merhamet eyle. Onu bizim için önder, nur, hidayet ve rahmet kıl. Allah\'ım! Kur\'an\'dan unuttuklarımızı bize hatırlat, bilmediklerimizi öğret; gece ve gündüz vakitlerinde onu okumayı bize nasip eyle ve onu bizim lehimize şahit kıl Ya Rabbel âlemîn.\n\n'
          'Ya Rabbi! Okunan bu hatm-i şerîften, aşr-ı şerîflerden, Mevlid-i Şerîf\'ten, ilahi ve salavât-ı şerîfelerden hasıl olan sevabı; evvelen bizzat Sevgili Peygamberimiz Hz. Muhammed Mustafa (s.a.v.) Efendimiz\'in aziz, latif ve mübarek ruhuna hediye eyledik, vasıl eyle Ya Rabbi!\n\n'
          'Diğer bütün peygamberlerin, sahabe-i kiramın, tabiînin, müçtehidlerin, evliyanın, aziz şehitlerimizin, kahraman gazilerimizin, anne ve babalarımızın, hocalarımızın ve bu hayrın yapılmasına vesile olan hane sahiplerinin ahirete irtihal etmiş tüm geçmişlerinin ruhlarına hediye eyledik, vasıl eyle Ya Rabbi!\n\n'
          'Ya Rabbi! Kabirlerini Kur\'an nuruyla pür-nur, makamlarını cennet eyle. Geride kalanlara iman selameti, sıhhat, huzur, helâl ve bereketli rızık ihsan eyle. Hastalarımıza acil şifalar, dertlilerimize devalar, borçlularımıza edalar nasip eyle.\n\n'
          'Vatanımızı, milletimizi ve bütün İslam âlemini her türlü bela, musibet ve fitneden muhafaza eyle. Dualarımızı Kâbe-i Muazzama\'da ve Ravza-i Mutahhara\'da yapılan makbul dualara ilhak eyle Ya Rabbi!\n\n'
          'Sübhâne Rabbike Rabbil-izzeti ammâ yasifûn ve selâmün alel-mürselîn vel-hamdü lillâhi Rabbil-âlemîn. El-Fâtiha!',
    ),
  ];

  static const List<_MevlidBolum> _dualarVeMerasim = [
    _MevlidBolum(
      baslik: 'Mevlid Merasimi Akış Sırası',
      altBaslik: 'Usûlüne Uygun Geleneksel Tertip',
      metin:
          '1. Açılış ve Niyet: Cemaate hoş geldiniz denir, merasimin niyeti belirtilir.\n'
          '2. Açılış Aşr-ı Şerîfi: Mevlide uygun aşr-ı şerîf okunur (Örn: Ahzâb 40-48 veya Fetih 27-29; mevlidde Âmenerrasûlü ve Hüvallâhüllezî okunmaz).\n'
          '3. Sabâ Makamında İlahi & Tevhîd Bahri: Önce Sabâ makamından bir ilahi (örn. "Seyreyleyip Yandım Mâh Cemâline"), ardından Tevhîd Bahri okunur (besmele çekilmez).\n'
          '4. Mevlid Ara Duası: Kısa ara duası ve Fâtiha yapılır.\n'
          '5. Hicaz Makamında İlahi & Velâdet Bahri: "Doğdu ol sâatte..." beytinde sadece hürmeten ayağa kalkılır; mevlid devam eder.\n'
          '6. Rast Makamında İlahi & Merhaba Bahri.\n'
          '7. Hüseynî Makamında İlahi & Mi\'râc Bahri.\n'
          '8. Segâh Makamında İlahi & Münâcât Bahri.\n'
          '9. Toplu Salavât-ı Şerîfe: Mevlidin en sonunda hep birlikte salavât getirilir.\n'
          '10. Kapanış Tilaveti: 3 İhlâs, Felâk, Nâs, Fâtiha ve Bakara 1-5 (Elif-Lâm-Mîm) okunur.\n'
          '11. Mevlid ve Hatim Duası yapılarak El-Fâtiha ile program tamamlanır.',
    ),
    _MevlidBolum(
      baslik: 'Mevlid Duası',
      altBaslik: 'Sesli Dinle • Merasim Kapanışı İçin',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ وَالصَّلَاةُ وَالسَّلَامُ عَلٰى رَسُولِنَا مُحَمَّدٍ وَعَلٰى اٰلِهٖ وَصَحْبِهٖ اَجْمَعِينَ',
      sesUrl: '$_sesTaban/mevlid_duasi.mp3',
      metin:
          'Ey âlemlerin Rabbi olan Yüce Allah\'ım!\n'
          'Okunan Kur\'an-ı Kerim\'den, Mevlid-i Şerîf\'ten, ilahilerden, salavât-ı şerîfelerden ve tehlillerden hasıl olan sevabı; evvelen bizzat Sevgili Peygamberimiz Hz. Muhammed Mustafa (s.a.v.) Efendimiz\'in aziz, latif ve mübarek ruhuna hediye eyledik, vasıl eyle Ya Rabbi!\n\n'
          'Bütün peygamberlerin, sahabe-i kiramın, şehitlerimizin, gazilerimizin, hocalarımızın ve bu meclisin kurulmasına vesile olan hane sahiplerinin ahirete irtihal etmiş tüm geçmişlerinin ruhlarına bağışladık, kabul eyle Ya Rabbi!\n\n'
          'Ya Rabbi! Hastalarımıza şifa, dertlilerimize deva, borçlularımıza eda nasip eyle. Evlerimize bereket, gönüllerimize huzur, ülkemize ve tüm İslam âlemine birlik ve selamet ihsan eyle.\n\n'
          'Sübhâne Rabbike Rabbil-izzeti ammâ yasifûn ve selâmün alel-mürselîn vel-hamdü lillâhi Rabbil-âlemîn. El-Fâtiha!',
    ),
    _MevlidBolum(
      baslik: 'Mevlid Ara Duası',
      altBaslik: 'Tevhîd ve Velâdet Bahirleri Arasında',
      arapca:
          'رَبَّنَا تَقَبَّلْ مِنَّا اِنَّكَ اَنْتَ السَّمٖيعُ الْعَلٖيمُ',
      metin:
          'Rabbimiz! Bizden kabul buyur; şüphesiz Sen hakkıyla işiten, hakkıyla bilensin.\n\n'
          'Allah\'ım! Okunan Kur\'an-ı Kerim ve Tevhîd Bahrinden hasıl olan sevabı Peygamber Efendimiz\'in (s.a.v.) ve cümle geçmişlerimizin ruhlarına ulaştır. Birlik ve dirliğimizi daim eyle. El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Hatim Duası',
      altBaslik: 'Sesli Dinle • Hatim Merasimleri İçin',
      sesUrl: '$_sesTaban/dua_hoca_hatim_bereket.mp3',
      arapca:
          'اَللّٰهُمَّ ارْحَمْنَا بِالْقُرْاٰنِ وَاجْعَلْهُ لَنَا اِمَامًا وَنُورًا وَهُدًى وَرَحْمَةً',
      metin:
          'Allah\'ım! Kur\'an-ı Kerim ile bize merhamet eyle. Onu bizim için önder, nur, hidayet ve rahmet kıl. Allah\'ım! Kur\'an\'dan unuttuklarımızı bize hatırlat, bilmediklerimizi öğret; gece ve gündüz vakitlerinde onu okumayı bize nasip eyle ve onu bizim lehimize şahit kıl Ya Rabbel âlemîn.\n\n'
          'Okunan bu hatm-i şerifin sevabını Peygamber Efendimiz\'in (s.a.v.), âlinin, ashabının ve tüm geçmişlerimizin ruhlarına bağışladık, kabul eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Yemek ve İkram Duası',
      altBaslik: 'Sesli Dinle • Mevlid ve Davet Sofraları İçin',
      sesUrl: '$_sesTaban/dua_hoca_yemek_bereket.mp3',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ الَّذٖى اَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مِنَ الْمُسْلِمٖينَ',
      metin:
          'Bizi yediren, içiren ve Müslümanlardan kılan Allah\'a hamd olsun.\n\n'
          'Ya Rabbi! Bu sofrayı hazırlayan, ikramda bulunan kardeşlerimizin hanelerine bereket, kazançlarına helâl bolluk, geçmişlerine rahmet eyle. Nimetin şükrünü eda etmeyi cümlemize nasip eyle. El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Nikâh Duası',
      altBaslik: 'Sesli Dinle • Dini Nikâh Akdi Sonrası',
      sesUrl: '$_sesTaban/dua_hoca_nikah.mp3',
      arapca:
          'بَارَكَ اللّٰهُ لَكَ وَبَارَكَ عَلَيْكَ وَجَمَعَ بَيْنَكُمَا فٖى خَيْرٍ',
      metin:
          'Allah\'ım! Bu akdi mübarek eyle. Bu iki gencin arasına Hz. Âdem ile Hz. Havvâ, Hz. Peygamber Efendimiz (s.a.v.) ile Hz. Hatice-i Kübrâ, Hz. Ali ile Hz. Fâtıma arasındaki muhabbet, ülfet ve sadakatten ihsan eyle.\n\n'
          'Kendilerine hayırlı, salih evlatlar, huzurlu bir yuva ve iki cihan saadeti nasip eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Yeni Ev ve İşyeri Açılış Duası',
      altBaslik: 'Sesli Dinle • Bereket ve Helâl Kazanç',
      sesUrl: '$_sesTaban/dua_hoca_hatim_bereket.mp3',
      arapca: 'رَبِّ اَنْزِلْنٖى مُنْزَلًا مُبَارَكًا وَاَنْتَ خَيْرُ الْمُنْزِلٖينَ',
      metin:
          'Rabbim! Beni bereketli bir yere indir; Sen konuk edenlerin en hayırlısısın (Mü\'minûn, 29).\n\n'
          'Allah\'ım! Bu haneyi ve işyerini hayırla, helâl rızıkla, huzur ve bereketle doldur. Görünür görünmez her türlü kaza, bela, nazar ve zarardan muhafaza eyle. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Bebek / Ad Koyma ve Aile Duası',
      altBaslik: 'Sesli Dinle • Salih Evlat Niyazı',
      sesUrl: '$_sesTaban/dua_hoca_aile_huzuru.mp3',
      arapca: 'رَبَّنَا هَبْ لَنَا مِنْ اَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ اَعْيُنٍ',
      metin:
          'Ey Rabbimiz! Bize eşlerimizden ve nesillerimizden göz aydınlığı olacak hayırlı evlatlar ihsan eyle (Furkân, 74).\n\n'
          'Allah\'ım! Bu yavruyu imanlı, ahlaklı, anne babasına hayırlı, vatana ve ümmete faydalı bir kul eyle; ömrünü sıhhat ve bereketle doldur. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Hasta Ziyareti ve Şifa Duası',
      altBaslik: 'Sesli Dinle • Beden ve Ruh Afiyeti',
      sesUrl: '$_sesTaban/dua_hoca_sifa_ve_huzur.mp3',
      arapca: 'اَذْهِبِ الْبَأْسَ رَبَّ النَّاسِ وَاشْفِ اَنْتَ الشَّافٖى',
      metin:
          'Ey insanların Rabbi olan Allah\'ım! Bu sıkıntıyı gider ve şifa ver. Şifa veren ancak Sensin; Senin şifandan başka şifa yoktur. Öyle bir şifa ver ki hiçbir hastalık izi kalmasın. Âmin.',
    ),
    _MevlidBolum(
      baslik: 'Kabir ve Geçmişlere Rahmet Duası',
      altBaslik: 'Sesli Dinle • Mezarlık ve Taziye Ziyaretleri',
      sesUrl: '$_sesTaban/dua_hoca_cenaze_rahmet.mp3',
      arapca: 'اَللّٰهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَشَاهِدِنَا وَغَائِبِنَا',
      metin:
          'Allah\'ım! Dirilerimizi, ölülerimizi, hazır bulunanlarımızı ve bulunmayanlarımızı bağışla. Ahirete irtihal etmiş anne babalarımıza, yakınlarımıza ve tüm mümin geçmişlerimize rahmet eyle; kabirlerini pür-nur, makamlarını cennet eyle. El-Fâtiha.',
    ),
  ];

  static const List<_MevlidBolum> _cenazeRehberi = [
    _MevlidBolum(
      baslik: '1. Vefat Anı ve Resmi İşlemler (Türkiye)',
      altBaslik: 'İlk Saatlerde Yapılacak Adım Adım Süreç',
      arapca: 'إِنَّا لِلّٰهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
      metin:
          '1. Evde vefat gerçekleştiyse: 112 Acil veya bağlı olunan belediyenin Alo 188 Cenaze Hizmetleri / 153 Beyaz Masa hattı aranır. Belediye tabibi gelerek Ölüm Belgesi (Defin Ruhsatı) düzenler.\n'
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
      baslik: '3. Cenaze Namazı Niyeti, Kılınışı ve Tekbirleri',
      altBaslik: '4 Tekbirli, Rükû ve Secdesiz Farz-ı Kifâye',
      arapca: 'اَللّٰهُ اَكْبَرُ',
      metin:
          'Niyet: "Niyet ettim Allah rızası için namaza, Resûlullah için salavâta, meyyit için duaya, uydum hazır olan imama (Er kişi / Hatun kişi niyetine)."\n\n'
          '• 1. Tekbir: Eller kulak hizasına kaldırılır, bağlanır ve "Ve celle senâük" ilavesiyle Sübhaneke okunur.\n'
          '• 2. Tekbir: Eller kaldırılmadan tekbir alınır, Allâhümme Salli ve Allâhümme Bârik okunur.\n'
          '• 3. Tekbir: Eller kaldırılmadan tekbir alınır, Cenaze Duası okunur (bilmeyenler Rabbenâ âtinâ... veya dua niyetiyle Fâtiha okur).\n'
          '• 4. Tekbir: Tekbir alınır, kısa durulup önce sağa sonra sola "Esselâmü aleyküm ve rahmetullah" diyerek selam verilir.\n\n'
          'Namaz sonrası imam cemaatten merhum için helallik ve hüsn-ü şehadet alır.',
    ),
    _MevlidBolum(
      baslik: '4. Kabirde Kur\'an Okuma Sırası, Defin ve Telkin',
      altBaslik: 'Mezarlık Süreci • İmam / Hoca Rehberi',
      metin:
          '1. Defin: Merhum kabre kıbleye dönük sağ yanı üzerine "Bismillâhi ve alâ milleti Resûlillâh" diyerek indirilir; toprak örtülüp üzerine su serpilir.\n\n'
          '2. Kabirde Kur\'an Okuma Sırası:\n'
          '   • Âmenerrasûlü (Bakara Suresi, 285-286)\n'
          '   • Hümeze Suresi\n'
          '   • 3 İhlâs Suresi\n'
          '   • Felâk Suresi\n'
          '   • Nâs Suresi\n'
          '   • Fâtiha Suresi\n'
          '   • En son Bakara Suresi 1-5 (Elif-Lâm-Mîm) okunup kabir duasına geçilir.\n\n'
          '3. Telkin (Cemaat ayrıldıktan sonra hoca kabir başında durarak verir):\n'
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
      baslik: 'Cuma Hutbesi — 1. Hutbe',
      altBaslik: 'Sahih Hamdele, Şehadet, Salvele ve 1. Hutbe Kapanışı',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ نَحْمَدُهُ وَنَسْتَعِينُهُ وَنَسْتَغْفِرُهُ وَنُؤْمِنُ بِهِ وَنَتَوَكَّلُ عَلَيْهِ. وَنَعُوذُ بِاللّٰهِ مِنْ شُرُورِ اَنْفُسِنَا وَمِنْ سَيِّئَاتِ اَعْمَالِنَا. مَنْ يَهْدِهِ اللّٰهُ فَلَا مُضِلَّ لَهُ وَمَنْ يُضْلِلْ فَلَا هَادِيَ لَهُ. وَنَشْهَدُ اَنْ لَا اِلٰهَ اِلَّا اللّٰهُ وَحْدَهُ لَا شَرِيكَ لَهُ وَنَشْهَدُ اَنَّ سَيِّدَنَا مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ. اَمَّا بَعْدُ فَيَا عِبَادَ اللّٰهِ اِتَّقُوا اللّٰهَ وَاَطِيعُوهُ.',
      metin:
          '1. Hutbe Girişi Okunuşu:\n'
          'Elhamdü lillâhi nahmedühû ve nesteînühû ve nestağfirühû ve nü\'minü bihî ve netevekkelü aleyh. Ve neûzü billâhi min şürûri enfüsinâ ve min seyyiâti a\'mâlinâ. Men yehdihillâhü felâ mudille leh, ve men yudlil felâ hâdiye leh. Ve neşhedü en lâ ilâhe illallâhü vahdehû lâ şerîke leh, ve neşhedü enne seyyidenâ Muhammeden abdühû ve Resûlüh. Emmâ ba\'dü feyâ ibâdallâh! İttekullâhe ve etîûh.\n\n'
          '(Burada hutbe konusuna dair ayet, hadis ve Türkçe sohbet okunur.)\n\n'
          '1. Hutbe Kapanışı (Celse Öncesi):\n'
          'Elâ inne ahsenel-kelâmi ve ebleğan-nizâmi kelâmullâhil-melikil-azîzil-allâm. Kemâ kâlellâhü tebâreke ve teâlâ fil-kelâm: Ve izâ kurie\'l-Kur\'ânü festemiû lehû ve ensitû lealleküm türhamûn. Eûzü billâhi mineş-şeytânirracîm, Bismillâhirrahmânirrahîm. İnneddîne indallâhil-İslâm.\n\n'
          'Not: Hoca kısa bir süre oturur (celse-i istirahat), ardından ayağa kalkarak 2. Hutbeye başlar.',
    ),
    _MevlidBolum(
      baslik: 'Cuma Hutbesi — 2. Hutbe ve Nahl 90',
      altBaslik: 'Hamdele, Salavât, Dua ve Nahl Suresi 90. Ayet',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ حَمْدَ الْكَامِلِينَ وَالصَّلَاةُ وَالسَّلَامُ عَلٰى رَسُولِنَا مُحَمَّدٍ وَعَلٰى اٰلِهِ وَصَحْبِهِ اَجْمَعِينَ ۝ اِنَّ اللّٰهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ يَا اَيُّهَا الَّذِينَ اٰمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا ۝ اِنَّ اللّٰهَ يَأْمُرُ بِالْعَدْلِ وَالْاِحْسَانِ وَاِيتَاءِ ذِي الْقُرْبٰى وَيَنْهٰى عَنِ الْفَحْشَاءِ وَالْمُنْكَرِ وَالْبَغْيِ يَعِظُكُمْ لَعَلَّكُمْ تَذَكَّرُونَ',
      metin:
          '2. Hutbe Girişi:\n'
          'Elhamdü lillâhi hamdel-kâmilîn, ves-salâtü ves-selâmü alâ Resûlinâ Muhammedin ve alâ âlihî ve sahbihî ecmaîn. Ta\'zîmen li-nebiyyihî ve tekrîmen li-fehâmeti şe\'ni şerefi safiyyihî fekâle azze ve celle min kâilin muhbiran ve âmirâ: İnnallâhe ve melâiketehû yüsallûne alen-nebiyy, yâ eyyühellezîne âmenû sallû aleyhi ve sellimû teslîmâ.\n\n'
          'Salavât ve Dua:\n'
          'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed... Allâhümmağfir lil-mü\'minîne vel-mü\'minât vel-müslimîne vel-müslimât, el-ahyâi minhüm vel-emvât. Allâhümmensuril-İslâme vel-müslimîn...\n\n'
          'Kapanış Ayeti (Nahl, 90) Okunuşu:\n'
          'İnnallâhe ye\'mürü bil-adli vel-ihsâni ve îtâi zil-kurbâ ve yenhâ anil-fahşâi vel-münkeri vel-bağy, yeizuküm lealleküm tezekkerûn.\n\n'
          'Anlamı: "Şüphesiz Allah adaleti, iyilik yapmayı ve yakınlara yardım etmeyi emreder; hayasızlığı, fenalık ve azgınlığı da yasaklar. O, düşünüp tutasınız diye size öğüt verir."\n\n'
          'Not: Hoca minberden inerken müezzin kamet getirir ve Cuma namazının 2 rekât farzı kılınır.',
    ),
    _MevlidBolum(
      baslik: 'Mevlidlerde Okunan Aşr-ı Şerîfler',
      altBaslik: 'Usûlüne Uygun Açılış, Ara ve Kapanış Tilavetleri',
      metin:
          '• Ahzâb Suresi, 40-48 ve 56. Ayetler — Peygamber Efendimiz\'in (s.a.v.) risaletini, şahitliğini ve O\'na salavât emrini içerir; mevlid açılışı için en faziletli aşr-ı şerîftir.\n'
          '• Fetih Suresi, 27-29. Ayetler — Resûlullah\'ın (s.a.v.) ve ashabının vasıflarını anlatır; mevlid açılış ve ara tilavetlerinde sıkça okunur.\n'
          '• Enbiyâ Suresi, 101-107. Ayetler — "Biz seni ancak âlemlere rahmet olarak gönderdik" ayetini içerir.\n'
          '• Tevbe Suresi, 128-129. Ayetler — "Andolsun size kendi içinizden öyle bir peygamber gelmiştir ki..." ayetleriyle kısa ve etkili mevlid aşrıdır.\n'
          '• Kapanış Tilaveti (Mevlid Duasından Hemen Önce): 3 İhlâs, Felâk, Nâs, Fâtiha ve Bakara Suresi 1-5 (Elif-Lâm-Mîm).',
      notBilgi:
          'Önemli Usûl Notu: Âmenerrasûlü (Bakara 285-286) ve Hüvallâhüllezî (Haşr 22-24) namaz tesbihatlarında ve kabir başında okunur; mevlid merasimlerinde aşr-ı şerîf olarak okunmaz.',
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

  Future<void> _sesOynatDuraklat(String url, {String? yedekUrl}) async {
    if (_caliyor && _calanUrl == url) {
      await _player.pause();
      if (mounted) setState(() => _caliyor = false);
      return;
    }
    try {
      await _player.stop();
      await DuaSesServisi.durdur();
      await _player.play(UrlSource(url));
      if (mounted) {
        setState(() {
          _calanUrl = url;
          _caliyor = true;
        });
      }
    } catch (_) {
      if (yedekUrl != null && yedekUrl.isNotEmpty) {
        try {
          await _player.stop();
          await _player.play(UrlSource(yedekUrl));
          if (mounted) {
            setState(() {
              _calanUrl = url;
              _caliyor = true;
            });
          }
          return;
        } catch (_) {}
      }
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
                        final parcalar = <String>[
                          b.baslik,
                          if (b.ilahiBaslik != null && b.ilahiMetin != null)
                            '${b.ilahiBaslik}\n${b.ilahiMetin}',
                          if (b.arapca.isNotEmpty) b.arapca,
                          b.metin,
                        ];
                        Clipboard.setData(
                          ClipboardData(text: parcalar.join('\n\n')),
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
                    onTap: () => _sesOynatDuraklat(b.sesUrl!, yedekUrl: b.yedekSesUrl),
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
                              buCaliyor
                                  ? '${b.icraci ?? "Hoca Tilaveti"} Çalıyor • Duraklat'
                                  : (b.icraci != null ? 'Dinle • ${b.icraci}' : 'Sesli Dinle'),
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
                if (b.ilahiBaslik != null && b.ilahiMetin != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF112620)
                          : const Color(0xFFF7F2E4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.music_note_rounded,
                              size: 16,
                              color: isDark
                                  ? const Color(0xFFF6D97A)
                                  : const Color(0xFF8C6514),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                b.ilahiBaslik!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? const Color(0xFFF6D97A)
                                      : const Color(0xFF6B4C0E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          b.ilahiMetin!,
                          style: TextStyle(
                            fontSize: _yaziBoyutu - 1.5,
                            fontStyle: FontStyle.italic,
                            height: 1.55,
                            color: isDark
                                ? const Color(0xFFEAE5D5)
                                : const Color(0xFF2B261C),
                          ),
                        ),
                      ],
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
