import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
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

/// Mevlid-i Şerîf, Merasim Duaları ve Hocalar (İmam / Müezzin) Yardımcı Rehberi.
/// - Süleyman Çelebi Mevlid-i Şerîf bahirleri + gerçek Türkçe sesli okuma (MP3)
/// - Mevlid programı akışı, Mevlid Duası, Hatim Duası, Yemek Duası, Nikâh & Cenaze Telkin
/// - Cuma/Bayram Hutbe Arapça başlangıç-bitiş metinleri ve Aşr-ı Şerîf önerileri
class MevlidEkrani extends StatefulWidget {
  const MevlidEkrani({super.key});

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
          'Bahir sonunda cemaatle birlikte: "Allâhümme salli alâ seyyidinâ Muhammedin ve alâ âli seyyidinâ Muhammed."',
    ),
    _MevlidBolum(
      baslik: '2. Velâdet Bahri',
      altBaslik: 'Peygamber Efendimiz\'in (s.a.v.) Dünyayı Teşrifleri',
      arapca: 'وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِلْعَالَمِينَ',
      metin:
          'Âmine Hâtun Muhammed ânesi\nOl sadeften doğdu ol dür dânesi\n\n'
          'Çünki Abdullah\'tan oldu hâmile\nVakt erişti hafta vü eyyâm ile\n\n'
          'Hem Muhammed gelmesi oldu yakîn\nÇok alâmetler belirdi gelmedin\n\n'
          'Ol rebîülevvel ayın nicesi\nOn ikinci gice isneyn gicesi\n\n'
          'Ol gice kim doğdu ol hayrü\'l-beşer\nAnesi anda neler gördü neler\n\n'
          'Doğdu ol sâatte ol sultân-ı dîn\nNûra gark oldu semâvât ü zemîn\n\n'
          'Ger dileseniz bulasız oddan necât\nAşk ile derd ile edin es-salât!',
      notBilgi:
          'Velâdet bahrinin "Doğdu ol sâatte..." beytinde cemaat hürmeten kıyama (ayağa) kalkıp salavat getirir.',
    ),
    _MevlidBolum(
      baslik: '3. Merhaba Bahri',
      altBaslik: 'Resûlullah\'a (s.a.v.) Tazim ve Selamlama',
      arapca: 'اَلصَّلَاةُ وَالسَّلَامُ عَلَيْكَ يَا رَسُولَ اللَّهِ',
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
      metin:
          'Yâ İlâhî ol Muhammed hürmeti\nKim anınla bağışlarsın ümmeti\n\n'
          'İki cihânda azîz eyle bizi\nMahşer içinde yüzü ak et bizi\n\n'
          'Rahmetinle yarlıga cümlemizi\nCennetinle şâd kıl her birimizi\n\n'
          'Hem Süleymân-ı fakîre rahmet et\nYoldaşı îmân mekânın cennet et\n\n'
          'Ümmetinden râzı olsun ol Muîn\nRahmetullâhi aleyhim ecmaîn!',
    ),
  ];

  static const List<_MevlidBolum> _dualarVeMerasim = [
    _MevlidBolum(
      baslik: 'Mevlid Duası (Tam Metin)',
      altBaslik: 'Sesli Dinle • Hocalar ve Cemaat İçin',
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
      altBaslik: 'Hatim Merasimleri İçin',
      arapca:
          'اَللّٰهُمَّ ارْحَمْنَا بِالْقُرْاٰنِ وَاجْعَلْهُ لَنَا اِمَامًا وَنُورًا وَهُدًى وَرَحْمَةً',
      metin:
          'Allah\'ım! Kur\'an-ı Kerim ile bize merhamet eyle. Onu bizim için önder, nur, hidayet ve rahmet kıl. Allah\'ım! Kur\'an\'dan unuttuklarımızı bize hatırlat, bilmediklerimizi öğret; gece ve gündüz vakitlerinde onu okumayı bize nasip eyle ve onu bizim için lehimize şahit kıl Ya Rabbel âlemîn.\n\n'
          'Okunan bu hatm-i şerifin sevabını Peygamber Efendimiz\'in (s.a.v.) ve tüm geçmişlerimizin ruhlarına bağışladık, kabul eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Yemek & İkram Duası',
      altBaslik: 'Mevlid ve Davet Sofraları İçin',
      arapca:
          'اَلْحَمْدُ لِلّٰهِ الَّذٖى اَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مِنَ الْمُسْلِمٖينَ',
      metin:
          'Bizi yediren, içiren ve Müslümanlardan kılan Allah\'a hamd olsun.\n'
          'Ya Rabbi! Bu sofrayı hazırlayan, ikramda bulunan kardeşlerimizin hanelerine bereket, kazançlarına helal bolluk, geçmişlerine rahmet eyle. Nimetin şükrünü eda etmeyi cümlemize nasip eyle. El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Nikâh Duası (Hocalar İçin)',
      altBaslik: 'Dini Nikâh Akdi Sonrası',
      arapca:
          'بَارَكَ اللّٰهُ لَكَ وَبَارَكَ عَلَيْكَ وَجَمَعَ بَيْنَكُمَا فٖى خَيْرٍ',
      metin:
          'Allah\'ım! Bu akdi mübarek eyle. Bu iki gencin arasına Hz. Âdem ile Hz. Havvâ, Hz. Peygamber Efendimiz (s.a.v.) ile Hz. Hatice-i Kübrâ, Hz. Ali ile Hz. Fâtıma arasındaki muhabbet, ülfet ve sadakatten ihsan eyle.\n'
          'Kendilerine hayırlı, salih evlatlar, huzurlu bir yuva ve iki cihan saadeti nasip eyle Ya Rabbi! El-Fâtiha.',
    ),
    _MevlidBolum(
      baslik: 'Cenaze & Telkin Rehberi',
      altBaslik: 'Definden Sonra Hocalar İçin Hatırlatma',
      arapca: 'إِنَّا لِلّٰهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
      metin:
          '1. Definden sonra kabir başında Bakara 1-5, İhlâs, Felâk, Nâs ve Fâtiha okunur.\n'
          '2. Merhum/merhume için bağışlanma ve sabır duası yapılır ("Allah\'ım, kabrini cennet bahçelerinden bir bahçe eyle, sualini kolaylaştır").\n'
          '3. Cemaat ayrıldıktan sonra imam/hoca kabir başında durarak telkin verir:\n'
          '   • "Ey Allah\'ın kulu! Dünyadan ahirete giderken üzerinde bulunduğun şehadeti hatırla: Eşhedü en lâ ilâhe illallah ve eşhedü enne Muhammeden abdühû ve Resûlüh."\n'
          '   • "Rabbim Allah, dinim İslam, peygamberim Hz. Muhammed (s.a.v.), kitabım Kur\'an, kıblem Kâbe de."\n'
          '   • "Allah\'ım, onu yalnız bırakma; Sen vârislerin en hayırlısısın."',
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
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE5C158),
                      foregroundColor: const Color(0xFF071A15),
                    ),
                    onPressed: () => _sesOynatDuraklat(b.sesUrl!),
                    icon: Icon(
                      buCaliyor ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      buCaliyor
                          ? 'Sesli Okumayı Duraklat'
                          : 'Gerçek Sesli Dinle',
                      style: const TextStyle(fontWeight: FontWeight.w800),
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

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            children: [
              Text(
                'Mevlid & Hocalar Rehberi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17.5),
              ),
              Text(
                'Mevlid-i Şerîf • Dualar • Hutbe & Merasim',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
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
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.auto_stories_rounded, size: 18), text: 'Mevlid'),
              Tab(icon: Icon(Icons.volunteer_activism_rounded, size: 18), text: 'Dualar'),
              Tab(icon: Icon(Icons.mosque_rounded, size: 18), text: 'Hutbe & Aşr'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _bolumListesi(_mevlidBahirleri, cs, isDark),
            _bolumListesi(_dualarVeMerasim, cs, isDark),
            _bolumListesi(_hutbeVeAsir, cs, isDark),
          ],
        ),
      ),
    );
  }
}
