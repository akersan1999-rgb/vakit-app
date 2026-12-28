import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class _PeygamberBilgi {
  final int sira;
  final String ad;
  final String lakap;
  final bool ululAzm;
  final String? kitap;
  final String hayati;
  final String kissasi;
  final String mucizeleri;
  final String kaynak;

  const _PeygamberBilgi({
    required this.sira,
    required this.ad,
    required this.lakap,
    this.ululAzm = false,
    this.kitap,
    required this.hayati,
    required this.kissasi,
    required this.mucizeleri,
    required this.kaynak,
  });
}

class PeygamberlerEkrani extends StatefulWidget {
  const PeygamberlerEkrani({super.key});

  @override
  State<PeygamberlerEkrani> createState() => _PeygamberlerEkraniState();
}

class _PeygamberlerEkraniState extends State<PeygamberlerEkrani> {
  String _arama = '';
  String _filtre = 'Tümü';
  final AudioPlayer _sesCalar = AudioPlayer();
  String? _calanPeygamber;

  static const Map<String, String> _peygamberSesleri = {
    'Hz. Âdem (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_adem.mp3',
    'Hz. Nûh (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_nuh.mp3',
    'Hz. İbrâhîm (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_ibrahim.mp3',
    'Hz. Yûsuf (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yusuf.mp3',
    'Hz. Mûsâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_musa.mp3',
    'Hz. Yûnus (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yunus.mp3',
    'Hz. Îsâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_isa.mp3',
    'Hz. Muhammed Mustafa (s.a.v.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_muhammed.mp3',
  };

  @override
  void dispose() {
    _sesCalar.dispose();
    super.dispose();
  }

  Future<void> _peygamberSesToggle(String ad, String url) async {
    try {
      if (_calanPeygamber == ad) {
        await _sesCalar.stop();
        if (mounted) setState(() => _calanPeygamber = null);
        return;
      }
      await _sesCalar.stop();
      if (mounted) setState(() => _calanPeygamber = ad);
      await _sesCalar.play(UrlSource(url));
      _sesCalar.onPlayerComplete.first.then((_) {
        if (mounted && _calanPeygamber == ad) {
          setState(() => _calanPeygamber = null);
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _calanPeygamber = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sesli anlatım yüklenemedi. İnternet bağlantınızı kontrol edin.')),
        );
      }
    }
  }

  static const _peygamberler = [
    _PeygamberBilgi(
      sira: 1,
      ad: 'Hz. Âdem (a.s.)',
      lakap: 'Ebu\'l-Beşer • Safiyyullah',
      hayati:
          'İlk insan ve ilk peygamberdir. Allah Teâlâ tarafından topraktan yaratılmış, eşi Hz. Havvâ ile cennete yerleştirildikten sonra imtihan gereği yeryüzüne indirilmiştir.',
      kissasi:
          'Allah ona bütün eşyanın isimlerini öğretti ve melekler ona secde etti; yalnızca İblis kibirlenip secde etmedi. Yasak ağaçtan tadınca Hz. Havvâ ile birlikte tövbe ettiler ve Allah tövbelerini kabul buyurdu.',
      mucizeleri:
          'Bütün varlıkların isimlerinin ve dillerinin kendisine öğretilmesi, 10 sahife verilmesi, yeryüzünde ilk ziraat ve zanaat bilgilerinin ilham edilmesi.',
      kaynak: 'Bakara 30-37 • A\'râf 11-25',
    ),
    _PeygamberBilgi(
      sira: 2,
      ad: 'Hz. İdrîs (a.s.)',
      lakap: 'İlk Kalem ve Terzilik Öncüsü',
      hayati:
          'Hz. Şît\'ten sonra gönderilen, doğruluğu ve sabrıyla Kur\'an\'da övülen peygamberdir. Kendisine 30 sahife verilmiştir.',
      kissasi:
          'Kavmini tevhide, ilme ve güzel ahlaka çağırdı. Kur\'an-ı Kerim\'de onun "yüce bir makama yükseltildiği" bildirilir.',
      mucizeleri:
          'Kalemle ilk yazı yazan, dikiş dikip elbise hazırlayan ve astronomi/hesap ilimlerinde öncü kılınan peygamber olması.',
      kaynak: 'Meryem 56-57 • Enbiyâ 85',
    ),
    _PeygamberBilgi(
      sira: 3,
      ad: 'Hz. Nûh (a.s.)',
      lakap: 'Şeyhü\'l-Enbiyâ (Ülü\'l-Azm)',
      ululAzm: true,
      hayati:
          'Ülü\'l-Azm peygamberlerin ilkidir. Kavmini 950 yıl boyunca gece gündüz bıkmadan Allah\'ın birliğine davet etmiştir.',
      kissasi:
          'Kavminin inkârı ve alayları üzerine Allah\'ın emriyle büyük bir gemi inşa etti. Büyük Tufan koptuğunda inananlar ve her canlıdan birer çift gemiye binerek kurtuldu; gemi Cûdî dağına oturdu.',
      mucizeleri:
          'Vahiy ile dev gemiyi inşa etmesi, Tufan sularının ortasında inananların selametle kurtulması.',
      kaynak: 'Hûd 25-48 • Nûh Suresi',
    ),
    _PeygamberBilgi(
      sira: 4,
      ad: 'Hz. Hûd (a.s.)',
      lakap: 'Âd Kavminin Peygamberi',
      hayati:
          'Yemen ile Umman arasındaki Ahkâf bölgesinde yaşayan, güçlü ve görkemli binalar kuran Âd kavmine gönderilmiştir.',
      kissasi:
          'Putlara tapan ve güçleriyle böbürlenen kavmini tevhide çağırdı. İnanmayan kavim yedi gece sekiz gün süren şiddetli bir kasırga ile helâk olurken Hz. Hûd ve müminler kurtuldu.',
      mucizeleri:
          'Kendisine ve inananlara zarar vermeyen kasırganın inkârcı kavmi helâk etmesi.',
      kaynak: 'A\'râf 65-72 • Hûd 50-60',
    ),
    _PeygamberBilgi(
      sira: 5,
      ad: 'Hz. Sâlih (a.s.)',
      lakap: 'Semûd Kavminin Peygamberi',
      hayati:
          'Hicaz ile Şam arasındaki Hicr bölgesinde kayaları oyarak evler yapan Semûd kavmine gönderilmiştir.',
      kissasi:
          'Kavmi kendisinden mucize isteyince Allah\'ın izniyle kayadan bir deve çıktı. Deveye dokunmamaları emredildiği hâlde inkârcılar deveyi kesince korkunç bir sarsıntı ve çığlıkla helâk oldular.',
      mucizeleri:
          'Sert kayanın içinden canlı ve gebe bir devenin çıkması (Nâkatullâh).',
      kaynak: 'A\'râf 73-79 • Şems 11-15',
    ),
    _PeygamberBilgi(
      sira: 6,
      ad: 'Hz. İbrâhîm (a.s.)',
      lakap: 'Halîlullah (Ülü\'l-Azm)',
      ululAzm: true,
      hayati:
          'Tevhid mücadelesinin sembolü ve peygamberlerin atasıdır. Babil\'de Nemrut ve putperest kavmine karşı tek başına hakkı savunmuş, oğlu Hz. İsmâîl ile Kâbe\'yi inşa etmiştir.',
      kissasi:
          'Putları kırıp halkı düşünmeye sevk edince Nemrut tarafından dev bir ateşe atıldı; ancak Allah ateşe "Ey ateş, İbrâhîm\'e serin ve selamet ol" buyurdu. Oğlu İsmâîl ile kurban imtihanını tam bir teslimiyetle verdi.',
      mucizeleri:
          'Büyük ateşin kendisini yakmaması, dört kuşun diriltilerek kendisine gösterilmesi, 10 sahife verilmesi.',
      kaynak: 'Bakara 124-127, 260 • Enbiyâ 51-71 • Sâffât 100-111',
    ),
    _PeygamberBilgi(
      sira: 7,
      ad: 'Hz. Lût (a.s.)',
      lakap: 'Sedom ve Gomore Peygamberi',
      hayati:
          'Hz. İbrâhîm\'in yeğenidir. Lût Gölü çevresinde yaşayan ve büyük ahlaksızlıklara sapan kavmine peygamber olarak gönderilmiştir.',
      kissasi:
          'Kavmini yıllarca hayâya, temizliğe ve tevhide davet etti. İnanmayan ve misafir meleklere saldırmaya kalkan kavim sabaha karşı şehirleri altüst edilerek helâk edildi; Hz. Lût ve inanan ailesi kurtuldu.',
      mucizeleri:
          'Meleklerin insan suretinde gelip kendisini koruması ve kavmin gözlerinin kör edilmesi.',
      kaynak: 'Hûd 77-83 • Hicr 57-77',
    ),
    _PeygamberBilgi(
      sira: 8,
      ad: 'Hz. İsmâîl (a.s.)',
      lakap: 'Zebîhullah',
      hayati:
          'Hz. İbrâhîm ile Hz. Hâcer\'in oğludur. Mekke vadisinde büyümüş, babasıyla birlikte Kâbe-i Muazzama\'nın temellerini yükseltmiştir.',
      kissasi:
          'Annesi Hz. Hâcer bebek İsmâîl için Safâ ile Merve arasında su ararken ayaklarının dibinden Zemzem suyu fışkırdı. Kurban imtihanında "Babacığım, emrolunduğun şeyi yap; beni sabredenlerden bulacaksın" diyerek eşsiz teslimiyet gösterdi.',
      mucizeleri:
          'Bebekken ayaklarının altından Zemzem pınarının çıkması, kurban yerine gökten koç indirilmesi.',
      kaynak: 'Bakara 127 • Sâffât 102-107',
    ),
    _PeygamberBilgi(
      sira: 9,
      ad: 'Hz. İshâk (a.s.)',
      lakap: 'Müjdelenen Peygamber',
      hayati:
          'Hz. İbrâhîm ile Hz. Sâre\'nin ileri yaşlarında meleklerin müjdesiyle dünyaya gelen oğludur. Şam ve Filistin bölgesinde peygamberlik yapmıştır.',
      kissasi:
          'Babası Hz. İbrâhîm\'in tevhid yolunu sürdürmüş, soyundan Hz. Ya\'kûb, Hz. Yûsuf, Hz. Mûsâ, Hz. Dâvûd ve Hz. Îsâ gibi pek çok peygamber gelmiştir.',
      mucizeleri:
          'Anne ve babasının çok yaşlı olduğu bir dönemde Allah\'ın lütfuyla dünyaya gelmesi ve soyunun bereketlendirilmesi.',
      kaynak: 'Hûd 71 • Sâffât 112-113',
    ),
    _PeygamberBilgi(
      sira: 10,
      ad: 'Hz. Ya\'kûb (a.s.)',
      lakap: 'İsrâîl (Allah\'ın Kulu)',
      hayati:
          'Hz. İshâk\'ın oğlu, Hz. Yûsuf\'un babasıdır. Ken\'ân diyarında yaşamış, on iki oğlunu tevhid ve güzel ahlakla yetiştirmiştir.',
      kissasi:
          'Oğlu Yûsuf\'a duyduğu hasretle yıllarca "sabr-ı cemîl" (güzel sabır) gösterdi, üzüntüden gözleri görmez oldu; Yûsuf\'un gömleği yüzüne sürülünce gözleri yeniden açıldı.',
      mucizeleri:
          'Hz. Yûsuf\'un gömleğinin kokusunu kilometrelerce uzaktan hissetmesi ve gömleğin temasıyla gözlerinin şifa bulması.',
      kaynak: 'Yûsuf 84-96 • Bakara 132-133',
    ),
    _PeygamberBilgi(
      sira: 11,
      ad: 'Hz. Yûsuf (a.s.)',
      lakap: 'Ahsenü\'l-Kasas (En Güzel Kıssa)',
      hayati:
          'Hz. Ya\'kûb\'un oğludur. Kur\'an-ı Kerim\'de hayatı baştan sona müstakil bir surede anlatılan peygamberdir.',
      kissasi:
          'Kardeşleri tarafından kuyuya atıldı, Mısır\'da köle olarak satıldı, iffetini koruduğu için haksız yere zindana girdi. Kralın rüyasını yorumlayınca Mısır hazinesinin başına geçti, kıtlık yıllarında insanları kurtardı ve kardeşlerini affetti.',
      mucizeleri:
          'Rüya tabirinde eşsiz ilim verilmesi, gömleğinin babasının gözlerini açması, kıtlık yıllarını önceden haber vermesi.',
      kaynak: 'Yûsuf Suresi (Tamamı)',
    ),
    _PeygamberBilgi(
      sira: 12,
      ad: 'Hz. Eyyûb (a.s.)',
      lakap: 'Sabır Timsali',
      hayati:
          'Şam civarında zenginlik ve bereket içinde yaşarken malı, evlatları ve sağlığı ile ağır bir imtihandan geçen peygamberdir.',
      kissasi:
          'Yıllarca süren ağır hastalığına rağmen asla isyan etmedi; "Rabbim, bana zarar dokundu; Sen merhametlilerin en merhametlisisin" diye dua edince Allah şifa ve eskisinden daha fazla nimet ihsan etti.',
      mucizeleri:
          'Ayağını yere vurmasıyla yerden şifalı soğuk bir su pınarının fışkırması ve yıkandığında tüm yaralarının anında iyileşmesi.',
      kaynak: 'Enbiyâ 83-84 • Sâd 41-44',
    ),
    _PeygamberBilgi(
      sira: 13,
      ad: 'Hz. Şuayb (a.s.)',
      lakap: 'Hatîbü\'l-Enbiyâ',
      hayati:
          'Medyen ve Eyke halkına gönderilmiş, etkileyici hitabetiyle tanınan peygamberdir. Hz. Mûsâ\'nın kayınpederidir.',
      kissasi:
          'Ölçü ve tartıda hile yapan, insanları aldatan kavmini dürüstlüğe ve tevhide çağırdı. İnanmayan kavim gölge günü azabı ve şiddetli sarsıntı ile helâk oldu.',
      mucizeleri:
          'Güzel ve hikmetli hitabeti, inkârcı kavme gelecek azabı önceden haber vermesi.',
      kaynak: 'A\'râf 85-93 • Hûd 84-95',
    ),
    _PeygamberBilgi(
      sira: 14,
      ad: 'Hz. Mûsâ (a.s.)',
      lakap: 'Kelîmullah (Ülü\'l-Azm)',
      ululAzm: true,
      kitap: 'Tevrat',
      hayati:
          'Kur\'an\'da adı en çok geçen peygamberdir. Firavun\'un zulmü altında ezilen İsrâiloğullarını kurtarmak üzere görevlendirilmiş ve kendisine Tevrat verilmiştir.',
      kissasi:
          'Bebekken sandıkla Nil nehrine bırakıldı ve Firavun\'un sarayında büyüdü. Tûr dağında Allah\'ın kelâmına muhatap oldu. Firavun\'un sihirbazlarını yendi ve kavmini Kızıldeniz\'den geçirerek kurtardı.',
      mucizeleri:
          'Asasının büyük bir yılana dönüşmesi, elinin bembeyaz parlaması (Yed-i Beyzâ), Kızıldeniz\'in ikiye yarılması, asasını taşa vurunca 12 pınar fışkırması, Tûr\'da vasıtasız hitap.',
      kaynak: 'Tâhâ 9-98 • Kasas 3-43 • Şuarâ 10-68',
    ),
    _PeygamberBilgi(
      sira: 15,
      ad: 'Hz. Hârûn (a.s.)',
      lakap: 'Hz. Mûsâ\'nın Kardeşi ve Yardımcısı',
      hayati:
          'Hz. Mûsâ\'nın ağabeyidir. Hz. Mûsâ\'nın duası üzerine kendisine peygamberlik ve yardımcı görev verilmiştir.',
      kissasi:
          'Firavun\'a karşı tebliğde kardeşine destek oldu. Hz. Mûsâ Tûr dağına gittiğinde Sâmirî\'nin buzağı fitnesine karşı kavmini uyarmaya çalıştı.',
      mucizeleri:
          'Fasih ve etkileyici konuşma gücü, kardeşiyle birlikte Firavun karşısında gösterdiği peygamberlik delilleri.',
      kaynak: 'Tâhâ 29-36, 90-94 • Furkân 35',
    ),
    _PeygamberBilgi(
      sira: 16,
      ad: 'Hz. Zülkifl (a.s.)',
      lakap: 'Sabırlı ve Salih Peygamber',
      hayati:
          'Kur\'an-ı Kerim\'de sabırlı, salih ve seçkin kullar arasında zikredilen peygamberdir.',
      kissasi:
          'Halkı arasında adaletle hükmetmiş, gündüzleri oruç tutup geceleri ibadetle geçirerek verdiği sözleri titizlikle yerine getirmiştir.',
      mucizeleri:
          'Üstün sabır, adalet ve ilahî rahmete mazhar kılınması.',
      kaynak: 'Enbiyâ 85-86 • Sâd 48',
    ),
    _PeygamberBilgi(
      sira: 17,
      ad: 'Hz. Dâvûd (a.s.)',
      lakap: 'Peygamber ve Adil Hükümdar',
      kitap: 'Zebur',
      hayati:
          'Hem peygamberlik hem de hükümdarlık verilen, kendisine Zebur indirilen peygamberdir. Kendi el emeğiyle geçinirdi.',
      kissasi:
          'Genç yaşında zalim Câlût\'u yenmiş, adaletli yönetimi ve bir gün oruç tutup bir gün iftar etme (Savm-ı Dâvûd) ibadetiyle örnek olmuştur.',
      mucizeleri:
          'Demirin elinde balmumu gibi yumuşayıp zırh yapabilmesi, Zebur okurken dağların ve kuşların kendisiyle birlikte tesbih etmesi.',
      kaynak: 'Sebe 10-11 • Sâd 17-26 • Bakara 251',
    ),
    _PeygamberBilgi(
      sira: 18,
      ad: 'Hz. Süleymân (a.s.)',
      lakap: 'Hikmet ve Mülk Sahibi Peygamber',
      hayati:
          'Hz. Dâvûd\'un oğludur. Allah ona hiç kimseye nasip olmayan muazzam bir mülk, hikmet ve ilim vermiş; buna rağmen daima şükreden bir kul olmuştur.',
      kissasi:
          'Karıncalar vadisinden geçerken bir karıncanın uyarısını işitip tebessüm etti ve şükretti. Hüdhüd kuşu aracılığıyla Sebe Melikesi Belkıs\'ı tevhide davet etti ve Belkıs iman etti.',
      mucizeleri:
          'Kuşların ve karıncaların dilini anlaması, rüzgârın emrine verilmesi, cinlerin ve şeytanların emrinde çalışması, erimiş bakır kaynağının akıtılması.',
      kaynak: 'Neml 15-44 • Sebe 12-14 • Sâd 30-40',
    ),
    _PeygamberBilgi(
      sira: 19,
      ad: 'Hz. İlyâs (a.s.)',
      lakap: 'Ba\'lebek Peygamberi',
      hayati:
          'İsrâiloğulları arasında "Ba\'l" adlı puta tapmaya başlayan kavmi tevhide döndürmek için gönderilmiştir.',
      kissasi:
          'Kavmine "Yaratıcıların en güzeli olan Allah\'ı bırakıp Ba\'l\'e mi yakarıyorsunuz?" diye seslendi. Sabır ve sebatından dolayı Kur\'an\'da selam ile anılır.',
      mucizeleri:
          'Duasıyla kuraklık ve bereket hadiselerinin gerçekleşmesi, kavmini uyaran olağanüstü deliller.',
      kaynak: 'Sâffât 123-132 • En\'âm 85',
    ),
    _PeygamberBilgi(
      sira: 20,
      ad: 'Hz. Elyesa (a.s.)',
      lakap: 'Hz. İlyâs\'ın Halefi',
      hayati:
          'Hz. İlyâs\'tan sonra İsrâiloğullarına peygamber olarak gönderilmiş, Kur\'an\'da "âlemlere üstün kılınan hayırlı kullar" arasında övülmüştür.',
      kissasi:
          'Hz. İlyâs\'ın yanında yetişip onun tevhid mücadelesini sürdürmüş, halkı Tevrat\'ın hükümlerine ve adalete davet etmiştir.',
      mucizeleri:
          'Allah\'ın izniyle hastaların şifa bulması ve ilahî teyitlerle tebliğini sürdürmesi.',
      kaynak: 'En\'âm 86 • Sâd 48',
    ),
    _PeygamberBilgi(
      sira: 21,
      ad: 'Hz. Yûnus (a.s.)',
      lakap: 'Zünnûn (Balık Sahibi)',
      hayati:
          'Irak\'taki Ninova halkına gönderilmiştir. Yüz binden fazla kişiden oluşan kavmi sonunda topluca iman edip azaptan kurtulmuştur.',
      kissasi:
          'Kavmine darılıp izinsiz ayrılınca bindiği gemide kur\'a sonucu denize atıldı ve büyük bir balık onu yuttu. Balığın karnında "Lâ ilâhe illâ ente sübhâneke innî küntü minez-zâlimîn" diye yalvarınca Allah onu selametle sahile çıkardı.',
      mucizeleri:
          'Büyük balığın karnında sağ kalması, sahile çıkarıldığında başı ucunda şifalı kabak ağacının bitirilmesi.',
      kaynak: 'Enbiyâ 87-88 • Sâffât 139-148 • Yûnus 98',
    ),
    _PeygamberBilgi(
      sira: 22,
      ad: 'Hz. Zekeriyyâ (a.s.)',
      lakap: 'Hz. Meryem\'in Hamisi',
      hayati:
          'Kudüs\'te Beytü\'l-Makdis\'te hizmet eden, Hz. Meryem\'in bakımını üstlenen ve marangozlukla geçinen peygamberdir.',
      kissasi:
          'Çok yaşlandığı ve eşi de çocuk sahibi olamadığı hâlde samimiyetle Allah\'a dua etti; melekler kendisine Hz. Yahyâ\'yı müjdeledi.',
      mucizeleri:
          'İleri yaşta mucizevî şekilde evlat (Hz. Yahyâ) verilmesi, mihrapta Hz. Meryem\'in yanında mevsimsiz rızıkların görülmesi.',
      kaynak: 'Âl-i İmrân 37-41 • Meryem 2-11',
    ),
    _PeygamberBilgi(
      sira: 23,
      ad: 'Hz. Yahyâ (a.s.)',
      lakap: 'Gençliğinde Hikmet Verilen Peygamber',
      hayati:
          'Hz. Zekeriyyâ\'nın oğludur. Daha çocuk yaşta kendisine hikmet, merhamet ve gönül temizliği verilmiştir.',
      kissasi:
          'Anne-babasına son derece hürmetkâr, yumuşak kalpli ve takva sahibi bir peygamber olarak hakikati korkusuzca savunmuştur.',
      mucizeleri:
          'Doğumunun Allah tarafından müjdelenmesi ve "Yahyâ" isminin ilk kez kendisine verilmesi, çocuk yaşta hikmet sahibi kılınması.',
      kaynak: 'Meryem 12-15 • Âl-i İmrân 39',
    ),
    _PeygamberBilgi(
      sira: 24,
      ad: 'Hz. Îsâ (a.s.)',
      lakap: 'Rûhullah • Mesîh (Ülü\'l-Azm)',
      ululAzm: true,
      kitap: 'İncil',
      hayati:
          'Hz. Meryem\'den babasız olarak mucizevî şekilde dünyaya gelmiş, kendisine İncil verilmiş ve son peygamber Hz. Muhammed\'i (s.a.v.) "Ahmed" ismiyle müjdelemiştir.',
      kissasi:
          'Havarileriyle birlikte İsrâiloğullarını yalnızca Allah\'a kulluğa çağırdı. İnkârcılar ona tuzak kurduğunda Allah onu koruyarak katına yükseltti.',
      mucizeleri:
          'Babasız dünyaya gelmesi, beşikteyken konuşması, çamurdan yaptığı kuşa üfleyince Allah\'ın izniyle canlanması, doğuştan körleri ve alaca hastalarını iyileştirmesi, gökten sofra (Mâide) indirilmesi.',
      kaynak: 'Âl-i İmrân 45-55 • Meryem 16-36 • Mâide 110-115',
    ),
    _PeygamberBilgi(
      sira: 25,
      ad: 'Hz. Muhammed Mustafa (s.a.v.)',
      lakap: 'Hâtemü\'l-Enbiyâ • Rahmeten lil-Âlemîn (Ülü\'l-Azm)',
      ululAzm: true,
      kitap: 'Kur\'an-ı Kerim',
      hayati:
          '571 yılında Mekke\'de dünyaya gelen, 40 yaşında Hira mağarasında ilk vahyi alan ve tüm insanlığa rahmet olarak gönderilen son peygamberdir. 622\'de Medine\'ye hicret etmiş, 632\'de vefat etmiştir.',
      kissasi:
          'Mekke\'de 13 yıl ağır işkencelere rağmen sabırla tevhidi anlattı; Medine\'de kardeşlik, adalet ve merhamet toplumu kurdu. Veda Hutbesi ile insan haklarını, eşitliği ve emaneti tüm insanlığa ilan etti.',
      mucizeleri:
          'En büyük ve kıyamete kadar bâki mucizesi Kur\'an-ı Kerim\'dir. Ayrıca İsrâ ve Mi\'râc, Ay\'ın ikiye yarılması (Şakk-ı Kamer), parmaklarından su akması, az yemeğin bereketlenmesi ve gaybdan haber vermesi.',
      kaynak: 'Ahzâb 40 • Enbiyâ 107 • İsrâ 1 • Kamer 1',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final q = _arama.trim().toLowerCase();

    final liste = _peygamberler.where((p) {
      if (_filtre == 'Ülü\'l-Azm' && !p.ululAzm) return false;
      if (_filtre == 'Kitap Verilenler' && p.kitap == null) return false;
      if (q.isEmpty) return true;
      return p.ad.toLowerCase().contains(q) ||
          p.lakap.toLowerCase().contains(q) ||
          p.hayati.toLowerCase().contains(q) ||
          p.kissasi.toLowerCase().contains(q) ||
          p.mucizeleri.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peygamberler Tarihi'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 92,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/peygamber_banner.jpg'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      const Color(0xFF061914).withValues(alpha: 0.55),
                      BlendMode.darken,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kur\'an-ı Kerim\'de Adı Geçen 25 Peygamber',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      "Kur'an'da adı geçen 25 Peygamber • Her hafta yenilenen seçki ve sesli anlatım",
                      style: TextStyle(color: Color(0xFFDDEAE3), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Builder(
            builder: (context) {
              final now = DateTime.now();
              final haftaNo = (now.difference(DateTime(now.year, 1, 1)).inDays ~/ 7) + 1;
              final haftaninPey = _peygamberler[haftaNo % _peygamberler.length];
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (sCtx) => DraggableScrollableSheet(
                      expand: false,
                      initialChildSize: 0.72,
                      maxChildSize: 0.92,
                      builder: (_, sc) => ListView(
                        controller: sc,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        children: [
                          Text(
                            '${haftaninPey.ad} — ${haftaninPey.lakap}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 12),
                          Text(haftaninPey.hayati, style: const TextStyle(height: 1.55, fontSize: 14)),
                          const SizedBox(height: 12),
                          const Text('Kıssası', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFE5C158))),
                          const SizedBox(height: 4),
                          Text(haftaninPey.kissasi, style: const TextStyle(height: 1.55, fontSize: 14)),
                          const SizedBox(height: 12),
                          const Text('Mucizeleri', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFE5C158))),
                          const SizedBox(height: 4),
                          Text(haftaninPey.mucizeleri, style: const TextStyle(height: 1.55, fontSize: 14)),
                          const SizedBox(height: 10),
                          Text(
                            'Kaynak: ${haftaninPey.kaynak}',
                            style: TextStyle(fontSize: 12, color: Theme.of(sCtx).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E4D3B).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5C158),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$haftaNo. HAFTA',
                            style: const TextStyle(
                              color: Color(0xFF071A15),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Haftanın Peygamberi',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE5C158),
                                ),
                              ),
                              Text(
                                '${haftaninPey.ad} — ${haftaninPey.lakap}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFFE5C158)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Peygamber, kıssa veya mucize ara...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _arama = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: ['Tümü', 'Ülü\'l-Azm', 'Kitap Verilenler'].map((f) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: _filtre == f,
                    onSelected: (_) => setState(() => _filtre = f),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final p = liste[idx];
                return Container(
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: (p.ululAzm
                              ? const Color(0xFFF0C75E)
                              : const Color(0xFF0B5D4B))
                          .withValues(alpha: p.ululAzm ? 0.65 : 0.25),
                    ),
                  ),
                  child: Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      leading: CircleAvatar(
                        backgroundColor: p.ululAzm
                            ? const Color(0xFF0D5C4A)
                            : cs.primary.withValues(alpha: 0.16),
                        child: Text(
                          '${p.sira}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: p.ululAzm
                                ? const Color(0xFFF6D97A)
                                : cs.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        p.ad,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15.5,
                        ),
                      ),
                      subtitle: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            p.lakap,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (p.kitap != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0C75E)
                                    .withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                p.kitap!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: koyu
                                      ? const Color(0xFFFFE082)
                                      : const Color(0xFF8A6100),
                                ),
                              ),
                            ),
                        ],
                      ),
                      children: [
                        if (_peygamberSesleri.containsKey(p.ad))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _calanPeygamber == p.ad
                                      ? const Color(0xFFB91C1C)
                                      : const Color(0xFFE5C158),
                                  foregroundColor: _calanPeygamber == p.ad
                                      ? Colors.white
                                      : const Color(0xFF071A15),
                                ),
                                onPressed: () => _peygamberSesToggle(
                                  p.ad,
                                  _peygamberSesleri[p.ad]!,
                                ),
                                icon: Icon(
                                  _calanPeygamber == p.ad
                                      ? Icons.stop_circle_rounded
                                      : Icons.headphones_rounded,
                                  size: 19,
                                ),
                                label: Text(
                                  _calanPeygamber == p.ad
                                      ? 'Sesli Anlatımı Durdur'
                                      : 'Sesli Anlatımı Dinle',
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ),
                        _bolum(
                          context,
                          ikon: Icons.person_outline_rounded,
                          baslik: 'Hayatı',
                          metin: p.hayati,
                          renk: const Color(0xFF0E7A62),
                        ),
                        const SizedBox(height: 8),
                        _bolum(
                          context,
                          ikon: Icons.auto_stories_outlined,
                          baslik: 'Kıssası',
                          metin: p.kissasi,
                          renk: const Color(0xFF2563EB),
                        ),
                        const SizedBox(height: 8),
                        _bolum(
                          context,
                          ikon: Icons.bolt_rounded,
                          baslik: 'Mucizeleri',
                          metin: p.mucizeleri,
                          renk: const Color(0xFFD97706),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Kur\'an Kaynağı: ${p.kaynak}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _bolum(
    BuildContext context, {
    required IconData ikon,
    required String baslik,
    required String metin,
    required Color renk,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: renk.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikon, size: 16, color: renk),
              const SizedBox(width: 6),
              Text(
                baslik,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: renk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            metin,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(height: 1.46, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}
