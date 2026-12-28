import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'tema.dart';

class _HutbeKaydi {
  final String id;
  final String tarih;
  final String baslik;
  final String ozet;
  final String metin;
  final String? ayet;
  final String? hadis;
  final String? kaynakUrl;
  final String? pdfUrl;
  final String? docxUrl;
  final bool diyanetCanli;

  const _HutbeKaydi({
    required this.id,
    required this.tarih,
    required this.baslik,
    required this.ozet,
    required this.metin,
    this.ayet,
    this.hadis,
    this.kaynakUrl,
    this.pdfUrl,
    this.docxUrl,
    this.diyanetCanli = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'tarih': tarih,
        'baslik': baslik,
        'ozet': ozet,
        'metin': metin,
        'ayet': ayet,
        'hadis': hadis,
        'kaynakUrl': kaynakUrl,
        'pdfUrl': pdfUrl,
        'docxUrl': docxUrl,
        'diyanetCanli': diyanetCanli,
      };

  factory _HutbeKaydi.fromJson(Map<String, dynamic> m) => _HutbeKaydi(
        id: (m['id'] ?? '').toString(),
        tarih: (m['tarih'] ?? '').toString(),
        baslik: (m['baslik'] ?? '').toString(),
        ozet: (m['ozet'] ?? '').toString(),
        metin: (m['metin'] ?? '').toString(),
        ayet: m['ayet']?.toString(),
        hadis: m['hadis']?.toString(),
        kaynakUrl: m['kaynakUrl']?.toString(),
        pdfUrl: m['pdfUrl']?.toString(),
        docxUrl: m['docxUrl']?.toString(),
        diyanetCanli: m['diyanetCanli'] == true,
      );
}

/// Diyanet İşleri Başkanlığı Haftalık Cuma Hutbeleri ve Eski Hutbe Arşivi.
/// Her açılışta Diyanet Din Hizmetleri Genel Müdürlüğü resmi sayfasından
/// güncel haftalık hutbeleri otomatik çeker ve çevrimdışı önbelleğe kaydeder.
class HutbelerEkrani extends StatefulWidget {
  const HutbelerEkrani({super.key});

  @override
  State<HutbelerEkrani> createState() => _HutbelerEkraniState();
}

class _HutbelerEkraniState extends State<HutbelerEkrani> {
  static const _cacheKey = 'diyanet_hutbeler_cache_v3';
  static const _cacheTarihKey = 'diyanet_hutbeler_son_gunc_v1';
  static const _diyanetListeUrl =
      'https://dinhizmetleri.diyanet.gov.tr/kategoriler/yayinlarimiz/hutbeler/t%C3%BCrk%C3%A7e';
  static const _diyanetAnaUrl = 'https://dinhizmetleri.diyanet.gov.tr/';
  static const _diyanetArsivUrl =
      'https://dinhizmetleri.diyanet.gov.tr/kategoriler/yayinlarimiz/hutbeler/hutbe-ar%C5%9Fivi';

  final TextEditingController _aramaCtrl = TextEditingController();
  List<_HutbeKaydi> _canliHutbeler = [];
  bool _yukleniyor = false;
  String _sonGuncelleme = '';
  String _filtre = 'tumu'; // 'tumu' | 'diyanet' | 'arsiv'
  String _arama = '';

  static const List<_HutbeKaydi> _yerlesikArsiv = [
    _HutbeKaydi(
      id: 'arsiv_muhasebe',
      tarih: '25.12.2026',
      baslik: 'Muhasebe',
      ozet: 'Diyanet İşleri Başkanlığı 25.12.2026 tarihli Cuma Hutbesi — Ömür sermayesi ve nefis muhasebesi.',
      ayet: '“Ey iman edenler! Allah’a karşı gelmekten sakının ve herkes, yarın için önceden ne göndermiş olduğuna baksın. Allah’a karşı gelmekten sakının. Şüphesiz Allah, yaptıklarınızdan hakkıyla haberdardır.” (Haşr, 59/18)',
      hadis: '“Akıllı kişi kendisini hesaba çeken ve ölümden sonrası için çalışandır...” (Tirmizî, Sıfatü’l-kıyâme, 25)',
      metin: '''MUHASEBE
Muhterem Müslümanlar!
Zaman, bir su misali akıp gidiyor. Günler aylara, aylar yıllara eklenirken ömür sermayemiz yavaş yavaş tükeniyor. Her koparılan takvim yaprağı bizlere şu hakikatleri haykırıyor: Ey İnsan! Her günün paha biçilmez bir hazinedir ve ebedî hayata doğru attığın bir adımdır. Ey İnsan! Hayatının muhasebesini yapmalı, hesaba çekilmeden önce kendini hesaba çekmelisin. Ve Ey İnsan! Doğrularını ve yanlışlarını gözden geçirmeli, iyiliklere yol alırken kötülüklerden uzaklaşmalısın.

Aziz Müminler!
Bir ayet-i kerimede Yüce Rabbimiz şöyle buyurmaktadır: “Ey iman edenler! Allah’a karşı gelmekten sakının ve herkes, yarın için önceden ne göndermiş olduğuna baksın. Allah’a karşı gelmekten sakının. Şüphesiz Allah, yaptıklarınızdan hakkıyla haberdardır.” (Haşr, 59/18) Bu ilahi ikaz, geçmişin pişmanlıklarına hapsolmamız için değildir. Bu ilahi ikaz; Rabbimize, kendimize, ailemize ve çevremize karşı sorumluluklarımızı ne ölçüde yerine getirdiğimizi vicdan terazimizde tartmak içindir. Bu ilahi ikaz; “Yarın başlarım!” diye ertelediğimiz ibadetlerin mahcubiyetini, kırdığımız gönüllerin sızısını, bir iyiliği ertelemenin hüznünü içimizde hissetmemiz içindir. Bu ilahi ikaz; kalbimizi hasetten, dilimizi yalandan, gözümüzü haramdan korumamız; hatalarımızı fark etmemiz, günahlarımıza tövbe etmemiz içindir.

Kardeşlerim!
Yeni bir miladi yılın arefesindeyiz. Bu günler; hanelerin, işyerlerinin ve sokakların inancımızda ve kültürümüzde yeri olmayan semboller ve figürlerle donatıldığı günler olmamalıdır. Bu günler; kimliğimizle bağdaşmayan eğlencelerin düzenlendiği, kazanana hiçbir hayır getirmeyen kumar, piyango ve şans oyunlarına tamah edildiği günler olmamalıdır. Bugünlerde önceliğimiz; ömrümüzü nerede tükettiğimizi, gençliğimizi nerede ve nasıl geçirdiğimizi, malımızı nereden kazanıp nereye harcadığımızı, öğrendiklerimizle amel edip etmediğimizi (Tirmizî, Sıfatü’l-kıyâme, 1) gözden geçirmek olmalıdır. Önceliğimiz, başkalarının yanlışlarıyla ilgilenmek yerine kendi kusurlarımızla yüzleşmek olmalıdır.

Aziz Müslümanlar!
Geliniz, üç aylar gibi manevi bir iklimin içinden geçtiğimiz şu günlerde yaptıklarımızı ve yapamadıklarımızı muhasebe edelim. Bir seneye veda ederken kendimize şu soruları soralım: En son hangi muhtaca ve mazluma el uzattık? Hangi yetim ve öksüzün duasına talip olduk? En son hangi hastanın başucuna vardık? Hangi yaşlının gönlünü hoş eyledik? Ailemizde sevgiyi, akrabalıkta merhameti ve komşulukta muhabbeti hâkim kılabildik mi? Anne ve babamızın, eşimiz ve çocuklarımızın haklarını gözetebildik mi? Hayrın anahtarı şerrin kilidi olabildik mi? Hâsılı Kardeşlerim! Cenâb-ı Hakk’a layık bir kul, Sevgili Peygamberimiz (s.a.s)’e layık bir ümmet olabildik mi?

Bu vesile ile yeni miladi yılın vatanımıza, milletimize ve bütün İslam âlemine hayırlı olmasını Cenâb-ı Hak’tan niyaz ediyoruz. Hutbemizi, Peygamber Efendimiz (s.a.s)’in şu hadis-i şerifleriyle bitiriyoruz: “Akıllı kişi kendisini hesaba çeken ve ölümden sonrası için çalışandır...” (Tirmizî, Sıfatü’l-kıyâme, 25)

Din Hizmetleri Genel Müdürlüğü''',
    ),
    _HutbeKaydi(
      id: 'arsiv_soz_sorumlulugu',
      tarih: '18.12.2026',
      baslik: 'Söz Sorumluluğu ve Dilin Afetlerinden Korunmak',
      ozet: 'Doğru sözlü olmak, gıybet, iftira, yalan ve kırıcı dilden uzak durmak.',
      ayet: '“Ey iman edenler! Allah’tan korkun ve doğru söz söyleyin.” (Ahzâb, 33/70)',
      hadis: '“Allah’a ve ahiret gününe iman eden kimse ya hayır söylesin ya da sussun.” (Buhârî, Edeb, 31)',
      metin: '''Muhterem Müslümanlar!
İnsanı diğer varlıklardan üstün kılan en büyük nimetlerden biri akıl ve konuşma yeteneğidir. Dil, hayra kullanıldığında gönülleri birleştiren, küsleri barıştıran, mazluma umut olan bir rahmet vesilesidir. Ancak kontrolsüz bırakıldığında yuvaları yıkan, kardeşliği zedeleyen ve sahibini büyük bir vebale sürükleyen ağır bir imtihandır.

Aziz Müminler!
Yüce Rabbimiz, “İnsan hiçbir söz söylemez ki yanında onu gözetleyen, dediklerini zapteden bir melek hazır bulunmasın” buyurarak her kelimemizin kayıt altına alındığını haber vermektedir. Gerek yüz yüze sohbetlerde gerekse telefon ve dijital mecralarda sarf ettiğimiz her söz, yazdığımız her mesaj amel defterimize yazılmaktadır. Doğruluğunu araştırmadan duyduğu her haberi yaymak, insanların gizli kusurlarını araştırmak, alay etmek ve gıybet etmek mümin şahsiyetiyle asla bağdaşmaz.

Kıymetli Kardeşlerim!
Peygamber Efendimiz (s.a.v.), “Müslüman, elinden ve dilinden diğer Müslümanların emin olduğu kimsedir” buyurmuştur. Bir insanın arkasından hoşlanmayacağı bir şeyi konuşmak, onu incitmek veya onurunu zedelemek yalnızca ahlaki bir kusur değil, helalleşilmedikçe affedilmeyen ağır bir kul hakkıdır. Öfke anında ağzımızdan çıkan kırıcı bir söz, yıllarca kurulan dostlukları ve aile huzurunu bir anda yıkabilir.

Değerli Müslümanlar!
Gelin, dilimizi zikirle, şükürle, selamla, dua ile ve gönül alan güzel sözlerle süsleyelim. Kırıcı olmak yerine yapıcı olalım; dedikodu yapılan meclislerden uzak duralım. Rabbimiz bizleri doğru sözlü, gönül yapıcı, dilini haramdan ve boş sözden muhafaza eden kullarından eylesin.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_aile_huzuru',
      tarih: '11.12.2026',
      baslik: 'Ailede Merhamet, Sevgi ve Huzur İklimi',
      ozet: 'Yuvalarımızı sevgi, saygı, istişare, sadakat ve sabır üzerine inşa etmek.',
      ayet: '“Kendileriyle huzur bulasınız diye sizin için türünüzden eşler yaratması ve aranızda sevgi ve merhamet var etmesi de O’nun varlığının delillerindendir.” (Rûm, 30/21)',
      hadis: '“Sizin en hayırlınız, ailesine karşı en hayırlı olanınızdır.” (Tirmizî, Menâkıb, 63)',
      metin: '''Muhterem Müslümanlar!
Aile, toplumun en sağlam temeli, insanın fırtınalı dünya hayatında huzur ve sükûnet bulduğu en güvenli sığınağıdır. Evlerimiz sadece barınılan mekânlar değil; imanın, güzel ahlakın, merhametin, paylaşmanın ve edebin yaşandığı ilk mekteplerdir. Sağlam ve huzurlu bir toplum ancak merhametle yoğrulmuş sağlam ailelerle mümkündür.

Aziz Müminler!
Kur’an-ı Kerim, eşleri birbirine “elbise” olarak nitelendirir. Elbise insanı nasıl soğuktan, sıcaktan ve kusurlardan korursa; eşler de birbirini öylece korumalı, ayıplarını örtmeli, zor günde birbirine omuz vermelidir. Peygamber Efendimiz (s.a.v.) aile içinde daima güler yüzlü, nazik, sabırlı ve anlayışlı olmuş; ev işlerine yardımcı olmuş, eşlerine ve çocuklarına değer vermiştir.

Kıymetli Kardeşlerim!
Bugün ailelerimizi tehdit eden en önemli unsurlardan biri sevgisizlik, tahammülsüzlük ve ev içi iletişimsizliktir. Aynı çatı altında yaşayıp ekranlara dalarak birbirine yabancılaşmak, küçük meseleleri büyütüp kırıcı sözlerle kalp kırmak yuvalarımızın bereketini azaltır. Evlerimizde birlikte yenilen sofraları, cemaatle kılınan namazları, Kur’an sesini ve samimi sohbeti yeniden canlandıralım.

Değerli Müslümanlar!
Çocuklarımız bizim anlattıklarımızdan çok yaşadıklarımızı örnek alırlar. Onlara merhameti, dürüstlüğü, büyüklere hürmeti ve namaz sevgisini kendi hâlimizle gösterelim. Yüce Rabbimiz yuvalarımıza sekinet, eşler arasına ülfet ve muhabbet, nesillerimize hayırlı bir istikamet nasip eylesin.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_komsu_hakki',
      tarih: '04.12.2026',
      baslik: 'Komşu Hakkı ve Mahalle Kardeşliği',
      ozet: 'Komşuyu gözetmek, dertleriyle hemhâl olmak, selamı yaymak ve eziyetten sakınmak.',
      ayet: '“Allah’a ibadet edin ve O’na hiçbir şeyi ortak koşmayın. Ana-babaya, akrabaya, yetimlere, yoksullara, yakın komşuya ve uzak komşuya iyilik edin.” (Nisâ, 4/36)',
      hadis: '“Cebrail bana komşuya iyilik etmeyi o kadar çok tavsiye etti ki, neredeyse komşuyu komşuya mirasçı kılacak sandım.” (Buhârî, Edeb, 28)',
      metin: '''Muhterem Müslümanlar!
İslam medeniyeti, sadece bireysel ibadetleri değil; cami etrafında kenetlenen güçlü bir mahalle, akrabalık ve komşuluk hukukunu da inşa etmiştir. Yüce Rabbimiz, kendisine ibadet etmeyi emrettikten hemen sonra anne-baba, akraba ve komşulara iyilik etmeyi emretmektedir. Bu sıralama, komşu hakkının dinimizde ne kadar büyük bir yere sahip olduğunu göstermektedir.

Aziz Müminler!
Sevgili Peygamberimiz (s.a.v.), “Yanı başındaki komşusu açken tok yatan bizden değildir” ve “Şerrinden komşusunun emin olmadığı kimse cennete giremez” buyurarak bizleri açıkça uyarmıştır. Komşunun sevincine ortak olmak, hastalığında hâlini hatırını sormak, cenazesinde yanında durmak, yaşlısına ve yalnızına el uzatmak imanımızın doğal bir sonucudur.

Kıymetli Kardeşlerim!
Yüksek apartmanların ve yoğun şehir hayatının bizleri yalnızlaştırmasına izin vermeyelim. Aynı binada oturup yıllarca birbirinin adını bilmemek, gürültü yaparak, ortak alanları kirleterek veya araç parkında başkasının hakkına girerek komşuyu rahatsız etmek Müslüman edebiyle asla bağdaşmaz.

Değerli Müslümanlar!
Gelin, yarından değil bugünden başlayarak komşularımıza güler yüzle selam verelim, pişen aşımızdan ikram edelim, mahallemizin camisinde omuz omuza saf tutalım. Rabbimiz aramızdaki kardeşlik, ülfet ve dayanışma bağlarını daim eylesin.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_helal_kazanc',
      tarih: '27.11.2026',
      baslik: 'Helal Kazanç, Alın Teri ve Kul Hakkı',
      ozet: 'Ticarette dürüstlük, ölçü ve tartıda adalet, haramdan, faizden ve israftan sakınma.',
      ayet: '“Ey iman edenler! Size rızık olarak verdiklerimizin temiz ve helal olanlarından yiyin.” (Bakara, 2/172)',
      hadis: '“Hiç kimse kendi elinin emeğinden daha hayırlı bir rızık yememiştir.” (Buhârî, Büyû, 15)',
      metin: '''Muhterem Müslümanlar!
İslam dini, çalışmayı, üretmeyi ve helal yoldan rızık kazanmayı ibadet mesabesinde görmüştür. Helal lokma, hem bedenimizin sıhhati, hem kalbimizin huzuru hem de dualarımızın kabulü için en temel şarttır. Alın teriyle kazanılan az bir rızık, kul hakkı ve haram karışmış çok maldan kat kat hayırlı ve bereketlidir.

Aziz Müminler!
Peygamber Efendimiz (s.a.v.), “Doğru ve güvenilir tüccar, kıyamet gününde peygamberler, sıddıklar ve şehitlerle beraberdir” müjdesini vermiş; buna karşılık “Bizi aldatan bizden değildir” uyarısında bulunmuştur. Ticarette malın ayıbını gizlemek, ölçü ve tartıda hile yapmak, fahiş fiyat uygulamak, işçinin emeğini geciktirmek veya memuriyette mesai hakkına riayet etmemek ağır bir vebaldir.

Kıymetli Kardeşlerim!
Bugün insanları kolay kazanç vaadiyle tuzağa düşüren faiz, kumar, şans oyunları ve sanal bahis gibi haram yollar, nice yuvaları dağıtmakta ve gönülleri karartmaktadır. Mümin, rızkı verenin yalnızca Allah olduğuna inanır; harama el uzatmaz, kanaatkâr olur ve kazancını zekât ve sadaka ile bereketlendirir.

Değerli Müslümanlar!
Gelin, evlatlarımıza helal lokma yedirelim, işimizde ve ticaretimizde dürüstlükten asla taviz vermeyelim. Rabbimiz bizlere helal, temiz ve bereketli rızıklar ihsan eylesin; bizleri haramdan ve kul hakkından muhafaza buyursun.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_namaz_dirilis',
      tarih: '20.11.2026',
      baslik: 'Namaz: Müminin Miracı ve Kalbin Huzuru',
      ozet: 'Beş vakit namazı vaktinde, huşu ile ve cemaat bilinciyle eda etmek.',
      ayet: '“Şüphesiz namaz, müminler üzerine vakitleri belirlenmiş bir farzdır.” (Nisâ, 4/103)',
      hadis: '“Gözümün nuru namazda kılındı.” (Nesâî, İşretü’n-Nisâ, 1)',
      metin: '''Muhterem Müslümanlar!
Namaz, imandan sonra İslam’ın en büyük rüknü, kulun Rabbiyle günde beş defa buluştuğu eşsiz bir rahmet ve arınma vaktidir. Ezan sesi gökkubbede yankılandığında mümin bütün dünyevî kaygıları geride bırakır, kıbleye yönelir ve “Allahu Ekber” diyerek yalnızca Yüce Allah’ın huzurunda durmanın huzurunu yaşar.

Aziz Müminler!
Kur’an-ı Kerim’de “Muhakkak ki namaz, insanı hayâsızlıktan ve kötülükten alıkoyar” buyurulmaktadır. Gerçek anlamda huşu ile kılınan namaz, müminin dilini yalandan, elini haramdan, kalbini kibir ve hasetten temizler. Peygamber Efendimiz (s.a.v.) bir sıkıntıyla karşılaştığında hemen namaza durur ve “Ey Bilal, ezan oku da namazla gönlümüz rahatlasın” buyururdu.

Kıymetli Kardeşlerim!
Dünya işlerinin yoğunluğu, yorgunluk veya bahaneler bizi namazdan asla koparmamalıdır. Namazı son vaktine bırakmak yerine ilk vaktinde, imkân buldukça camide cemaatle kılmaya özen gösterelim. Evlatlarımıza da namazı baskıyla değil; sevdirerek, birlikte kılarak ve güzel örnek olarak kazandıralım.

Değerli Müslümanlar!
Rabbimiz bizleri ve nesillerimizi namazı dosdoğru kılan, secdeyle huzur bulan ve namazın nuruyla aydınlanan kullarından eylesin.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_anne_baba',
      tarih: '13.11.2026',
      baslik: 'Anne-Baba Hakkı ve Hayır Duasının Bereketi',
      ozet: 'Anne ve babaya hürmet, yaşlılıklarında şefkatle hizmet ve vefatlarından sonra dua etmek.',
      ayet: '“Rabbin, sadece kendisine kulluk etmenizi ve anne babanıza iyi davranmanızı emretti. Onlardan biri veya ikisi senin yanında yaşlanırsa onlara ‘öf’ bile deme, onları azarlama; onlara güzel söz söyle.” (İsrâ, 17/23)',
      hadis: '“Rabbin rızası anne-babanın rızasında, Rabbin gazabı da anne-babanın gazabındadır.” (Tirmizî, Birr, 3)',
      metin: '''Muhterem Müslümanlar!
Anne ve baba, dünyaya gelmemize vesile olan, bizleri büyütmek için kendi uykusundan, rahatından ve ömründen fedakârlık eden en kıymetli varlıklarımızdır. Yüce Rabbimiz Kur’an-ı Kerim’de kendisine ibadet etmenin hemen ardından anne-babaya iyilik ve hürmet etmeyi emretmiş, onların gönlünü inciten en küçük bir “öf” sözünü dahi yasaklamıştır.

Aziz Müminler!
Anne-babamız hayattayken onların kapısını sık sık çalmak, seslerini duymak, ihtiyaçlarını gözetmek ve yaşlılıklarında sabırla, merhametle yanlarında olmak büyük bir bahtiyarlıktır. Bir gün gelecek, elini öpmek istediğimizde o mübarek elleri bulamayacağız. Öyleyse fırsat elimizdeyken onların gönlünü ve hayır duasını kazanmaya çalışalım.

Kıymetli Kardeşlerim!
Ahirete irtihal etmiş anne ve babalarımıza karşı sorumluluğumuz da bitmiş değildir. Onlar için her namazın ardından “Rabbim, beni küçükken şefkatle büyüttükleri gibi sen de onlara merhamet eyle” diye dua etmek, adlarına sadaka vermek, dostlarını ve akrabalarını ziyaret etmek evlatlık görevimizin devamıdır. Rabbimiz hayatta olan büyüklerimize sağlık ve afiyet, vefat edenlere rahmet ve mağfiret ihsan eylesin.''',
    ),
    _HutbeKaydi(
      id: 'arsiv_genclik_ahlak',
      tarih: '06.11.2026',
      baslik: 'Gençlik Nimeti ve Güzel Ahlak',
      ozet: 'Gençliği ilim, ibadet, sorumluluk bilinci ve güzel ahlakla değerlendirmek.',
      ayet: '“Şüphesiz onlar Rablerine iman etmiş gençlerdi. Biz de onların hidayetlerini artırdık.” (Kehf, 18/13)',
      hadis: '“İnsanoğlu kıyamet gününde gençliğini nerede tükettiğinden hesaba çekilmedikçe yerinden ayrılamaz.” (Tirmizî, Sıfatü’l-Kıyâme, 1)',
      metin: '''Muhterem Müslümanlar!
Gençlik, enerjinin, heyecanın, öğrenme kabiliyetinin ve üretkenliğin zirvede olduğu eşsiz bir ömür mevsimidir. İslam tarihini şekillendiren Hazreti Ali, Mus’ab bin Umeyr, Usâme bin Zeyd ve Muâz bin Cebel gibi nice güzide sahabi, henüz genç yaşlarında ilmiyle, cesaretiyle, edebiyle ve güzel ahlakıyla insanlığa rehberlik etmiştir.

Aziz Müminler!
Peygamber Efendimiz (s.a.v.), kıyamet gününde Arş’ın gölgesinde gölgelenecek yedi sınıf insandan birinin de “Rabbine ibadet ederek temiz bir hayat içinde yetişen genç” olduğunu müjdelemiştir. Günümüzde gençlerimizi hedef alan bağımlılıklar, dijital savrulma, ahlaki yozlaşma ve amaçsızlık karşısında hepimize büyük sorumluluk düşmektedir.

Değerli Gençler ve Anne-Babalar!
Gençlerimize yalnızca sert uyarılarda bulunmakla yetinmeyelim; onlara sevgiyle yaklaşalım, sözlerine kulak verelim, camilerimizi gençler için sıcak birer ilim, muhabbet ve kardeşlik yuvası hâline getirelim. Rabbimiz evlatlarımızı her türlü zararlı alışkanlıktan muhafaza buyursun; onları vatanına, milletine ve ümmete faydalı salih nesiller eylesin.''',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _onbellekYukleVeCek();
  }

  @override
  void dispose() {
    _aramaCtrl.dispose();
    super.dispose();
  }

  Future<void> _onbellekYukleVeCek() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ham = prefs.getString(_cacheKey);
      final gunc = prefs.getString(_cacheTarihKey) ?? '';
      if (ham != null && ham.isNotEmpty) {
        final list = (jsonDecode(ham) as List)
            .whereType<Map>()
            .map((e) => _HutbeKaydi.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted && list.isNotEmpty) {
          setState(() {
            _canliHutbeler = list;
            _sonGuncelleme = gunc;
          });
        }
      }
    } catch (_) {}
    await _hutbeleriCek(sessiz: true);
  }

  String _htmlTemizle(String s) {
    return s
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&rsquo;', '’')
        .replaceAll('&lsquo;', '‘')
        .replaceAll('&rdquo;', '”')
        .replaceAll('&ldquo;', '“')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _tamUrl(String ham) {
    final t = ham.trim();
    if (t.startsWith('http://') || t.startsWith('https://')) return t;
    if (t.startsWith('/')) return 'https://dinhizmetleri.diyanet.gov.tr$t';
    return 'https://dinhizmetleri.diyanet.gov.tr/$t';
  }

  static bool _haberVeyaCopMu(String metin) {
    final k = metin.toLowerCase();
    const yasakli = [
      'eğitimi', 'töreni', 'programı', 'semineri', 'yarışması', 'gerçekleşti',
      'düzenlendi', 'başladı', 'buluşması', 'buluşmaları', 'konferansı',
      'başkanlığı', 'dumlupınar', 'çankaya', 'başbakanlık', 'koordinatör',
      'danışman', 'personeline', 'mezuniyet', 'engelliler günü', 'proje döngüsü',
      'merkez-taşra', 'tecrübe paylaşımı', 'haberler', 'duyurular',
    ];
    return yasakli.any((w) => k.contains(w));
  }

  List<_HutbeKaydi> _diyanetHtmlAyikla(String html) {
    final sonuclar = <_HutbeKaydi>[];
    final gorulenler = <String>{};

    // 1. Diyanet Türkçe Hutbeler tablosu: <tr> içinde TARİH | BAŞLIK | PDF (.pdf) | WORD (.docx)
    final trRegex = RegExp(r'<tr[^>]*>([\s\S]*?)</tr>', caseSensitive: false);
    final tarihRegex = RegExp(r'\b(\d{2}\.\d{2}\.20\d{2})\b');
    final linkRegex = RegExp(
      r'<a[^>]+href="([^"]+)"[^>]*>([\s\S]*?)</a>',
      caseSensitive: false,
    );

    for (final trMatch in trRegex.allMatches(html)) {
      final rowHtml = trMatch.group(1) ?? '';
      final tm = tarihRegex.firstMatch(rowHtml);
      if (tm == null) continue;
      final tarih = tm.group(1)!;

      String? pdfUrl;
      String? docxUrl;
      String baslik = '';

      for (final lm in linkRegex.allMatches(rowHtml)) {
        final rawHref = (lm.group(1) ?? '').trim();
        if (rawHref.isEmpty || rawHref.startsWith('#') || rawHref.startsWith('javascript')) continue;
        final fullUrl = _tamUrl(rawHref);
        final lowUrl = fullUrl.toLowerCase();
        final text = _htmlTemizle(lm.group(2) ?? '');

        if (lowUrl.contains('.pdf')) {
          pdfUrl ??= fullUrl;
          if (baslik.isEmpty && text.length >= 3 && !text.toLowerCase().contains('pdf')) {
            baslik = text;
          }
        } else if (lowUrl.contains('.docx') || lowUrl.contains('.doc')) {
          docxUrl ??= fullUrl;
          if (baslik.isEmpty && text.length >= 3 && !text.toLowerCase().contains('word')) {
            baslik = text;
          }
        }
      }

      // Yalnızca gerçek PDF veya WORD hutbe bağlantısı olan satırları kabul et!
      if (pdfUrl == null && docxUrl == null) continue;

      // Eğer başlık link metninden çıkmadıysa <td> hücresinden çek
      if (baslik.isEmpty) {
        final tds = RegExp(r'<td[^>]*>([\s\S]*?)</td>', caseSensitive: false)
            .allMatches(rowHtml)
            .map((m) => _htmlTemizle(m.group(1) ?? ''))
            .where((t) => t.length >= 3 && !tarihRegex.hasMatch(t))
            .toList();
        if (tds.isNotEmpty) baslik = tds.first;
      }

      if (baslik.length < 3 || _haberVeyaCopMu(baslik)) continue;
      final kucuk = baslik.toLowerCase();
      if (kucuk.contains('english') || kucuk.contains('arapça') || kucuk.contains('almanca')) {
        continue;
      }
      final anahtar = '${tarih}_$kucuk';
      if (gorulenler.contains(anahtar)) continue;
      gorulenler.add(anahtar);

      sonuclar.add(
        _HutbeKaydi(
          id: 'diyanet_${tarih}_${sonuclar.length}',
          tarih: tarih,
          baslik: baslik,
          ozet: 'Diyanet İşleri Başkanlığı Din Hizmetleri Genel Müdürlüğü resmi Cuma hutbesi ($tarih).',
          metin: '',
          kaynakUrl: _diyanetListeUrl,
          pdfUrl: pdfUrl,
          docxUrl: docxUrl,
          diyanetCanli: true,
        ),
      );
      if (sonuclar.length >= 52) break; // Tam 1 yıllık haftalık arşiv!
    }
    return sonuclar;
  }

  Future<void> _hutbeleriCek({bool sessiz = false}) async {
    if (_yukleniyor) return;
    setState(() => _yukleniyor = true);

    final bulunanlar = <_HutbeKaydi>[];
    final basliklar = <String>{};

    // 1. Resmi Diyanet Türkçe Hutbeler sayfası
    for (final url in [_diyanetListeUrl]) {
      try {
        final res = await http
            .get(
              Uri.parse(url),
              headers: const {
                'User-Agent': 'Mozilla/5.0 (Android; HuzurVakti)',
                'Accept-Language': 'tr-TR,tr;q=0.9',
              },
            )
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          final body = utf8.decode(res.bodyBytes, allowMalformed: true);
          for (final h in _diyanetHtmlAyikla(body)) {
            final key = '${h.tarih}_${h.baslik.toLowerCase()}';
            if (!basliklar.contains(key)) {
              basliklar.add(key);
              bulunanlar.add(h);
            }
          }
        }
      } catch (_) {}
      if (bulunanlar.length >= 6) break;
    }

    // 2. Ek otomatik JSON kaynağı (varsa)
    try {
      final res = await http
          .get(Uri.parse(
              'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/hutbeler.json'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        final liste = decoded is List
            ? decoded
            : (decoded is Map && decoded['hutbeler'] is List
                ? decoded['hutbeler'] as List
                : <dynamic>[]);
        for (final item in liste.whereType<Map>()) {
          final h = _HutbeKaydi.fromJson(Map<String, dynamic>.from(item));
          if (h.baslik.isEmpty) continue;
          final key = '${h.tarih}_${h.baslik.toLowerCase()}';
          if (!basliklar.contains(key)) {
            basliklar.add(key);
            bulunanlar.add(h);
          }
        }
      }
    } catch (_) {}

    if (bulunanlar.isNotEmpty) {
      final simdi = DateTime.now();
      final guncStr =
          '${simdi.day.toString().padLeft(2, '0')}.${simdi.month.toString().padLeft(2, '0')}.${simdi.year} '
          '${simdi.hour.toString().padLeft(2, '0')}:${simdi.minute.toString().padLeft(2, '0')}';
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _cacheKey,
          jsonEncode(bulunanlar.map((e) => e.toJson()).toList()),
        );
        await prefs.setString(_cacheTarihKey, guncStr);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _canliHutbeler = bulunanlar;
          _sonGuncelleme = guncStr;
        });
        if (!sessiz) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Diyanet haftalık hutbe listesi güncellendi (${bulunanlar.length} hutbe).',
              ),
            ),
          );
        }
      }
    } else if (!sessiz && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Diyanet sunucusuna şu an ulaşılamadı; çevrimdışı hutbe arşivi gösteriliyor.',
          ),
        ),
      );
    }

    if (mounted) setState(() => _yukleniyor = false);
  }

  Future<void> _urlAc(String url) async {
    try {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resmi Diyanet sayfası açılamadı.')),
        );
      }
    }
  }

  List<_HutbeKaydi> get _gosterilenListe {
    final tumu = <_HutbeKaydi>[];
    if (_filtre == 'tumu' || _filtre == 'diyanet') {
      tumu.addAll(_canliHutbeler);
    }
    if (_filtre == 'tumu' || _filtre == 'arsiv') {
      tumu.addAll(_yerlesikArsiv);
    }
    if (_arama.trim().isEmpty) return tumu;
    final q = _arama.trim().toLowerCase();
    return tumu
        .where((h) =>
            h.baslik.toLowerCase().contains(q) ||
            h.tarih.toLowerCase().contains(q) ||
            h.ozet.toLowerCase().contains(q))
        .toList();
  }

  void _hutbeOkuAc(_HutbeKaydi hutbe) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _HutbeOkumaEkrani(
          hutbe: hutbe,
          onUrlAc: _urlAc,
          htmlTemizle: _htmlTemizle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final liste = _gosterilenListe;
    final buHafta = _canliHutbeler.isNotEmpty
        ? _canliHutbeler.first
        : _yerlesikArsiv.first;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Diyanet Cuma Hutbeleri',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            Text(
              'Haftalık Otomatik Güncelleme • Eski Arşiv',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Diyanet\'ten Güncelle',
            onPressed: _yukleniyor ? null : () => _hutbeleriCek(sessiz: false),
            icon: _yukleniyor
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Diyanet Resmi Arşivi',
            onPressed: () => _urlAc(_diyanetArsivUrl),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _hutbeleriCek(sessiz: false),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Bu Haftanın Cuma Hutbesi (Hero Kart)
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: koyu
                      ? const [Color(0xFF0E3429), Color(0xFF154738), Color(0xFF0A211A)]
                      : const [Color(0xFF0B3D2E), Color(0xFF145C46), Color(0xFF1D6F55)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: HuzurTema.altinParlak.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/hutbe_banner.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF071A15).withValues(alpha: 0.72),
                            const Color(0xFF0B2E24).withValues(alpha: 0.90),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: HuzurTema.altinParlak.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: HuzurTema.altinParlak.withValues(alpha: 0.65),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    buHafta.diyanetCanli
                                        ? Icons.cloud_done_rounded
                                        : Icons.menu_book_rounded,
                                    size: 14,
                                    color: HuzurTema.altinParlak,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    buHafta.diyanetCanli
                                        ? 'Diyanet Canlı • Bu Hafta'
                                        : 'Haftanın Hutbesi',
                                    style: const TextStyle(
                                      color: HuzurTema.altinParlak,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              buHafta.tarih,
                              style: const TextStyle(
                                color: Color(0xFFD8E6DF),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          buHafta.baslik,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          buHafta.ozet,
                          style: const TextStyle(
                            color: Color(0xFFD5E3DC),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: HuzurTema.altinParlak,
                                foregroundColor: HuzurTema.geceZemin,
                              ),
                              onPressed: () => _hutbeOkuAc(buHafta),
                              icon: const Icon(Icons.auto_stories_rounded, size: 18),
                              label: const Text(
                                'Hutbeyi Oku',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                              onPressed: () => _urlAc(
                                buHafta.pdfUrl ?? buHafta.kaynakUrl ?? _diyanetListeUrl,
                              ),
                              icon: const Icon(Icons.language_rounded, size: 17),
                              label: const Text('Diyanet Resmi'),
                            ),
                          ],
                        ),
                        if (_sonGuncelleme.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Son senkronizasyon: $_sonGuncelleme',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Arama Kutusu
            TextField(
              controller: _aramaCtrl,
              onChanged: (v) => setState(() => _arama = v),
              decoration: InputDecoration(
                hintText: 'Hutbe başlığı veya tarih ara (örn. 2026, Aile)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _arama.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _aramaCtrl.clear();
                          setState(() => _arama = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 10),

            // Filtre Çipleri
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('Tümü (${_canliHutbeler.length + _yerlesikArsiv.length})'),
                    selected: _filtre == 'tumu',
                    onSelected: (_) => setState(() => _filtre = 'tumu'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Diyanet Canlı (${_canliHutbeler.length})'),
                    selected: _filtre == 'diyanet',
                    onSelected: (_) => setState(() => _filtre = 'diyanet'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Çevrimdışı Arşiv (${_yerlesikArsiv.length})'),
                    selected: _filtre == 'arsiv',
                    onSelected: (_) => setState(() => _filtre = 'arsiv'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Hutbe Kartları Listesi
            if (liste.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(Icons.search_off_rounded, size: 42, color: cs.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(
                      'Aramanızla eşleşen hutbe bulunamadı.',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            else
              ...liste.map(
                (h) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: HuzurKart(
                    onTap: () => _hutbeOkuAc(h),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: (h.diyanetCanli
                                    ? HuzurTema.altinParlak
                                    : cs.primary)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            h.diyanetCanli
                                ? Icons.campaign_rounded
                                : Icons.menu_book_rounded,
                            color: h.diyanetCanli
                                ? HuzurTema.altinParlak
                                : cs.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      h.tarih,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (h.diyanetCanli)
                                    const Text(
                                      '• Diyanet Resmi',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: HuzurTema.altinParlak,
                                      ),
                                    )
                                  else
                                    Text(
                                      '• Tam Metin',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                h.baslik,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                h.ozet,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: cs.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 8),
            // Tüm Geçmiş Yıllar Diyanet Arşivi Kartı
            HuzurKart(
              vurgulu: true,
              onTap: () => _urlAc(_diyanetArsivUrl),
              child: Row(
                children: [
                  const Icon(
                    Icons.history_edu_rounded,
                    color: HuzurTema.altinParlak,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Diyanet Tüm Yıllar Hutbe Arşivi',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                        Text(
                          'Geçmiş yıllara ait tüm Türkçe Cuma ve Bayram hutbelerini resmi kaynaktan inceleyin.',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HutbeOkumaEkrani extends StatefulWidget {
  final _HutbeKaydi hutbe;
  final Future<void> Function(String url) onUrlAc;
  final String Function(String html) htmlTemizle;

  const _HutbeOkumaEkrani({
    required this.hutbe,
    required this.onUrlAc,
    required this.htmlTemizle,
  });

  @override
  State<_HutbeOkumaEkrani> createState() => _HutbeOkumaEkraniState();
}

class _HutbeOkumaEkraniState extends State<_HutbeOkumaEkrani> {
  double _yaziBoyutu = 16.5;
  String _metin = '';
  bool _yukleniyor = false;

  @override
  void initState() {
    super.initState();
    _metin = widget.hutbe.metin;
    if (_metin.isEmpty && widget.hutbe.docxUrl != null) {
      _detayCek();
    }
  }

  /// Pure-Dart ZIP/DOCX ayrıştırıcı: Diyanet'in resmi .docx dosyasından `word/document.xml`
  /// içindeki birebir tam Cuma hutbesi metnini çıkarır (ek paket gerektirmez).
  static String? _docxMetinCikar(Uint8List bytes) {
    try {
      int pos = 0;
      while (pos + 30 < bytes.length) {
        // ZIP Local File Header: PK\x03\x04
        if (bytes[pos] != 0x50 ||
            bytes[pos + 1] != 0x4B ||
            bytes[pos + 2] != 0x03 ||
            bytes[pos + 3] != 0x04) {
          pos++;
          continue;
        }
        final compMethod = bytes[pos + 8] | (bytes[pos + 9] << 8);
        final compSize = bytes[pos + 18] |
            (bytes[pos + 19] << 8) |
            (bytes[pos + 20] << 16) |
            (bytes[pos + 21] << 24);
        final nameLen = bytes[pos + 26] | (bytes[pos + 27] << 8);
        final extraLen = bytes[pos + 28] | (bytes[pos + 29] << 8);
        final dataStart = pos + 30 + nameLen + extraLen;
        if (dataStart > bytes.length) break;
        final name = utf8.decode(
          bytes.sublist(pos + 30, pos + 30 + nameLen),
          allowMalformed: true,
        );
        if (name == 'word/document.xml') {
          Uint8List rawData;
          if (compSize > 0 && dataStart + compSize <= bytes.length) {
            rawData = bytes.sublist(dataStart, dataStart + compSize);
          } else {
            // Data descriptor kullanılmışsa sonraki PK\x03\x04 veya PK\x01\x02'ye kadar oku
            int end = dataStart;
            while (end + 4 < bytes.length) {
              if (bytes[end] == 0x50 &&
                  bytes[end + 1] == 0x4B &&
                  (bytes[end + 2] == 0x03 || bytes[end + 2] == 0x01 || bytes[end + 2] == 0x07)) {
                break;
              }
              end++;
            }
            rawData = bytes.sublist(dataStart, end);
          }
          List<int> xmlBytes;
          if (compMethod == 0) {
            xmlBytes = rawData;
          } else if (compMethod == 8) {
            xmlBytes = ZLibDecoder(raw: true).convert(rawData);
          } else {
            return null;
          }
          final xml = utf8.decode(xmlBytes, allowMalformed: true);
          final paragraflar = <String>[];
          final pRegex = RegExp(r'<w:p\b[^>]*>([\s\S]*?)</w:p>');
          final tRegex = RegExp(r'<w:t[^>]*>([\s\S]*?)</w:t>');
          for (final pm in pRegex.allMatches(xml)) {
            final pBody = pm.group(1) ?? '';
            final sb = StringBuffer();
            for (final tm in tRegex.allMatches(pBody)) {
              sb.write(tm.group(1) ?? '');
            }
            final satir = sb
                .toString()
                .replaceAll('&amp;', '&')
                .replaceAll('&lt;', '<')
                .replaceAll('&gt;', '>')
                .replaceAll('&quot;', '"')
                .replaceAll('&apos;', "'")
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
            if (satir.isNotEmpty) {
              paragraflar.add(satir);
            }
          }
          final sonuc = paragraflar.join('\n\n').trim();
          return sonuc.length >= 120 ? sonuc : null;
        }
        if (compSize > 0 && dataStart + compSize <= bytes.length) {
          pos = dataStart + compSize;
        } else {
          pos = dataStart;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _detayCek() async {
    final docx = widget.hutbe.docxUrl;
    if (docx == null || docx.isEmpty) return;

    // 1. Önce yerel önbellekten kontrol et (çevrimdışı hızlı açılış)
    final cacheId = 'hutbe_metin_${widget.hutbe.id}';
    try {
      final prefs = await SharedPreferences.getInstance();
      final kayitli = prefs.getString(cacheId);
      if (kayitli != null && kayitli.length >= 120) {
        if (mounted) setState(() => _metin = kayitli);
        return;
      }
    } catch (_) {}

    setState(() => _yukleniyor = true);
    try {
      final res = await http
          .get(
            Uri.parse(docx),
            headers: const {'User-Agent': 'Mozilla/5.0 (Android; HuzurVakti)'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        final metin = _docxMetinCikar(res.bodyBytes);
        if (metin != null && metin.isNotEmpty) {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(cacheId, metin);
          } catch (_) {}
          if (mounted) setState(() => _metin = metin);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _yukleniyor = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final paylasMetni = '${widget.hutbe.baslik} (${widget.hutbe.tarih})\n\n'
        '${widget.hutbe.ayet != null ? '${widget.hutbe.ayet}\n\n' : ''}'
        '${_metin.isNotEmpty ? _metin : widget.hutbe.ozet}\n\n'
        '— Huzur Vakti • Diyanet Cuma Hutbeleri';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.hutbe.tarih,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Yazıyı Küçült',
            onPressed: () =>
                setState(() => _yaziBoyutu = (_yaziBoyutu - 1.5).clamp(13.0, 26.0)),
            icon: const Text('A-', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: 'Yazıyı Büyüt',
            onPressed: () =>
                setState(() => _yaziBoyutu = (_yaziBoyutu + 1.5).clamp(13.0, 26.0)),
            icon: const Text('A+', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: 'Kopyala',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: paylasMetni));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Hutbe metni panoya kopyalandı.')),
              );
            },
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'Paylaş',
            onPressed: () => SharePlus.instance.share(ShareParams(text: paylasMetni)),
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          // Arapça Hutbe Başlangıç Duası
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: HuzurTema.altinParlak.withValues(alpha: 0.35),
              ),
            ),
            child: const Text(
              'إِنَّ الدِّينَ عِنْدَ اللّٰهِ الْإِسْلَامُ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'MushafNaskh',
                fontSize: 22,
                height: 1.7,
                color: HuzurTema.altinParlak,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.hutbe.baslik,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Cuma Hutbesi • ${widget.hutbe.tarih}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
          if (widget.hutbe.ayet != null) ...[
            const SizedBox(height: 14),
            HuzurKart(
              vurgulu: true,
              child: Text(
                widget.hutbe.ayet!,
                style: TextStyle(
                  fontSize: _yaziBoyutu - 1,
                  fontWeight: FontWeight.w700,
                  height: 1.55,
                ),
              ),
            ),
          ],
          if (widget.hutbe.hadis != null) ...[
            const SizedBox(height: 10),
            HuzurKart(
              child: Text(
                widget.hutbe.hadis!,
                style: TextStyle(
                  fontSize: _yaziBoyutu - 1.5,
                  fontStyle: FontStyle.italic,
                  height: 1.55,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_yukleniyor)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_metin.isNotEmpty)
            SelectableText(
              _metin,
              style: TextStyle(
                fontSize: _yaziBoyutu,
                height: 1.75,
              ),
            )
          else
            HuzurKart(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.hutbe.ozet,
                    style: TextStyle(fontSize: _yaziBoyutu - 1, height: 1.55),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HuzurTema.altinParlak,
                      foregroundColor: HuzurTema.geceZemin,
                    ),
                    onPressed: () => widget.onUrlAc(
                      widget.hutbe.pdfUrl ??
                          widget.hutbe.kaynakUrl ??
                          'https://dinhizmetleri.diyanet.gov.tr/kategoriler/yayinlarimiz/hutbeler/t%C3%BCrk%C3%A7e',
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: const Text(
                      'Diyanet Resmi Hutbe Belgesini Aç',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          // Hutbe Kapanış Duası (Nahl 90)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: const Column(
              children: [
                Text(
                  'أَلَا إِنَّ أَحْسَنَ الْكَلَامِ وَأَبْلَغَ النِّظَامِ كَلَامُ اللّٰهِ الْمَلِكِ الْعَزِيزِ الْعَلَّامِ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'MushafNaskh',
                    fontSize: 19,
                    height: 1.75,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '“Muhakkak ki Allah adaleti, iyiliği, akrabaya yardım etmeyi emreder; çirkin işleri, fenalık ve azgınlığı da yasaklar.” (Nahl, 16/90)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
