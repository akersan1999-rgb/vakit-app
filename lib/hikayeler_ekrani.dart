import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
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
    ),

    _HikayeKaydi(
      id: 'hz_osman_comertlik',
      baslik: 'Hz. Osman (r.a.) ve Rûme Kuyusu',
      altBaslik: 'Sahabe Kıssaları • İnfak ve Cömertlik',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'الْإِنْفَاقُ فِي سَبِيلِ اللَّهِ',
      sahne: _SahneTuru.colHilal,
      metin:
          'Medine\'de kuraklığın hüküm sürdüğü günlerde içme suyu tek bir kuyudan sağlanıyordu. Hz. Osman (r.a.), halkın susuzluk çektiğini görünce Rûme Kuyusu\'nu kendi malıyla satın alıp tüm Medine halkının ücretsiz kullanımına vakfetti.\n\n'
          'O günden sonra herkes kuyudan dilediği gibi su içti. Bu vakıf asırlar boyu sadaka-i câriye olarak anıldı.',
      ders: 'İnsanların ihtiyacını gideren hayır işleri, sahibine ömür boyu bereket kazandırır.',
      kaynak: 'Tirmizî, Menâkıb 18',
    ),
    _HikayeKaydi(
      id: 'hz_ali_emanet',
      baslik: 'Hz. Ali (r.a.) ve Emanete Sadakat',
      altBaslik: 'Sahabe Kıssaları • Güvenilirlik',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'الْأَمَانَةُ وَالصِّدْقُ',
      sahne: _SahneTuru.yildizliGece,
      metin:
          'Hicret gecesinde Mekke\'deki müşriklerin bile güvendikleri için Peygamberimize bıraktıkları emanetler vardı. Peygamberimiz Medine\'ye yola çıkarken bu emanetleri sahiplerine tek tek teslim etmesi için Hz. Ali\'yi (r.a.) görevlendirdi.\n\n'
          'Hz. Ali bütün tehlikelere rağmen emanetleri eksiksiz şekilde sahiplerine ulaştırdı ve ancak bundan sonra hicret etti.',
      ders: 'Zor zamanlarda bile emanete sahip çıkmak, gerçek mümin olmanın nişanesidir.',
      kaynak: 'İbn Hişâm, es-Sîre',
    ),
    _HikayeKaydi(
      id: 'hz_salman_hakikat',
      baslik: 'Selmân-ı Fârisî (r.a.) ve Hakikati Arayış',
      altBaslik: 'Sahabe Kıssaları • Sabır ve Arayış',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'طَلَبُ الْحَقِّ',
      sahne: _SahneTuru.colHilal,
      metin:
          'İsfahan\'dan yola çıkan Selmân-ı Fârisî (r.a.), hakikati bulmak uğruna Şam, Musul ve Ammûriye\'de yıllarca ilim ehlinin yanında hizmet etti. Yolculuğu sırasında nice zorluklar yaşasa da umudunu hiç kaybetmedi.\n\n'
          'Nihayet Medine\'ye ulaşıp aradığı nuru bulduğunda yıllar süren sabrının karşılığını aldı.',
      ders: 'Doğruyu ve hayrı samimiyetle arayan kişi, sabrettiğinde mutlaka yolunu bulur.',
      kaynak: 'Müsned, V/441',
    ),
    _HikayeKaydi(
      id: 'hz_musab_fedakarlik',
      baslik: 'Mus\'ab bin Umeyr (r.a.) ve İlk Öğretmen',
      altBaslik: 'Sahabe Kıssaları • İlim ve Tebliğ',
      kategori: 'Sahabe Hayatları',
      arapcaHat: 'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ',
      sahne: _SahneTuru.yildizliGece,
      metin:
          'Mekke\'nin en varlıklı ailelerinden birinin evladı olan Mus\'ab bin Umeyr (r.a.), iman ettikten sonra bütün dünya süsünü geride bıraktı. Medine\'ye ilk Kur\'an öğretmeni olarak gönderildiğinde yumuşak dili ve güzel ahlakıyla pek çok kalbin İslam\'la tanışmasına vesile oldu.',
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
          'Yemen\'de yaşayan Üveys el-Karanî, yaşlı ve gözleri görmeyen annesine hizmet ettiği için Medine\'ye gidip Peygamberimizi dünya gözüyle göremedi. Ancak annesine gösterdiği eşsiz hürmet sebebiyle Peygamberimiz onun adını anarak sahabelere "Ondan dua isteyin" buyurdu.',
      ders: 'Anneye ve babaya yapılan samimi hizmet, Allah katında en yüce ibadetlerdendir.',
      kaynak: 'Müslim, Fezâilü\'s-Sahâbe 225',
    ),
    _HikayeKaydi(
      id: 'yunus_emre_dogru_odun',
      baslik: 'Yunus Emre ve Eğri Odun',
      altBaslik: 'Anadolu İrfanı • Doğruluk',
      kategori: 'İbretlik',
      arapcaHat: 'فَاسْتَقِمْ كَمَا أُمِرْتَ',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Yunus Emre, hocası Taptuk Emre\'nin dergâhına kırk yıl boyunca dağdan odun taşıdı. Bir gün arkadaşları dikkat etti: Yunus\'un getirdiği tek bir odun bile eğri değildi.\n\n'
          'Nedenini sorduklarında Yunus tebessüm ederek şöyle dedi: "Bu kapıya eğri olan hiçbir şey yakışmaz."',
      ders: 'İşini dürüstçe ve özenle yapmak, insanın gönlünü de doğrultur.',
      kaynak: 'Anadolu İrfan Geleneği',
    ),
    _HikayeKaydi(
      id: 'paylasilan_ekmek',
      baslik: 'Küçük Yusuf\'un Paylaştığı Ekmek',
      altBaslik: 'Çocuklar İçin Güzel Ahlak',
      kategori: 'Çocuk Hikayeleri',
      arapcaHat: 'وَيُؤْثِرُونَ عَلَىٰ أَنفُسِهِمْ',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Küçük Yusuf okul çantasında annesinin koyduğu sıcak poğaçayı taşırken bahçede beslenmesini unutmuş arkadaşını gördü. Hiç düşünmeden poğaçasını ikiye bölüp yarısını arkadaşına uzattı.\n\n'
          'Akşam annesine bunu anlattığında annesi sarılıp şöyle dedi: "Paylaşılan lokma eksilmez yavrum, bereketlenir."',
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
          'Yazın en sıcak gününde Zeynep pencere kenarında susamış bir serçe gördü. Hemen temiz bir kaba serin su doldurup balkonun gölge köşesine koydu.\n\n'
          'Ertesi sabah kuşların cıvıltısıyla uyandığında babası gülümsedi: "Her canlıya merhamet etmek sadakadır kızım."',
      ders: 'Hayvanlara ve doğaya şefkat göstermek en güzel sadakalardandır.',
      kaynak: 'Buhârî, Müsâkât 9 (Uyarlama)',
    ),
    _HikayeKaydi(
      id: 'emanet_fidan',
      baslik: 'Yarın Kıyamet Kopsa Bile',
      altBaslik: 'İbretlik Kıssalar • Umut ve Emek',
      kategori: 'İbretlik',
      arapcaHat: 'اغْرِسْهَا',
      sahne: _SahneTuru.zeytinBahcesi,
      metin:
          'Yaşlı bir bahçıvan elinde küçük bir zeytin fidanı dikerken yoldan geçen biri sordu: "Amca, bu fidanın meyvesini görmeye ömrün yetmez, neden uğraşıyorsun?"\n\n'
          'Yaşlı adam huzurla cevap verdi: "Bizden öncekiler dikti biz yedik; biz de dikelim ki bizden sonrakiler yesin."',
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
          'Abdullah bin Ömer (r.a.) bir yolculukta sürü güden bir çobana rastladı ve onu denemek için "Bana şu koyunlardan birini sat, sahibine kurt kaptı dersin" dedi.\n\n'
          'Çoban gökyüzüne bakıp şöyle cevap verdi: "Peki o zaman Allah nerede?" Bu söz Abdullah bin Ömer\'i çok duygulandırdı ve çobanın dürüstlüğünü övdü.',
      ders: 'Kimsenin görmediği yerde bile dürüst kalmak gerçek takvadır.',
      kaynak: 'Beyhakî, Şuabü\'l-İmân',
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
        ? _hikayeler
        : _hikayeler.where((h) => h.kategori == _seciliKategori).toList();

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
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0D5C4A), Color(0xFF073127)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFF0C75E).withValues(alpha: 0.6),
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

          // Hikaye listesi
          Expanded(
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
                      builder: (_) => _HikayeDetayEkrani(hikaye: h),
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
                                  const Spacer(),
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
        ],
      ),
    );
  }
}

class _HikayeDetayEkrani extends StatefulWidget {
  final _HikayeKaydi hikaye;
  const _HikayeDetayEkrani({required this.hikaye});

  @override
  State<_HikayeDetayEkrani> createState() => _HikayeDetayEkraniState();
}

class _HikayeDetayEkraniState extends State<_HikayeDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  bool _caliyor = false;
  bool _indirildi = false;
  bool _indiriliyor = false;
  double _hiz = 1.0;
  int _uykuDakika = 0; // 0: kapalı
  Timer? _uykuTimer;
  int _kalanUykuSaniye = 0;

  @override
  void initState() {
    super.initState();
    _yerelDosyaKontrol();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _caliyor = false);
    });
  }

  @override
  void dispose() {
    _uykuTimer?.cancel();
    _bitisSub?.cancel();
    _ttsKanal.invokeMethod('stopSpeak').catchError((_) {});
    _player.dispose();
    super.dispose();
  }

  Future<File> _yerelSesDosyasi() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/hikaye_${widget.hikaye.id}.mp3');
  }

  Future<void> _yerelDosyaKontrol() async {
    final f = await _yerelSesDosyasi();
    if (await f.exists() && mounted) {
      setState(() => _indirildi = true);
    }
  }

  Future<void> _sesIndir() async {
    if (widget.hikaye.sesUrl.isEmpty) return;
    setState(() => _indiriliyor = true);
    try {
      final res = await http
          .get(Uri.parse(widget.hikaye.sesUrl))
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

  static const _ttsKanal = MethodChannel('com.ersanak.huzurvakti/widget');

  Future<void> _oynatDuraklat() async {
    final mp3Var = widget.hikaye.sesUrl.isNotEmpty || _indirildi;
    if (_caliyor) {
      if (mp3Var) {
        await _player.pause();
      } else {
        try {
          await _ttsKanal.invokeMethod('stopSpeak');
        } catch (_) {}
      }
      if (mounted) setState(() => _caliyor = false);
    } else {
      if (mp3Var) {
        await _player.setPlaybackRate(_hiz);
        if (_indirildi) {
          final f = await _yerelSesDosyasi();
          await _player.play(DeviceFileSource(f.path));
        } else {
          await _player.play(UrlSource(widget.hikaye.sesUrl));
        }
      } else {
        final okunacak =
            '${widget.hikaye.baslik}. ${widget.hikaye.metin} Kıssadan hisse: ${widget.hikaye.ders}';
        try {
          await _ttsKanal.invokeMethod('speakTurkish', {
            'text': okunacak,
            'rate': _hiz,
          });
        } catch (_) {}
      }
      if (mounted) setState(() => _caliyor = true);
    }
  }

  void _uykuZamanlayiciAyarla(int dk) {
    _uykuTimer?.cancel();
    setState(() {
      _uykuDakika = dk;
      _kalanUykuSaniye = dk * 60;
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
          await _ttsKanal.invokeMethod('stopSpeak').catchError((_) {});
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = widget.hikaye;
    const sesHazir = true;

    return Scaffold(
      appBar: AppBar(title: Text(h.kategori), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 175,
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

          // Sesli Anlatıcı Paneli (Hız, Uyku Zamanlayıcısı, Çevrimdışı İndirme)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.headphones_rounded, color: cs.primary, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Sesli Anlatıcı',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (sesHazir)
                      FilledButton.icon(
                        onPressed: _oynatDuraklat,
                        icon: Icon(
                          _caliyor
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(_caliyor ? 'Duraklat' : 'Dinle'),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Türkçe Sesli Anlatıcı',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    // Hız seçici
                    ChoiceChip(
                      label: Text('Hız ${_hiz}x'),
                      selected: _hiz != 1.0,
                      onSelected: (_) async {
                        const hizlar = [0.8, 1.0, 1.25, 1.5];
                        final sonraki =
                            hizlar[(hizlar.indexOf(_hiz) + 1) % hizlar.length];
                        setState(() => _hiz = sonraki);
                        await _player.setPlaybackRate(_hiz);
                      },
                    ),
                    // Uyku zamanlayıcısı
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
                        final sonraki = sureler[
                            (sureler.indexOf(_uykuDakika) + 1) % sureler.length];
                        _uykuZamanlayiciAyarla(sonraki);
                      },
                    ),
                    if (h.sesUrl.isNotEmpty)
                      ActionChip(
                        avatar: _indiriliyor
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _indirildi
                                    ? Icons.offline_pin_rounded
                                    : Icons.download_rounded,
                                size: 16,
                              ),
                        label: Text(
                          _indirildi ? 'Çevrimdışı Hazır' : 'İndir',
                        ),
                        onPressed:
                            (_indirildi || _indiriliyor) ? null : _sesIndir,
                      ),
                  ],
                ),
                if (!sesHazir)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Robotik ses yerine doğal insan anlatıcı kayıtları içerik panelinden eklendiğinde bu düğmelerle hız, uyku zamanlayıcısı ve çevrimdışı dinleme doğrudan çalışır.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Text(
            h.metin,
            style: const TextStyle(fontSize: 15.5, height: 1.7),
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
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
                fontSize: 22,
                color: Color(0xFFFFE594),
                shadows: [
                  Shadow(color: Colors.black54, blurRadius: 8),
                ],
              ),
            ),
          ),
        ),
      ),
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
          colors: renkler,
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
