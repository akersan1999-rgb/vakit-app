import 'package:flutter/material.dart';
import 'abdest_namaz_cizimler.dart';

class _AbdestAdim {
  final int no;
  final String baslik;
  final String hukum;
  final bool farzMi;
  final String aciklama;
  final AbdestGorselTipi gorsel;

  const _AbdestAdim({
    required this.no,
    required this.baslik,
    required this.hukum,
    required this.farzMi,
    required this.aciklama,
    required this.gorsel,
  });
}

class _NamazAdim {
  final int no;
  final String baslik;
  final String aciklama;
  final String okunanArapca;
  final String okunanTurkce;
  final String anlami;
  final NamazDurusTipi durus;

  const _NamazAdim({
    required this.no,
    required this.baslik,
    required this.aciklama,
    required this.okunanArapca,
    required this.okunanTurkce,
    required this.anlami,
    required this.durus,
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

class NamazRehberiEkrani extends StatelessWidget {
  const NamazRehberiEkrani({super.key});

  static const _farzRenk = Color(0xFF0B5D4B);
  static const _sunnetRenk = Color(0xFFC59B27);
  static const _vacipRenk = Color(0xFF3A5A98);

  static const _abdestAdimlari = [
    _AbdestAdim(
      no: 1,
      baslik: 'Niyet ve Eûzü-Besmele',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Kalben "Niyet ettim Allah rızası için abdest almaya" diye niyet edilir ve "Eûzü billâhi mineşşeytânirracîm, Bismillâhirrahmânirrahîm" denir.',
      gorsel: AbdestGorselTipi.niyet,
    ),
    _AbdestAdim(
      no: 2,
      baslik: 'Elleri Bileklere Kadar Yıkamak',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Eller parmak araları hilallenerek bileklere kadar üç kez yıkanır. Yüzük varsa altı ıslanacak şekilde oynatılır.',
      gorsel: AbdestGorselTipi.eller,
    ),
    _AbdestAdim(
      no: 3,
      baslik: 'Ağza Su Vermek (Mazmaza)',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Sağ avuçla ağza üç defa su alınıp iyice çalkalanır ve dışarı dökülür (oruçlu değilken boğaza yakın gargara yapılır).',
      gorsel: AbdestGorselTipi.agiz,
    ),
    _AbdestAdim(
      no: 4,
      baslik: 'Burna Su Çekmek (İstinşak)',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Sağ avuçla burna üç defa su çekilir ve her defasında sol elle sümkürülerek temizlenir.',
      gorsel: AbdestGorselTipi.burun,
    ),
    _AbdestAdim(
      no: 5,
      baslik: 'Yüzü Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Alın saç bitiminden çene altına ve bir kulak yumuşağından diğer kulak yumuşağına kadar yüzün tamamı kuru yer kalmayacak şekilde üç defa yıkanır.',
      gorsel: AbdestGorselTipi.yuz,
    ),
    _AbdestAdim(
      no: 6,
      baslik: 'Kolları Dirseklerle Beraber Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Önce sağ kol, ardından sol kol parmak uçlarından dirsekler de dâhil olmak üzere kuru yer kalmadan üçer defa yıkanır.',
      gorsel: AbdestGorselTipi.kollar,
    ),
    _AbdestAdim(
      no: 7,
      baslik: 'Başı Meshetmek',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Sağ el ıslatılıp başın en az dörtte biri (tercihen tamamı kaplama olarak) bir defa meshedilir.',
      gorsel: AbdestGorselTipi.basMesh,
    ),
    _AbdestAdim(
      no: 8,
      baslik: 'Kulakları ve Enseyi Meshetmek',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Eller ıslatılıp şehadet parmaklarıyla kulakların içi, başparmaklarla kulakların arkası; kalan üç parmağın dışıyla da ense meshedilir.',
      gorsel: AbdestGorselTipi.kulakEnse,
    ),
    _AbdestAdim(
      no: 9,
      baslik: 'Ayakları Topuklarla Beraber Yıkamak',
      hukum: 'FARZ',
      farzMi: true,
      aciklama:
          'Önce sağ, sonra sol ayak parmak uçlarından başlanarak topuklar (aşık kemikleri) de dâhil olmak üzere üçer defa yıkanır; parmak araları sol elin serçe parmağıyla hilallenir.',
      gorsel: AbdestGorselTipi.ayaklar,
    ),
    _AbdestAdim(
      no: 10,
      baslik: 'Kelime-i Şehadet ve Abdest Duası',
      hukum: 'Sünnet',
      farzMi: false,
      aciklama:
          'Abdest bitince kıbleye dönerek Kelime-i Şehadet ("Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh") okunur ve "Allâhümme\'calnî mine\'t-tevvâbîne ve\'calnî mine\'l-mütetahhirîn" diye dua edilir.',
      gorsel: AbdestGorselTipi.dua,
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
      durus: NamazDurusTipi.niyetKible,
    ),
    _NamazAdim(
      no: 2,
      baslik: 'İftitah (Başlama) Tekbiri',
      aciklama:
          'Erkekler elleri başparmaklar kulak yumuşağına değecek şekilde, hanımlar omuz hizasına kaldırarak avuç içleri kıbleye dönük tekbir alır.',
      okunanArapca: 'اللَّهُ أَكْبَرُ',
      okunanTurkce: 'Allâhü Ekber',
      anlami: 'Allah en büyüktür.',
      durus: NamazDurusTipi.tekbir,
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
      durus: NamazDurusTipi.kiyam,
    ),
    _NamazAdim(
      no: 4,
      baslik: 'Rükû (Eğilme)',
      aciklama:
          '"Allâhü Ekber" diyerek sırt ve baş yere paralel olacak şekilde eğilinir, eller diz kapaklarına konur ve en az üç defa tesbih okunur.',
      okunanArapca: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
      okunanTurkce: 'Sübhâne Rabbiye\'l-azîm (3 defa)',
      anlami: 'Yüce Rabbim her türlü eksiklikten uzaktır.',
      durus: NamazDurusTipi.ruku,
    ),
    _NamazAdim(
      no: 5,
      baslik: 'Kavme (Rükûdan Doğrulma)',
      aciklama:
          'Rükûdan doğrulurken "Semiallâhü limen hamideh", tam dik durunca da "Rabbenâ leke\'l-hamd" denir.',
      okunanArapca: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ  •  رَبَّنَا لَكَ الْحَمْدُ',
      okunanTurkce: 'Semiallâhü limen hamideh  •  Rabbenâ leke\'l-hamd',
      anlami: 'Allah kendisine hamd edeni işitir. Rabbimiz, hamd sana mahsustur.',
      durus: NamazDurusTipi.kavme,
    ),
    _NamazAdim(
      no: 6,
      baslik: 'Secde (İki Kez)',
      aciklama:
          '"Allâhü Ekber" diyerek önce dizler, sonra eller, ardından alın ve burun yere konur. 3 kez tesbih okunur; "Allâhü Ekber" diyerek kısa bir an oturulur (celse) ve tekrar ikinci secdeye gidilir.',
      okunanArapca: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
      okunanTurkce: 'Sübhâne Rabbiye\'l-a\'lâ (Her secdede 3 defa)',
      anlami: 'En yüce olan Rabbim her türlü eksiklikten uzaktır.',
      durus: NamazDurusTipi.secde,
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
      durus: NamazDurusTipi.kade,
    ),
    _NamazAdim(
      no: 8,
      baslik: 'Selam Vererek Namazı Tamamlama',
      aciklama:
          'Önce sağ omuza, sonra sol omuza baş çevrilerek selam verilir ve namaz tamamlanır.',
      okunanArapca: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
      okunanTurkce: 'Esselâmü aleyküm ve rahmetullâh',
      anlami: 'Allah\'ın selamı ve rahmeti üzerinize olsun.',
      durus: NamazDurusTipi.selam,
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
      ad: 'Bayram Namazı',
      toplam: 2,
      parcalar: [
        ('2 Vacip', 2, _vacipRenk),
      ],
      not: 'Ramazan ve Kurban Bayramı sabahlarında güneş doğduktan ~45 dk sonra cemaatle kılınır.',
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Abdest & Namaz Rehberi'),
          centerTitle: true,
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: [
              Tab(icon: Icon(Icons.water_drop_outlined), text: 'Abdest'),
              Tab(icon: Icon(Icons.accessibility_new), text: 'Namaz Kılınışı'),
              Tab(icon: Icon(Icons.format_list_numbered), text: 'Rekatlar'),
              Tab(icon: Icon(Icons.nights_stay_outlined), text: 'Nafileler'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. GÖRSELLİ ABDEST, GUSÜL & TEYEMMÜM SEKMESİ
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
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Abdestin 4 Farzı (Mâide Suresi, 6)',
                        style: TextStyle(
                          color: Color(0xFFF6D97A),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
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
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ..._abdestAdimlari.map((a) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                      border: a.farzMi
                          ? Border.all(
                              color: _farzRenk.withValues(alpha: 0.45),
                              width: 1.2,
                            )
                          : null,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AbdestGorselKarti(tip: a.gorsel, farzMi: a.farzMi),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor:
                                        a.farzMi ? _farzRenk : _sunnetRenk,
                                    child: Text(
                                      '${a.no}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (a.farzMi
                                              ? _farzRenk
                                              : _sunnetRenk)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      a.hukum,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: a.farzMi
                                            ? cs.primary
                                            : const Color(0xFFB38614),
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
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                a.aciklama,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(height: 1.45),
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
                  baslik: 'Gusül (Boy) Abdestinin 3 Farzı',
                  maddeler: const [
                    '1. Ağza su verip iyice çalkalamak (Mazmaza).',
                    '2. Burna genze kadar su çekip temizlemek (İstinşak).',
                    '3. İğne ucu kadar kuru yer kalmayacak şekilde bütün bedeni yıkamak.',
                  ],
                ),
                const SizedBox(height: 10),
                _BilgiKutusu(
                  baslik: 'Teyemmümün 2 Farzı (Su Bulunamadığında)',
                  maddeler: const [
                    '1. Teyemmüm etmeye niyet etmek.',
                    '2. Elleri temiz toprağa (veya toprak cinsinden yüzeye) iki kez vurup ilkinde yüzü, ikincisinde sağ ve sol kolu dirseklerle beraber meshetmek.',
                  ],
                ),
              ],
            ),

            // 2. GÖRSELLİ NAMAZ KILINIŞI SEKMESİ
            ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _namazAdimlari.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = _namazAdimlari[i];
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
                          NamazDurusKarti(tip: n.durus),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${n.no}. Adım • ${n.baslik}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  n.aciklama,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(height: 1.45),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (n.okunanArapca.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                n.okunanArapca,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 20,
                                  height: 1.7,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                n.okunanTurkce,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: cs.primary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Anlamı: ${n.anlami}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Text(
                          n.okunanTurkce,
                          style: TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

            // 3. REKAT SAYILARI SEKMESİ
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
                                fontSize: 12,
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
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.$3.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: p.$3.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              p.$1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : p.$3,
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
                            .bodySmall
                            ?.copyWith(height: 1.4),
                      ),
                    ],
                  ),
                );
              },
            ),

            // 4. NAFİLE NAMAZLAR SEKMESİ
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
                              color: cs.primary, size: 20),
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
                          Icon(Icons.schedule, size: 15, color: cs.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Vakit: ${n.vakit}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.repeat, size: 15, color: cs.secondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Rekat: ${n.rekat}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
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
                            ?.copyWith(height: 1.45),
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
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold, color: cs.primary),
          ),
          const SizedBox(height: 6),
          ...maddeler.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                m,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(height: 1.45),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
