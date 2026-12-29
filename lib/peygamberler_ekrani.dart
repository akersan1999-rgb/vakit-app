import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'dua_ses_servisi.dart';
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
  StreamSubscription<void>? _bitisSub;
  String? _calanPeygamber;

  static const Map<String, String> _peygamberSesleri = {
    'Hz. Âdem (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_adem.mp3',
    'Hz. Nûh (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_nuh.mp3',
    'Hz. İbrâhîm (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_ibrahim.mp3',
    'Hz. Yûsuf (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yusuf.mp3',
    'Hz. Mûsâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_musa.mp3',
    'Hz. Yûnus (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yunus.mp3',
    'Hz. İsmâîl (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_ismail.mp3',
    'Hz. Eyyûb (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_eyyub.mp3',
    'Hz. Dâvûd (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_davud.mp3',
    'Hz. Süleymân (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_suleyman.mp3',
    'Hz. Îsâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_isa.mp3',
    'Hz. İdrîs (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_idris.mp3',
    'Hz. Hûd (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_hud.mp3',
    'Hz. Sâlih (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_salih.mp3',
    'Hz. Lût (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_lut.mp3',
    'Hz. İshâk (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_ishak.mp3',
    'Hz. Ya\'kûb (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yakub.mp3',
    'Hz. Şuayb (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_suayb.mp3',
    'Hz. Hârûn (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_harun.mp3',
    'Hz. Zülkifl (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_zulkifl.mp3',
    'Hz. İlyâs (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_ilyas.mp3',
    'Hz. Elyesa (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_elyesa.mp3',
    'Hz. Zekeriyyâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_zekeriyya.mp3',
    'Hz. Yahyâ (a.s.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_yahya.mp3',
    'Hz. Muhammed Mustafa (s.a.v.)': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/peygamber_muhammed.mp3',
  };

  @override
  void dispose() {
    _bitisSub?.cancel();
    _sesCalar.dispose();
    super.dispose();
  }

  Future<void> _peygamberSesToggle(String ad, String url) async {
    try {
      if (_calanPeygamber == ad) {
        await _bitisSub?.cancel();
        await _sesCalar.stop();
        if (mounted) setState(() => _calanPeygamber = null);
        return;
      }
      await DuaSesServisi.durdur();
      await _bitisSub?.cancel();
      await _sesCalar.stop();
      if (mounted) setState(() => _calanPeygamber = ad);
      _bitisSub = _sesCalar.onPlayerComplete.listen((_) {
        if (mounted && _calanPeygamber == ad) {
          setState(() => _calanPeygamber = null);
        }
      });
      await _sesCalar.play(UrlSource(url));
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
          'Hz. İdrîs (a.s.), doğruluğu, ilmi ve sabrıyla Kur\'an-ı Kerim\'de övülen yüce peygamberdir. Kendisine otuz sahife verilmiş, kalemle ilk yazı yazan ve dikiş dikip elbise hazırlayan öncü peygamber olmuştur. Kavmini tevhide, ilme ve güzel ahlâka çağırdı. Kur\'an-ı Kerim\'de onun "yüce bir makama yükseltildiği" bildirilerek müminlere doğruluk ve çalışma azmi miras bırakılmıştır.',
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
          'Hz. Hûd (a.s.), güçlü yapıları ve yüksek binalarıyla kibirlenen Âd kavmine gönderilen peygamberdir. Kavmine, "Ey kavmim, Allah\'a kulluk edin; sizin O\'ndan başka ilâhınız yoktur" diyerek yıllarca öğüt verdi ve yeryüzünde zulümle değil şükürle yaşamaya çağırdı. İnkârlarında direnenler şiddetli bir kasırgayla helâk edilirken, Hz. Hûd ve ona inananlar Allah\'ın rahmetiyle kurtuluşa erdi.',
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
          'Hz. Sâlih (a.s.), dağları oyarak görkemli evler yapan Semûd kavmine gönderilmiştir. Kavmi ondan bir mucize isteyince Allah\'ın izniyle kayanın içinden mübarek bir deve çıktı. Hz. Sâlih, bu devenin Allah\'ın bir ayeti olduğunu ve ona dokunmamalarını tembihledi. Ancak azgınlaşan kavim uyarıyı dinlemeyip deveye zarar verince ilâhî azaba uğradı; Hz. Sâlih ve müminler ise esenlikle kurtuldu.',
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
          'Hz. Lût (a.s.), Hz. İbrâhîm\'in yeğeni olup ahlâkî sapkınlığa düşen Sodom kavmine peygamber olarak gönderildi. Yıllarca kavmini iffete, hayâya ve Allah\'ın sınırlarına saygı göstermeye davet etti. Kavmi kötülükte ısrar edince Yüce Allah meleklerini göndererek Hz. Lût\'u ve ona inanan ailesini gece vakti şehirden çıkardı; zulümde direnen kavim ise ağır bir azapla tarih sahnesinden silindi.',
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
          'Henüz bebekken annesi Hz. Hâcer ile ıssız Mekke vadisine bırakıldığında, annesinin Safâ ile Merve tepeleri arasında koşuşu ve tevekkülü üzerine ayaklarının dibinden Zemzem suyu fışkırdı. Büyüyüp babası Hz. İbrâhîm ile birlikte Kâbe-i Muazzama\'nın temellerini yükselttiler ve \'Ey Rabbimiz, bizden bunu kabul buyur; şüphesiz Sen her şeyi işiten ve bilensin\' diye dua ettiler.',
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
          'Hz. İshâk (a.s.), Hz. İbrâhîm ile Hz. Sâre\'nin ileri yaşlarında melekler aracılığıyla müjdelenen mübarek oğludur. Babasının tevhid mirasını Şam ve Kenân topraklarında sürdürdü; ilmi, hilmi ve yumuşak huyluluğu ile tanındı. Kur\'an-ı Kerim\'de bereketli kılındığı bildirilen Hz. İshâk\'ın soyundan Hz. Ya\'kûb, Hz. Yûsuf, Hz. Mûsâ, Hz. Dâvûd ve Hz. Îsâ gibi pek çok peygamber gelmiştir.',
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
          'Hz. Ya\'kûb (a.s.), lakabı İsrâîl olan, güzel sabrın ve tevekkülün eşsiz örneğidir. Çok sevdiği oğlu Hz. Yûsuf\'tan yıllarca ayrı kalınca kederinden gözleri görmez oldu, fakat Allah\'ın rahmetinden bir an bile ümidini kesmedi. "Ben kederimi ve hüznümü yalnızca Allah\'a arz ederim" diyerek sabr-ı cemîl gösterdi. Nihayet Hz. Yûsuf\'un gömleği yüzüne sürülünce gözleri yeniden açıldı ve ailesiyle hasret giderdi.',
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
          'Geniş bir mal varlığına, bereketli topraklara ve kalabalık bir aileye sahipti. Büyük bir imtihana tabi tutuldu; mallarını, evlatlarını ve sağlığını kaybetti. Yıllarca süren ağır hastalığına rağmen dilinden tek bir şikâyet dökülmedi: \'Rabbim, şüphesiz bana zarar dokundu; Sen merhametlilerin en merhametlisisin\' diye dua etti. Yüce Allah ayağını yere vurmasını emretti; yerden fışkıran soğuk ve şifalı su ile yeniden sağlığına kavuştu ve kaybettiği nimetler katıyla geri verildi.',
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
          'Hz. Şuayb (a.s.), güzel konuşması ve hikmetli öğütleri sebebiyle "Hatîbü\'l-Enbiyâ" yani peygamberlerin hatibi olarak anılır. Ticarette ölçü ve tartıyı eksik tutan Medyen ve Eyke halkına gönderildi. Onlara, "Ölçüyü ve tartıyı adaletle tam yapın, insanların haklarını eksiltmeyin" diyerek dürüst ticareti ve Allah\'a kulluğu emretti. Ayrıca Hz. Mûsâ\'yı misafir edip kızıyla evlendirerek ona yol arkadaşlığı yaptı.',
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
          'Hz. Hârûn (a.s.), Hz. Mûsâ\'nın ağabeyi ve tebliğ yolundaki en yakın yardımcısıdır. Akıcı konuşması, yumuşak huyluluğu ve sabrıyla tanınırdı. Hz. Mûsâ\'nın duası üzerine Yüce Allah ona da peygamberlik verdi. Firavun\'a karşı hakkı birlikte tebliğ ettiler; Hz. Mûsâ Tûr dağına gittiğinde İsrâiloğulları\'nı tevhid ve birlik üzerinde tutmak için büyük bir şefkatle mücadele etti.',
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
          'Hz. Zülkifl (a.s.), Kur\'an-ı Kerim\'de sabır, sözünde durma ve salih kulluk sıfatlarıyla övülen mübarek peygamberdir. Gündüzleri oruç tutup geceleri ibadetle geçirir, halkı arasında öfkelenmeden adaletle hükmederdi. Verdiği her sözü titizlikle yerine getirdiği için kendisine "kefil olan, sözünün eri" anlamına gelen Zülkifl ismi verilmiş ve Kur\'an\'da seçkin, hayırlı kullar arasında anılmıştır.',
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
          'Kendisine Zebûr kitabı verilen, davudî sesiyle dağların ve kuşların dahi tesbihine eşlik ettiği yüce bir peygamberdi. Devlet yöneticisi olmasına rağmen kendi geçimini demirden zırh örerek, elinin emeğiyle sağlardı. Gecenin bir bölümünü ibadetle geçirir, bir gün oruç tutup bir gün tutmazdı. Yüce Allah ona hikmet, adalet ve demiri elinde balmumu gibi yumuşatma mucizesi verdi.',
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
          'Hem peygamber hem adaletli bir hükümdardı; Yüce Allah ona kuşların dilini öğretmiş, rüzgârı emrine vermişti. Bir gün ordusuyla Karınca Vadisi\'nden geçerken küçük bir karıncanın \'Yuvalarınıza girin, Süleymân ve ordusu farkında olmadan sizi ezmesin\' dediğini işitti. Tebessüm edip ellerini açtı: \'Rabbim, bana ve anne babama verdiğin nimetlere şükretmeyi ve razı olacağın salih ameller işlemeyi gönlüme ilham eyle\' diye şükretti.',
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
          'Hz. İlyâs (a.s.), Ba\'l adlı puta tapmaya başlayan kavmine tevhidi yeniden hatırlatmak üzere gönderilen seçkin peygamberdir. Kavmine, "Yaratanların en güzeli olan Allah\'ı bırakıp da kendi ellerinizle yaptığınız putlara mı yakarıyorsunuz?" diyerek cesaretle hakkı haykırdı. Tüm zorluklara rağmen davasından dönmedi; Kur\'an-ı Kerim\'de sonraki nesiller arasında güzel bir övgü ve selâmla anıldığı müjdelendi.',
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
          'Hz. Elyesa (a.s.), Hz. İlyâs\'tan sonra İsrâiloğulları\'na peygamber olarak gönderilmiş ve onun tevhid mücadelesini sürdürmüştür. Halkını Tevrat\'ın hükümlerine uymaya, adalete ve yalnızca Allah\'a ibadet etmeye çağırdı. Kur\'an-ı Kerim\'de Hz. İsmâîl, Hz. Yûnus ve Hz. Lût ile birlikte âlemlere üstün kılınan seçkin ve hayırlı peygamberler arasında zikredilmiştir.',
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
          'Hz. Zekeriyyâ (a.s.), Beytü\'l-Makdis\'te ibadetle meşgul olan, marangozluk yaparak elinin emeğiyle geçinen ve Hz. Meryem\'in bakımını üstlenen mübarek peygamberdir. İleri yaşına rağmen Rabbine gizlice ve samimiyetle dua ederek, "Rabbim, beni yalnız bırakma; bana katından tertemiz bir nesil bağışla" dedi. Yüce Allah duasını kabul buyurup ona Hz. Yahyâ\'yı müjdeledi.',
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
          'Hz. Yahyâ (a.s.), Hz. Zekeriyyâ\'nın duası üzerine dünyaya gelen ve daha çocuk yaşta kendisine hikmet, ilim ve gönül inceliği verilen mübarek peygamberdir. Anne babasına son derece hürmetkâr, takva sahibi, merhametli ve iffetli bir kuldu. Hakkı söylemekten asla çekinmedi; Kur\'an-ı Kerim\'de doğduğu gün, vefat ettiği gün ve diriltileceği gün kendisine selâm olsun buyrularak yüceltilmiştir.',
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
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _peygamberSesToggle(
                                p.ad,
                                _peygamberSesleri[p.ad]!,
                              ),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: _calanPeygamber == p.ad
                                        ? [const Color(0xFF144D3E), const Color(0xFF0A2E25)]
                                        : [const Color(0xFF0B2E25), const Color(0xFF071E18)],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE5C158).withValues(alpha: _calanPeygamber == p.ad ? 0.85 : 0.48),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFE5C158).withValues(alpha: _calanPeygamber == p.ad ? 0.22 : 0.08),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [Color(0xFFF6D97A), Color(0xFFD4A024)],
                                        ),
                                      ),
                                      child: Icon(
                                        _calanPeygamber == p.ad
                                            ? Icons.stop_rounded
                                            : Icons.play_arrow_rounded,
                                        color: const Color(0xFF062820),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _calanPeygamber == p.ad
                                                ? 'Hoca Anlatımı Dinleniyor...'
                                                : 'Sesli Kıssa Anlatımını Dinle',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Huzur Vakti Hoca • Stüdyo Kaydı',
                                            style: TextStyle(
                                              color: Color(0xFFF3E2AE),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      _calanPeygamber == p.ad
                                          ? Icons.graphic_eq_rounded
                                          : Icons.headphones_rounded,
                                      color: const Color(0xFFF6D97A),
                                      size: 22,
                                    ),
                                  ],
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
