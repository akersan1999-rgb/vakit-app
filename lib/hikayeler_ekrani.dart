import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'dua_ses_servisi.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'icerik_servisi.dart';
import 'peygamberler_ekrani.dart';

enum _SahneTuru { colHilal, camiKubbe, yildizliGece, zeytinBahcesi }

class _HikayeKaydi {
  final String id;
  final String kategori; // 'Sahabe Hayatları', 'İbretlik', 'Çocuk Hikayeleri'
  final String baslik;
  final String altBaslik;
  final String arapcaHat;
  final String metin;
  final String ders;
  final String kaynak;
  final _SahneTuru sahne;
  final String sesUrl; // Gerçek insan anlatıcı MP3 adresi (varsa)
  final bool canliMi; // İnternetten güncel çekilen hikaye mi?
  final String anlatici;

  const _HikayeKaydi({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.altBaslik,
    required this.arapcaHat,
    required this.metin,
    required this.ders,
    required this.kaynak,
    required this.sahne,
    this.sesUrl = '',
    this.canliMi = false,
    this.anlatici = 'Huzur Vakti Hoca Anlatıcısı',
  });
}

/// Peygamber Kıssaları, Sahabe Hayatları, İbretlik ve Çocuk Hikayeleri ekranı.
/// - Peygamberler, sahabeler ve Allah ASLA resmedilmez; yalnızca manzara, mimari,
///   hat sanatı ve semboller içeren animasyonlu sahneler kullanılır.
/// - Sesli anlatıcı (hız, uyku zamanlayıcısı, çevrimdışı indirme) yalnızca gerçek
///   insan ses kaydı URL'si eklendiğinde aktifleşir; robot/TTS sesi kullanılmaz.
class HikayelerEkrani extends StatefulWidget {
  final bool cocukModu;
  const HikayelerEkrani({super.key, this.cocukModu = false});

  @override
  State<HikayelerEkrani> createState() => _HikayelerEkraniState();
}

class _HikayelerEkraniState extends State<HikayelerEkrani> {
  late String _seciliKategori;
  bool _yenileniyor = false;

  _SahneTuru _sahneCoz(String s) {
    switch (s) {
      case 'colHilal':
        return _SahneTuru.colHilal;
      case 'yildizliGece':
        return _SahneTuru.yildizliGece;
      case 'zeytinBahcesi':
        return _SahneTuru.zeytinBahcesi;
      default:
        return _SahneTuru.camiKubbe;
    }
  }

  List<_HikayeKaydi> get _tumHikayeler {
    final varOlan = _hikayeler.map((e) => e.id).toSet();
    final canlilar = IcerikServisi.ekHikayeler
        .where((u) => !varOlan.contains(u.id))
        .map(
          (u) => _HikayeKaydi(
            id: u.id,
            kategori: _kategoriler.contains(u.kategori) ? u.kategori : 'İbretlik',
            baslik: u.baslik,
            altBaslik: u.altBaslik,
            arapcaHat: u.arapcaHat,
            metin: u.metin,
            ders: u.ders,
            kaynak: u.kaynak,
            sahne: _sahneCoz(u.sahne),
            sesUrl: u.sesUrl,
            canliMi: true,
            anlatici: u.anlatici,
          ),
        )
        .toList();
    return [...canlilar, ..._hikayeler];
  }

  Future<void> _internettenYenile() async {
    if (_yenileniyor) return;
    setState(() => _yenileniyor = true);
    await IcerikServisi.guncelle(zorla: true);
    if (mounted) setState(() => _yenileniyor = false);
  }

  static const _kategoriler = [
    'Tümü',
    'Sahabe Hayatları',
    'İbretlik',
    'Çocuk Hikayeleri',
  ];

  static const List<_HikayeKaydi> _hikayeler = [
    _HikayeKaydi(
      id: 'sahabe_ebubekir',
      kategori: 'Sahabe Hayatları',
      baslik: 'Hz. Ebû Bekir (r.a.) ve Sadakat',
      altBaslik: 'Sıddîk-ı Ekber • Hicret Yoldaşı',
      arapcaHat: 'لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا',
      metin:
          'Mekke\'den Medine\'ye hicret yolculuğunda Sevr Mağarası\'na sığındıklarında, müşrikler mağaranın ağzına kadar gelmişti. Hz. Ebû Bekir (r.a.) kendi canından değil, Peygamber Efendimiz\'e (s.a.v.) bir zarar gelmesinden endişeleniyordu. Bunun üzerine Kur\'an-ı Kerim\'de de zikredilen o eşsiz teselli indi: "Üzülme, şüphesiz Allah bizimle beraberdir."\n\nHz. Ebû Bekir (r.a.), hayatı boyunca doğruluk, merhamet ve infakta en önde yer aldı; İslam\'ın en zor günlerinde bütün malını Allah yolunda harcadı.',
      ders: 'Zor anlarda tevekkül ve dostlukta sadakat, imanın en güzel meyvesidir.',
      kaynak: 'Tevbe Suresi, 40 • Buhârî, Fedâilü\'s-Sahâbe 2',
      sahne: _SahneTuru.colHilal,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/sahabe_ebubekir.mp3',
    ),
    _HikayeKaydi(
      id: 'sahabe_omer',
      kategori: 'Sahabe Hayatları',
      baslik: 'Hz. Ömer (r.a.) ve Gece Nöbeti',
      altBaslik: 'El-Fârûk • Adalet Timsali',
      arapcaHat: 'إِنَّ اللَّهَ يَأْمُرُ بِالْعَدْلِ',
      metin:
          'Halifeliği döneminde Medine sokaklarını geceleri tek başına dolaşıp halkın hâlini soran Hz. Ömer (r.a.), bir gece şehrin dışında ateş başında ağlayan çocuklarla karşılaştı. Anneleri, çocukları oyalamak için tencerede su ve taş kaynatıyordu.\n\nDurumu gören Hz. Ömer (r.a.) derhâl Beytülmal\'e dönüp sırtında bir çuval un ve yağ getirdi. Yardımcısının "Ben taşıyayım" teklifine, "Kıyamet günü benim yükümü sen mi taşıyacaksın?" diyerek kendisi taşıdı ve çocuklar doyuncaya kadar başlarında bekledi.',
      ders: 'Gerçek sorumluluk ve adalet, kimse görmediğinde bile mazlumun yanında durmaktır.',
      kaynak: 'Taberî, Târîh • İbnü\'l-Cevzî, Menâkıbü Emîri\'l-Mü\'minîn Ömer',
      sahne: _SahneTuru.yildizliGece,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/sahabe_omer.mp3',
    ),
    _HikayeKaydi(
      id: 'sahabe_bilal',
      kategori: 'Sahabe Hayatları',
      baslik: 'Hz. Bilâl-i Habeşî (r.a.) ve İlk Ezan',
      altBaslik: 'İslam\'ın İlk Müezzini',
      arapcaHat: 'أَحَدٌ أَحَدٌ',
      metin:
          'Mekke\'nin kızgın kumları üzerinde ağır işkencelere maruz kaldığı hâlde imanından dönmeyen Hz. Bilâl (r.a.), her defasında yalnızca "Ehad! Ehad! (Allah birdir!)" diyerek tevhide sarıldı.\n\nMedine\'ye hicret edildiğinde Mescid-i Nebevî\'de ilk ezanı okuma şerefi ona verildi. Mekke\'nin fethinde de Kâbe\'nin üzerine çıkıp ezan okuyarak tevhidin sedasını âleme duyurdu.',
      ders: 'İnsanların değeri soyu veya rengiyle değil, yalnızca takvası ve sabrıyla ölçülür.',
      kaynak: 'Buhârî, Ezân 1 • İbn Hişâm, es-Sîre',
      sahne: _SahneTuru.camiKubbe,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/sahabe_bilal.mp3',
    ),
    _HikayeKaydi(
      id: 'sahabe_hatice',
      kategori: 'Sahabe Hayatları',
      baslik: 'Hz. Hatice (r.a.) ve İlk Vahyin Huzuru',
      altBaslik: 'Müminlerin Annesi • İlk İman Eden',
      arapcaHat: 'سَلَامٌ عَلَيْهَا',
      metin:
          'Hira Mağarası\'nda ilk vahiy geldiğinde kalbi ürperen Peygamber Efendimiz (s.a.v.) evine dönüp "Beni örtün!" buyurduğunda, Hz. Hatice (r.a.) onu eşsiz bir hikmetle teselli etti: "Allah seni asla utandırmaz! Çünkü sen akrabanı gözetir, doğru söylersin, düşkünün elinden tutar, misafire ikram edersin."\n\nHz. Hatice (r.a.), İslam\'a ilk iman eden insan olarak bütün varlığı ve şefkatiyle davetin en büyük dayanağı oldu.',
      ders: 'Zor zamanda hikmetli ve şefkatli bir söz, bir ömre bedel güç verir.',
      kaynak: 'Buhârî, Bed\'ü\'l-Vahy 3 • Müslim, Îmân 252',
      sahne: _SahneTuru.zeytinBahcesi,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/sahabe_hatice.mp3',
    ),
    _HikayeKaydi(
      id: 'ibret_susuz_kopek',
      kategori: 'İbretlik',
      baslik: 'Kuyudan Su Veren Yolcunun Merhameti',
      altBaslik: 'Hadis-i Şeriften İbret',
      arapcaHat: 'الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَنُ',
      metin:
          'Peygamber Efendimiz (s.a.v.) şöyle anlattı: Bir yolcu yürürken çok susadı, bir kuyuya inip su içti. Çıktığında susuzluktan nemli toprağı yalayan bir köpek gördü. "Bu hayvan da benim gibi çok susamış" diyerek tekrar kuyuya indi, mestini suyla doldurup ağzıyla tutarak yukarı çıktı ve köpeğe su verdi.\n\nAllah Teâlâ onun bu merhametinden razı oldu ve günahlarını bağışladı. Sahabeler "Hayvanlara iyilikte de sevap var mı?" diye sorunca Efendimiz: "Evet, her canlıya yapılan iyilikte sevap vardır" buyurdu.',
      ders: 'Küçük görülen bir merhamet, Allah katında çok büyük rahmete vesile olabilir.',
      kaynak: 'Buhârî, Müsâkât 9 • Müslim, Selâm 153',
      sahne: _SahneTuru.colHilal,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/ibret_susuz_kopek.mp3',
    ),
    _HikayeKaydi(
      id: 'ibret_komsu_hakki',
      kategori: 'İbretlik',
      baslik: 'Çorbanın Suyunu Çok Koymak',
      altBaslik: 'Komşuluk ve Paylaşma Ahlakı',
      arapcaHat: 'وَتَعَاوَنُوا عَلَى الْبِرِّ',
      metin:
          'Peygamber Efendimiz (s.a.v.), sahabeden Ebû Zer\'e (r.a.) çok sade ama derin bir nasihatte bulundu: "Ey Ebû Zer! Çorba pişirdiğin zaman suyunu biraz fazla koy ve komşularını gözet."\n\nBu hadis-i şerif, paylaşmak için büyük servetlere gerek olmadığını; bir tas sıcak çorbanın bile mahallede kardeşlik ve bereket köprüsü kuracağını öğretir.',
      ders: 'Paylaşmak zenginlikle değil, gönül genişliği ve komşuyu düşünmekle başlar.',
      kaynak: 'Müslim, Birr ve Sıla 142',
      sahne: _SahneTuru.camiKubbe,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/ibret_komsu_hakki.mp3',
    ),
    _HikayeKaydi(
      id: 'cocuk_selamlasma',
      kategori: 'Çocuk Hikayeleri',
      baslik: 'Zeytin Bahçesinde Selamın Bereketi',
      altBaslik: 'Çocuklar İçin Güzel Ahlak',
      arapcaHat: 'السَّلَامُ عَلَيْكُمْ',
      metin:
          'Küçük Kerem dedesiyle her sabah mahalle fırınına giderken karşılaştığı herkese güler yüzle "Selamün aleyküm!" derdi. Bir gün dedesine sordu: "Dedeciğim, neden tanımadığımız amcalara da selam veriyoruz?"\n\nDedesi gülümsedi: "Çünkü selam, \'Allah\'ın huzuru ve esenliği senin üzerine olsun\' demektir evladım. Selam verdiğinde kalpler arasında görünmez bir dostluk köprüsü kurulur. Peygamberimiz de bize aranızda selamı yayın buyurmuştur."',
      ders: 'Güler yüzle selam vermek, insanların kalbine huzur ve sevgi taşır.',
      kaynak: 'Müslim, Îmân 93 (Çocuklara uyarlanmış ahlak hikayesi)',
      sahne: _SahneTuru.zeytinBahcesi,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/cocuk_selamlasma.mp3',
    ),
    _HikayeKaydi(
      id: 'cocuk_emanet',
      kategori: 'Çocuk Hikayeleri',
      baslik: 'Bahçede Bulunan Altın Tohum',
      altBaslik: 'Dürüstlük ve Emanet',
      arapcaHat: 'الصِّدْقُ يَهْدِي إِلَى الْبِرِّ',
      metin:
          'Zeynep okuldan dönerken yol kenarında küçük bir kese buldu. İçinde yaşlı bir teyzenin pazardan aldığı çiçek tohumları ve bir miktar harçlık vardı. Kese kimin diye düşünürken hemen mahalle bakkalına gidip durumu anlattı.\n\nAz sonra kesesini arayan teyze bakkala gelince, Zeynep keseyi eksiksiz teslim etti. Teyze çok sevindi ve Zeynep\'e dualar ederek bahçesinden bir saksı fesleğen hediye etti. Dürüstlük o akşam bütün eve mis gibi fesleğen kokusu getirdi.',
      ders: 'Doğruluk ve emanete sahip çıkmak, insanı hem huzurlu hem güvenilir kılar.',
      kaynak: 'Buhârî, Edeb 69 ilhamıyla çocuk ahlak hikayesi',
      sahne: _SahneTuru.yildizliGece,
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/cocuk_emanet.mp3',
    ),

    _HikayeKaydi(
      id: 'hz_osman_comertlik',
      baslik: 'Hz. Osman (r.a.) ve Rûme Kuyusu',
      altBaslik: 'Sahabe Kıssaları • İnfak ve Cömertlik',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'الْإِنْفَاقُ فِي سَبِيلِ اللَّهِ',
      sahne: _SahneTuru.colHilal,
      metin:
          'Medine\'ye hicretin ilk yıllarında şehirde temiz ve tatlı su bulmak çok zordu. Kuraklığın arttığı yaz günlerinde halk, Rûme adı verilen tek bir kuyunun başında uzun sıralar beklemek zorunda kalıyordu. Kuyunun sahibi suyu yüksek bedelle sattığı için fakir aileler büyük sıkıntı çekiyordu.\n\n'
          'Halkın bu çilesini gören Hz. Osman (r.a.), hiç tereddüt etmeden harekete geçti. Önce kuyunun yarısını, ardından tamamını kendi malıyla satın aldı ve bütün Medine halkının hiçbir ücret ödemeden faydalanabilmesi için Allah yolunda vakfetti.\n\n'
          'Artık zengin de fakir de, yolcu da yerleşik de o serin sudan dilediğince içebiliyordu. Hz. Osman\'ın bu cömertliği yüzyıllar boyunca bir sadaka-i câriye olarak anıldı ve iyilik yapanın adının asla unutulmayacağını gösterdi.',
      ders: 'İnsanların ihtiyacını gideren hayır işleri, sahibine ömür boyu bereket kazandırır.',
      kaynak: 'Tirmizî, Menâkıb 18',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/hz_osman_comertlik.mp3',
    ),
    _HikayeKaydi(
      id: 'hz_ali_emanet',
      baslik: 'Hz. Ali (r.a.) ve Emanete Sadakat',
      altBaslik: 'Sahabe Kıssaları • Güvenilirlik',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'الْأَمَانَةُ وَالصِّدْقُ',
      sahne: _SahneTuru.yildizliGece,
      metin:
          'Mekke\'nin karanlık ve gergin hicret gecesiydi. Peygamber Efendimiz\'e (s.a.v.) karşı düşmanlık besleyen müşrikler bile, dürüstlüğüne duydukları güven sebebiyle kıymetli eşyalarını ve emanetlerini hâlâ onun yanında saklıyordu.\n\n'
          'Hicret emri geldiğinde Peygamberimiz, o emanetlerin hiçbirine zarar gelmemesi için Hz. Ali\'yi (r.a.) geride bıraktı. Hz. Ali, bütün tehlikeyi göze alarak Peygamberimizin yatağında sabahladı.\n\n'
          'Ertesi gün büyük bir cesaret ve sorumlulukla emanet sahiplerini tek tek buldu, her birinin hakkını eksiksiz şekilde teslim etti. Ancak bu görevi tamamladıktan sonra Mekke\'den ayrılıp Medine yoluna düştü.',
      ders: 'Zor zamanlarda bile emanete sahip çıkmak, gerçek mümin olmanın nişanesidir.',
      kaynak: 'İbn Hişâm, es-Sîre',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/hz_ali_emanet.mp3',
    ),
    _HikayeKaydi(
      id: 'hz_salman_hakikat',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/hz_salman_hakikat.mp3',
      baslik: 'Selmân-ı Fârisî (r.a.) ve Hakikati Arayış',
      altBaslik: 'Sahabe Kıssaları • Sabır ve Arayış',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'طَلَبُ الْحَقِّ',
      sahne: _SahneTuru.colHilal,
      metin:
          'İsfahan\'ın bereketli topraklarında rahat bir hayat süren genç Selmân\'ın kalbinde tarifsiz bir hakikat arayışı vardı. İçindeki bu sese kulak vererek evini, rahatını ve alışkanlıklarını geride bırakıp bilinmeyen yollara çıktı.\n\n'
          'Önce Şam\'da, ardından Musul ve Ammûriye\'de ilim ehlinin yanında yıllarca hizmet etti. Yolda türlü haksızlıklara ve esarete uğrasa da gönlündeki arayış ateşi hiç sönmedi.\n\n'
          'Sonunda hurma ağaçlarıyla çevrili Medine\'ye ulaşıp beklediği peygamberle karşılaştığında yıllardır süren yolculuğunun anlamını buldu. Samimi arayış ve sabır, onu hakikatin en berrak kaynağına ulaştırmıştı.',
      ders: 'Doğruyu ve hayrı samimiyetle arayan kişi, sabrettiğinde mutlaka yolunu bulur.',
      kaynak: 'Müsned, V/441',
    ),
    _HikayeKaydi(
      id: 'hz_musab_fedakarlik',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/hz_musab_fedakarlik.mp3',
      baslik: 'Mus\'ab bin Umeyr (r.a.) ve İlk Öğretmen',
      altBaslik: 'Sahabe Kıssaları • İlim ve Tebliğ',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ',
      sahne: _SahneTuru.yildizliGece,
      metin:
          'Mekke sokaklarında en seçkin kumaşları giyen, güzel kokusuyla tanınan Mus\'ab bin Umeyr (r.a.), genç yaşına rağmen şehrin en itibarlı ailelerinden birinin göz bebeğiydi. Fakat kalbi hakikatle tanıştığı gün, dünyanın bütün parlak süsleri ona birdenbire hafif geldi.\n\n'
          'İslam\'ı seçtiği için ailesi onu servetinden mahrum bıraktı; o ise şikayet etmek yerine sabır ve vakarla yürüdü. Bir gün Medine\'ye ilk Kur\'an öğretmeni olarak gönderildiğinde yanında ne büyük bir servet ne de gösterişli bir kafile vardı; sadece samimi bir kalp, yumuşak bir dil ve Kur\'an\'ın nuru vardı.\n\n'
          'Kızgın bakışlarla yanına gelen Medineliler, onun sakin sesini ve Kur\'an ayetlerindeki derinliği dinledikçe yumuşadılar. Güzel ahlakı öyle etkili oldu ki, kısa sürede Medine\'de neredeyse İslam\'ın girmediği ev kalmadı.',
      ders: 'Güzel söz, nezaket ve samimiyet en sert kalpleri bile yumuşatır.',
      kaynak: 'İbn Sa\'d, Tabakât',
    ),
    _HikayeKaydi(
      id: 'veysel_karani_anne',
      baslik: 'Veysel Karânî ve Anne Duası',
      altBaslik: 'İbretlik Kıssalar • Anne Baba Hakkı',
      kategori: 'İbretlik',
      arapcaHat: 'بِرُّ الْوَالِدَيْنِ',
      sahne: _SahneTuru.colHilal,
      metin:
          'Yemen\'in sıcak çölleri ardında, mütevazı bir evde yaşayan Üveys el-Karanî\'nin gönlü Peygamber sevgisiyle doluydu. Her sabah güne Medine\'ye doğru bakıp hasretle iç çekerek başlardı. Yola çıkıp o kutlu şehri görmeyi her şeyden çok istiyordu.\n\n'
          'Ancak evde gözleri görmeyen, yürümekte zorlanan yaşlı bir annesi vardı. Ona hizmet edecek başka kimse yoktu. Üveys, kalbindeki hasreti susturup annesinin rızasını her şeyin önüne koydu; günlerini onun elini tutarak, suyunu getirerek, duasını alarak geçirdi.\n\n'
          'Yıllar geçti ve Üveys Peygamberimizi dünya gözüyle göremedi. Fakat anne duası öylesine yüce bir kapı açmıştı ki, Peygamber Efendimiz onun adını anarak sahabelerine "Onu bulduğunuzda kendisinden sizin için dua isteyin" buyurdu. Hakiki büyüklük, uzaklara gitmekte değil, yanı başındaki emanete gönülden sahip çıkmaktaydı.',
      ders: 'Anneye ve babaya yapılan samimi hizmet, Allah katında en yüce ibadetlerdendir.',
      kaynak: 'Müslim, Fezâilü\'s-Sahâbe 225',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/veysel_karani_anne.mp3',
    ),
    _HikayeKaydi(
      id: 'yunus_emre_dogru_odun',
      baslik: 'Yunus Emre ve Eğri Odun',
      altBaslik: 'Anadolu İrfanı • Doğruluk',
      kategori: 'İbretlik',
      arapcaHat: 'فَاسْتَقِمْ كَمَا أُمِرْتَ',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Anadolu\'nun serin ormanlarında her sabah aynı izleri takip eden bir derviş vardı: Yunus Emre. Hocası Taptuk Emre\'nin dergâhına kırk yıl boyunca sırtında odun taşıdı; ne bir gün yoruldum dedi ne de işini aceleye getirdi.\n\n'
          'Yıllar içinde dergâhtakiler şaşırtıcı bir ayrıntı fark ettiler. Kışın fırtınasında da yazın sıcağında da Yunus\'un getirdiği odunların hepsi dümdüzdü; aralarında tek bir eğri dal bile yoktu. Bir gün merak edip sordular: "Yunus, ormanda onca eğri ağaç varken sen hep doğrularını nasıl buluyorsun?"\n\n'
          'Yunus yüzünde dingin bir tebessümle toprağa bakıp cevap verdi: "Doğrudur kardeşlerim... Dağda eğri odun çoktur. Lâkin ben bildim ki bu kapıya, bu gönül ocağına eğri olan hiçbir şey yakışmaz."',
      ders: 'İşini dürüstçe ve özenle yapmak, insanın gönlünü de doğrultur.',
      kaynak: 'Anadolu İrfan Geleneği',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/yunus_emre_dogru_odun.mp3',
    ),
    _HikayeKaydi(
      id: 'paylasilan_ekmek',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/paylasilan_ekmek.mp3',
      baslik: 'Küçük Yusuf\'un Paylaştığı Ekmek',
      altBaslik: 'Çocuklar İçin Güzel Ahlak',
      kategori: 'Çocuk Hikayeleri',
      arapcaHat: 'وَيُؤْثِرُونَ عَلَىٰ أَنفُسِهِمْ',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Serin bir sonbahar sabahıydı. Küçük Yusuf, okul çantasına annesinin yeni pişirdiği sıcacık poğaçayı özenle koyup evden çıktı. Teneffüs zili çaldığında bahçedeki çınar ağacının altına oturdu ve beslenme çantasını açtı.\n\n'
          'Tam bir ısırık alacakken birkaç adım ötede sessizce oturan arkadaşı Kerem\'i fark etti. Kerem elini çantasına atıp mahcupça geri çekmişti; belli ki o sabah beslenmesini evde unutmuştu. Yusuf\'un içi burkuldu.\n\n'
          'Hiç düşünmeden poğaçasını ortadan ikiye böldü, sıcak ve büyük olan yarısını gülümseyerek arkadaşına uzattı: "Gel beraber yiyelim Kerem, ikimize de yeter." İki arkadaş çınar ağacının altında sohbet ederek kahvaltılarını paylaştılar.\n\n'
          'Akşam evde annesi Yusuf\'a sarılıp saçlarını okşadı: "Aferin benim güzel evladım. Paylaşılan lokma eksilmez, tam tersine sevgiyle ve bereketle çoğalır."',
      ders: 'Paylaşmak hem arkadaşlığı güçlendirir hem de kalbe huzur verir.',
      kaynak: 'Çocuklar için uyarlanmış ahlak hikayesi',
    ),
    _HikayeKaydi(
      id: 'kuslara_su_veren_cocuk',
      baslik: 'Sıcak Günde Kuşlara Su',
      altBaslik: 'Çocuklar İçin Merhamet',
      kategori: 'Çocuk Hikayeleri',
      arapcaHat: 'الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَٰنُ',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Temmuz ayının en sıcak öğle vaktiydi. Sokaklar sessizleşmiş, güneş balkonun mermerlerini ısıtmıştı. Zeynep pencereden dışarı bakarken korkulukların üzerinde kanatlarını hafifçe açmış, susuzluktan bitkin düşmüş küçük bir serçe gördü.\n\n'
          'Hemen mutfağa koştu, temiz bir seramik kaba serin su doldurdu ve kuşun kolayca bulabileceği gölge bir köşeye sessizce bıraktı. Perdenin arkasından heyecanla beklemeye başladı. Kısa süre sonra serçe suya yaklaştı, başını daldırıp doya doya içti, ardından neşeyle kanat çırpıp uzaklaştı.\n\n'
          'Ertesi sabah Zeynep pencere kenarında birkaç kuşun cıvıltısıyla uyandı. Babası balkonun gölgesindeki su kabına bakıp tebessüm etti: "Sen dün küçücük bir canlıya merhamet ettin kızım. Unutma, her canlıya yapılan iyilik Allah katında güzel bir sadakadır."',
      ders: 'Hayvanlara ve doğaya şefkat göstermek en güzel sadakalardandır.',
      kaynak: 'Buhârî, Müsâkât 9 (Uyarlama)',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/kuslara_su_veren_cocuk.mp3',
    ),
    _HikayeKaydi(
      id: 'emanet_fidan',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/emanet_fidan.mp3',
      baslik: 'Yarın Kıyamet Kopsa Bile',
      altBaslik: 'İbretlik Kıssalar • Umut ve Emek',
      kategori: 'İbretlik',
      arapcaHat: 'اغْرِسْهَا',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Sabahın erken saatlerinde, zeytinliklerin arasında toprak hâlâ çiğden nemliydi. Saçları bembeyaz olmuş yaşlı bir bahçıvan, dizlerinin üzerine çökmüş, elindeki minicik zeytin fidanını özenle toprağa yerleştiriyordu.\n\n'
          'Yoldan geçen genç bir yolcu durup yaşlı adamın emeğini uzun süre izledi. Sonunda dayanamayıp sordu: "Amca, bu fidan büyüyüp de meyve verene kadar yıllar geçecek. Belki onun gölgesinde oturmaya bile ömrün yetmez. Bu zahmete neden giriyorsun?"\n\n'
          'Yaşlı bahçıvan fidanın dibindeki toprağı avuçlarıyla hafifçe sıkıştırdı, sonra gökyüzüne bakıp huzurla gülümsedi: "Evladım, bizden öncekiler dikti, biz gölgesinde dinlendik ve meyvesinden yedik. Şimdi sıra bizde. Biz de dikelim ki bizden sonrakiler de bu güzellikten nasibini alsın."',
      ders: 'İyilik sadece bugün için değil, yarının nesilleri için de yapılır.',
      kaynak: 'Müsned, III/184 (Uyarlama)',
    ),
    _HikayeKaydi(
      id: 'dogru_sozlu_coban',
      baslik: 'Doğru Sözlü Çoban',
      altBaslik: 'İbretlik Kıssalar • Allah Korkusu',
      kategori: 'İbretlik',
      arapcaHat: 'إِنَّ اللَّهَ كَانَ عَلَيْكُمْ رَقِيبًا',
      sahne: _SahneTuru.colHilal,
      metin:
          'Kızgın çöl güneşinin altında, Abdullah bin Ömer (r.a.) ve yol arkadaşları Medine dışındaki vadide dinlenirken tepelerin yamacında koyun sürüsünü güden genç bir çobanla karşılaştılar. Çoban dürüst ve sakin hâliyle dikkatlerini çekti.\n\n'
          'Abdullah bin Ömer onu denemek istedi: "Ey çoban, şu koyunlardan birini bize sat; parasını sana verelim. Efendin sorduğunda ise onu kurt kaptı dersin, zaten burada kimse görmedi."\n\n'
          'Genç çoban bir an durakladı, elindeki asasına dayandı ve berrak gökyüzüne doğru bakıp tek bir cümle söyledi: "Peki o zaman Allah nerede?"\n\n'
          'Bu sade ama derin cevap Abdullah bin Ömer\'in gözlerini doldurdu. Çobanın emanet bilincine ve Allah korkusuna hayran kaldı; çünkü gerçek dürüstlük insanların yanında değil, kimsenin görmediği yerde belli olurdu.',
      ders: 'Kimsenin görmediği yerde bile dürüst kalmak gerçek takvadır.',
      kaynak: 'Beyhakî, Şuabü\'l-İmân',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/dogru_sozlu_coban.mp3',
    ),
    _HikayeKaydi(
      id: 'selahaddin_merhamet_v7',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/selahaddin_merhamet_v7.mp3',
      kategori: 'İbretlik',
      baslik: "Selahaddin Eyyûbî'nin Merhameti",
      altBaslik: 'Kudüs Fethi • Adalet ve Şefkat',
      arapcaHat: 'وَأَحْسِنُوا إِنَّ اللَّهَ يُحِبُّ الْمُحْسِنِينَ',
      metin:
          'Kudüs fethedildiğinde şehir halkı büyük bir korku içindeydi. Ancak Selahaddin Eyyûbî, İslam ahlakının gereği olarak kimseye zulmedilmemesini emretti. Fidye ödeyemeyen yaşlıları ve fakirleri kendi hazinesinden karşılayarak serbest bıraktı.\n\nHatta savaş sırasında kaybolan bir annenin çocuğunu bizzat aratıp buldurarak gözyaşları içindeki annesine teslim etti. Bu yüce merhamet, düşmanlarının dahi saygısını kazandı.',
      ders: 'Güçlü iken affetmek ve merhamet göstermek, gerçek zaferin nişanesidir.',
      kaynak: 'İbn Şeddâd, Sîretü Salâhiddîn',
      sahne: _SahneTuru.colHilal,
    ),
    _HikayeKaydi(
      id: 'imam_azam_emanet_v7',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/imam_azam_emanet_v7.mp3',
      kategori: 'İbretlik',
      baslik: "İmam-ı Âzam'ın Emanet Hassasiyeti",
      altBaslik: 'Helal Kazanç • Ticarette Dürüstlük',
      arapcaHat: 'إِنَّ اللَّهَ يَأْمُرُكُمْ أَنْ تُؤَدُّوا الْأَمَانَاتِ',
      metin:
          'Büyük müçtehid İmam-ı Âzam Ebû Hanîfe aynı zamanda dürüst bir kumaş tüccarıydı. Bir gün ortağına kusurlu bir top kumaşı gösterip, "Bunu satarken ayıbını müşteriye mutlaka söyle" diye tembihledi. Ortağı ise dalgınlıkla kusuru söylemeden sattı.\n\nDurumu öğrenen İmam-ı Âzam müşteriyi arattı; bulamayınca o günkü tüm satış gelirini fakirlere tasadduk etti ve "Kazancıma şüphe karıştıramam" buyurdu.',
      ders: 'Helal kazanç ve ticarette dürüstlük, ibadetin ve bereketin temelidir.',
      kaynak: 'Menâkıb-ı İmâm-ı Âzam',
      sahne: _SahneTuru.colHilal,
    ),
    _HikayeKaydi(
      id: 'suffe_isar_v7',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/suffe_isar_v7.mp3',
      kategori: 'Sahabe Hayatları',
      baslik: 'Karanlıkta Misafirini Doyuran Ensâr Ailesi',
      altBaslik: 'Îsâr Ahlakı • Kardeşlik Zirvesi',
      arapcaHat: 'وَيُؤْثِرُونَ عَلَى أَنْفُسِهِمْ',
      metin:
          'Medine\'de bir sahabe, Peygamber Efendimizin (s.a.v.) misafirini evine davet etti. Evde yalnızca çocukların yiyeceği kadar az bir yemek vardı. Hanımıyla istişare edip çocukları uyuttular, sofrayı kurup kandili düzeltir gibi yaparak ışığı söndürdüler.\n\nKaranlıkta kendileri yiyormuş gibi kaşık sallayıp misafirlerinin doymasını sağladılar. Sabah olunca bu fedakârlık Haşr Suresi 9. ayetle övülerek kıyamete kadar tüm insanlığa örnek gösterildi.',
      ders: 'Kendi ihtiyacı varken kardeşini tercih etmek (îsâr), kardeşliğin zirvesidir.',
      kaynak: 'Haşr Suresi, 9 • Buhârî, Menâkıbü\'l-Ensâr 10',
      sahne: _SahneTuru.colHilal,
    ),
    _HikayeKaydi(
      id: 'sadaka_tasi_v7',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/sadaka_tasi_v7.mp3',
      kategori: 'İbretlik',
      baslik: 'Osmanlı Zarafeti: Sadaka Taşı Geleneği',
      altBaslik: 'Gizli İnfak • İnsan Onuru',
      arapcaHat: 'تُؤْتُوهَا الْفُقَرَاءَ فَهُوَ خَيْرٌ لَكُمْ',
      metin:
          'Eski İstanbul ve Anadolu mahallelerinde cami avlularının sessiz köşelerinde oyuklu mermer sütunlar bulunurdu. İmkânı olanlar gece vakti bu taşın oyuğuna para bırakır, ihtiyacı olanlar ise yalnızca ihtiyacı kadarını alıp kalanını başka bir muhtaca bırakırdı.\n\nNe veren kibirlenir ne de alan mahcup olurdu. Bu zarif gelenek yüzyıllarca mahalle dayanışmasını yaşattı.',
      ders: 'En makbul iyilik, insan onurunu koruyarak gizlice yapılandır.',
      kaynak: 'Osmanlı Vakıf ve Medeniyet Tarihi',
      sahne: _SahneTuru.colHilal,
    ),
    _HikayeKaydi(
      id: 'kus_evleri_v7',
      sesUrl: 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/sesler/kus_evleri_v7.mp3',
      kategori: 'Çocuk Hikayeleri',
      baslik: 'Taş Duvarlardaki Kuş Sarayları',
      altBaslik: 'Merhamet Mimarisi • Hayvan Sevgisi',
      arapcaHat: 'الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَنُ',
      metin:
          'Küçük Kerem dedesiyle eski bir caminin avlusunda yürürken güneş gören taş duvarda küçücük pencereli bir ev fark etti. Dedesi gülümseyerek anlattı: "Ecdadımız kışın rüzgârdan ve yağmurdan korunsunlar diye serçeler ve kumrular için duvarlara minik saraylar yapmış evladım."\n\nKerem o gün merhametin sadece insanlara değil, gökyüzündeki küçücük kuşlara bile uzandığını öğrendi.',
      ders: 'Yaratılana şefkat göstermek, kalbi güzelleştiren en büyük erdemdir.',
      kaynak: 'Tirmizî, Birr 16',
      sahne: _SahneTuru.colHilal,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _seciliKategori = widget.cocukModu ? 'Çocuk Hikayeleri' : 'Tümü';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final liste = _seciliKategori == 'Tümü'
        ? _tumHikayeler
        : _tumHikayeler.where((h) => h.kategori == _seciliKategori).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.cocukModu ? 'Çocuk Hikayeleri & Kıssalar' : 'Kıssalar & Hikayeler',
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Peygamber Kıssaları (25 Peygamber) hızlı geçiş kartı
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PeygamberlerEkrani()),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/hikaye_banner.jpg'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      const Color(0xFF071E18).withValues(alpha: 0.66),
                      BlendMode.darken,
                    ),
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFF0C75E).withValues(alpha: 0.65),
                  ),
                ),
                child: const Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Color(0x33F0C75E),
                      child: Icon(
                        Icons.history_edu_rounded,
                        color: Color(0xFFFFE082),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '25 Peygamberin Kıssaları',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Kur\'an-ı Kerim\'de adı geçen tüm peygamberlerin hayatı ve mucizeleri',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Color(0xFFFFE082)),
                  ],
                ),
              ),
            ),
          ),

          // Her hafta otomatik yenilenen Haftanın Kıssası kartı
          Builder(
            builder: (context) {
              final now = DateTime.now();
              final yilGunu = now.difference(DateTime(now.year, 1, 1)).inDays;
              final haftaNo = (yilGunu ~/ 7) + 1;
              final haftanin = _hikayeler[haftaNo % _hikayeler.length];
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _HikayeDetayEkrani(
                        hikaye: haftanin,
                        tumHikayeler: _tumHikayeler,
                        baslangicIndeks: _tumHikayeler.indexOf(haftanin).clamp(0, _tumHikayeler.length - 1),
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E4D3B).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                                'Haftanın Kıssası • Otomatik Arşiv',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE5C158),
                                ),
                              ),
                              Text(
                                haftanin.baslik,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.play_circle_outline_rounded, color: Color(0xFFE5C158)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Aylık Dinamik Anlatıcı & Sesli Arşiv Bilgi Şeridi
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.record_voice_over_rounded,
                    size: 18,
                    color: Color(0xFFE5C158),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      IcerikServisi.aylikAnlaticiBandi,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.3,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yeni aylık anlatıcıları kontrol et',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.sync_rounded, size: 18, color: cs.primary),
                    onPressed: () async {
                      await IcerikServisi.guncelle(zorla: true);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Aylık yeni anlatıcılar ve sesli kıssalar güncellendi.'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          // Kategori filtreleri
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              itemCount: _kategoriler.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final k = _kategoriler[idx];
                final secili = k == _seciliKategori;
                return ChoiceChip(
                  label: Text(k),
                  selected: secili,
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(
                    color: secili ? cs.onPrimary : cs.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _seciliKategori = k),
                );
              },
            ),
          ),

          // Hikaye listesi (çek-yenile ile internetten güncel içerik)
          Expanded(
            child: RefreshIndicator(
              onRefresh: _internettenYenile,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                itemCount: liste.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, idx) {
                  final h = liste[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _HikayeDetayEkrani(
                          hikaye: h,
                          tumHikayeler: liste,
                          baslangicIndeks: idx,
                        ),
                      ),
                    ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 108,
                          width: double.infinity,
                          child: _AnimasyonluSahneWidget(
                            sahne: h.sahne,
                            arapcaHat: h.arapcaHat,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.primary.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      h.kategori,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                  if (h.canliMi) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE5C158).withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Yeni',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFE5C158),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  if (h.sesUrl.isNotEmpty) ...[
                                    Icon(
                                      Icons.headphones_rounded,
                                      size: 16,
                                      color: cs.primary,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 16,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                h.baslik,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                h.altBaslik,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HikayeDetayEkrani extends StatefulWidget {
  final _HikayeKaydi hikaye;
  final List<_HikayeKaydi> tumHikayeler;
  final int baslangicIndeks;

  const _HikayeDetayEkrani({
    required this.hikaye,
    this.tumHikayeler = const [],
    this.baslangicIndeks = 0,
  });

  @override
  State<_HikayeDetayEkrani> createState() => _HikayeDetayEkraniState();
}

class _HikayeDetayEkraniState extends State<_HikayeDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  StreamSubscription<Duration>? _pozSub;
  StreamSubscription<Duration>? _sureSub;
  late List<_HikayeKaydi> _liste;
  late int _aktifIndeks;
  bool _caliyor = false;
  bool _indirildi = false;
  bool _indiriliyor = false;
  bool _otomatikDevam = true; // Sürekli dinleme: bitince sıradaki sesli hikayeye geçer!
  double _hiz = 1.0;
  int _uykuDakika = 0; // 0: kapalı
  Timer? _uykuTimer;
  int _kalanUykuSaniye = 0;
  Duration _pozisyon = Duration.zero;
  Duration _toplamSure = Duration.zero;

  _HikayeKaydi get _aktif => _liste[_aktifIndeks];

  @override
  void initState() {
    super.initState();
    _liste = widget.tumHikayeler.isNotEmpty ? widget.tumHikayeler : [widget.hikaye];
    _aktifIndeks = widget.baslangicIndeks.clamp(0, _liste.length - 1);
    _yerelDosyaKontrol();
    _pozSub = _player.onPositionChanged.listen((d) {
      if (mounted) setState(() => _pozisyon = d);
    });
    _sureSub = _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _toplamSure = d);
    });
    _bitisSub = _player.onPlayerComplete.listen((_) async {
      if (!mounted) return;
      if (_otomatikDevam) {
        final sonraki = _sonrakiSesliIndeks(1);
        if (sonraki != null && sonraki != _aktifIndeks) {
          await _hikayeyeGec(sonraki, otomatikOynat: true);
          return;
        }
      }
      setState(() {
        _caliyor = false;
        _pozisyon = Duration.zero;
      });
    });
  }

  @override
  void dispose() {
    _uykuTimer?.cancel();
    _bitisSub?.cancel();
    _pozSub?.cancel();
    _sureSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  int? _sonrakiSesliIndeks(int yon) {
    if (_liste.length <= 1) return null;
    for (int step = 1; step <= _liste.length; step++) {
      final idx = (_aktifIndeks + yon * step) % _liste.length;
      final safeIdx = idx < 0 ? idx + _liste.length : idx;
      if (_liste[safeIdx].sesUrl.isNotEmpty) return safeIdx;
    }
    return null;
  }

  Future<void> _hikayeyeGec(int yeniIndeks, {bool otomatikOynat = false}) async {
    await _player.stop();
    if (!mounted) return;
    setState(() {
      _aktifIndeks = yeniIndeks;
      _caliyor = false;
      _indirildi = false;
      _pozisyon = Duration.zero;
      _toplamSure = Duration.zero;
    });
    await _yerelDosyaKontrol();
    if (otomatikOynat && _aktif.sesUrl.isNotEmpty && mounted) {
      await _oynatDuraklat();
    }
  }

  Future<File> _yerelSesDosyasi() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/hikaye_${_aktif.id}.mp3');
  }

  Future<void> _yerelDosyaKontrol() async {
    final f = await _yerelSesDosyasi();
    if (await f.exists() && mounted) {
      setState(() => _indirildi = true);
    }
  }

  Future<void> _sesIndir() async {
    if (_aktif.sesUrl.isEmpty) return;
    setState(() => _indiriliyor = true);
    try {
      final res = await http
          .get(Uri.parse(_aktif.sesUrl))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final f = await _yerelSesDosyasi();
        await f.writeAsBytes(res.bodyBytes);
        if (mounted) setState(() => _indirildi = true);
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _indiriliyor = false);
    }
  }

  Future<void> _oynatDuraklat() async {
    final mp3Var = _aktif.sesUrl.isNotEmpty || _indirildi;
    if (!mp3Var) return;
    try {
      if (_caliyor) {
        await _player.pause();
        if (mounted) setState(() => _caliyor = false);
      } else {
        await DuaSesServisi.durdur();
        await _player.setPlaybackRate(_hiz);
        if (_player.state == PlayerState.paused) {
          await _player.resume();
        } else if (_indirildi) {
          final f = await _yerelSesDosyasi();
          await _player.play(DeviceFileSource(f.path));
        } else {
          await _player.play(UrlSource(_aktif.sesUrl));
        }
        if (mounted) setState(() => _caliyor = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _caliyor = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses oynatılamadı. İnternet bağlantınızı kontrol edin.')),
        );
      }
    }
  }

  void _uykuZamanlayiciAyarla(int dk) {
    _uykuTimer?.cancel();
    setState(() {
      _uykuDakika = dk;
      _kalanUykuSaniye = dk * 60;
      if (dk > 0) _otomatikDevam = true;
    });
    if (dk > 0) {
      _uykuTimer = Timer.periodic(const Duration(seconds: 1), (t) async {
        if (!mounted) {
          t.cancel();
          return;
        }
        if (_kalanUykuSaniye <= 1) {
          t.cancel();
          await _player.pause();
          if (mounted) {
            setState(() {
              _caliyor = false;
              _uykuDakika = 0;
              _kalanUykuSaniye = 0;
            });
          }
        } else {
          setState(() => _kalanUykuSaniye--);
        }
      });
    }
  }

  String _sureBicim(Duration d) {
    final dk = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sn = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$dk:$sn';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = _aktif;
    final sesHazir = h.sesUrl.isNotEmpty || _indirildi;
    final maksMs = _toplamSure.inMilliseconds > 0 ? _toplamSure.inMilliseconds.toDouble() : 1.0;
    final curMs = _pozisyon.inMilliseconds.clamp(0, maksMs.toInt()).toDouble();

    return Scaffold(
      appBar: AppBar(
        title: Text('${h.kategori} (${_aktifIndeks + 1}/${_liste.length})'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 190,
              width: double.infinity,
              child: _AnimasyonluSahneWidget(
                sahne: h.sahne,
                arapcaHat: h.arapcaHat,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            h.baslik,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            h.altBaslik,
            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),

          if (sesHazir)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0A2E25), Color(0xFF13483A), Color(0xFF0B241E)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A2E25).withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF6D97A), Color(0xFFD4A024)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE5C158).withValues(alpha: _caliyor ? 0.45 : 0.18),
                              blurRadius: _caliyor ? 14 : 6,
                            ),
                          ],
                        ),
                        child: Icon(
                          _caliyor ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                          color: const Color(0xFF062820),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.anlatici,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                ...List.generate(5, (i) {
                                  final heights = [6.0, 12.0, 9.0, 14.0, 7.0];
                                  final aktifH = _caliyor
                                      ? heights[(i + (_pozisyon.inSeconds % 5)) % 5]
                                      : 4.0;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    margin: const EdgeInsets.only(right: 3),
                                    width: 3,
                                    height: aktifH,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6D97A),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                }),
                                const SizedBox(width: 5),
                                Text(
                                  _caliyor
                                      ? 'Sesli Anlatım Sürüyor'
                                      : (_otomatikDevam ? 'Sürekli Akış Hazır' : 'Stüdyo Hoca Anlatımı'),
                                  style: const TextStyle(
                                    color: Color(0xFFF3E2AE),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Önceki Hikaye',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final onceki = _sonrakiSesliIndeks(-1);
                          if (onceki != null) _hikayeyeGec(onceki, otomatikOynat: _caliyor);
                        },
                        icon: const Icon(Icons.skip_previous_rounded, color: Colors.white70, size: 22),
                      ),
                      InkWell(
                        onTap: _oynatDuraklat,
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF6D97A), Color(0xFFD9A93B)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _caliyor ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: const Color(0xFF062820),
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _caliyor ? 'Duraklat' : 'Dinle',
                                style: const TextStyle(
                                  color: Color(0xFF062820),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sonraki Hikaye',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final sonraki = _sonrakiSesliIndeks(1);
                          if (sonraki != null) _hikayeyeGec(sonraki, otomatikOynat: _caliyor);
                        },
                        icon: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 22),
                      ),
                    ],
                  ),
                  if (_toplamSure.inMilliseconds > 0) ...[
                    const SizedBox(height: 6),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      ),
                      child: Slider(
                        value: curMs,
                        min: 0,
                        max: maksMs,
                        activeColor: const Color(0xFFE5C158),
                        onChanged: (v) async {
                          await _player.seek(Duration(milliseconds: v.toInt()));
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_sureBicim(_pozisyon), style: Theme.of(context).textTheme.labelSmall),
                          Text(_sureBicim(_toplamSure), style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        avatar: const Icon(Icons.playlist_play_rounded, size: 16),
                        label: const Text('Sürekli Dinle'),
                        selected: _otomatikDevam,
                        onSelected: (v) => setState(() => _otomatikDevam = v),
                      ),
                      ChoiceChip(
                        label: Text('Hız ${_hiz}x'),
                        selected: _hiz != 1.0,
                        onSelected: (_) async {
                          const hizlar = [0.8, 1.0, 1.25, 1.5];
                          final sonraki = hizlar[(hizlar.indexOf(_hiz) + 1) % hizlar.length];
                          setState(() => _hiz = sonraki);
                          await _player.setPlaybackRate(_hiz);
                        },
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.bedtime_rounded, size: 15),
                        label: Text(
                          _uykuDakika == 0
                              ? 'Uyku Zamanlayıcı'
                              : 'Uyku: ${(_kalanUykuSaniye / 60).ceil()} dk',
                        ),
                        selected: _uykuDakika > 0,
                        onSelected: (_) {
                          const sureler = [0, 5, 10, 15, 30];
                          final sonraki = sureler[(sureler.indexOf(_uykuDakika) + 1) % sureler.length];
                          _uykuZamanlayiciAyarla(sonraki);
                        },
                      ),
                      ActionChip(
                        avatar: _indiriliyor
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _indirildi ? Icons.offline_pin_rounded : Icons.download_rounded,
                                size: 16,
                              ),
                        label: Text(_indirildi ? 'Çevrimdışı Hazır' : 'İndir'),
                        onPressed: (_indirildi || _indiriliyor) ? null : _sesIndir,
                      ),
                    ],
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),
          Text(
            h.metin,
            style: const TextStyle(fontSize: 15.5, height: 1.72),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kıssadan Hisse',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(h.ders, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 8),
                Text(
                  'Kaynak: ${h.kaynak}',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (_liste.length > 1) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final prev = (_aktifIndeks - 1 + _liste.length) % _liste.length;
                      _hikayeyeGec(prev, otomatikOynat: _caliyor);
                    },
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Önceki'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      final next = (_aktifIndeks + 1) % _liste.length;
                      _hikayeyeGec(next, otomatikOynat: _caliyor);
                    },
                    icon: const Icon(Icons.chevron_right_rounded),
                    label: const Text('Sonraki Kıssa'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Tamamen figürsüz (peygamber/sahabe/insan tasvirsiz) manzara, mimari ve hat sahnesi.
class _AnimasyonluSahneWidget extends StatefulWidget {
  final _SahneTuru sahne;
  final String arapcaHat;
  const _AnimasyonluSahneWidget({
    required this.sahne,
    required this.arapcaHat,
  });

  @override
  State<_AnimasyonluSahneWidget> createState() =>
      _AnimasyonluSahneWidgetState();
}

class _AnimasyonluSahneWidgetState extends State<_AnimasyonluSahneWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _sahneGorsel {
    switch (widget.sahne) {
      case _SahneTuru.colHilal:
        return 'assets/seher_banner.jpg';
      case _SahneTuru.camiKubbe:
        return 'assets/cami_banner.jpg';
      case _SahneTuru.yildizliGece:
        return 'assets/hero_cami_gece.jpg';
      case _SahneTuru.zeytinBahcesi:
        return 'assets/hikaye_banner.jpg';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          _sahneGorsel,
          fit: BoxFit.cover,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF061B15).withValues(alpha: 0.42),
                const Color(0xFF061B15).withValues(alpha: 0.72),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            painter: _SahnePainter(sahne: widget.sahne, faz: _ctrl.value),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  widget.arapcaHat,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'MushafNaskh',
                    fontSize: 23,
                    color: Color(0xFFFFE594),
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SahnePainter extends CustomPainter {
  final _SahneTuru sahne;
  final double faz;
  _SahnePainter({required this.sahne, required this.faz});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final List<Color> renkler;
    switch (sahne) {
      case _SahneTuru.colHilal:
        renkler = const [Color(0xFF1A2A3A), Color(0xFF5D3A24), Color(0xFFB57234)];
        break;
      case _SahneTuru.camiKubbe:
        renkler = const [Color(0xFF072B23), Color(0xFF0E5343), Color(0xFF06231C)];
        break;
      case _SahneTuru.yildizliGece:
        renkler = const [Color(0xFF060E1F), Color(0xFF102446), Color(0xFF0A192F)];
        break;
      case _SahneTuru.zeytinBahcesi:
        renkler = const [Color(0xFF11382B), Color(0xFF1E5A45), Color(0xFF0D2A20)];
        break;
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: renkler.map((c) => c.withValues(alpha: 0.28)).toList(),
        ).createShader(rect),
    );

    // Parıldayan yıldızlar (yalnızca gökyüzü sembolü)
    final starPaint = Paint()..color = const Color(0xFFFFE082);
    for (int i = 0; i < 12; i++) {
      final sx = ((i * 73 + 29) % 100) / 100 * size.width;
      final sy = ((i * 37 + 13) % 55) / 100 * size.height;
      final alpha = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(faz * math.pi * 2 + i));
      starPaint.color = const Color(0xFFFFE082).withValues(alpha: alpha);
      canvas.drawCircle(Offset(sx, sy), (i % 2 == 0) ? 1.8 : 1.2, starPaint);
    }

    // Hilal sembolü
    final moonCenter = Offset(size.width * 0.85, size.height * 0.26);
    canvas.drawCircle(
      moonCenter,
      13,
      Paint()..color = const Color(0xFFFFE594).withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      Offset(moonCenter.dx - 5, moonCenter.dy - 2),
      12,
      Paint()..color = renkler.first,
    );

    // Alt silüet (manzara / mimari kubbe ve tepeler)
    final siluet = Path()..moveTo(0, size.height);
    if (sahne == _SahneTuru.camiKubbe) {
      siluet
        ..lineTo(0, size.height * 0.78)
        ..lineTo(size.width * 0.32, size.height * 0.78)
        ..quadraticBezierTo(
          size.width * 0.5,
          size.height * 0.44,
          size.width * 0.68,
          size.height * 0.78,
        )
        ..lineTo(size.width, size.height * 0.78)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      siluet
        ..lineTo(0, size.height * 0.78)
        ..quadraticBezierTo(
          size.width * 0.28,
          size.height * 0.62,
          size.width * 0.55,
          size.height * 0.76,
        )
        ..quadraticBezierTo(
          size.width * 0.80,
          size.height * 0.86,
          size.width,
          size.height * 0.70,
        )
        ..lineTo(size.width, size.height)
        ..close();
    }
    canvas.drawPath(
      siluet,
      Paint()..color = Colors.black.withValues(alpha: 0.34),
    );
  }

  @override
  bool shouldRepaint(covariant _SahnePainter old) => old.faz != faz;
}
