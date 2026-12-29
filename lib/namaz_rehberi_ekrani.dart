import 'package:flutter/material.dart';

class _AbdestAdim {
  final int no;
  final String baslik;
  final String hukum;
  final bool farzMi;
  final String aciklama;
  final String gorselYol;

  const _AbdestAdim({
    required this.no,
    required this.baslik,
    required this.hukum,
    required this.farzMi,
    required this.aciklama,
    required this.gorselYol,
  });
}

class _NamazAdim {
  final int no;
  final String baslik;
  final String aciklama;
  final String okunanArapca;
  final String okunanTurkce;
  final String anlami;
  final String gorselYol;

  const _NamazAdim({
    required this.no,
    required this.baslik,
    required this.aciklama,
    required this.okunanArapca,
    required this.okunanTurkce,
    required this.anlami,
    required this.gorselYol,
  });
}

class _NamazDuasi {
  final String ad;
  final String neredeOkunur;
  final String arapca;
  final String okunus;
  final String anlam;

  const _NamazDuasi({
    required this.ad,
    required this.neredeOkunur,
    required this.arapca,
    required this.okunus,
    required this.anlam,
  });
}

class _RekatBilgi {
  final String ad;
  final int toplam;
  final List<(String, int, Color)> parcalar;
  final String not;

  const _RekatBilgi({
    required this.ad,
    required this.toplam,
    required this.parcalar,
    required this.not,
  });
}

class _NafileBilgi {
  final String ad;
  final String vakit;
  final String rekat;
  final String aciklama;

  const _NafileBilgi({
    required this.ad,
    required this.vakit,
    required this.rekat,
    required this.aciklama,
  });
}

class NamazRehberiEkrani extends StatefulWidget {
  const NamazRehberiEkrani({super.key});

  @override
  State<NamazRehberiEkrani> createState() => _NamazRehberiEkraniState();
}

class _NamazRehberiEkraniState extends State<NamazRehberiEkrani> {
  bool _kadinModu = false;

  static String _kadinNamazAciklama(int no, String varsayilan) {
    switch (no) {
      case 1:
        return 'Abdestli ve tesettüre uygun şekilde kıbleye dönülür, ayaklar hafifçe bitişik tutulur. Kalben niyet edilir (dil ile söylemek sünnettir).';
      case 2:
        return 'Hanımlar ellerini parmak uçları omuz hizasına gelecek şekilde, avuç içleri kıbleye dönük olarak kaldırıp "Allâhü Ekber" diyerek namaza başlar.';
      case 3:
        return 'Hanımlar sağ elini sol elinin üzerine koyarak göğüs üzerinde bağlar. 1. rekatta Sübhâneke, Eûzü-Besmele, Fâtiha ve bir zamm-ı sure (en az 3 kısa ayet) okunur.';
      case 4:
        return '"Allâhü Ekber" diyerek sırtı tam düzleştirmeden hafifçe eğilinir, dizler hafif kırık tutulur ve eller parmaklar bitişik olarak dizlerin üzerine konur. En az 3 defa tesbih okunur.';
      case 5:
        return 'Rükûdan doğrulurken "Semiallâhü limen hamideh", tam dik durunca da "Rabbenâ leke\'l-hamd" denir.';
      case 6:
        return '"Allâhü Ekber" diyerek önce dizler, sonra eller, ardından alın ve burun yere konur. Hanımlar secdede kollarını yere ve yanlarına bitişik, karnını uyluklarına yakın tutarak toplu şekilde kapanır.';
      case 7:
        return 'Her iki rekatın sonunda ayaklar sağ tarafa çıkarılarak (teverrük) oturulur. İlk oturuşta Ettehiyyâtü; son oturuşta Ettehiyyâtü, Salli, Bârik ve Rabbenâ duaları okunur.';
      case 8:
        return 'Önce sağ omuza, ardından sol omuza dönülerek "Esselâmü aleyküm ve rahmetullâh" denir ve namaz tamamlanır.';
      default:
        return varsayilan;
    }
  }

  static const _farzRenk = Color(0xFF0E7A62);
  static const _sunnetRenk = Color(0xFFD4A024);
  static const _vacipRenk = Color(0xFF4A78C2);

  static const _abdestAdimlari = [
    _AbdestAdim(
      no: 1,
      baslik: 'Niyet ve Eûzü-Besmele',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Kalben "Niyet ettim Allah rızası için abdest almaya" diye niyet edilir ve "Eûzü billâhi mineşşeytânirracîm, Bismillâhirrahmânirrahîm" denir.',
      gorselYol: 'assets/rehber/abdest_1.jpg',
    ),
    _AbdestAdim(
      no: 2,
      baslik: 'Elleri Bileklere Kadar Yıkamak',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Eller parmak araları hilallenerek bileklere kadar üç kez yıkanır. Yüzük varsa altı ıslanacak şekilde oynatılır.',
      gorselYol: 'assets/rehber/abdest_2.jpg',
    ),
    _AbdestAdim(
      no: 3,
      baslik: 'Ağza Su Vermek (Mazmaza)',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Sağ avuçla ağza üç defa su alınıp iyice çalkalanır ve dışarı dökülür (oruçlu değilken boğaza yakın gargara yapılır).',
      gorselYol: 'assets/rehber/abdest_3.jpg',
    ),
    _AbdestAdim(
      no: 4,
      baslik: 'Burna Su Çekmek (İstinşak)',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Sağ avuçla burna üç defa su çekilir ve her defasında sol elle sümkürülerek temizlenir.',
      gorselYol: 'assets/rehber/abdest_4.jpg',
    ),
    _AbdestAdim(
      no: 5,
      baslik: 'Yüzü Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Alın saç bitiminden çene altına ve bir kulak yumuşağından diğer kulak yumuşağına kadar yüzün tamamı kuru yer kalmayacak şekilde yıkanır (en az 1 defa yıkamak farz, 3 defa yıkamak sünnettir).',
      gorselYol: 'assets/rehber/abdest_5.jpg',
    ),
    _AbdestAdim(
      no: 6,
      baslik: 'Kolları Dirseklerle Beraber Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Önce sağ kol, ardından sol kol parmak uçlarından dirsekler de dâhil olmak üzere kuru yer kalmadan yıkanır (en az 1 defa yıkamak farz, 3 defa yıkamak sünnettir).',
      gorselYol: 'assets/rehber/abdest_6.jpg',
    ),
    _AbdestAdim(
      no: 7,
      baslik: 'Başı Meshetmek',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Sağ el ıslatılıp başın en az dörtte biri (tercihen tamamı kaplama olarak) bir defa meshedilir.',
      gorselYol: 'assets/rehber/abdest_7.jpg',
    ),
    _AbdestAdim(
      no: 8,
      baslik: 'Kulakları ve Enseyi Meshetmek',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Eller ıslatılıp şehadet parmaklarıyla kulakların içi, başparmaklarla kulakların arkası; kalan üç parmağın dışıyla da ense meshedilir.',
      gorselYol: 'assets/rehber/abdest_8.jpg',
    ),
    _AbdestAdim(
      no: 9,
      baslik: 'Ayakları Topuklarla Beraber Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Önce sağ, sonra sol ayak parmak uçlarından başlanarak topuklar (aşık kemikleri) de dâhil olmak üzere yıkanır (en az 1 defa yıkamak farz, 3 defa yıkamak sünnettir); parmak araları sol elin serçe parmağıyla hilallenir.',
      gorselYol: 'assets/rehber/abdest_9.jpg',
    ),
    _AbdestAdim(
      no: 10,
      baslik: 'Kelime-i Şehadet ve Abdest Duası',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Abdest bitince kıbleye dönerek Kelime-i Şehadet ("Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh") okunur ve dua edilir.',
      gorselYol: 'assets/rehber/abdest_10.jpg',
    ),
  ];

  static const _namazAdimlari = [
    _NamazAdim(
      no: 1,
      baslik: 'Kıbleye Dönüş ve Niyet',
      aciklama:
          'Abdestli ve örtünme şartına uygun şekilde kıbleye dönülür. Hangi vaktin namazı kılınacaksa kalben niyet edilir (dil ile söylemek sünnettir).',
      okunanArapca: '',
      okunanTurkce:
          '"Niyet ettim Allah rızası için bugünkü ... namazının sünnetini / farzını kılmaya."',
      anlami: 'İbadeti bilinçli olarak yalnızca Allah rızası için başlatmak.',
      gorselYol: 'assets/rehber/namaz_1.jpg',
    ),
    _NamazAdim(
      no: 2,
      baslik: 'İftitah (Başlama) Tekbiri',
      aciklama:
          'Erkekler elleri başparmaklar kulak yumuşağına değecek şekilde, hanımlar omuz hizasına kaldırarak avuç içleri kıbleye dönük tekbir alır.',
      okunanArapca: 'اللَّهُ أَكْبَرُ',
      okunanTurkce: 'Allâhü Ekber',
      anlami: 'Allah en büyüktür.',
      gorselYol: 'assets/rehber/namaz_2.jpg',
    ),
    _NamazAdim(
      no: 3,
      baslik: 'Kıyam ve Kıraat (Okuma)',
      aciklama:
          'Erkekler ellerini göbek altında, hanımlar göğüs üzerinde bağlar. 1. rekatta Sübhâneke, Eûzü-Besmele, Fâtiha ve bir zamm-ı sure (en az 3 kısa ayet) okunur.',
      okunanArapca:
          'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
      okunanTurkce:
          'Sübhânekellâhümme ve bi hamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe gayruk.',
      anlami:
          'Allah\'ım! Seni her türlü eksiklikten tenzih eder, sana hamd ederim. Senin adın mübarektir, şanın yücedir, senden başka ilah yoktur.',
      gorselYol: 'assets/rehber/namaz_3.jpg',
    ),
    _NamazAdim(
      no: 4,
      baslik: 'Rükû (Eğilme)',
      aciklama:
          '"Allâhü Ekber" diyerek sırt ve baş yere paralel olacak şekilde eğilinir, eller diz kapaklarına konur ve en az üç defa tesbih okunur.',
      okunanArapca: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
      okunanTurkce: 'Sübhâne Rabbiye\'l-azîm (3 defa)',
      anlami: 'Yüce Rabbim her türlü eksiklikten uzaktır.',
      gorselYol: 'assets/rehber/namaz_4.jpg',
    ),
    _NamazAdim(
      no: 5,
      baslik: 'Kavme (Rükûdan Doğrulma)',
      aciklama:
          'Rükûdan doğrulurken "Semiallâhü limen hamideh", tam dik durunca da "Rabbenâ leke\'l-hamd" denir.',
      okunanArapca: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ  •  رَبَّنَا لَكَ الْحَمْدُ',
      okunanTurkce: 'Semiallâhü limen hamideh  •  Rabbenâ leke\'l-hamd',
      anlami: 'Allah kendisine hamd edeni işitir. Rabbimiz, hamd sana mahsustur.',
      gorselYol: 'assets/rehber/namaz_5.jpg',
    ),
    _NamazAdim(
      no: 6,
      baslik: 'Secde (İki Kez)',
      aciklama:
          '"Allâhü Ekber" diyerek önce dizler, sonra eller, ardından alın ve burun yere konur. 3 kez tesbih okunur; "Allâhü Ekber" diyerek kısa bir an oturulur (celse) ve tekrar ikinci secdeye gidilir.',
      okunanArapca: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
      okunanTurkce: 'Sübhâne Rabbiye\'l-a\'lâ (Her secdede 3 defa)',
      anlami: 'En yüce olan Rabbim her türlü eksiklikten uzaktır.',
      gorselYol: 'assets/rehber/namaz_6.jpg',
    ),
    _NamazAdim(
      no: 7,
      baslik: 'Ka\'de (Oturuş)',
      aciklama:
          'Her iki rekatın sonunda oturulur. İlk oturuşta Ettehiyyâtü; son oturuşta Ettehiyyâtü, Allâhümme Salli, Allâhümme Bârik ve Rabbenâ duaları okunur.',
      okunanArapca:
          'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
      okunanTurkce:
          'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühennebiyyü ve rahmetullâhi ve berekâtüh. Esselâmü aleynâ ve alâ ibâdillâhissâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
      anlami:
          'Her türlü hürmet, salavat ve güzellikler Allah\'a mahsustur. Ey Peygamber! Allah\'ın selamı, rahmeti ve bereketi senin üzerine olsun. Selam bize ve Allah\'ın salih kullarına olsun.',
      gorselYol: 'assets/rehber/namaz_7.jpg',
    ),
    _NamazAdim(
      no: 8,
      baslik: 'Selam Vererek Namazı Tamamlama',
      aciklama:
          'Önce sağ omuza, sonra sol omuza baş çevrilerek selam verilir ve namaz tamamlanır.',
      okunanArapca: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
      okunanTurkce: 'Esselâmü aleyküm ve rahmetullâh',
      anlami: 'Allah\'ın selamı ve rahmeti üzerinize olsun.',
      gorselYol: 'assets/rehber/namaz_8.jpg',
    ),
  ];

  static const _namazDualari = [
    _NamazDuasi(
      ad: 'Fâtiha Suresi',
      neredeOkunur: 'Namazın her rekatında okunur',
      arapca:
          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
      okunus:
          'Bismillâhirrahmânirrahîm. Elhamdü lillâhi rabbil\'âlemîn. Errahmânirrahîm. Mâliki yevmiddîn. İyyâke na\'büdü ve iyyâke neste\'în. İhdinessırâtal müstakîm. Sırâtallezîne en\'amte aleyhim gayrilmağdûbi aleyhim ve leddâllîn.',
      anlam:
          'Rahmân ve Rahîm olan Allah\'ın adıyla. Hamd, âlemlerin Rabbi Allah\'a mahsustur. O Rahmân\'dır, Rahîm\'dir. Din gününün sahibidir. Yalnız sana ibadet eder ve yalnız senden yardım dileriz. Bizi doğru yola ilet; kendilerine nimet verdiklerinin yoluna, gazaba uğramışların ve sapmışların yoluna değil.',
    ),
    _NamazDuasi(
      ad: 'Allâhümme Salli',
      neredeOkunur: 'Son oturuşta Ettehiyyâtü\'den sonra',
      arapca:
          'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      okunus:
          'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed. Kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm. İnneke hamîdün mecîd.',
      anlam:
          'Allah\'ım! İbrahim\'e ve İbrahim\'in ailesine rahmet ettiğin gibi Muhammed\'e ve Muhammed\'in ailesine de rahmet eyle. Şüphesiz sen övülmeye layık ve şanı yücesin.',
    ),
    _NamazDuasi(
      ad: 'Allâhümme Bârik',
      neredeOkunur: 'Son oturuşta Allâhümme Salli\'den sonra',
      arapca:
          'اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      okunus:
          'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed. Kemâ bârekte alâ İbrâhîme ve alâ âli İbrâhîm. İnneke hamîdün mecîd.',
      anlam:
          'Allah\'ım! İbrahim\'i ve İbrahim\'in ailesini mübarek kıldığın gibi Muhammed\'i ve Muhammed\'in ailesini de mübarek kıl. Şüphesiz sen övülmeye layık ve şanı yücesin.',
    ),
    _NamazDuasi(
      ad: 'Rabbenâ Âtinâ & Rabbenâğfirlî',
      neredeOkunur: 'Son oturuşta selamdan önce',
      arapca:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ ۝ رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
      okunus:
          'Rabbenâ âtinâ fiddünyâ haseneten ve fil-âhireti haseneten ve kınâ azâbennâr. Rabbenâğfirlî ve li-vâlideyye ve lil-mü\'minîne yevme yekûmül-hisâb.',
      anlam:
          'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru. Rabbimiz! Hesap günü beni, anne-babamı ve bütün müminleri bağışla.',
    ),
    _NamazDuasi(
      ad: 'Kunut Duaları (Vitir Namazı)',
      neredeOkunur: 'Vitir namazının 3. rekatında tekbir sonrası',
      arapca:
          'اللَّهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ وَنَسْتَهْدِيكَ وَنُؤْمِنُ بِكَ وَنَتُوبُ إِلَيْكَ وَنَتَوَكَّلُ عَلَيْكَ وَنُثْنِي عَلَيْكَ الْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ وَنَخْلَعُ وَنَتْرُكُ مَنْ يَفْجُرُكَ ۝ اللَّهُمَّ إِيَّاكَ نَعْبُدُ وَلَكَ نُصَلِّي وَنَسْجُدُ وَإِلَيْكَ نَسْعَى وَنَحْفِدُ نَرْجُو رَحْمَتَكَ وَنَخْشَى عَذَابَكَ إِنَّ عَذَابَكَ بِالْكُفَّارِ مُلْحِقٌ',
      okunus:
          'Allâhümme innâ nesteînüke ve nestağfiruke ve nestehdîk. Ve nü\'minü bike ve netûbü ileyk. Ve netevekkelü aleyke ve nüsnî aleykel-hayra küllehû neşkürüke ve lâ nekfüruk. Ve nahle\'u ve netrükü men yefcüruk. Allâhümme iyyâke na\'büdü ve leke nüsallî ve nescüdü ve ileyke nes\'â ve nahfid. Nercû rahmeteke ve nahşâ azâbek. İnne azâbeke bilküffâri mülhik.',
      anlam:
          'Allah\'ım! Senden yardım isteriz, günahlarımızı bağışlamanı ve hidayetini dileriz. Sana inanır, tövbe eder ve dayanırız. Seni bütün hayırlarla över, şükrederiz. Allah\'ım! Yalnız sana kulluk eder, senin için namaz kılar ve secde ederiz. Rahmetini umar, azabından korkarız.',
    ),
  ];

  static const _rekatlar = [
    _RekatBilgi(
      ad: 'Sabah Namazı',
      toplam: 4,
      parcalar: [
        ('2 Sünnet', 2, _sunnetRenk),
        ('2 Farz', 2, _farzRenk),
      ],
      not: 'İmsak vaktinin girmesiyle başlar, güneş doğmadan önce kılınır.',
    ),
    _RekatBilgi(
      ad: 'Öğle Namazı',
      toplam: 10,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
        ('2 Son Sünnet', 2, _sunnetRenk),
      ],
      not: 'İlk sünnet ve farz 4\'er rekat, son sünnet 2 rekattır.',
    ),
    _RekatBilgi(
      ad: 'İkindi Namazı',
      toplam: 8,
      parcalar: [
        ('4 Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
      ],
      not: 'İkindi sünneti gayr-i müekked sünnettir; ilk oturuşta Salli-Bârik okunur, 3. rekata kalkınca Sübhâneke ile başlanır.',
    ),
    _RekatBilgi(
      ad: 'Akşam Namazı',
      toplam: 5,
      parcalar: [
        ('3 Farz', 3, _farzRenk),
        ('2 Sünnet', 2, _sunnetRenk),
      ],
      not: 'Önce 3 rekat farz, ardından 2 rekat sünnet kılınır.',
    ),
    _RekatBilgi(
      ad: 'Yatsı ve Vitir Namazı',
      toplam: 13,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
        ('2 Son Sünnet', 2, _sunnetRenk),
        ('3 Vitir (Vacip)', 3, _vacipRenk),
      ],
      not: 'Vitir namazının 3. rekatında Fâtiha ve sure sonrası tekbir alınıp Kunut duaları okunur.',
    ),
    _RekatBilgi(
      ad: 'Cuma Namazı',
      toplam: 10,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('2 Farz', 2, _farzRenk),
        ('4 Son Sünnet', 4, _sunnetRenk),
      ],
      not: 'Cuma günü öğle vaktinde cemaatle kılınır; hutbe dinlemek vaciptir.',
    ),
    _RekatBilgi(
      ad: 'Teravih Namazı',
      toplam: 20,
      parcalar: [
        ('20 Sünnet', 20, _sunnetRenk),
      ],
      not: 'Ramazan gecelerinde yatsı namazından sonra 2\'şer veya 4\'er rekat halinde kılınır.',
    ),
    _RekatBilgi(
      ad: 'Ramazan Bayramı Namazı',
      toplam: 2,
      parcalar: [
        ('2 Vacip (6 Zâid Tekbir)', 2, _vacipRenk),
      ],
      not: '1. Rekât: "Niyet ettim Allah rızası için Ramazan Bayramı namazını kılmaya, uydum hazır olan imama" denir. İftitah tekbiri + Sübhâneke okunur. Ardından imamla birlikte 3 ZÂİD TEKBİR alınır (ilk 2\'de eller yana salınır, 3.\'de bağlanır). İmam Fâtiha + zamm-ı sûre okur, rükû ve secdeler yapılır.\n2. Rekât: İmam Fâtiha + zamm-ı sûre okur. Rükûya gitmeden önce 3 ZÂİD TEKBİR alınır (3\'ünde de eller yana salınır), 4. tekbirde eller kaldırılmadan rükûya gidilir. Secde, tahiyyat ve selamla namaz biter; ardından Bayram Hutbesi dinlenir. (Namazdan önce hurma gibi tatlı bir şey yemek ve fıtır sadakasını vermek sünnettir.)',
    ),
    _RekatBilgi(
      ad: 'Kurban Bayramı Namazı & Teşrik',
      toplam: 2,
      parcalar: [
        ('2 Vacip + 23 Vakit Teşrik', 2, _vacipRenk),
      ],
      not: '1. Rekât: "Niyet ettim Allah rızası için Kurban Bayramı namazını kılmaya, uydum hazır olan imama" denir. İftitah tekbiri + Sübhâneke okunur; 3 ZÂİD TEKBİR alınır (ilk 2\'de eller yana salınır, 3.\'de bağlanır). Fâtiha + zamm-ı sûre, rükû ve secdeler yapılır.\n2. Rekât: İmam Fâtiha + zamm-ı sûre okur. Rükû öncesi 3 ZÂİD TEKBİR alınır (eller yana salınır), 4. tekbirle rükûya gidilir. Selamdan sonra Bayram Hutbesi dinlenir. (Namazdan sonra kurban kesilene kadar bir şey yememek müstehaptır.)\nTEŞRİK TEKBİRİ (Vacip): Arefe günü sabah namazından Bayramın 4. günü ikindi namazına kadar 23 vakit farz namazdan sonra: "Allâhu Ekber Allâhu Ekber, Lâ ilâhe illallâhu vallâhu Ekber, Allâhu Ekber ve lillâhil-hamd."',
    ),
  ];

  static const _nafileler = [
    _NafileBilgi(
      ad: 'Teheccüd Namazı',
      vakit: 'Gece uyandıktan sonra, imsak vaktine kadar',
      rekat: '2 ile 8 rekat arası (2\'şer rekat)',
      aciklama:
          'Gece namazı olarak bilinir; duaların kabulüne vesile olan en faziletli nafile namazlardandır.',
    ),
    _NafileBilgi(
      ad: 'Kuşluk (Duhâ) Namazı',
      vakit: 'Güneş doğduktan ~45 dk sonra, öğleden ~45 dk öncesine kadar',
      rekat: '2, 4, 8 veya 12 rekat',
      aciklama: 'Günün bereketi ve şükür niyetiyle kılınan sünnet bir nafile namazdır.',
    ),
    _NafileBilgi(
      ad: 'Evvâbîn Namazı',
      vakit: 'Akşam namazının sünnetinden sonra',
      rekat: '2 ile 6 rekat arası',
      aciklama:
          'Allah\'a çokça yönelenlerin namazı olarak anılır; 2\'şer rekat şeklinde kılınması kolaydır.',
    ),
    _NafileBilgi(
      ad: 'İşrâk Namazı',
      vakit: 'Güneş doğduktan yaklaşık 45 dakika sonra',
      rekat: '2 rekat',
      aciklama:
          'Sabah namazından sonra zikir ve tefekkürle bekleyip kerahet vakti çıkınca kılınır.',
    ),
    _NafileBilgi(
      ad: 'Tesbih Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '4 rekat',
      aciklama:
          'Her rekatta 75, toplamda 300 defa "Sübhânallâhi velhamdülillâhi velâ ilâhe illallâhü vallâhü ekber" tesbihi okunarak kılınır.',
    ),
    _NafileBilgi(
      ad: 'Hâcet Namazı',
      vakit: 'Kerahet vakitleri dışında, özellikle yatsı sonrası',
      rekat: '2 veya 4 rekat',
      aciklama:
          'Meşru bir dilek veya ihtiyacın hayırla sonuçlanması için kılınır, ardından hamd, salavat ve dua edilir.',
    ),
    _NafileBilgi(
      ad: 'İstihâre Namazı',
      vakit: 'Önemli bir karar öncesinde (tercihen gece)',
      rekat: '2 rekat',
      aciklama:
          'Hayırlı olanı Allah\'tan istemek için kılınır; 1. rekatta Kâfirûn, 2. rekatta İhlâs okunup istihare duası edilir.',
    ),
    _NafileBilgi(
      ad: 'Tövbe Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '2 rekat',
      aciklama:
          'Bir hata sonrası güzelce abdest alıp 2 rekat namaz kılmak ve samimiyetle istiğfar etmek sünnettir.',
    ),
    _NafileBilgi(
      ad: 'Şükür Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '2 rekat',
      aciklama:
          'Bir nimete kavuşulduğunda veya sıkıntıdan kurtulduğunda Allah\'a şükür amacıyla kılınır.',
    ),
    _NafileBilgi(
      ad: 'Tahiyyetü\'l-Mescid',
      vakit: 'Camiye girildiğinde oturmadan önce (kerahet vakti hariç)',
      rekat: '2 rekat',
      aciklama: 'Mescide hürmet ve selamlama niyetiyle kılınan nafile namazdır.',
    ),
  ];

  void _gorselBuyut(BuildContext context, String yol, String baslik) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(ctx).colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFF0C75E).withValues(alpha: 0.7),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                child: Image.asset(
                  yol,
                  fit: BoxFit.contain,
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        baslik,
                        style: Theme.of(ctx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Kapat'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _vakitDetayMetni(String ad) {
    final a = ad.toLowerCase();
    if (a.contains('sabah')) {
      return '2 Rekat Sünnet:\n'
          '• Niyet: "Niyet ettim Allah rızası için bugünkü sabah namazının sünnetini kılmaya."\n'
          '• 1. Rekat: Sübhâneke → Eûzü-Besmele → Fâtiha → Zamm-ı Sure → Rükû → Secde\n'
          '• 2. Rekat: Besmele → Fâtiha → Zamm-ı Sure → Rükû → Secde → Oturuş (Ettehiyyâtü, Salli, Bârik, Rabbenâ) → Selam\n\n'
          '2 Rekat Farz (Kamet sonrası):\n'
          '• Sünnetle aynı şekilde 1. ve 2. rekatta Fâtiha + Zamm-ı Sure okunarak kılınır ve selam verilir.';
    }
    if (a.contains('öğle')) {
      return '4 Rekat İlk Sünnet:\n'
          '• 1. Rekat: Sübhâneke → Eûzü-Besmele → Fâtiha → Zamm-ı Sure\n'
          '• 2. Rekat: Besmele → Fâtiha → Zamm-ı Sure → İlk Oturuş (Sadece Ettehiyyâtü)\n'
          '• 3. & 4. Rekat: Besmele → Fâtiha → Zamm-ı Sure → Son Oturuş (Ettehiyyâtü, Salli, Bârik, Rabbenâ) → Selam\n\n'
          '4 Rekat Farz (Kamet sonrası):\n'
          '• 1. & 2. Rekat: Fâtiha + Zamm-ı Sure (İlk oturuşta sadece Ettehiyyâtü)\n'
          '• 3. & 4. Rekat: SADECE Besmele + Fâtiha (Zamm-ı sure okunmaz!) → Son Oturuş → Selam\n\n'
          '2 Rekat Son Sünnet: Sabah namazının sünneti gibi kılınır.';
    }
    if (a.contains('ikindi')) {
      return '4 Rekat Sünnet (Özel Farka Dikkat!):\n'
          '• 1. Rekat: Sübhâneke → Eûzü-Besmele → Fâtiha → Zamm-ı Sure\n'
          '• 2. Rekat: Besmele → Fâtiha → Zamm-ı Sure → İlk Oturuş (Ettehiyyâtü + Salli + Bârik okunur!)\n'
          '• 3. Rekat: Kalkınca TEKRAR Sübhâneke → Eûzü-Besmele → Fâtiha → Zamm-ı Sure\n'
          '• 4. Rekat: Besmele → Fâtiha → Zamm-ı Sure → Son Oturuş → Selam\n\n'
          '4 Rekat Farz (Kamet sonrası): Öğle farzı ile aynıdır (3. ve 4. rekatta sadece Fâtiha okunur).';
    }
    if (a.contains('akşam')) {
      return '3 Rekat Farz (Önce Farz kılınır, Kamet getirilir):\n'
          '• 1. Rekat: Sübhâneke → Eûzü-Besmele → Fâtiha → Zamm-ı Sure\n'
          '• 2. Rekat: Besmele → Fâtiha → Zamm-ı Sure → İlk Oturuş (Sadece Ettehiyyâtü)\n'
          '• 3. Rekat: SADECE Besmele + Fâtiha (Zamm-ı sure okunmaz!) → Son Oturuş (Ettehiyyâtü, Salli, Bârik, Rabbenâ) → Selam\n\n'
          '2 Rekat Sünnet: Sabah namazının sünneti gibi kılınır.';
    }
    if (a.contains('yatsı')) {
      return '4 Rekat İlk Sünnet: İkindi sünneti ile aynıdır (2. rekat oturuşunda Salli-Bârik, 3. rekat başında tekrar Sübhâneke okunur).\n\n'
          '4 Rekat Farz (Kamet sonrası): 1. & 2. rekatta Fâtiha + Zamm-ı Sure; 3. & 4. rekatta SADECE Fâtiha okunur.\n\n'
          '2 Rekat Son Sünnet: Sabah sünneti gibi kılınır.';
    }
    if (a.contains('vitir')) {
      return '3 Rekat Vacip (Yatsıdan sonra tek selamla):\n'
          '• 1. & 2. Rekat: Fâtiha + Zamm-ı Sure → İlk Oturuş (Sadece Ettehiyyâtü)\n'
          '• 3. Rekat: Besmele → Fâtiha → Zamm-ı Sure → "Allâhü Ekber" diyerek eller tekrar kulak hizasına kaldırılıp bağlanır → KUNUT DUALARI okunur → Rükû → Secde → Son Oturuş → Selam.';
    }
    if (a.contains('cuma')) {
      return '• 4 Rekat İlk Sünnet: Öğle ilk sünneti gibi kılınır.\n'
          '• Hutbe dinlenir, Kamet sonrası imama uyularak 2 Rekat Cuma Farzı kılınır (cemaat sadece Sübhâneke okuyup imamı dinler).\n'
          '• 4 Rekat Son Sünnet: Öğle ilk sünneti gibi kılınır.';
    }
    return '• Her 2 rekatta bir oturuş yapılır; ilk oturuşta Ettehiyyâtü, son oturuşta Ettehiyyâtü, Allâhümme Salli, Allâhümme Bârik ve Rabbenâ duaları okunup sağa ve sola selam verilir.';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final parlakVurgu = koyu ? const Color(0xFF7CE8C4) : const Color(0xFF0B5D4B);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Abdest & Namaz Rehberi'),
          centerTitle: true,
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: [
              Tab(icon: Icon(Icons.water_drop_outlined), text: 'Abdest'),
              Tab(icon: Icon(Icons.mosque_rounded), text: 'Namaz Kılınışı'),
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Namaz Duaları'),
              Tab(icon: Icon(Icons.format_list_numbered), text: 'Rekatlar'),
              Tab(icon: Icon(Icons.nights_stay_outlined), text: 'Nafileler'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. GERÇEK RESİMLİ ABDEST, GUSÜL & TEYEMMÜM SEKMESİ
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D5C4A), Color(0xFF062E25)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Abdestin 4 Farzı (Mâide Suresi, 6)',
                        style: TextStyle(
                          color: Color(0xFFF6D97A),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '1. Yüzü bir defa yıkamak\n'
                        '2. Kolları dirseklerle beraber bir defa yıkamak\n'
                        '3. Başın en az dörtte birini meshetmek\n'
                        '4. Ayakları topuklarla beraber bir defa yıkamak',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ..._abdestAdimlari.map((a) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                      border: a.farzMi
                          ? Border.all(
                              color: parlakVurgu.withValues(alpha: 0.6),
                              width: 1.3,
                            )
                          : null,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => _gorselBuyut(
                            context,
                            a.gorselYol,
                            '${a.no}. Adım • ${a.baslik}',
                          ),
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: const Color(0xFFF0C75E)
                                    .withValues(alpha: 0.65),
                                width: 1.4,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13.5),
                              child: Image.asset(
                                a.gorselYol,
                                fit: BoxFit.cover,
                              ),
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
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor:
                                        a.farzMi ? _farzRenk : _sunnetRenk,
                                    child: Text(
                                      '${a.no}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (a.farzMi
                                              ? _farzRenk
                                              : _sunnetRenk)
                                          .withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      a.hukum,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: a.farzMi
                                            ? parlakVurgu
                                            : (koyu
                                                ? const Color(0xFFF6D97A)
                                                : const Color(0xFF9A6F09)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                a.baslik,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                a.aciklama,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.48, fontSize: 13.8),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                _BilgiKutusu(
                  baslik: 'Gusül (Boy) Abdestinin 3 Farzı ve Sünnet Miktarı',
                  maddeler: const [
                    '1. Ağza su verip iyice çalkalamak (Mazmaza): Farz olan en az 1 defa (oruçlu değilken boğaza kadar gargara ile), sünnet olan 3 defadır.',
                    '2. Burna genze kadar su çekip temizlemek (İstinşak): Farz olan en az 1 defa (oruçlu değilken genzi yakacak kadar), sünnet olan 3 defadır.',
                    '3. Bütün bedeni yıkamak: İğne ucu kadar kuru yer kalmayacak şekilde tüm bedeni en az 1 defa yıkamak farz; önce başa, sonra sağ omuza, sonra sol omuza üçer defa su dökmek sünnettir.',
                    'Sünnete Uygun Alınışı: Besmele çekip niyet edilir, eller ve avret yerleri yıkanır, ardından namaz abdesti gibi abdest alınır (su birikiyorsa ayaklar en son yıkanır) ve bütün beden yıkanır.',
                  ],
                ),
                const SizedBox(height: 10),
                _BilgiKutusu(
                  baslik: 'Teyemmümün 2 Farzı (Su Bulunamadığında)',
                  maddeler: const [
                    '1. Teyemmüm etmeye kalben niyet etmek.',
                    '2. Elleri temiz toprağa (veya toprak cinsinden yüzeye) iki kez vurup ilkinde yüzü bir defa, ikincisinde sağ ve sol kolu dirseklerle beraber birer defa meshetmek.',
                  ],
                ),
              ],
            ),

            // 2. GERÇEK RESİMLİ NAMAZ KILINIŞI SEKMESİ (ERKEKLER & HANIMLAR)
            ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _namazAdimlari.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, idx) {
                if (idx == 0) {
                  return Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _kadinModu = false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: BoxDecoration(
                                gradient: !_kadinModu
                                    ? const LinearGradient(
                                        colors: [Color(0xFF0D5C4A), Color(0xFF138A6E)],
                                      )
                                    : null,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_rounded,
                                    size: 18,
                                    color: !_kadinModu
                                        ? const Color(0xFFF6D97A)
                                        : cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Erkekler İçin',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: !_kadinModu
                                          ? Colors.white
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _kadinModu = true),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: BoxDecoration(
                                gradient: _kadinModu
                                    ? const LinearGradient(
                                        colors: [Color(0xFF0D5C4A), Color(0xFF138A6E)],
                                      )
                                    : null,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_2_rounded,
                                    size: 18,
                                    color: _kadinModu
                                        ? const Color(0xFFF6D97A)
                                        : cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Hanımlar İçin',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: _kadinModu
                                          ? Colors.white
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final n = _namazAdimlari[idx - 1];
                final gorselYol = _kadinModu
                    ? 'assets/rehber/kadin_namaz_${n.no}.jpg'
                    : n.gorselYol;
                final aciklama = _kadinModu
                    ? _kadinNamazAciklama(n.no, n.aciklama)
                    : n.aciklama;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => _gorselBuyut(
                              context,
                              gorselYol,
                              '${n.no}. Adım • ${n.baslik}',
                            ),
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: const Color(0xFFF0C75E)
                                      .withValues(alpha: 0.65),
                                  width: 1.4,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(13.5),
                                child: Image.asset(
                                  gorselYol,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${n.no}. Adım • ${n.baslik}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                      ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  aciklama,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(height: 1.48, fontSize: 13.8),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (n.okunanArapca.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: cs.outlineVariant.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                n.okunanArapca,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 22,
                                  height: 1.75,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                n.okunanTurkce,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  fontStyle: FontStyle.italic,
                                  color: parlakVurgu,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Anlamı: ${n.anlami}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.45, fontSize: 13.8),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Text(
                          n.okunanTurkce,
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: parlakVurgu,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

            // 3. NAMAZ DUALARI SEKMESİ (Fâtiha, Salli-Bârik, Rabbenâ, Kunut)
            ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _namazDualari.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final d = _namazDualari[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        d.ad,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold, fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        d.neredeOkunur,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: parlakVurgu,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        d.arapca,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 23, height: 1.8),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        d.okunus,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontStyle: FontStyle.italic,
                          color: parlakVurgu,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Anlamı: ${d.anlam}',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.5, fontSize: 14),
                      ),
                    ],
                  ),
                );
              },
            ),

            // 4. REKAT SAYILARI SEKMESİ
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rekatlar.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = _rekatlar[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.ad,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Toplam ${r.toplam} Rekat',
                              style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: r.parcalar.map((p) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.$3.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: p.$3.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              p.$1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: koyu ? Colors.white : p.$3,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        r.not,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.45, fontSize: 13.8),
                      ),
                      const SizedBox(height: 6),
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(top: 6),
                          title: Text(
                            'Rekat Rekat Kılınışı ve Okunacak Dualar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: cs.primary,
                            ),
                          ),
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: cs.surface.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _vakitDetayMetni(r.ad),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.55, fontSize: 13.2),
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

            // 5. NAFİLE NAMAZLAR SEKMESİ
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _nafileler.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = _nafileler[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.mosque_outlined,
                              color: parlakVurgu, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              n.ad,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.schedule, size: 16, color: parlakVurgu),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Vakit: ${n.vakit}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.repeat,
                              size: 16, color: Color(0xFFF0C75E)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Rekat: ${n.rekat}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        n.aciklama,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.5, fontSize: 14),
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

class _BilgiKutusu extends StatelessWidget {
  final String baslik;
  final List<String> maddeler;

  const _BilgiKutusu({required this.baslik, required this.maddeler});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            baslik,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: koyu ? const Color(0xFFF6D97A) : cs.primary,
                ),
          ),
          const SizedBox(height: 6),
          ...maddeler.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                m,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(height: 1.5, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
