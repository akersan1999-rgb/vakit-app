import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;
import 'icerik_servisi.dart';
import 'dua_ses_servisi.dart';
import 'widget_servisi.dart';
import 'paylasim_karti.dart';

class DuaItem {
  final String id;
  final String kategori;
  final String baslik;
  final String arapca;
  final String okunus;
  final String anlam;
  final String kaynak;
  final String sesUrl;

  const DuaItem({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.arapca,
    required this.okunus,
    required this.anlam,
    required this.kaynak,
    this.sesUrl = '',
  });
}

class DualarEkrani extends StatefulWidget {
  const DualarEkrani({super.key});

  @override
  State<DualarEkrani> createState() => _DualarEkraniState();
}

class _DualarEkraniState extends State<DualarEkrani> {
  static const _dualar = [
    // NAMAZ (8)
    DuaItem(
      id: 'subhaneke',
      kategori: 'Namaz Duaları',
      baslik: 'Sübhâneke Duası',
      arapca: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
      okunus: 'Sübhânekellâhümme ve bi hamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe ğayrük.',
      anlam: 'Allah\'ım! Seni her türlü eksiklikten tenzih eder, sana hamd ederim. Senin adın mübarektir, şanın yücedir. Senden başka ilah yoktur.',
      kaynak: 'Ebû Dâvûd, Salât 121',
    ),
    DuaItem(
      id: 'ettehiyyatu',
      kategori: 'Namaz Duaları',
      baslik: 'Ettehiyyâtü Duası',
      arapca: 'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
      okunus: 'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühen-nebiyyü ve rahmetullâhi ve berekâtüh. Esselâmü aleynâ ve alâ ibâdillâhis-sâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
      anlam: 'Her türlü saygı, dualar ve güzel sözler Allah\'a mahsustur. Ey Peygamber! Allah\'ın selamı, rahmeti ve bereketi senin üzerine olsun. Selam bize ve Allah\'ın salih kullarına olsun.',
      kaynak: 'Buhârî, Ezân 148',
    ),
    DuaItem(
      id: 'salli',
      kategori: 'Namaz Duaları',
      baslik: 'Allâhümme Salli Duası',
      arapca: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      okunus: 'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed, kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm, inneke hamîdün mecîd.',
      anlam: 'Allah\'ım! Hz. İbrâhim\'e ve ailesine rahmet ettiğin gibi, Hz. Muhammed\'e ve ailesine de rahmet eyle. Şüphesiz Sen övgüye layık ve şanı yüce olansın.',
      kaynak: 'Buhârî, Enbiyâ 10',
    ),
    DuaItem(
      id: 'barik',
      kategori: 'Namaz Duaları',
      baslik: 'Allâhümme Bârik Duası',
      arapca: 'اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      okunus: 'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed, kemâ bârekte alâ İbrâhîme ve alâ âli İbrâhîm, inneke hamîdün mecîd.',
      anlam: 'Allah\'ım! Hz. İbrâhim\'i ve ailesini mübarek kıldığın gibi, Hz. Muhammed\'i ve ailesini de mübarek kıl. Şüphesiz Sen övgüye layık ve şanı yüce olansın.',
      kaynak: 'Buhârî, Enbiyâ 10',
    ),
    DuaItem(
      id: 'rabbena',
      kategori: 'Namaz Duaları',
      baslik: 'Rabbenâ Âtinâ Duası',
      arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      okunus: 'Rabbenâ âtinâ fid-dünyâ haseneten ve fil-âhireti haseneten ve kınâ azâben-nâr.',
      anlam: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
      kaynak: 'Bakara, 201',
    ),
    DuaItem(
      id: 'rabbenagfirli',
      kategori: 'Namaz Duaları',
      baslik: 'Rabbenağfirlî Duası',
      arapca: 'رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
      okunus: 'Rabbenağfirlî ve li-vâlideyye ve lil-mü\'minîne yevme yekûmül-hisâb.',
      anlam: 'Rabbimiz! Hesap görülecek günde beni, anne babamı ve bütün müminleri bağışla.',
      kaynak: 'İbrâhîm, 41',
    ),
    DuaItem(
      id: 'kunut',
      kategori: 'Namaz Duaları',
      baslik: 'Kunut Duaları (Vitir Namazı)',
      arapca: 'اللَّهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ وَنَسْتَهْدِيكَ وَنُؤْمِنُ بِكَ وَنَتُوبُ إِلَيْكَ وَنَتَوَكَّلُ عَلَيْكَ وَنُثْنِي عَلَيْكَ الْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ',
      okunus: 'Allâhümme innâ nesteînüke ve nestağfirüke ve nestehdîk, ve nü\'minü bike ve netûbü ileyke ve netevekkelü aleyk, ve nüsnî aleykel-hayra küllehû neşkürüke velâ nekfürük...',
      anlam: 'Allah\'ım! Senden yardım, bağışlanma ve hidayet dileriz. Sana iman eder, Sana tövbe eder ve Sana tevekkül ederiz. Bütün hayırlarla Seni över, Sana şükrederiz.',
      kaynak: 'Vitir Namazı Duası',
    ),
    DuaItem(
      id: 'namaz_sonrasi',
      kategori: 'Namaz Duaları',
      baslik: 'Namaz Sonrası Selâm Duası',
      arapca: 'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      okunus: 'Allâhümme entes-selâmü ve minkes-selâm, tebârekte yâ zel-celâli vel-ikrâm.',
      anlam: 'Allah\'ım! Selam Sensin, esenlik ve huzur Sendendir. Ey celâl ve ikram sahibi, Sen ne yücesin!',
      kaynak: 'Müslim, Mesâcid 135',
    ),
    // SABAH-AKŞAM (5)
    DuaItem(
      id: 'sabah',
      kategori: 'Sabah-Akşam',
      baslik: 'Sabah-Akşam Korunma Duası',
      arapca: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      okunus: 'Bismillâhillezî lâ yedurru measmihî şey\'ün fil-ardı velâ fis-semâi ve hüves-semîul alîm.',
      anlam: 'İsmiyle yerde ve gökte hiçbir şeyin zarar veremeyeceği Allah\'ın adıyla. O, hakkıyla işiten ve bilendir.',
      kaynak: 'Ebû Dâvûd, Edeb 110',
    ),
    DuaItem(
      id: 'seyyidul_istigfar',
      kategori: 'Sabah-Akşam',
      baslik: 'Seyyidü\'l-İstiğfar',
      arapca: 'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
      okunus: 'Allâhümme ente rabbî lâ ilâhe illâ ente halaktenî ve ene abdüke ve ene alâ ahdike ve va\'dike mesteta\'tü, eûzü bike min şerri mâ sana\'tü, ebûü leke bi-ni\'metike aleyye ve ebûü bi-zenbî fağfirlî fe-innehû lâ yağfiruz-zünûbe illâ ente.',
      anlam: 'Allah\'ım! Sen benim Rabbimsin, Senden başka ilah yoktur. Beni Sen yarattın ve ben Senin kulunum. İşlediğim kötülüklerden Sana sığınırım; beni bağışla, günahları ancak Sen bağışlarsın.',
      kaynak: 'Buhârî, Deavât 2',
    ),
    DuaItem(
      id: 'ayetel_kursi',
      kategori: 'Sabah-Akşam',
      baslik: 'Âyetel Kürsî',
      arapca: 'اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ',
      okunus: 'Allâhü lâ ilâhe illâ hüvel-hayyül-kayyûm, lâ te\'huzühû sinetün ve lâ nevm, lehû mâ fis-semâvâti ve mâ fil-ard...',
      anlam: 'Allah\'tan başka hiçbir ilah yoktur. O daima diridir, bütün varlığın idaresini yürütendir. O\'nu ne uyuklama tutar ne de uyku. Göklerde ve yerde ne varsa hepsi O\'nundur.',
      kaynak: 'Bakara, 255',
    ),
    DuaItem(
      id: 'nazar',
      kategori: 'Sabah-Akşam',
      baslik: 'Nazar ve Kötülükten Korunma',
      arapca: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
      okunus: 'Eûzü bi-kelimâtillâhit-tâmmâti min şerri mâ halak.',
      anlam: 'Yarattığı şeylerin şerrinden Allah\'ın eksiksiz kelimelerine sığınırım.',
      kaynak: 'Müslim, Zikir 54',
    ),
    DuaItem(
      id: 'uyku',
      kategori: 'Sabah-Akşam',
      baslik: 'Uyumadan Önce Okunacak Dua',
      arapca: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
      okunus: 'Bismikellâhümme emûtü ve ahyâ.',
      anlam: 'Allah\'ım! Senin adınla ölür (uyur) ve Senin adınla dirilirim (uyanırım).',
      kaynak: 'Buhârî, Deavât 7',
    ),
    // ŞİFA & HUZUR (5)
    DuaItem(
      id: 'sifa',
      kategori: 'Şifa & Huzur',
      baslik: 'Şifa Duası',
      arapca: 'اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَأْسَ اشْفِ أَنْتَ الشَّافِي لَا شِفَاءَ إِلَّا شِفَاؤُكَ',
      okunus: 'Allâhümme rabben-nâsi ezhibil-be\'se, işfi enteş-şâfî, lâ şifâe illâ şifâüke.',
      anlam: 'Ey insanların Rabbi olan Allah\'ım! Sıkıntıyı gider, şifa ver. Şifa veren ancak Sensin.',
      kaynak: 'Buhârî, Tıb 38',
    ),
    DuaItem(
      id: 'sikinti',
      kategori: 'Şifa & Huzur',
      baslik: 'Hz. Yûnus\'un Ferahlık Duası',
      arapca: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
      okunus: 'Lâ ilâhe illâ ente sübhâneke innî küntü minez-zâlimîn.',
      anlam: 'Senden başka ilah yoktur. Seni tüm noksanlardan tenzih ederim. Gerçekten ben nefsime zulmedenlerden oldum.',
      kaynak: 'Enbiyâ, 87',
    ),
    DuaItem(
      id: 'insirah_dua',
      kategori: 'Şifa & Huzur',
      baslik: 'Gönül Ferahlığı ve Kolaylık Duası',
      arapca: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
      okunus: 'Rabbişrah lî sadrî ve yessir lî emrî.',
      anlam: 'Rabbim! Göğsüme ferahlık ver ve işimi bana kolaylaştır.',
      kaynak: 'Tâhâ, 25-26',
    ),
    DuaItem(
      id: 'huzun_stres',
      kategori: 'Şifa & Huzur',
      baslik: 'Keder ve Kaygıdan Kurtulma Duası',
      arapca: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ وَالْعَجْزِ وَالْكَسَلِ',
      okunus: 'Allâhümme innî eûzü bike minel-hemmi vel-hazen, vel-aczi vel-kesel.',
      anlam: 'Allah\'ım! Kaygıdan, üzüntüden, acizlikten ve tembellikten Sana sığınırım.',
      kaynak: 'Buhârî, Deavât 36',
    ),
    DuaItem(
      id: 'kalp_sebati',
      kategori: 'Şifa & Huzur',
      baslik: 'Kalp Sebatı Duası',
      arapca: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
      okunus: 'Yâ mukallibel-kulûb, sebbit kalbî alâ dînik.',
      anlam: 'Ey kalpleri hâlden hâle çeviren Allah\'ım! Kalbimi dinin üzere sabit kıl.',
      kaynak: 'Tirmizî, Kader 7',
    ),
    // RIZIK & BAŞARI (5)
    DuaItem(
      id: 'ilim',
      kategori: 'Rızık & Başarı',
      baslik: 'İlim ve Hikmet Duası',
      arapca: 'رَبِّ زِدْنِي عِلْمًا',
      okunus: 'Rabbi zidnî ilmen.',
      anlam: 'Rabbim! İlmimi artır.',
      kaynak: 'Tâhâ, 114',
    ),
    DuaItem(
      id: 'helal_rizik',
      kategori: 'Rızık & Başarı',
      baslik: 'Helâl Rızık ve Borçtan Kurtulma Duası',
      arapca: 'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ',
      okunus: 'Allâhümmekfinî bi-helâlike an harâmike ve ağninî bi-fadlike ammen sivâk.',
      anlam: 'Allah\'ım! Helâl rızkınla beni haramdan koru ve lütfunla beni Senden başkasına muhtaç etme.',
      kaynak: 'Tirmizî, Deavât 110',
    ),
    DuaItem(
      id: 'sinav_is',
      kategori: 'Rızık & Başarı',
      baslik: 'Sınav ve İş Başlangıcı Duası',
      arapca: 'رَبِّ يَسِّرْ وَلَا تُعَسِّرْ رَبِّ تَمِّمْ بِالْخَيْرِ',
      okunus: 'Rabbi yessir velâ tüassir, rabbi temmim bil-hayr.',
      anlam: 'Rabbim! Kolaylaştır, zorlaştırma; Rabbim, hayırla sonuçlandır.',
      kaynak: 'Geleneksel İlim Duası',
    ),
    DuaItem(
      id: 'bereket',
      kategori: 'Rızık & Başarı',
      baslik: 'Faydalı İlim ve Bereket Duası',
      arapca: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا',
      okunus: 'Allâhümme innî es\'elüke ilmen nâfian ve rızkan tayyiben ve amelen mütekabbelâ.',
      anlam: 'Allah\'ım! Senden faydalı ilim, temiz ve helâl rızık ve kabul olunmuş amel isterim.',
      kaynak: 'İbn Mâce, İkâme 32',
    ),
    DuaItem(
      id: 'hayir_kapisi',
      kategori: 'Rızık & Başarı',
      baslik: 'Hayırlı İş ve Giriş-Çıkış Duası',
      arapca: 'رَبِّ أَدْخِلْنِي مُدْخَلَ صِدْقٍ وَأَخْرِجْنِي مُخْرَجَ صِدْقٍ وَاجْعَلْ لِي مِنْ لَدُنْكَ سُلْطَانًا نَصِيرًا',
      okunus: 'Rabbi edhılnî müdhale sıdkın ve ahricnî muhrace sıdkın vec\'al lî min ledünke sultânen nasîrâ.',
      anlam: 'Rabbim! Gireceğim yere doğrulukla girmemi, çıkacağım yerden doğrulukla çıkmamı sağla ve katından bana yardımcı bir güç ver.',
      kaynak: 'İsrâ, 80',
    ),
    // AİLE & HAYAT (4)
    DuaItem(
      id: 'anne_baba',
      kategori: 'Aile & Hayat',
      baslik: 'Anne ve Baba Duası',
      arapca: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
      okunus: 'Rabbirhamhümâ kemâ rabbeyânî sağîrâ.',
      anlam: 'Rabbim! Küçüklüğümde beni sevgiyle büyüttükleri gibi sen de anne babama merhamet eyle.',
      kaynak: 'İsrâ, 24',
    ),
    DuaItem(
      id: 'aile_huzuru',
      kategori: 'Aile & Hayat',
      baslik: 'Hayırlı Eş ve Evlat Duası',
      arapca: 'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا',
      okunus: 'Rabbenâ heb lenâ min ezvâcinâ ve zürriyyâtinâ kurrate a\'yünin vec\'alnâ lil-müttekîne imâmâ.',
      anlam: 'Rabbimiz! Bize eşlerimizden ve nesillerimizden göz aydınlığı olacak hayırlı kimseler bağışla ve bizi takva sahiplerine öncü kıl.',
      kaynak: 'Furkân, 74',
    ),
    DuaItem(
      id: 'eve_giris',
      kategori: 'Aile & Hayat',
      baslik: 'Eve Girerken Okunacak Dua',
      arapca: 'بِسْمِ اللَّهِ وَلَجْنَا وَبِسْمِ اللَّهِ خَرَجْنَا وَعَلَى رَبِّنَا تَوَكَّلْنَا',
      okunus: 'Bismillâhi velecnâ ve bismillâhi haracnâ ve alâ rabbinâ tevekkelnâ.',
      anlam: 'Allah\'ın adıyla girdik, Allah\'ın adıyla çıktık ve yalnızca Rabbimize tevekkül ettik.',
      kaynak: 'Ebû Dâvûd, Edeb 112',
    ),
    DuaItem(
      id: 'yemek_duasi',
      kategori: 'Aile & Hayat',
      baslik: 'Yemek Sonrası Şükür Duası',
      arapca: 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
      okunus: 'Elhamdülillâhillezî et\'amenâ ve sekânâ ve cealenâ müslimîn.',
      anlam: 'Bizi yediren, içiren ve bizi Müslümanlardan kılan Allah\'a hamd olsun.',
      kaynak: 'Ebû Dâvûd, Et\'ime 52',
    ),
    // RAMAZAN & İFTAR (4)
    DuaItem(
      id: 'iftar_duasi',
      kategori: 'Ramazan & İftar',
      baslik: 'İftar Duası',
      arapca: 'اللَّهُمَّ لَكَ صُمْتُ وَبِكَ آمَنْتُ وَعَلَيْكَ تَوَكَّلْتُ وَعَلَى رِزْقِكَ أَفْطَرْتُ',
      okunus: 'Allâhümme leke sumtü ve bike âmentü ve aleyke tevekkeltü ve alâ rızkıke eftartü.',
      anlam: 'Allah\'ım! Senin rızan için oruç tuttum, Sana inandım, Sana güvendim ve Senin verdiğin rızıkla orucumu açtım.',
      kaynak: 'Ebû Dâvûd, Sıyâm 22',
    ),
    DuaItem(
      id: 'iftar_susuzluk',
      kategori: 'Ramazan & İftar',
      baslik: 'İftar Sonrası Bereket Duası',
      arapca: 'ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
      okunus: 'Zehebez-zameü vebtelletil-urûku ve sebetel-ecru inşâallâh.',
      anlam: 'Susuzluk gitti, damarlar ıslandı ve inşallah orucun mükâfatı sabit oldu.',
      kaynak: 'Ebû Dâvûd, Sıyâm 22',
    ),
    DuaItem(
      id: 'kadir_gecesi',
      kategori: 'Ramazan & İftar',
      baslik: 'Kadir Gecesi Duası',
      arapca: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
      okunus: 'Allâhümme inneke afüvvün tühıbbül-afve fa\'fü annî.',
      anlam: 'Allah\'ım! Şüphesiz Sen çok affedicisin, affetmeyi seversin; beni de affet.',
      kaynak: 'Tirmizî, Deavât 84',
    ),
    DuaItem(
      id: 'sahur_niyet',
      kategori: 'Ramazan & İftar',
      baslik: 'Oruç Niyeti (Sahur)',
      arapca: 'نَوَيْتُ أَنْ أَصُومَ غَدًا لِلَّهِ تَعَالَى مِنْ شَهْرِ رَمَضَانَ',
      okunus: 'Niyet ettim Allah rızası için yarınki Ramazan orucunu tutmaya.',
      anlam: 'Yalnızca Allah rızası için Ramazan orucuna kalben ve dil ile niyet ettim.',
      kaynak: 'Ramazan Niyeti',
    ),
    // CUMA & KANDİL (3)
    DuaItem(
      id: 'uc_aylar',
      kategori: 'Cuma & Kandil',
      baslik: 'Üç Aylar Bereket Duası',
      arapca: 'اللَّهُمَّ بَارِكْ لَنَا فِي رَجَبَ وَشَعْبَانَ وَبَلِّغْنَا رَمَضَانَ',
      okunus: 'Allâhümme bârik lenâ fî Recebe ve Şa\'bâne ve belliğnâ Ramazân.',
      anlam: 'Allah\'ım! Receb ve Şaban aylarını bizim için mübarek kıl ve bizi Ramazan\'a ulaştır.',
      kaynak: 'Ahmed b. Hanbel, I, 259',
    ),
    DuaItem(
      id: 'cuma_duasi',
      kategori: 'Cuma & Kandil',
      baslik: 'Cuma Günü Huzur ve Hidayet Duası',
      arapca: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
      okunus: 'Allâhümme innî es\'elükel-hüdâ vet-tükâ vel-afâfe vel-ğınâ.',
      anlam: 'Allah\'ım! Senden hidayet, takva, iffet ve gönül zenginliği isterim.',
      kaynak: 'Müslim, Zikir 72',
    ),
    DuaItem(
      id: 'berat_kandil',
      kategori: 'Cuma & Kandil',
      baslik: 'Kandil Gecesi Mağfiret Duası',
      arapca: 'اللَّهُمَّ إِنِّي أَعُوذُ بِرِضَاكَ مِنْ سَخَطِكَ وَبِمُعَافَاتِكَ مِنْ عُقُوبَتِكَ',
      okunus: 'Allâhümme innî eûzü bi-rızâke min sehatike ve bi-muâfâtike min ukûbetik.',
      anlam: 'Allah\'ım! Gazabından rızana, cezandan affına ve Senden yine Sana sığınırım.',
      kaynak: 'Müslim, Salât 222',
    ),
    // TÖVBE & SALAVAT (4)
    DuaItem(
      id: 'salavat_serife',
      kategori: 'Tövbe & Salavat',
      baslik: 'Salavat-ı Şerife',
      arapca: 'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِ سَيِّدِنَا مُحَمَّدٍ',
      okunus: 'Allâhümme salli alâ seyyidinâ Muhammedin ve alâ âli seyyidinâ Muhammed.',
      anlam: 'Allah\'ım! Efendimiz Hz. Muhammed\'e ve ailesine salât ve selam eyle.',
      kaynak: 'Ahzâb, 56',
    ),
    DuaItem(
      id: 'hz_adem_tovbe',
      kategori: 'Tövbe & Salavat',
      baslik: 'Hz. Âdem\'in Tövbe Duası',
      arapca: 'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
      okunus: 'Rabbenâ zalemnâ enfüsenâ ve in lem tağfir lenâ ve terhamnâ lenekûnenne minel-hâsirîn.',
      anlam: 'Rabbimiz! Biz kendimize zulmettik. Eğer bizi bağışlamaz ve bize merhamet etmezsen, mutlaka ziyana uğrayanlardan oluruz.',
      kaynak: 'A\'râf, 23',
    ),
    DuaItem(
      id: 'istigfar_kisa',
      kategori: 'Tövbe & Salavat',
      baslik: 'Kapsamlı İstiğfar Duası',
      arapca: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ',
      okunus: 'Estağfirullâhel-azîmellezî lâ ilâhe illâ hüvel-hayyel-kayyûme ve etûbü ileyh.',
      anlam: 'Kendisinden başka ilah olmayan, daima diri ve her şeyi ayakta tutan yüce Allah\'tan bağışlanma diler ve O\'na tövbe ederim.',
      kaynak: 'Ebû Dâvûd, Vitir 26',
    ),
    DuaItem(
      id: 'salat_tuncina',
      kategori: 'Tövbe & Salavat',
      baslik: 'Salât-ı Münciye (Tüncînâ)',
      arapca: 'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ صَلَاةً تُنْجِينَا بِهَا مِنْ جَمِيعِ الْأَهْوَالِ وَالْآفَاتِ وَتَقْضِي لَنَا بِهَا جَمِيعَ الْحَاجَاتِ',
      okunus: 'Allâhümme salli alâ seyyidinâ Muhammedin salâten tüncînâ bihâ min cemîil-ehvâli vel-âfât, ve takdî lenâ bihâ cemîal-hâcât...',
      anlam: 'Allah\'ım! Efendimiz Muhammed\'e öyle bir rahmet eyle ki, onunla bizi bütün korku ve afetlerden kurtarasın, tüm ihtiyaçlarımızı gideresin.',
      kaynak: 'Geleneksel Salavat',
    ),
    // YOLCULUK (3)
    DuaItem(
      id: 'yolculuk',
      kategori: 'Yolculuk',
      baslik: 'Yolculuk Duası',
      arapca: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ',
      okunus: 'Sübhânellezî sahhara lenâ hâzâ ve mâ künnâ lehû mukrinîn ve innâ ilâ rabbinâ lemünkalibûn.',
      anlam: 'Bunu bizim hizmetimize veren Allah\'ı tesbih ederiz. Biz buna güç yetiremezdik. Şüphesiz biz Rabbimize döneceğiz.',
      kaynak: 'Zuhruf, 13-14',
    ),
    DuaItem(
      id: 'evden_cikis',
      kategori: 'Yolculuk',
      baslik: 'Evden Çıkarken Okunacak Dua',
      arapca: 'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      okunus: 'Bismillâhi tevekkeltü alallâh, lâ havle velâ kuvvete illâ billâh.',
      anlam: 'Allah\'ın adıyla çıkıyorum, Allah\'a tevekkül ettim. Güç ve kuvvet ancak Allah\'tandır.',
      kaynak: 'Ebû Dâvûd, Edeb 112',
    ),
    DuaItem(
      id: 'yolculuk_donus',
      kategori: 'Yolculuk',
      baslik: 'Yolculuktan Dönüş Duası',
      arapca: 'آيِبُونَ تَائِبُونَ عَابِدُونَ لِرَبِّنَا حَامِدُونَ',
      okunus: 'Âyibûne tâibûne âbidûne li-rabbinâ hâmidûn.',
      anlam: 'Tövbe ederek, kulluk ederek ve Rabbimize hamd ederek dönüyoruz.',
      kaynak: 'Müslim, Hac 425',
    ),
    // ÖZEL, HUTBE & HAŞR SURESİ (5)
    DuaItem(
      id: 'hasr_son_3',
      kategori: 'Sabah-Akşam',
      baslik: 'Haşr Suresi Son 3 Ayeti (Hüvallâhüllezî)',
      arapca:
          'هُوَ اللَّهُ الَّذِي لَا إِلَٰهَ إِلَّا هُوَ ۖ عَالِمُ الْغَيْبِ وَالشَّهَادَةِ ۖ هُوَ الرَّحْمَٰنُ الرَّحِيمُ ۝ هُوَ اللَّهُ الَّذِي لَا إِلَٰهَ إِلَّا هُوَ الْمَلِكُ الْقُدُّوسُ السَّلَامُ الْمُؤْمِنُ الْمُهَيْمِنُ الْعَزِيزُ الْجَبَّارُ الْمُتَكَبِّرُ ۚ سُبْحَانَ اللَّهِ عَمَّا يُشْرِكُونَ ۝ هُوَ اللَّهُ الْخَالِقُ الْبَارِئُ الْمُصَوِّرُ ۖ لَهُ الْأَسْمَاءُ الْحُسْنَىٰ ۚ يُسَبِّحُ لَهُ مَا فِي السَّمَاوَاتِ وَالْأَرْضِ ۖ وَهُوَ الْعَزِيزُ الْحَكِيمُ',
      okunus:
          "Hüvallâhüllezî lâ ilâhe illâ hû, âlimül-ğaybi veş-şehâdeti hüver-rahmânür-rahîm. Hüvallâhüllezî lâ ilâhe illâ hüvel-melikül-kuddûsüs-selâmül-mü'minül-müheyminül-azîzül-cebbârül-mütekebbir. Sübhânallâhi ammâ yüşrikûn. Hüvallâhül-hâlikul-bâriül-musavviru lehül-esmâül-hüsnâ. Yüsebbihu lehû mâ fis-semâvâti vel-ardı ve hüvel-azîzül-hakîm.",
      anlam:
          "O, kendisinden başka ilah bulunmayan Allah'tır. Görülmeyeni de görüleni de bilendir. O, Rahmân ve Rahîm'dir. O, Melik, Kuddûs, Selâm, Mü'min, Müheymin, Azîz, Cebbâr ve Mütekebbir'dir. O, yaratan, yoktan var eden, şekil veren Allah'tır. En güzel isimler O'nundur.",
      kaynak: 'Haşr Suresi, 22-24 (Sabah-Akşam Okunur)',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/dua_hoca_hasr_22_24.mp3',
    ),
    DuaItem(
      id: 'cenaze_duasi',
      kategori: 'Özel & Hutbe',
      baslik: 'Cenaze Namazı Duası',
      arapca:
          'اللَّهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَشَاهِدِنَا وَغَائِبِنَا وَكَبِيرِنَا وَصَغِيرِنَا وَذَكَرِنَا وَأُنْثَانَا اللَّهُمَّ مَنْ أَحْيَيْتَهُ مِنَّا فَأَحْيِهِ عَلَى الْإِسْلَامِ وَمَنْ تَوَفَّيْتَهُ مِنَّا فَتَوَفَّهُ عَلَى الْإِيمَانِ',
      okunus:
          'Allâhümmağfir li-hayyinâ ve meyyitinâ ve şâhidinâ ve ğâibinâ ve kebîrinâ ve sağîrinâ ve zekerinâ ve ünsânâ. Allâhümme men ahyeytehû minnâ fe-ahyihî alel-İslâm, ve men teveffeytehû minnâ fe-teveffehû alel-îmân.',
      anlam:
          "Allah'ım! Dirimizi, ölümüzü, burada bulunanımızı, bulunmayanımızı, büyüğümüzü, küçüğümüzü, erkeğimizi ve kadınımızı bağışla. Bizden yaşattığını İslam üzere yaşat, vefat ettirdiğini iman üzere vefat ettir. (Cenaze yetişkin ise ayrıca mağfiret ve rahmet duası eklenir.)",
      kaynak: 'Ebû Dâvûd, Cenâiz 56 • Tirmizî, Cenâiz 38',
    ),
    DuaItem(
      id: 'nikah_duasi',
      kategori: 'Özel & Hutbe',
      baslik: 'Nikâh Duası',
      arapca:
          'بَارَكَ اللَّهُ لَكُمَا وَبَارَكَ عَلَيْكُمَا وَجَمَعَ بَيْنَكُمَا فِي خَيْرٍ ۝ اللَّهُمَّ أَلِّفْ بَيْنَهُمَا كَمَا أَلَّفْتَ بَيْنَ آدَمَ وَحَوَّاءَ وَاجْعَلْ بَيْنَهُمَا مَوَدَّةً وَرَحْمَةً وَسَكِينَةً',
      okunus:
          "Bârekallâhü lekümâ ve bâreke aleykümâ ve cemea beynekümâ fî hayr. Allâhümme ellif beynehümâ kemâ ellefte beyne Âdeme ve Havvâe vec'al beynehümâ meveddeten ve rahmeten ve sekîneten.",
      anlam:
          "Allah ikiniz için mübarek kılsın, üzerinize bereket indirsin ve sizi hayır üzere birleştirsin. Allah'ım! Hz. Âdem ile Hz. Havvâ'nın arasını kaynaştırdığın gibi bu çiftin arasına da sevgi, merhamet, huzur ve bereket ihsan eyle.",
      kaynak: 'Ebû Dâvûd, Nikâh 36 • Rûm, 21',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/dua_hoca_nikah.mp3',
    ),
    DuaItem(
      id: 'sofra_duasi',
      kategori: 'Özel & Hutbe',
      baslik: 'Sofra (Yemek) Duası',
      arapca:
          'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مِنَ الْمُسْلِمِينَ ۝ اللَّهُمَّ بَارِكْ لَنَا فِيمَا رَزَقْتَنَا وَقِنَا عَذَابَ النَّارِ',
      okunus:
          "Elhamdülillâhillezî et'amenâ ve sekânâ ve cealenâ minel-müslimîn. Allâhümme bârik lenâ fîmâ razaktenâ ve kınâ azâben-nâr. (Elhamdülillah, Elhamdülillah, Elhamdülillâhi Rabbil-âlemîn...)",
      anlam:
          "Bizi yediren, içiren ve Müslümanlardan kılan Allah'a hamd olsun. Allah'ım! Bize verdiğin rızkı bereketli kıl, soframızdan helâl nimeti, hanemizden huzuru eksik etme ve bizi ateş azabından koru. Âmin.",
      kaynak: "Ebû Dâvûd, Et'ime 52 • Geleneksel Sofra Duası",
    ),
    DuaItem(
      id: 'cuma_hutbesi_duasi',
      kategori: 'Özel & Hutbe',
      baslik: 'Cuma Hutbesi Duaları (Hamdele & Nahl 90)',
      arapca:
          'إِنَّ اللَّهَ يَأْمُرُ بِالْعَدْلِ وَالْإِحْسَانِ وَإِيتَاءِ ذِي الْقُرْبَىٰ وَيَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ وَالْبَغْيِ ۚ يَعِظُكُمْ لَعَلَّكُمْ تَذَكَّرُونَ',
      okunus:
          "İnnallâhe ye'muru bil-adli vel-ihsâni ve îtâi zil-kurbâ ve yenhâ anil-fahşâi vel-münkeri vel-bağy, yeızuküm lealleküm tezekkerûn. (İki hutbe arası: Estağfirullâhel-azîm lî ve leküm ve li-sâiril-müslimîn.)",
      anlam:
          'Şüphesiz Allah adaleti, iyilik yapmayı, yakınlara yardım etmeyi emreder; hayâsızlığı, fenalığı ve azgınlığı yasaklar. O, düşünüp tutasınız diye size öğüt verir.',
      kaynak: 'Nahl Suresi, 90 (Cuma Hutbesi Son Ayeti)',
    ),
  ];

  static const _varsayilanZikirler = [
    ('Sübhanallah', 33),
    ('Elhamdülillah', 33),
    ('Allahu Ekber', 33),
    ('Lâ ilâhe illallah', 100),
    ('Estağfirullah', 100),
    ('Salavat-ı Şerife', 100),
  ];

  final Set<String> _favoriler = {};
  List<(String, int)> _zikirler = List.of(_varsayilanZikirler);
  String _seciliKategori = 'Tümü';
  String _arama = '';

  int _seciliZikir = 0;
  int _sayac = 0;
  int _toplam = 0;
  bool _basili = false;
  int _tesbihTema = 0;
  final AudioPlayer _tesbihPlayer = AudioPlayer();
  static const _tesbihTemalari = [
    ('Kuka Ahşap', Color(0xFF7B4320), Color(0xFF3E1E0B), Color(0xFFD7A06A)),
    ('Kehribar', Color(0xFFD98A1A), Color(0xFF7A4406), Color(0xFFFFE082)),
    ('Zümrüt', Color(0xFF0E7A62), Color(0xFF05382C), Color(0xFF6EE7B7)),
    ('Oltu Siyah', Color(0xFF374151), Color(0xFF111827), Color(0xFF9CA3AF)),
  ];
  bool _sesAcik = true;
  bool _titresimAcik = true;

  @override
  void dispose() {
    _tesbihPlayer.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _tesbihPlayer.setPlayerMode(PlayerMode.lowLatency);
    _tesbihPlayer.setAudioContext(AudioContext(
      android: const AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.assistanceSonification,
        audioFocus: AndroidAudioFocus.none,
      ),
    ));
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final ozelJson = prefs.getString('ozel_zikirler');
    final liste = List<(String, int)>.of(_varsayilanZikirler);
    if (ozelJson != null) {
      try {
        for (final e in jsonDecode(ozelJson) as List) {
          final m = e as Map<String, dynamic>;
          liste.add((m['ad'] as String, m['hedef'] as int));
        }
      } catch (_) {}
    }

    setState(() {
      _favoriler
        ..clear()
        ..addAll(prefs.getStringList('favori_dualar') ?? []);
      _zikirler = liste;
      _sayac = prefs.getInt('zikir_sayac') ?? 0;
      _toplam = prefs.getInt('zikir_toplam') ?? 0;
      _sesAcik = prefs.getBool('zikir_ses') ?? true;
      _titresimAcik = prefs.getBool('zikir_titresim') ?? true;
    });
  }

  Future<void> _favoriDegistir(String id) async {
    setState(() {
      if (_favoriler.contains(id)) {
        _favoriler.remove(id);
      } else {
        _favoriler.add(id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favori_dualar', _favoriler.toList());
  }

  Future<void> _zikirKaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('zikir_sayac', _sayac);
    await prefs.setInt('zikir_toplam', _toplam);
    await prefs.setBool('zikir_ses', _sesAcik);
    await prefs.setBool('zikir_titresim', _titresimAcik);
  }

  Future<void> _ozelZikirEkle() async {
    final adCtrl = TextEditingController();
    final hedefCtrl = TextEditingController(text: '33');
    final sonuc = await showDialog<(String, int)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Özel Zikir Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: adCtrl,
              decoration: const InputDecoration(
                labelText: 'Zikir Adı',
                hintText: 'Örn: Yâ Latîf',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hedefCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hedef Sayısı',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              final ad = adCtrl.text.trim();
              final hedef = int.tryParse(hedefCtrl.text.trim()) ?? 33;
              if (ad.isNotEmpty && hedef > 0) {
                Navigator.pop(ctx, (ad, hedef));
              }
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    if (sonuc == null) return;
    setState(() {
      _zikirler.add(sonuc);
      _seciliZikir = _zikirler.length - 1;
      _sayac = 0;
    });
    final prefs = await SharedPreferences.getInstance();
    final ozeller = _zikirler.skip(_varsayilanZikirler.length).map((z) => {'ad': z.$1, 'hedef': z.$2}).toList();
    await prefs.setString('ozel_zikirler', jsonEncode(ozeller));
    await _zikirKaydet();
  }

  Future<void> _zikirArtir() async {
    final hedef = _zikirler[_seciliZikir].$2;
    final yeniSayac = _sayac + 1;
    final turTamamlandi = yeniSayac % hedef == 0;
    if (!mounted) return;
    setState(() {
      _sayac = yeniSayac;
      _toplam++;
      _basili = true;
    });
    // Gerçek Android SoundPool ahşap tesbih sesi ve yerel Vibrator titreşimi (sıfır gecikme)
    if (_sesAcik || _titresimAcik) {
      WidgetServisi.tesbihGeriBildirim(
        ses: _sesAcik,
        titresim: _titresimAcik,
        guclu: turTamamlandi,
      );
    }
    if (_titresimAcik) {
      if (turTamamlandi) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
    await _zikirKaydet();
    await Future.delayed(const Duration(milliseconds: 90));
    if (mounted) setState(() => _basili = false);
  }

  Future<void> _zikirGeriAl() async {
    if (_sayac <= 0) return;
    setState(() {
      _sayac--;
      if (_toplam > 0) _toplam--;
    });
    await _zikirKaydet();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final kategoriler = [
      'Tümü',
      'Sesli Dualar', 'Favoriler',
      'Namaz Duaları',
      'Sabah-Akşam',
      'Şifa & Huzur',
      'Rızık & Başarı',
      'Aile & Hayat',
      'Ramazan & İftar',
      'Cuma & Kandil',
      'Tövbe & Salavat',
      'Yolculuk',
      'Özel & Hutbe',
      if (IcerikServisi.hisnDualar.isNotEmpty) "Hisnü'l-Müslim",
    ];
    final mevcutIdler = _dualar.map((e) => e.id).toSet();
    final uzaklar = [...IcerikServisi.ekDualar, ...IcerikServisi.hisnDualar];
    final tumDualar = [
      ..._dualar,
      ...uzaklar
          .where((u) => mevcutIdler.add(u.id))
          .map(
            (u) => DuaItem(
              id: u.id,
              kategori: u.kategori,
              baslik: u.baslik,
              arapca: u.arapca,
              okunus: u.okunus,
              anlam: u.anlam,
              kaynak: u.kaynak,
              sesUrl: u.sesUrl,
            ),
          ),
    ];
    final q = _arama.trim().toLowerCase();
    final filtreliDualar = tumDualar.where((d) {
      final sesliMi = DuaSesServisi.gercekHocaSesiVarMi(
        id: d.id,
        baslik: d.baslik,
        arapca: d.arapca,
        sesUrl: d.sesUrl,
      );
      final katUygun = _seciliKategori == 'Tümü'
          ? true
          : (_seciliKategori == 'Sesli Dualar'
              ? sesliMi
              : (_seciliKategori == 'Favoriler'
                  ? _favoriler.contains(d.id)
                  : d.kategori == _seciliKategori));
      if (!katUygun) return false;
      if (q.isEmpty) return true;
      return d.baslik.toLowerCase().contains(q) ||
          d.anlam.toLowerCase().contains(q) ||
          d.okunus.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        final sa = DuaSesServisi.gercekHocaSesiVarMi(
          id: a.id,
          baslik: a.baslik,
          arapca: a.arapca,
          sesUrl: a.sesUrl,
        )
            ? 0
            : 1;
        final sb = DuaSesServisi.gercekHocaSesiVarMi(
          id: b.id,
          baslik: b.baslik,
          arapca: b.arapca,
          sesUrl: b.sesUrl,
        )
            ? 0
            : 1;
        return sa.compareTo(sb);
      });

    final (zAd, hedef) = _zikirler[_seciliZikir.clamp(0, _zikirler.length - 1)];
    final ilerleme = ((_sayac % hedef) / hedef).clamp(0.0, 1.0);
    final tur = _sayac ~/ hedef;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: Color(0xFFE5C158)),
              SizedBox(width: 8),
              Text('Dualar & Zikirmatik', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ],
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Duaları internetten güncelle',
              onPressed: () async {
                await IcerikServisi.guncelle(zorla: true);
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('İçerikler kontrol edildi.')),
                  );
                }
              },
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.menu_book_outlined),
                text: 'Dualar (${tumDualar.length})',
              ),
              const Tab(icon: Icon(Icons.fingerprint), text: 'Zikirmatik'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Dua başlığı veya anlamı ara...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _arama = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over_rounded,
                          size: 16,
                          color: Color(0xFFE5C158),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            IcerikServisi.aylikAnlaticiBandi,
                            style: TextStyle(
                              fontSize: 11.2,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Row(
                    children: kategoriler.map((k) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(k),
                          selected: _seciliKategori == k,
                          onSelected: (_) => setState(() => _seciliKategori = k),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Expanded(
                  child: filtreliDualar.isEmpty
                      ? const Center(child: Text('Aramanıza uygun dua bulunamadı.'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtreliDualar.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final d = filtreliDualar[i];
                            final fav = _favoriler.contains(d.id);
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          d.baslik,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      if (DuaSesServisi.gercekHocaSesiVarMi(
                                        id: d.id,
                                        baslik: d.baslik,
                                        arapca: d.arapca,
                                        sesUrl: d.sesUrl,
                                      ))
                                        Padding(
                                          padding: const EdgeInsets.only(right: 4),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(20),
                                            onTap: () async {
                                              await DuaSesServisi.calVeyaDurdur(
                                                id: d.id,
                                                baslik: d.baslik,
                                                arapca: d.arapca,
                                                sesUrl: d.sesUrl,
                                                onBitti: () {
                                                  if (mounted) setState(() {});
                                                },
                                              );
                                              if (mounted) setState(() {});
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 220),
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 11,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: DuaSesServisi.calanId == d.id
                                                      ? const [Color(0xFFD97706), Color(0xFFB45309)]
                                                      : const [Color(0xFF0B5D4B), Color(0xFF0F7660)],
                                                ),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(
                                                  color: const Color(0xFFE5C158).withValues(alpha: 0.7),
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: (DuaSesServisi.calanId == d.id
                                                            ? const Color(0xFFD97706)
                                                            : const Color(0xFF0B5D4B))
                                                        .withValues(alpha: 0.30),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    DuaSesServisi.calanId == d.id
                                                        ? Icons.pause_rounded
                                                        : Icons.play_arrow_rounded,
                                                    size: 16,
                                                    color: const Color(0xFFFDE68A),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    DuaSesServisi.calanId == d.id ? 'Durdur' : 'Dinle',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Kart olarak paylaş',
                                        onPressed: () => paylasimKartiGoster(
                                          context: context,
                                          kategori: d.baslik,
                                          arapca: d.arapca,
                                          metin: d.anlam,
                                          kaynak: d.kaynak,
                                        ),
                                        icon: const Icon(Icons.share, size: 19),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Favoriye ekle',
                                        onPressed: () => _favoriDegistir(d.id),
                                        icon: Icon(
                                          fav
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: fav ? Colors.redAccent : null,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Metni kopyala',
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text:
                                                  '${d.baslik}\n${d.arapca}\n${d.okunus}\nAnlamı: ${d.anlam} (${d.kaynak})',
                                            ),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text('Dua kopyalandı.'),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.copy, size: 19),
                                      ),
                                    ],
                                  ),
                                  if (d.arapca.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      d.arapca,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        fontFamily: 'MushafNaskh',
                                        fontSize: 23,
                                        height: 1.9,
                                      ),
                                    ),
                                  ],
                                  if (d.okunus.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      d.okunus,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(d.anlam),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Kaynak: ${d.kaynak}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                children: [
                  // Sade ve estetik tek satırlık üst kontrol çubuğu
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              showModalBottomSheet<void>(
                                context: context,
                                showDragHandle: true,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                                ),
                                builder: (sCtx) => StatefulBuilder(
                                  builder: (sCtx, setSheet) => SafeArea(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'Zikir Seçimi',
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              ...List.generate(_zikirler.length, (i) {
                                                final (ad, h) = _zikirler[i];
                                                return ChoiceChip(
                                                  label: Text('$ad ($h)'),
                                                  selected: _seciliZikir == i,
                                                  onSelected: (_) {
                                                    setState(() {
                                                      _seciliZikir = i;
                                                      _sayac = 0;
                                                    });
                                                    _zikirKaydet();
                                                    Navigator.pop(sCtx);
                                                  },
                                                );
                                              }),
                                              ActionChip(
                                                avatar: const Icon(Icons.add_rounded, size: 18),
                                                label: const Text('Özel Zikir'),
                                                onPressed: () {
                                                  Navigator.pop(sCtx);
                                                  _ozelZikirEkle();
                                                },
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 18),
                                          const Text(
                                            'Tesbih Taşı & Rengi',
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: List.generate(_tesbihTemalari.length, (ti) {
                                              final (tAd, tAna, _, _) = _tesbihTemalari[ti];
                                              return ChoiceChip(
                                                avatar: CircleAvatar(backgroundColor: tAna, radius: 8),
                                                label: Text(tAd),
                                                selected: _tesbihTema == ti,
                                                onSelected: (_) {
                                                  setState(() => _tesbihTema = ti);
                                                  setSheet(() {});
                                                },
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: _tesbihTemalari[_tesbihTema].$2.withValues(alpha: 0.25),
                                  child: Icon(
                                    Icons.tune_rounded,
                                    size: 18,
                                    color: _tesbihTemalari[_tesbihTema].$4,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        zAd,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        'Hedef: $hedef • Tur: $tur • Değiştir',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: _sesAcik ? 'Sesi Kapat' : 'Sesi Aç',
                          onPressed: () {
                            setState(() => _sesAcik = !_sesAcik);
                            _zikirKaydet();
                          },
                          icon: Icon(
                            _sesAcik ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                            color: _sesAcik ? const Color(0xFFE5C158) : cs.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          tooltip: _titresimAcik ? 'Titreşimi Kapat' : 'Titreşimi Aç',
                          onPressed: () {
                            setState(() => _titresimAcik = !_titresimAcik);
                            _zikirKaydet();
                          },
                          icon: Icon(
                            Icons.vibration_rounded,
                            color: _titresimAcik ? const Color(0xFFE5C158) : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    zAd,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: Theme.of(context).brightness == Brightness.dark
                            ? const [Color(0xFF102822), Color(0xFF0A1B17)]
                            : const [Color(0xFFF3EFE2), Color(0xFFEAE3CE)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'Hedef: $hedef  •  Kalan: ${hedef - (_sayac % hedef)}  •  $tur. Tur',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFF0B5D4B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: _zikirArtir,
                    onVerticalDragEnd: (det) {
                      if ((det.primaryVelocity ?? 0) > 120) _zikirArtir();
                    },
                    child: AnimatedScale(
                      scale: _basili ? 0.95 : 1.0,
                      duration: const Duration(milliseconds: 80),
                      child: SizedBox(
                        width: 264,
                        height: 264,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(264, 264),
                              painter: _TesbihHalkaPainter(
                                sayac: _sayac,
                                boncukSayisi: hedef <= 33 ? hedef : 33,
                                basili: _basili,
                                koyu: Theme.of(context).brightness ==
                                    Brightness.dark,
                                anaRenk: _tesbihTemalari[_tesbihTema].$2,
                                koyuRenk: _tesbihTemalari[_tesbihTema].$3,
                                parlakRenk: _tesbihTemalari[_tesbihTema].$4,
                              ),
                            ),
                            SizedBox(
                              width: 196,
                              height: 196,
                              child: CircularProgressIndicator(
                                value: hedef > 0 ? ((_sayac % hedef) / hedef).clamp(0.0, 1.0) : 0.0,
                                strokeWidth: 4.5,
                                backgroundColor: const Color(0xFFE5C158).withValues(alpha: 0.14),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE5C158)),
                              ),
                            ),
                            Container(
                              width: 174,
                              height: 174,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  center: const Alignment(-0.3, -0.35),
                                  colors: [
                                    _tesbihTemalari[_tesbihTema].$2,
                                    _tesbihTemalari[_tesbihTema].$3,
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(0xFFE5C158).withValues(alpha: 0.85),
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _tesbihTemalari[_tesbihTema].$2.withValues(alpha: 0.42),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.38),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$_sayac',
                                    style: const TextStyle(
                                      fontSize: 50,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    'DOKUN / ÇEK',
                                    style: TextStyle(
                                      color: Color(0xFFFFE082),
                                      letterSpacing: 1.6,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: _sayac > 0 ? _zikirGeriAl : null,
                          icon: const Icon(Icons.undo_rounded, size: 18),
                          label: const Text('Geri Al'),
                        ),
                        Text(
                          'Toplam: $_toplam',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _sayac == 0
                              ? null
                              : () async {
                                  final onay = await showDialog<bool>(
                                    context: context,
                                    builder: (dCtx) => AlertDialog(
                                      title: const Text('Sayacı Sıfırla'),
                                      content: const Text('Mevcut zikir sayacını sıfırlamak istiyor musunuz?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(dCtx, false),
                                          child: const Text('İptal'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.pop(dCtx, true),
                                          child: const Text('Sıfırla'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (onay == true) {
                                    setState(() => _sayac = 0);
                                    _zikirKaydet();
                                  }
                                },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Sıfırla'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _TesbihHalkaPainter extends CustomPainter {
  final int sayac;
  final int boncukSayisi;
  final bool basili;
  final bool koyu;
  final Color anaRenk;
  final Color koyuRenk;
  final Color parlakRenk;

  const _TesbihHalkaPainter({
    required this.sayac,
    required this.boncukSayisi,
    required this.basili,
    required this.koyu,
    required this.anaRenk,
    required this.koyuRenk,
    required this.parlakRenk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 16;
    final adet = boncukSayisi.clamp(12, 33);
    final kaymaAcisi = (sayac % adet) * (2 * math.pi / adet);

    // Örgülü ibrişim tespih ipi
    final ip = Paint()
      ..color = parlakRenk.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(c, r, ip);

    // Üst İmame (tepe taşı)
    final imamePos = Offset(c.dx, c.dy - r);
    final imameRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: imamePos, width: 14, height: 22),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      imameRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [parlakRenk, anaRenk, koyuRenk],
        ).createShader(imameRect.outerRect),
    );

    // 3D Parlak Ahşap/Kehribar Tespih Taneleri
    for (int i = 0; i < adet; i++) {
      final aci = -math.pi / 2 + (2 * math.pi * i / adet) + kaymaAcisi;
      final p = Offset(c.dx + r * math.cos(aci), c.dy + r * math.sin(aci));
      final cekilenTane = i == 0;
      final yaricap = cekilenTane ? (basili ? 10.5 : 9.2) : 7.2;

      // Gölge
      canvas.drawCircle(
        p.translate(1.5, 2.2),
        yaricap,
        Paint()..color = Colors.black.withValues(alpha: koyu ? 0.45 : 0.22),
      );

      // 3D Küre Gradyanı
      final beadPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.85,
          colors: cekilenTane
              ? [const Color(0xFFFFF8E1), const Color(0xFFF0C75E), anaRenk]
              : [parlakRenk, anaRenk, koyuRenk],
        ).createShader(Rect.fromCircle(center: p, radius: yaricap));
      canvas.drawCircle(p, yaricap, beadPaint);

      // Işık parlaması (specular highlight)
      canvas.drawCircle(
        p.translate(-yaricap * 0.28, -yaricap * 0.28),
        yaricap * 0.26,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TesbihHalkaPainter oldDelegate) =>
      oldDelegate.sayac != sayac ||
      oldDelegate.basili != basili ||
      oldDelegate.boncukSayisi != boncukSayisi ||
      oldDelegate.anaRenk != anaRenk ||
      oldDelegate.koyu != koyu;
}
