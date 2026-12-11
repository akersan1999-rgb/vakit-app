import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'paylasim_karti.dart';

class DuaItem {
  final String id;
  final String kategori;
  final String baslik;
  final String arapca;
  final String okunus;
  final String anlam;
  final String kaynak;

  const DuaItem({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.arapca,
    required this.okunus,
    required this.anlam,
    required this.kaynak,
  });
}

class DualarEkrani extends StatefulWidget {
  const DualarEkrani({super.key});

  @override
  State<DualarEkrani> createState() => _DualarEkraniState();
}

class _DualarEkraniState extends State<DualarEkrani> {
  static const _dualar = [
    // NAMAZ
    DuaItem(
      id: 'subhaneke',
      kategori: 'Namaz',
      baslik: 'Sübhâneke Duası',
      arapca: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
      okunus: 'Sübhânekellâhümme ve bi hamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe ğayrük.',
      anlam: 'Allah\'ım! Seni her türlü eksiklikten tenzih eder, sana hamd ederim. Senin adın mübarektir, şanın yücedir. Senden başka ilah yoktur.',
      kaynak: 'Ebû Dâvûd, Salât 121',
    ),
    DuaItem(
      id: 'ettehiyyatu',
      kategori: 'Namaz',
      baslik: 'Ettehiyyâtü Duası',
      arapca: 'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
      okunus: 'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühen-nebiyyü ve rahmetullâhi ve berekâtüh. Esselâmü aleynâ ve alâ ibâdillâhis-sâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
      anlam: 'Her türlü saygı, dualar ve güzel sözler Allah\'a mahsustur. Ey Peygamber! Allah\'ın selamı, rahmeti ve bereketi senin üzerine olsun. Selam bize ve Allah\'ın salih kullarına olsun.',
      kaynak: 'Buhârî, Ezân 148',
    ),
    DuaItem(
      id: 'rabbena',
      kategori: 'Namaz',
      baslik: 'Rabbenâ Âtinâ Duası',
      arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      okunus: 'Rabbenâ âtinâ fid-dünyâ haseneten ve fil-âhireti haseneten ve kınâ azâben-nâr.',
      anlam: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
      kaynak: 'Bakara, 201',
    ),
    DuaItem(
      id: 'rabbenagfirli',
      kategori: 'Namaz',
      baslik: 'Rabbenağfirlî Duası',
      arapca: 'رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
      okunus: 'Rabbenağfirlî ve li-vâlideyye ve lil-mü\'minîne yevme yekûmül-hisâb.',
      anlam: 'Rabbimiz! Hesap görülecek günde beni, anne babamı ve bütün müminleri bağışla.',
      kaynak: 'İbrâhîm, 41',
    ),
    DuaItem(
      id: 'namaz_sonrasi',
      kategori: 'Namaz',
      baslik: 'Namaz Sonrası Selâm Duası',
      arapca: 'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      okunus: 'Allâhümme entes-selâmü ve minkes-selâm, tebârekte yâ zel-celâli vel-ikrâm.',
      anlam: 'Allah\'ım! Selam Sensin, esenlik ve huzur Sendendir. Ey celâl ve ikram sahibi, Sen ne yücesin!',
      kaynak: 'Müslim, Mesâcid 135',
    ),
    // SABAH-AKŞAM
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
      anlam: 'Allah\'ım! Sen benim Rabbimsin, Senden başka ilah yoktur. Beni Sen yarattın ve ben Senin kulunum. Gücüm yettiğince Sana verdiğim sözde duruyorum. İşlediğim kötülüklerden Sana sığınırım. Nimetini itiraf ediyor, günahımı da ikrar ediyorum; beni bağışla, günahları ancak Sen bağışlarsın.',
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
    // ŞİFA & HUZUR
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
    // RIZIK & İLİM
    DuaItem(
      id: 'ilim',
      kategori: 'Rızık & İlim',
      baslik: 'İlim ve Hikmet Duası',
      arapca: 'رَبِّ زِدْنِي عِلْمًا',
      okunus: 'Rabbi zidnî ilmen.',
      anlam: 'Rabbim! İlmimi artır.',
      kaynak: 'Tâhâ, 114',
    ),
    DuaItem(
      id: 'helal_rizik',
      kategori: 'Rızık & İlim',
      baslik: 'Helâl Rızık ve Borçtan Kurtulma Duası',
      arapca: 'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ',
      okunus: 'Allâhümmekfinî bi-helâlike an harâmike ve ağninî bi-fadlike ammen sivâk.',
      anlam: 'Allah\'ım! Helâl rızkınla beni haramdan koru ve lütfunla beni Senden başkasına muhtaç etme.',
      kaynak: 'Tirmizî, Deavât 110',
    ),
    DuaItem(
      id: 'sinav_is',
      kategori: 'Rızık & İlim',
      baslik: 'Sınav ve İş Başlangıcı Duası',
      arapca: 'رَبِّ يَسِّرْ وَلَا تُعَسِّرْ رَبِّ تَمِّمْ بِالْخَيْرِ',
      okunus: 'Rabbi yessir velâ tüassir, rabbi temmim bil-hayr.',
      anlam: 'Rabbim! Kolaylaştır, zorlaştırma; Rabbim, hayırla sonuçlandır.',
      kaynak: 'Geleneksel İlim Duası',
    ),
    DuaItem(
      id: 'bereket',
      kategori: 'Rızık & İlim',
      baslik: 'Faydalı İlim ve Bereket Duası',
      arapca: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا',
      okunus: 'Allâhümme innî es\'elüke ilmen nâfian ve rızkan tayyiben ve amelen mütekabbelâ.',
      anlam: 'Allah\'ım! Senden faydalı ilim, temiz ve helâl rızık ve kabul olunmuş amel isterim.',
      kaynak: 'İbn Mâce, İkâme 32',
    ),
    // AİLE & HAYAT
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
    // YOLCULUK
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
  ];

  static const _hazirZikirler = [
    ('Sübhanallah', 33),
    ('Elhamdülillah', 33),
    ('Allahu Ekber', 33),
    ('Lâ ilâhe illallah', 100),
    ('Estağfirullah', 100),
    ('Salavat-ı Şerife', 100),
  ];

  final Set<String> _favoriler = {};
  String _seciliKategori = 'Tümü';

  int _seciliZikir = 0;
  int _sayac = 0;
  int _toplam = 0;
  bool _basili = false;
  bool _sesAcik = true;
  bool _titresimAcik = true;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _favoriler
        ..clear()
        ..addAll(prefs.getStringList('favori_dualar') ?? []);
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

  Future<void> _zikirArtir() async {
    final hedef = _hazirZikirler[_seciliZikir].$2;
    setState(() {
      _sayac++;
      _toplam++;
      _basili = true;
    });
    if (_sesAcik) SystemSound.play(SystemSoundType.click);
    if (_titresimAcik) {
      if (_sayac % hedef == 0) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    await _zikirKaydet();
    await Future.delayed(const Duration(milliseconds: 85));
    if (mounted) setState(() => _basili = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final kategoriler = [
      'Tümü',
      'Favoriler',
      'Namaz',
      'Sabah-Akşam',
      'Şifa & Huzur',
      'Rızık & İlim',
      'Aile & Hayat',
      'Yolculuk',
    ];
    final filtreliDualar = _dualar.where((d) {
      if (_seciliKategori == 'Tümü') return true;
      if (_seciliKategori == 'Favoriler') return _favoriler.contains(d.id);
      return d.kategori == _seciliKategori;
    }).toList();

    final (zAd, hedef) = _hazirZikirler[_seciliZikir];
    final ilerleme = ((_sayac % hedef) / hedef).clamp(0.0, 1.0);
    final tur = _sayac ~/ hedef;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dualar & Zikirmatik'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Dualar (24)'),
              Tab(icon: Icon(Icons.fingerprint), text: 'Zikirmatik'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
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
                      ? const Center(child: Text('Bu kategoride henüz dua yok.'))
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
                                  const SizedBox(height: 8),
                                  Text(
                                    d.arapca,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      height: 1.75,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    d.okunus,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontStyle: FontStyle.italic),
                                  ),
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
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_hazirZikirler.length, (i) {
                        final (ad, h) = _hazirZikirler[i];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('$ad ($h)'),
                            selected: _seciliZikir == i,
                            onSelected: (_) {
                              setState(() {
                                _seciliZikir = i;
                                _sayac = 0;
                              });
                              _zikirKaydet();
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilterChip(
                        avatar: Icon(
                          _sesAcik ? Icons.volume_up : Icons.volume_off,
                          size: 18,
                        ),
                        label: const Text('Ses'),
                        selected: _sesAcik,
                        onSelected: (v) {
                          setState(() => _sesAcik = v);
                          _zikirKaydet();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(Icons.vibration, size: 18),
                        label: const Text('Titreşim'),
                        selected: _titresimAcik,
                        onSelected: (v) {
                          setState(() => _titresimAcik = v);
                          _zikirKaydet();
                        },
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(Icons.refresh, size: 18),
                        label: const Text('Sıfırla'),
                        onPressed: () {
                          setState(() => _sayac = 0);
                          _zikirKaydet();
                        },
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    zAd,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text('Hedef: $hedef  •  Tur: $tur'),
                  const SizedBox(height: 22),
                  GestureDetector(
                    onTap: _zikirArtir,
                    child: AnimatedScale(
                      scale: _basili ? 0.93 : 1.0,
                      duration: const Duration(milliseconds: 85),
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 220,
                              height: 220,
                              child: CircularProgressIndicator(
                                value:
                                    ilerleme == 0 && _sayac > 0 ? 1.0 : ilerleme,
                                strokeWidth: 11,
                                backgroundColor: cs.surfaceContainerHighest,
                              ),
                            ),
                            Container(
                              width: 182,
                              height: 182,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: cs.primary.withValues(alpha: 0.35),
                                    blurRadius: 18,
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
                                      fontSize: 52,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    'DOKUN',
                                    style: TextStyle(
                                      color: Color(0xFFE8D5A3),
                                      letterSpacing: 2,
                                      fontSize: 12,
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
                  Text(
                    'Toplam zikir: $_toplam',
                    style: Theme.of(context).textTheme.titleMedium,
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
