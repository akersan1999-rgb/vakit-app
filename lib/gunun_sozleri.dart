import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'paylasim_karti.dart';
import 'tema.dart';

const List<(String, String)> gununSozleri = [
  ('Şüphesiz güçlükle beraber bir kolaylık vardır.', 'İnşirah, 5'),
  ('Beni anın ki ben de sizi anayım.', 'Bakara, 152'),
  ('Rabbiniz şöyle buyurdu: Bana dua edin, duanıza cevap vereyim.', 'Mümin, 60'),
  ('Allah sabredenlerle beraberdir.', 'Bakara, 153'),
  ('Kalpler ancak Allah\'ı anmakla huzur bulur.', 'Ra\'d, 28'),
  ('Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver.', 'Bakara, 201'),
  ('Rabbim! İlmimi artır.', 'Tâhâ, 114'),
  ('Şükrederseniz elbette size nimetimi artırırım.', 'İbrahim, 7'),
  ('Allah, hiç kimseye gücünün üstünde bir yük yüklemez.', 'Bakara, 286'),
  ('Kim Allah\'a tevekkül ederse, O ona yeter.', 'Talâk, 3'),
  ('İyilikle kötülük bir olmaz. Kötülüğü en güzel bir şekilde sav.', 'Fussilet, 34'),
  ('Şüphesiz namaz, hayâsızlıktan ve kötülükten alıkoyar.', 'Ankebût, 45'),
  ('Rabbim! Gönlüme ferahlık ver, işimi kolaylaştır.', 'Tâhâ, 25-26'),
  ('Allah\'ın rahmetinden ümidinizi kesmeyin.', 'Zümer, 53'),
  ('İnsan için ancak çalıştığının karşılığı vardır.', 'Necm, 39'),
  ('Doğrusu biz insanı en güzel biçimde yarattık.', 'Tîn, 4'),
  ('Müminler ancak kardeştirler.', 'Hucurât, 10'),
  ('Yeryüzünde böbürlenerek yürüme.', 'İsrâ, 37'),
  ('Anne ve babaya iyi davranın.', 'İsrâ, 23'),
  ('Allah, adaleti, iyiliği ve akrabaya yardım etmeyi emreder.', 'Nahl, 90'),
  ('Sabır ve namazla yardım dileyin.', 'Bakara, 45'),
  ('Allah güzel davrananları sever.', 'Bakara, 195'),
  ('Güzel söz sadakadır.', 'Buhârî, Edeb 34'),
  ('Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz.', 'Buhârî, İlim 11'),
  ('İnsanların en hayırlısı, insanlara en faydalı olanıdır.', 'Taberânî'),
  ('Ameller niyetlere göredir.', 'Buhârî, Bed\'ü\'l-Vahy 1'),
  ('Temizlik imanın yarısıdır.', 'Müslim, Tahâret 1'),
  ('Tebessüm etmek sadakadır.', 'Tirmizî, Birr 36'),
  ('Komşusu açken tok yatan bizden değildir.', 'Hâkim'),
  ('İki günü eşit olan ziyandadır.', 'Deylemî'),
  ('Allah\'a en sevimli amel, az da olsa devamlı olanıdır.', 'Buhârî, Rikâk 18'),
  ('Kuvvetli kimse güreşte rakibini yenen değil, öfke anında kendine hâkim olandır.', 'Buhârî, Edeb 76'),
  ('Merhamet etmeyene merhamet olunmaz.', 'Buhârî, Edeb 18'),
  ('Sizin en hayırlınız, Kur\'an\'ı öğrenen ve öğretendir.', 'Buhârî, Fezâilü\'l-Kur\'ân 21'),
  ('Veren el, alan elden üstündür.', 'Buhârî, Zekât 18'),
  ('Bir iyiliğe vesile olan, onu yapmış gibidir.', 'Müslim, İmâre 133'),
  ('Dua ibadetin özüdür.', 'Tirmizî, Deavât 1'),
  ('Şüphesiz Allah, sizin suretlerinize değil, kalplerinize ve amellerinize bakar.', 'Müslim, Birr 34'),
  ('Rabbimiz! Bizi doğru yola ilettikten sonra kalplerimizi eğriltme.', 'Âl-i İmrân, 8'),
  ('Hamd, âlemlerin Rabbi olan Allah\'a mahsustur.', 'Fâtiha, 2'),
];

class HadisKaydi {
  final String kategori;
  final String arapca;
  final String metin;
  final String kaynak;

  const HadisKaydi({
    required this.kategori,
    required this.arapca,
    required this.metin,
    required this.kaynak,
  });
}

const List<HadisKaydi> sahihHadisler = [
  // İman & İbadet
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
    metin: 'Ameller ancak niyetlere göredir. Herkese niyet ettiği şey vardır.',
    kaynak: 'Sahîh-i Buhârî, Bed\'ü\'l-Vahy 1; Sahîh-i Müslim, İmâre 155',
  ),
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'الطُّهُورُ شَطْرُ الإِيمَانِ',
    metin: 'Temizlik imanın yarısıdır.',
    kaynak: 'Sahîh-i Müslim, Tahâret 1',
  ),
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ',
    metin: 'Allah\'a en sevimli amel, az da olsa devamlı olanıdır.',
    kaynak: 'Sahîh-i Buhârî, Rikâk 18; Sahîh-i Müslim, Müsâfirîn 218',
  ),
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ',
    metin: 'Sizden biriniz, kendisi için arzu edip istediği şeyi din kardeşi için de arzu edip istemedikçe gerçek anlamda iman etmiş olmaz.',
    kaynak: 'Sahîh-i Buhârî, Îmân 7; Sahîh-i Müslim, Îmân 71',
  ),
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'مَنْ صَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ',
    metin: 'Kim inanarak ve sevabını Allah\'tan bekleyerek Ramazan orucunu tutarsa, geçmiş günahları bağışlanır.',
    kaynak: 'Sahîh-i Buhârî, Îmân 28; Sahîh-i Müslim, Sıyâm 203',
  ),
  HadisKaydi(
    kategori: 'İman & İbadet',
    arapca: 'الصَّلَوَاتُ الْخَمْسُ وَالْجُمُعَةُ إِلَى الْجُمُعَةِ كَفَّارَةٌ لِمَا بَيْنَهُنَّ',
    metin: 'Beş vakit namaz ve bir cuma namazı diğer cuma namazına kadar —büyük günahlardan sakınıldığı sürece— aradaki küçük günahlara kefarettir.',
    kaynak: 'Sahîh-i Müslim, Tahâret 16',
  ),

  // Ahlak & Edeb
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'وَالْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ',
    metin: 'Güzel söz sadakadır.',
    kaynak: 'Sahîh-i Buhârî, Edeb 34; Sahîh-i Müslim, Zekât 56',
  ),
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'إِنَّ اللَّهَ لَا يَنْظُرُ إِلَى صُوَرِكُمْ وَأَمْوَالِكُمْ، وَلَكِنْ يَنْظُرُ إِلَى قُلُوبِكُمْ وَأَعْمَالِكُمْ',
    metin: 'Şüphesiz Allah sizin dış görünüşlerinize ve mallarınıza değil, kalplerinize ve amellerinize bakar.',
    kaynak: 'Sahîh-i Müslim, Birr 34',
  ),
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'لَيْسَ الشَّدِيدُ بِالصُّرَعَةِ، إِنَّمَا الشَّدِيدُ الَّذِي يَمْلِكُ نَفْسَهُ عِنْدَ الْغَضَبِ',
    metin: 'Kuvvetli kimse güreşte rakibini yenen değil, öfke anında kendine hâkim olandır.',
    kaynak: 'Sahîh-i Buhârî, Edeb 76; Sahîh-i Müslim, Birr 107',
  ),
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ لَكَ صَدَقَةٌ',
    metin: 'Din kardeşinin yüzüne tebessüm etmen senin için bir sadakadır.',
    kaynak: 'Sünen-i Tirmizî, Birr 36',
  ),
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'الْمُسْلِمُ مَنْ سَلِمَ الْمُسْلِمُونَ مِنْ لِسَانِهِ وَيَدِهِ',
    metin: 'Gerçek Müslüman, dilinden ve elinden diğer Müslümanların güven içinde olduğu kimsedir.',
    kaynak: 'Sahîh-i Buhârî, Îmân 4; Sahîh-i Müslim, Îmân 64',
  ),
  HadisKaydi(
    kategori: 'Ahlak & Edeb',
    arapca: 'الْحَيَاءُ شُعْبَةٌ مِنَ الإِيمَانِ',
    metin: 'Hayâ (utanma duygusu) imandan bir şubedir.',
    kaynak: 'Sahîh-i Buhârî, Îmân 3; Sahîh-i Müslim, Îmân 58',
  ),

  // İlim & Kur'an
  HadisKaydi(
    kategori: 'İlim & Kur\'an',
    arapca: 'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
    metin: 'Sizin en hayırlınız, Kur\'an\'ı öğrenen ve öğretendir.',
    kaynak: 'Sahîh-i Buhârî, Fezâilü\'l-Kur\'ân 21',
  ),
  HadisKaydi(
    kategori: 'İlim & Kur\'an',
    arapca: 'مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقًا إِلَى الْجَنَّةِ',
    metin: 'Kim ilim elde etmek için bir yola girerse, Allah ona cennete giden yolu kolaylaştırır.',
    kaynak: 'Sahîh-i Müslim, Zikir 39',
  ),
  HadisKaydi(
    kategori: 'İlim & Kur\'an',
    arapca: 'يَسِّرُوا وَلَا تُعَسِّرُوا، وَبَشِّرُوا وَلَا تُنَفِّرُوا',
    metin: 'Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz.',
    kaynak: 'Sahîh-i Buhârî, İlim 11; Sahîh-i Müslim, Cihâd 6',
  ),
  HadisKaydi(
    kategori: 'İlim & Kur\'an',
    arapca: 'اقْرَءُوا الْقُرْآنَ فَإِنَّهُ يَأْتِي يَوْمَ الْقِيَامَةِ شَفِيعًا لِأَصْحَابِهِ',
    metin: 'Kur\'an okuyunuz! Çünkü Kur\'an, kıyamet gününde kendisini okuyanlara şefaatçi olarak gelecektir.',
    kaynak: 'Sahîh-i Müslim, Müsâfirîn 252',
  ),

  // Aile & Komşuluk
  HadisKaydi(
    kategori: 'Aile & Komşuluk',
    arapca: 'خَيْرُكُمْ خَيْرُكُمْ لِأَهْلِهِ وَأَنَا خَيْرُكُمْ لِأَهْلِي',
    metin: 'Sizin en hayırlınız, ailesine karşı en hayırlı olanınızdır. Ben de aileme karşı en hayırlı olanınızım.',
    kaynak: 'Sünen-i Tirmizî, Menâkıb 63; Sünen-i İbn Mâce, Nikâh 50',
  ),
  HadisKaydi(
    kategori: 'Aile & Komşuluk',
    arapca: 'مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الآخِرِ فَلْيُكْرِمْ جَارَهُ',
    metin: 'Allah\'a ve ahiret gününe iman eden kimse komşusuna ikramda bulunsun (eziyet etmesin).',
    kaynak: 'Sahîh-i Buhârî, Edeb 31; Sahîh-i Müslim, Îmân 74',
  ),
  HadisKaydi(
    kategori: 'Aile & Komşuluk',
    arapca: 'مَنْ أَحَبَّ أَنْ يُبْسَطَ لَهُ فِي رِزْقِهِ وَيُنْسَأَ لَهُ فِي أَثَرِهِ فَلْيَصِلْ رَحِمَهُ',
    metin: 'Rızkının bollaştırılmasını ve ömrünün bereketlenmesini isteyen kimse akrabalık bağlarını gözetsin.',
    kaynak: 'Sahîh-i Buhârî, Edeb 12; Sahîh-i Müslim, Birr 20',
  ),
  HadisKaydi(
    kategori: 'Aile & Komşuluk',
    arapca: 'الْيَدُ الْعُلْيَا خَيْرٌ مِنَ الْيَدِ السُّفْلَى',
    metin: 'Veren el, alan elden üstündür.',
    kaynak: 'Sahîh-i Buhârî, Zekât 18; Sahîh-i Müslim, Zekât 94',
  ),

  // Dua & Zikir
  HadisKaydi(
    kategori: 'Dua & Zikir',
    arapca: 'الدُّعَاءُ هُوَ الْعِبَادَةُ',
    metin: 'Dua ibadetin ta kendisidir.',
    kaynak: 'Sünen-i Ebû Dâvûd, Vitr 23; Sünen-i Tirmizî, Tefsîr 2',
  ),
  HadisKaydi(
    kategori: 'Dua & Zikir',
    arapca: 'كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ، ثَقِيلَتَانِ فِي الْمِيزَانِ، حَبِيبَتَانِ إِلَى الرَّحْمَنِ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    metin: 'Dile hafif, mizanda ağır ve Rahmân\'a sevgili iki söz vardır: "Sübhânallâhi ve bi-hamdihî, Sübhânallâhil-azîm."',
    kaynak: 'Sahîh-i Buhârî, Deavât 65; Sahîh-i Müslim, Zikir 31',
  ),
  HadisKaydi(
    kategori: 'Dua & Zikir',
    arapca: 'أَقْرَبُ مَا يَكُونُ الْعَبْدُ مِنْ رَبِّهِ وَهُوَ سَاجِدٌ، فَأَكْثِرُوا الدُّعَاءَ',
    metin: 'Kulun Rabbine en yakın olduğu an secde hâlidir; öyleyse secdede çokça dua ediniz.',
    kaynak: 'Sahîh-i Müslim, Salât 215',
  ),
  HadisKaydi(
    kategori: 'Dua & Zikir',
    arapca: 'مَنْ صَلَّى عَلَيَّ وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا',
    metin: 'Kim bana bir defa salât getirirse, Allah ona on rahmet eder.',
    kaynak: 'Sahîh-i Müslim, Salât 70',
  ),

  // Sabır & Merhamet
  HadisKaydi(
    kategori: 'Sabır & Merhamet',
    arapca: 'مَنْ لَا يَرْحَمُ لَا يُرْحَمُ',
    metin: 'Merhamet etmeyene merhamet olunmaz.',
    kaynak: 'Sahîh-i Buhârî, Edeb 18; Sahîh-i Müslim, Fezâil 65',
  ),
  HadisKaydi(
    kategori: 'Sabır & Merhamet',
    arapca: 'الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَنُ، ارْحَمُوا مَنْ فِي الأَرْضِ يَرْحَمْكُمْ مَنْ فِي السَّمَاءِ',
    metin: 'Merhamet edenlere Rahmân da merhamet eder. Siz yeryüzündekilere merhamet edin ki göktekiler de size merhamet etsin.',
    kaynak: 'Sünen-i Ebû Dâvûd, Edeb 58; Sünen-i Tirmizî, Birr 16',
  ),
  HadisKaydi(
    kategori: 'Sabır & Merhamet',
    arapca: 'عَجَبًا لِأَمْرِ الْمُؤْمِنِ إِنَّ أَمْرَهُ كُلَّهُ خَيْرٌ',
    metin: 'Müminin hâli ne hoştur! Onun her işi hayırdır: Kendisine sevindirici bir şey isabet ederse şükreder, bu onun için hayır olur; başına bir sıkıntı gelirse sabreder, bu da onun için hayır olur.',
    kaynak: 'Sahîh-i Müslim, Zühd 64',
  ),
  HadisKaydi(
    kategori: 'Sabır & Merhamet',
    arapca: 'مَنْ دَلَّ عَلَى خَيْرٍ فَلَهُ مِثْلُ أَجْرِ فَاعِلِهِ',
    metin: 'Bir iyiliğe vesile olan kimse, o iyiliği yapmış gibi sevap kazanır.',
    kaynak: 'Sahîh-i Müslim, İmâre 133',
  ),
];

/// Kaynaklı Sahîh Hadîs-i Şerîfler Ekranı (Buhârî, Müslim, Tirmizî, Ebû Dâvûd, İbn Mâce).
class HadislerEkrani extends StatefulWidget {
  const HadislerEkrani({super.key});

  @override
  State<HadislerEkrani> createState() => _HadislerEkraniState();
}

class _HadislerEkraniState extends State<HadislerEkrani> {
  String _seciliKategori = 'Tümü';
  String _arama = '';

  static const _kategoriler = [
    'Tümü',
    'İman & İbadet',
    'Ahlak & Edeb',
    'İlim & Kur\'an',
    'Aile & Komşuluk',
    'Dua & Zikir',
    'Sabır & Merhamet',
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final q = _arama.trim().toLowerCase();
    final filtreli = sahihHadisler.where((h) {
      if (_seciliKategori != 'Tümü' && h.kategori != _seciliKategori) {
        return false;
      }
      if (q.isEmpty) return true;
      return h.metin.toLowerCase().contains(q) ||
          h.kaynak.toLowerCase().contains(q) ||
          h.kategori.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Text(
              'Hadis-i Şerifler',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              'Kütüb-i Sitte Kaynaklı Seçme Hadisler',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Container(
              height: 92,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: const Color(0xFF07211A),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: HuzurTema.altinParlak.withValues(alpha: 0.45),
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/seher_banner.jpg', fit: BoxFit.cover),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          const Color(0xFF061B15).withValues(alpha: 0.88),
                          const Color(0xFF0B3D2E).withValues(alpha: 0.58),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Kütüb-i Sitte'den Seçme Hadisler',
                          style: TextStyle(
                            color: Color(0xFFF6D97A),
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Buhârî, Müslim, Tirmizî, Ebû Dâvûd ve İbn Mâce kaynaklı',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                hintText: 'Hadis veya kaynak ara (Buhârî, Müslim, Tirmizî)...',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _arama = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _kategoriler.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final k = _kategoriler[i];
                final secili = _seciliKategori == k;
                return ChoiceChip(
                  label: Text(k, style: const TextStyle(fontSize: 12.5)),
                  selected: secili,
                  onSelected: (_) => setState(() => _seciliKategori = k),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtreli.isEmpty
                ? Center(
                    child: Text(
                      'Aramanızla eşleşen hadis bulunamadı.',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: filtreli.length,
                    itemBuilder: (_, i) {
                      final h = filtreli[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: HuzurKart(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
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
                                      h.kategori,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Kopyala',
                                    icon: const Icon(Icons.copy_rounded, size: 18),
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(
                                          text: '${h.arapca}\n\n"${h.metin}"\n— ${h.kaynak}',
                                        ),
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Hadis-i şerif kopyalandı.')),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Kart olarak paylaş',
                                    icon: const Icon(Icons.share_rounded, size: 18),
                                    onPressed: () => paylasimKartiGoster(
                                      context: context,
                                      kategori: 'Hadis-i Şerif • ${h.kategori}',
                                      arapca: h.arapca,
                                      metin: h.metin,
                                      kaynak: h.kaynak,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF0B241E)
                                      : const Color(0xFFF6F1E5),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: HuzurTema.altin.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  h.arapca,
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontFamily: 'MushafNaskh',
                                    fontSize: 21,
                                    height: 1.85,
                                    color: isDark
                                        ? const Color(0xFFF6E6B4)
                                        : const Color(0xFF0B3D2E),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '“${h.metin}”',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  height: 1.55,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(
                                    Icons.verified_outlined,
                                    size: 15,
                                    color: isDark
                                        ? HuzurTema.altinParlak
                                        : HuzurTema.zumrutKoyu,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Kaynak: ${h.kaynak}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? HuzurTema.altinParlak
                                            : HuzurTema.zumrutKoyu,
                                      ),
                                    ),
                                  ),
                                ],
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
