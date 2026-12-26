import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'icerik_servisi.dart';
import 'paylasim_karti.dart';

class EsmaVeGunlerEkrani extends StatefulWidget {
  final int baslangicSekme;
  const EsmaVeGunlerEkrani({super.key, this.baslangicSekme = 0});

  @override
  State<EsmaVeGunlerEkrani> createState() => _EsmaVeGunlerEkraniState();
}

class _EsmaVeGunlerEkraniState extends State<EsmaVeGunlerEkrani> {
  String _arama = '';
  String _gunFiltresi = 'tumu'; // 'tumu', 'yaklasan', 'gecmis'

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


  void _esmaDetayGoster(
    BuildContext context,
    int no,
    String ar,
    String tr,
    String anlam,
  ) {
    int esmaSayac = 0;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cs = Theme.of(ctx).colorScheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Esmaül Hüsna #$no',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ar,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'MushafNaskh',
                      fontSize: 44,
                      color: cs.primary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr,
                    style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    anlam,
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    borderRadius: BorderRadius.circular(40),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setSheet(() => esmaSayac++);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0B5D4B), Color(0xFF073B30)],
                        ),
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(
                          color: const Color(0xFFF0C75E).withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.touch_app_rounded, color: Color(0xFFFFE082)),
                          const SizedBox(width: 10),
                          Text(
                            'Zikir Çek: $esmaSayac',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '$tr ($ar): $anlam'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$tr kopyalandı.')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Kopyala'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          paylasimKartiGoster(
                            context: context,
                            kategori: 'Esmaül Hüsna • #$no',
                            arapca: ar,
                            metin: '$tr — $anlam',
                            kaynak: "Esmâü'l-Hüsnâ",
                          );
                        },
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('Kart Paylaş'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bugun = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final gunler = IcerikServisi.diniGunler;
    final yaklasanlar = gunler.where((g) => !g.tarih.isBefore(bugun)).toList();
    final birYilOnce = bugun.subtract(const Duration(days: 365));
    final gecmisler = gunler
        .where((g) => g.tarih.isBefore(bugun) && !g.tarih.isBefore(birYilOnce))
        .toList();
    final sonGecen = gecmisler.isNotEmpty ? gecmisler.last : null;
    final gosterilenGunler = _gunFiltresi == 'yaklasan'
        ? yaklasanlar
        : (_gunFiltresi == 'gecmis' ? gecmisler.reversed.toList() : gunler);
    final siradaki = yaklasanlar.isNotEmpty ? yaklasanlar.first : gunler.last;
    final kalanGun = siradaki.tarih.difference(bugun).inDays;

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
              Tab(text: 'Dini Günler & Tebrik'),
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
                        onTap: () => _esmaDetayGoster(context, no, ar, tr, anlam),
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
                              const SizedBox(width: 6),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    ar,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Kart olarak paylaş',
                                    onPressed: () => paylasimKartiGoster(
                                      context: context,
                                      kategori: 'Esmaül Hüsna ($no/99)',
                                      arapca: ar,
                                      metin: '$tr — $anlam',
                                      kaynak: 'Esmaül Hüsna',
                                    ),
                                    icon: const Icon(Icons.share, size: 17),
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
                        siradaki.ad,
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
                        '${DateFormat('dd.MM.yyyy').format(siradaki.tarih)}  •  ${siradaki.hicri}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Özel Gün & Gece Tebrik Kartları',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: IcerikServisi.ozelPaylasimlar.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final p = IcerikServisi.ozelPaylasimlar[idx];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => paylasimKartiGoster(
                          context: context,
                          kategori: p.baslik,
                          arapca: p.arapca,
                          metin: p.mesaj,
                          kaynak: p.altNot,
                        ),
                        child: Container(
                          width: 210,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0E4F40), Color(0xFF072D24)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFC59B27).withValues(alpha: 0.6),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.altNot,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFF6D97A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.share,
                                    size: 16,
                                    color: Color(0xFFF6D97A),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                p.mesaj,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (sonGecen != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Son Geçen Dini Gün',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: cs.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                '${sonGecen.ad} • ${DateFormat('dd.MM.yyyy').format(sonGecen.tarih)}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${bugun.difference(sonGecen.tarih).inDays} gün önce',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Dini Günler Takvimi',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('Tümü (${gunler.length})'),
                      selected: _gunFiltresi == 'tumu',
                      onSelected: (_) => setState(() => _gunFiltresi = 'tumu'),
                    ),
                    ChoiceChip(
                      label: Text('Yaklaşan (${yaklasanlar.length})'),
                      selected: _gunFiltresi == 'yaklasan',
                      onSelected: (_) => setState(() => _gunFiltresi = 'yaklasan'),
                    ),
                    ChoiceChip(
                      label: Text('Geçmiş (${gecmisler.length})'),
                      selected: _gunFiltresi == 'gecmis',
                      onSelected: (_) => setState(() => _gunFiltresi = 'gecmis'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...gosterilenGunler.map((g) {
                  final fark = g.tarih.difference(bugun).inDays;
                  final gecti = fark < 0;
                  final kart = IcerikServisi.anahtarlaBul(g.paylasimAnahtar);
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
                                g.ad,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: gecti ? cs.outline : null,
                                ),
                              ),
                              Text(
                                '${DateFormat('dd.MM.yyyy').format(g.tarih)} • ${g.hicri}',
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
                        if (kart != null) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Tebrik kartı paylaş',
                            onPressed: () => paylasimKartiGoster(
                              context: context,
                              kategori: kart.baslik,
                              arapca: kart.arapca,
                              metin: kart.mesaj,
                              kaynak: kart.altNot,
                            ),
                            icon: const Icon(Icons.share, size: 18),
                          ),
                        ],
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
