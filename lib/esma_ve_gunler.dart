import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class EsmaVeGunlerEkrani extends StatefulWidget {
  final int baslangicSekme;
  const EsmaVeGunlerEkrani({super.key, this.baslangicSekme = 0});

  @override
  State<EsmaVeGunlerEkrani> createState() => _EsmaVeGunlerEkraniState();
}

class _EsmaVeGunlerEkraniState extends State<EsmaVeGunlerEkrani> {
  String _arama = '';

  static const _esmalar = [
    (1, 'الله', 'Allah', 'Eşi ve benzeri olmayan, bütün kemal sıfatları kendinde toplayan tek ilah.'),
    (2, 'الرحمن', 'Er-Rahmân', 'Dünyada bütün mahlukata merhamet eden, şefkat gösteren.'),
    (3, 'الرحيم', 'Er-Rahîm', 'Ahirette yalnızca müminlere sonsuz merhamet eden.'),
    (4, 'الملك', 'El-Melik', 'Bütün kâinatın mutlak sahibi ve hükümdarı.'),
    (5, 'القدوس', 'El-Kuddûs', 'Her türlü eksiklik ve kusurdan münezzeh olan.'),
    (6, 'السلام', 'Es-Selâm', 'Kullarına esenlik, güven ve huzur veren.'),
    (7, 'المؤمن', 'El-Mü\'min', 'Gönüllerde iman nuru uyandıran, güven veren.'),
    (8, 'المهيمن', 'El-Müheymin', 'Her şeyi görüp gözeten, koruyan.'),
    (9, 'العزيز', 'El-Azîz', 'Mutlak güç ve izzet sahibi, mağlup edilemeyen.'),
    (10, 'الجبار', 'El-Cebbâr', 'Kırılanları onaran, dilediğini mutlaka gerçekleştiren.'),
    (11, 'المتكبر', 'El-Mütekebbir', 'Büyüklük ve azamet yalnızca kendisine yakışan.'),
    (12, 'الخالق', 'El-Hâlık', 'Her şeyi yoktan var eden, yaratan.'),
    (13, 'البارئ', 'El-Bâri', 'Her şeyi kusursuz ve birbiriyle uyumlu yaratan.'),
    (14, 'المصور', 'El-Musavvir', 'Varlıklara en güzel şekil ve sureti veren.'),
    (15, 'الغفار', 'El-Gaffâr', 'Günahları tekrar tekrar ve çokça bağışlayan.'),
    (16, 'القهار', 'El-Kahhâr', 'Her şeye galip gelen, mutlak kudret sahibi.'),
    (17, 'الوهاب', 'El-Vehhâb', 'Karşılıksız olarak bol bol nimet ve lütuf bağışlayan.'),
    (18, 'الرزاق', 'Er-Rezzâk', 'Bütün canlıların rızkını veren.'),
    (19, 'الفتاح', 'El-Fettâh', 'Her türlü hayır ve rahmet kapılarını açan.'),
    (20, 'العليم', 'El-Alîm', 'Gizli açık her şeyi eksiksiz bilen.'),
    (21, 'القابض', 'El-Kâbıd', 'Dilediğine rızkı ve imkânı hikmetle daraltan.'),
    (22, 'الباسط', 'El-Bâsıt', 'Dilediğine rızkı ve gönül ferahlığını genişleten.'),
    (23, 'الخافض', 'El-Hâfıd', 'Zalim ve kibirli olanları alçaltan.'),
    (24, 'الرافع', 'Er-Râfi', 'İman ve salih amel sahiplerini yücelten.'),
    (25, 'المعز', 'El-Muiz', 'Dilediğine izzet ve şeref veren.'),
    (26, 'المذل', 'El-Müzil', 'Hak edeni zelil kılan.'),
    (27, 'السميع', 'Es-Semî', 'Her sesi ve her duayı işiten.'),
    (28, 'البصير', 'El-Basîr', 'Her şeyi eksiksiz gören.'),
    (29, 'الحكم', 'El-Hakem', 'Mutlak hüküm ve adalet sahibi.'),
    (30, 'العدل', 'El-Adl', 'Sonsuz adalet sahibi, asla zulmetmeyen.'),
    (31, 'اللطيف', 'El-Latîf', 'Kullarına ince lütuf ve şefkatle muamele eden.'),
    (32, 'الخبير', 'El-Habîr', 'Her şeyin iç yüzünden haberdar olan.'),
    (33, 'الحليم', 'El-Halîm', 'Cezalandırmada acele etmeyen, yumuşak ve sabırlı.'),
    (34, 'العظيم', 'El-Azîm', 'Zatında ve sıfatlarında sonsuz yüce olan.'),
    (35, 'الغفور', 'El-Gafûr', 'Affı ve mağfireti çok geniş olan.'),
    (36, 'الشكور', 'Eş-Şekûr', 'Az bir iyiliğe bile bol mükâfat veren.'),
    (37, 'العلي', 'El-Aliyy', 'Yücelikte sınır tanımayan.'),
    (38, 'الكبير', 'El-Kebîr', 'Büyüklüğü akılların kavrayışını aşan.'),
    (39, 'الحفيظ', 'El-Hafîz', 'Her şeyi koruyup gözeten.'),
    (40, 'المقيت', 'El-Mukît', 'Her canlının gıdasını ve gücünü veren.'),
    (41, 'الحسيب', 'El-Hasîb', 'Kullarına yeten ve her şeyin hesabını bilen.'),
    (42, 'الجليل', 'El-Celîl', 'Azamet ve celâl sahibi.'),
    (43, 'الكريم', 'El-Kerîm', 'Cömertliği ve ikramı sonsuz olan.'),
    (44, 'الرقيب', 'Er-Rakîb', 'Bütün varlıkları her an gözeten.'),
    (45, 'المجيب', 'El-Mucîb', 'Kendisine yönelenlerin dualarına icabet eden.'),
    (46, 'الواسع', 'El-Vâsi', 'İlmi, rahmeti ve kudreti her şeyi kuşatan.'),
    (47, 'الحكيم', 'El-Hakîm', 'Her işinde sonsuz hikmet bulunan.'),
    (48, 'الودود', 'El-Vedûd', 'Kullarını çok seven ve sevilmeye en layık olan.'),
    (49, 'المجيد', 'El-Mecîd', 'Şanı çok yüce ve ikramı bol olan.'),
    (50, 'الباعث', 'El-Bâis', 'Ölüleri dirilten, peygamberler gönderen.'),
    (51, 'الشهيد', 'Eş-Şehîd', 'Her şeye şahit ve her yerde hazır olan.'),
    (52, 'الحق', 'El-Hakk', 'Varlığı hiç değişmeden daima gerçek olan.'),
    (53, 'الوكيل', 'El-Vekîl', 'Kendisine güvenenlerin işini en güzel şekilde yürüten.'),
    (54, 'القوي', 'El-Kaviyy', 'Gücü sonsuz ve eksiksiz olan.'),
    (55, 'المتين', 'El-Metîn', 'Kudreti sarsılmaz ve çok sağlam olan.'),
    (56, 'الولي', 'El-Veliyy', 'Müminlerin dostu ve yardımcısı.'),
    (57, 'الحميد', 'El-Hamîd', 'Her türlü hamd ve övgüye layık olan.'),
    (58, 'المحصي', 'El-Muhsî', 'Her şeyin sayısını ve ölçüsünü bilen.'),
    (59, 'المبدئ', 'El-Mübdi', 'Varlıkları ilk kez örneksiz yaratan.'),
    (60, 'المعيد', 'El-Muîd', 'Varlıkları ölümden sonra yeniden dirilten.'),
    (61, 'المحيي', 'El-Muhyî', 'Hayat veren, dirilten.'),
    (62, 'المميت', 'El-Mümît', 'Eceli gelene ölümü tattıran.'),
    (63, 'الحي', 'El-Hayy', 'Ezelî ve ebedî diri olan.'),
    (64, 'القيوم', 'El-Kayyûm', 'Kendi kendine var olan, her şeyi ayakta tutan.'),
    (65, 'الواجد', 'El-Vâcid', 'İstediğini her an bulan, hiçbir şeye muhtaç olmayan.'),
    (66, 'الماجد', 'El-Mâcid', 'Kadrü şanı büyük ve keremi bol olan.'),
    (67, 'الواحد', 'El-Vâhid', 'Zatında ve sıfatlarında tek olan.'),
    (68, 'الصمد', 'Es-Samed', 'Her şey kendisine muhtaç olup kendisi hiçbir şeye muhtaç olmayan.'),
    (69, 'القادر', 'El-Kâdir', 'Dilediği her şeyi yapmaya gücü yeten.'),
    (70, 'المقتدر', 'El-Muktedir', 'Kudretini her şey üzerinde en mükemmel şekilde gösteren.'),
    (71, 'المقدم', 'El-Mukaddim', 'Hikmetiyle dilediğini öne geçiren.'),
    (72, 'المؤخر', 'El-Muahhir', 'Hikmetiyle dilediğini erteleyen.'),
    (73, 'الأول', 'El-Evvel', 'Başlangıcı olmayan, her şeyden önce var olan.'),
    (74, 'الآخر', 'El-Âhir', 'Sonu olmayan, her şeyden sonra baki kalacak olan.'),
    (75, 'الظاهر', 'Ez-Zâhir', 'Varlığı sayısız delillerle apaçık olan.'),
    (76, 'الباطن', 'El-Bâtın', 'Zatı akıl ve gözlerle kavranamayan.'),
    (77, 'الوالي', 'El-Vâlî', 'Bütün kâinatı tek başına yöneten.'),
    (78, 'المتعالي', 'El-Müteâlî', 'Aklın tasavvur ettiği her şeyden yüce olan.'),
    (79, 'البر', 'El-Berr', 'İyiliği ve ihsanı sonsuz olan.'),
    (80, 'التواب', 'Et-Tevvâb', 'Tövbeleri kabul edip günahları bağışlayan.'),
    (81, 'المنتقم', 'El-Müntakim', 'Zalimlere hak ettikleri karşılığı veren.'),
    (82, 'العفو', 'El-Afüvv', 'Günahları tamamen silip affeden.'),
    (83, 'الرؤوف', 'Er-Raûf', 'Çok şefkatli ve pek merhametli olan.'),
    (84, 'مالك الملك', 'Mâlikü\'l-Mülk', 'Mülkün ebedî ve tek sahibi.'),
    (85, 'ذو الجلال والإكرام', 'Zü\'l-Celâli ve\'l-İkrâm', 'Hem büyüklük hem de sonsuz ikram sahibi.'),
    (86, 'المقسط', 'El-Muksit', 'Bütün işlerini denk ve adaletle yapan.'),
    (87, 'الجامع', 'El-Câmi', 'İstediğini istediği zaman bir araya toplayan.'),
    (88, 'الغني', 'El-Ganiyy', 'Mutlak zengin, hiçbir şeye ihtiyacı olmayan.'),
    (89, 'المغني', 'El-Mugnî', 'Dilediğini zengin kılan, ihtiyaçları gideren.'),
    (90, 'المانع', 'El-Mâni', 'Hikmetiyle zararlı şeylere engel olan.'),
    (91, 'الضار', 'Ed-Dârr', 'Hikmeti gereği imtihan ve zarar yaratabilen.'),
    (92, 'النافع', 'En-Nâfi', 'Fayda ve hayır veren.'),
    (93, 'النور', 'En-Nûr', 'Âlemleri ve gönülleri nurlandıran.'),
    (94, 'الهادي', 'El-Hâdî', 'Doğru yolu gösteren, hidayete erdiren.'),
    (95, 'البديع', 'El-Bedî', 'Eşsiz ve örneksiz güzellikler yaratan.'),
    (96, 'الباقي', 'El-Bâkî', 'Varlığı ebedî ve sonsuz olan.'),
    (97, 'الوارث', 'El-Vâris', 'Her şeyin gerçek ve kalıcı sahibi.'),
    (98, 'الرشيد', 'Er-Reşîd', 'Her işi dosdoğru ve en güzel sonuca ulaştıran.'),
    (99, 'الصبور', 'Es-Sabûr', 'Sonsuz sabır sahibi, kullarına mühlet veren.'),
  ];

  static final _diniGunler = [
    ('Miraç Kandili', DateTime(2027, 1, 4), '26 Receb 1448'),
    ('Berat Kandili', DateTime(2027, 1, 22), '14 Şaban 1448'),
    ('Ramazan Başlangıcı', DateTime(2027, 2, 8), '1 Ramazan 1448'),
    ('Kadir Gecesi', DateTime(2027, 3, 5), '26 Ramazan 1448'),
    ('Ramazan Bayramı (1. Gün)', DateTime(2027, 3, 9), '1 Şevval 1448'),
    ('Kurban Bayramı (1. Gün)', DateTime(2027, 5, 16), '10 Zilhicce 1448'),
    ('Hicri Yılbaşı', DateTime(2027, 6, 6), '1 Muharrem 1449'),
    ('Aşure Günü', DateTime(2027, 6, 15), '10 Muharrem 1449'),
    ('Mevlid Kandili', DateTime(2027, 8, 13), '11 Rebiülevvel 1449'),
    ('Üç Ayların Başlangıcı', DateTime(2027, 11, 29), '1 Receb 1449'),
    ('Regaib Kandili', DateTime(2027, 12, 2), '4 Receb 1449'),
    ('Miraç Kandili', DateTime(2027, 12, 24), '26 Receb 1449'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bugun = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final yaklasanlar = _diniGunler.where((g) => !g.$2.isBefore(bugun)).toList();
    final siradaki = yaklasanlar.isNotEmpty ? yaklasanlar.first : _diniGunler.last;
    final kalanGun = siradaki.$2.difference(bugun).inDays;

    final filtreliEsma = _esmalar
        .where(
          (e) =>
              e.$3.toLowerCase().contains(_arama.toLowerCase()) ||
              e.$4.toLowerCase().contains(_arama.toLowerCase()) ||
              e.$1.toString() == _arama.trim(),
        )
        .toList();

    return DefaultTabController(
      length: 2,
      initialIndex: widget.baslangicSekme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Esmaül Hüsna & Dini Günler'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Esmaül Hüsna (99)'),
              Tab(text: 'Dini Günler 2027'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'İsim veya anlam ara...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _arama = v),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtreliEsma.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final (no, ar, tr, anlam) = filtreliEsma[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: '$tr ($ar): $anlam'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$tr kopyalandı.')),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: cs.primaryContainer,
                                child: Text(
                                  '$no',
                                  style: TextStyle(
                                    color: cs.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      anlam,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                ar,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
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
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Sıradaki Mübarek Gün',
                        style: TextStyle(color: Color(0xFFE8D5A3)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        siradaki.$1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        kalanGun == 0 ? 'Bugün' : '$kalanGun gün kaldı',
                        style: const TextStyle(
                          color: Color(0xFFFFD54F),
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormat('dd.MM.yyyy').format(siradaki.$2)}  •  ${siradaki.$3}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ..._diniGunler.map((g) {
                  final fark = g.$2.difference(bugun).inDays;
                  final gecti = fark < 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: g == siradaki
                          ? cs.primaryContainer
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: g == siradaki
                          ? Border.all(color: cs.primary, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.nights_stay_outlined,
                          color: gecti ? cs.outline : cs.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.$1,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: gecti ? cs.outline : null,
                                ),
                              ),
                              Text(
                                '${DateFormat('dd.MM.yyyy').format(g.$2)} • ${g.$3}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          gecti
                              ? 'Geçti'
                              : (fark == 0 ? 'Bugün' : '$fark gün'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: gecti ? cs.outline : cs.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
