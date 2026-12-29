import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tavaf_say_ekrani.dart';
import 'tema.dart';

/// Kutsal Mekânlar (Mekke, Medine, Taif), Adım Adım Umre & Hac Rehberi
/// ve etkileşimli Yolculuk Hazırlık Kontrol Listesi.
class UmreRehberiEkrani extends StatefulWidget {
  const UmreRehberiEkrani({super.key});

  @override
  State<UmreRehberiEkrani> createState() => _UmreRehberiEkraniState();
}

class _UmreRehberiEkraniState extends State<UmreRehberiEkrani>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  Set<int> _tamamlananlar = {};

  static const _kutsalMekanlar = [
    (
      sehir: 'MEKKE',
      ad: 'Kâbe-i Muazzama & Mescid-i Harâm',
      ozet: 'Müslümanların kıblesi, yeryüzünde Allah\'a ibadet için kurulan ilk mabet.',
      detay:
          'Hz. İbrahim ve Hz. İsmail (a.s.) tarafından temelleri yükseltilmiştir. Mescid-i Harâm\'da kılınan bir namazın sevabı diğer mescitlerde kılınan yüz bin namaza denktir.',
    ),
    (
      sehir: 'MEKKE',
      ad: 'Nur Dağı & Hira Mağarası',
      ozet: 'İlk vahyin ("Oku!") indiği mübarek mağara.',
      detay:
          'Mekke\'nin kuzeydoğusunda yer alır. Peygamber Efendimiz (s.a.v.) nübüvvetten önce burada tefekkür ederdi; Alak Suresi\'nin ilk beş ayeti burada nazil olmuştur.',
    ),
    (
      sehir: 'MEKKE',
      ad: 'Arafat, Müzdelife & Mina',
      ozet: 'Haccın en büyük rüknü olan vakfenin ve şeytan taşlamanın yapıldığı mübarek beldeler.',
      detay:
          'Peygamber Efendimiz (s.a.v.) "Hac Arafat\'tır" buyurmuş ve Veda Hutbesi\'ni burada irad etmiştir.',
    ),
    (
      sehir: 'MEKKE',
      ad: 'Sevr Mağarası',
      ozet: 'Hicret yolculuğunda üç gün sığınılan ve Kur\'an\'da anılan mağara.',
      detay:
          'Tevbe Suresi 40. ayette geçen "Üzülme, şüphesiz Allah bizimle beraberdir" müjdesinin verildiği yerdir.',
    ),
    (
      sehir: 'MEDİNE',
      ad: 'Mescid-i Nebevî & Ravza-i Mutahhara',
      ozet: 'Peygamber Efendimizin (s.a.v.) mescidi ve cennet bahçelerinden bir bahçe.',
      detay:
          '"Evimle minberim arası cennet bahçelerinden bir bahçedir" hadis-i şerifiyle müjdelenmiştir.',
    ),
    (
      sehir: 'MEDİNE',
      ad: 'Kuba Mescidi',
      ozet: 'İslam tarihinde takva üzerine inşa edilen ilk mescit.',
      detay:
          'Evinde abdest alıp Kuba Mescidi\'nde iki rekât namaz kılana bir umre sevabı verileceği müjdelenmiştir.',
    ),
    (
      sehir: 'MEDİNE',
      ad: 'Uhud Şehitliği',
      ozet: 'Hz. Hamza (r.a.) ve Uhud şehitlerinin medfun bulunduğu mübarek alan.',
      detay:
          'Peygamber Efendimiz (s.a.v.) "Uhud bizi sever, biz de onu severiz" buyurmuştur.',
    ),
    (
      sehir: 'TAİF',
      ad: 'Taif & İbn Abbas Mescidi',
      ozet: 'Sabır, rahmet ve affediciliğin sembolü olan tarihi belde.',
      detay:
          'Peygamber Efendimiz (s.a.v.) zorlu Taif yolculuğunda bile beddua etmemiş, nesillerinden iman edenler çıkması için dua etmiştir.',
    ),
  ];

  static const _umreAdimlari = [
    (
      no: '1',
      baslik: 'İhram & Niyet (Mîkât)',
      metin:
          'Mîkât sınırını geçmeden gusül abdesti al, ihrama gir, 2 rekât ihram namazı kıl ve "Allah\'ım, senin rızan için umre yapmak istiyorum, onu bana kolaylaştır ve benden kabul eyle" diyerek niyet et.',
    ),
    (
      no: '2',
      baslik: 'Telbiye Getirmek',
      metin:
          'Lebbeyk Allâhümme lebbeyk, lebbeyke lâ şerîke leke lebbeyk. İnnel-hamde ven-ni\'mete leke vel-mülk, lâ şerîke lek.',
    ),
    (
      no: '3',
      baslik: 'Kâbe\'yi Tavaf (7 Şavt)',
      metin:
          'Hacerü\'l-Esved hizasından başlayarak Kâbe\'yi soluna alıp 7 kez dön. Tavaf sonrasında Makam-ı İbrahim civarında 2 rekât tavaf namazı kıl ve kıbleye dönerek Zemzem iç.',
    ),
    (
      no: '4',
      baslik: 'Safa – Merve Sa\'y (7 Tur)',
      metin:
          'Safa\'dan Merve\'ye 4 gidiş, Merve\'den Safa\'ya 3 dönüş olmak üzere toplam 7 şavt yürüyerek Sa\'y ibadetini tamamla.',
    ),
    (
      no: '5',
      baslik: 'Tıraş / Taksir (İhramdan Çıkış)',
      metin:
          'Erkekler saçlarını kısaltır veya tamamen tıraş eder; hanımlar saç uçlarından parmak ucu kadar keserek ihramdan çıkar. Umre tamamlanmıştır.',
    ),
  ];

  static const _hazirlikListesi = [
    'Pasaport (en az 6 ay geçerli) ve vize çıktısı',
    'Uçuş bileti, otel ve transfer belgeleri',
    'Erkekler için 2 takım pamuklu ihram & ihram kemeri',
    'Hanımlar için rahat, terletmeyen bol ferace ve başörtüsü',
    'Kokusuz sabun, kokusuz şampuan ve kokusuz vazelin',
    'Yedek kaymaz terlik ve bez ayakkabı torbası',
    'Cep boyu Kur\'an-ı Kerim veya Huzur Vakti çevrimdışı Mushaf',
    'Zikirmatik / tesbih ve küçük seccade',
    'Düzenli kullanılan reçeteli ilaçlar & basit ağrı kesici',
    'Güneş gözlüğü, şemsiye ve su matarası',
    'Powerbank, priz dönüştürücü (G tipi İngiliz prizi) ve şarj kablosu',
    'Küçük omuz/bel çantası (tavafta belgeler için)',
    'Bozuk Riyal ve acil iletişim numaraları notu',
    'Kişisel tırnak makası (sadece ihramdan çıkışta kullanılır)',
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _yukle();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    final p = await SharedPreferences.getInstance();
    final liste = p.getStringList('umre_hazirlik_v1') ?? const [];
    if (!mounted) return;
    setState(() {
      _tamamlananlar = liste.map(int.tryParse).whereType<int>().toSet();
    });
  }

  Future<void> _toggleHazirlik(int idx) async {
    setState(() {
      if (_tamamlananlar.contains(idx)) {
        _tamamlananlar.remove(idx);
      } else {
        _tamamlananlar.add(idx);
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
      'umre_hazirlik_v1',
      _tamamlananlar.map((e) => e.toString()).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final oran = _hazirlikListesi.isEmpty
        ? 0.0
        : _tamamlananlar.length / _hazirlikListesi.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Umre & Kutsal Mekânlar',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TavafSayEkrani()),
            ),
            icon: const Icon(Icons.loop_rounded, size: 18),
            label: const Text('Tavaf'),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Kutsal Mekânlar'),
            Tab(text: 'Umre Rehberi'),
            Tab(text: 'Hazırlık'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // 1. Kutsal Mekânlar
          ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _kutsalMekanlar.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              if (i == 0) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 172,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/kabe_banner.jpg',
                          fit: BoxFit.cover,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x22000000),
                                Color(0xCC061C16),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () async {
                              final uri = Uri.parse('https://www.youtube.com/SaudiQuranTv/live');
                              if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                                await launchUrl(
                                  Uri.parse('https://aloula.sba.sa/en/live/quran'),
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.live_tv_rounded, color: Colors.white, size: 15),
                                  SizedBox(width: 5),
                                  Text(
                                    'Kâbe 7/24 Canlı',
                                    style: TextStyle(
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
                        const Positioned(
                          left: 16,
                          right: 16,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MEKKE-İ MÜKERREME • RESMİ CANLI YAYIN',
                                style: TextStyle(
                                  color: Color(0xFFE5C158),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Kâbe-i Muazzama & Kutsal Beldeler',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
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
              final m = _kutsalMekanlar[i - 1];
              final medineBaslangic = m.sehir == 'MEDİNE' &&
                  (i - 1 == 0 || _kutsalMekanlar[i - 2].sehir != 'MEDİNE');
              final kart = HuzurKart(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: HuzurTema.altin.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        m.sehir,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: HuzurTema.altin,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      m.ad,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.ozet,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.detay,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.45),
                    ),
                  ],
                ),
              );
              if (!medineBaslangic) return kart;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: SizedBox(
                      height: 158,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/medine_banner.jpg',
                            fit: BoxFit.cover,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x1A000000), Color(0xCC061C16)],
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 16,
                            right: 16,
                            bottom: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MEDİNE-İ MÜNEVVERE',
                                  style: TextStyle(
                                    color: Color(0xFFE5C158),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Mescid-i Nebevî & Ravza-i Mutahhara',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  kart,
                ],
              );
            },
          ),

          // 2. Adım Adım Umre Rehberi
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._umreAdimlari.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: HuzurKart(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: cs.primary,
                          child: Text(
                            a.no,
                            style: TextStyle(
                              color: cs.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.baslik,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                a.metin,
                                style: const TextStyle(height: 1.45),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TavafSayEkrani(baslangicSekme: 0),
                        ),
                      ),
                      icon: const Icon(Icons.loop_rounded),
                      label: const Text('Tavafa Başla'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TavafSayEkrani(baslangicSekme: 1),
                        ),
                      ),
                      icon: const Icon(Icons.directions_walk_rounded),
                      label: const Text('Sa\'ye Başla'),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 3. Yolculuk Hazırlık Kontrol Listesi
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              HuzurKart(
                vurgulu: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Hazırlık İlerlemesi',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${_tamamlananlar.length}/${_hazirlikListesi.length} (%${(oran * 100).round()})',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: oran,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(_hazirlikListesi.length, (i) {
                final ok = _tamamlananlar.contains(i);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: CheckboxListTile(
                    value: ok,
                    onChanged: (_) => _toggleHazirlik(i),
                    title: Text(
                      _hazirlikListesi[i],
                      style: TextStyle(
                        fontWeight: ok ? FontWeight.w600 : FontWeight.normal,
                        color: ok ? const Color(0xFF047857) : null,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}
