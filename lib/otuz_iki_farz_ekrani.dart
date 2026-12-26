import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FarzGrubu {
  final String baslik;
  final String altBaslik;
  final IconData ikon;
  final List<String> maddeler;

  const _FarzGrubu({
    required this.baslik,
    required this.altBaslik,
    required this.ikon,
    required this.maddeler,
  });
}

class OtuzIkiFarzEkrani extends StatefulWidget {
  const OtuzIkiFarzEkrani({super.key});

  @override
  State<OtuzIkiFarzEkrani> createState() => _OtuzIkiFarzEkraniState();
}

class _OtuzIkiFarzEkraniState extends State<OtuzIkiFarzEkrani> {
  final Set<String> _ezberlenenler = {};

  static const _gruplar = [
    _FarzGrubu(
      baslik: 'İmanın Şartları (6)',
      altBaslik: 'Âmentü esasları',
      ikon: Icons.favorite_outline_rounded,
      maddeler: [
        'Allah\'ın varlığına ve birliğine inanmak',
        'Allah\'ın meleklerine inanmak',
        'Allah\'ın indirdiği kitaplara inanmak',
        'Allah\'ın peygamberlerine inanmak',
        'Ahiret gününe (öldükten sonra dirilmeye) inanmak',
        'Kadere, hayır ve şerrin Allah\'tan olduğuna inanmak',
      ],
    ),
    _FarzGrubu(
      baslik: 'İslam\'ın Şartları (5)',
      altBaslik: 'İslam\'ın beş temel esası',
      ikon: Icons.mosque_rounded,
      maddeler: [
        'Kelime-i Şehadet getirmek',
        'Günde beş vakit namaz kılmak',
        'Zekât vermek (nisap miktarı mala sahip olanlar için)',
        'Ramazan ayında oruç tutmak',
        'Gücü yetenler için ömründe bir defa hacca gitmek',
      ],
    ),
    _FarzGrubu(
      baslik: 'Namazın Dışındaki Farzları — Şartları (6)',
      altBaslik: 'Namaza başlamadan önce yerine getirilenler',
      ikon: Icons.clean_hands_outlined,
      maddeler: [
        'Hadesten Taharet (Abdestsizse abdest, cünüpse gusül almak)',
        'Necasetten Taharet (Beden, elbise ve namaz kılınacak yerin temiz olması)',
        'Setr-i Avret (Örtülmesi gereken yerleri örtmek)',
        'İstikbal-i Kıble (Kâbe yönüne dönmek)',
        'Vakit (Kılınacak namazın vaktinin girmiş olması)',
        'Niyet (Hangi namazı kılacağını kalben bilip niyet etmek)',
      ],
    ),
    _FarzGrubu(
      baslik: 'Namazın İçindeki Farzları — Rükünleri (6)',
      altBaslik: 'Namaz esnasında yerine getirilenler',
      ikon: Icons.menu_book_rounded,
      maddeler: [
        'İftitah Tekbiri (Namaza "Allâhü Ekber" diyerek başlamak)',
        'Kıyam (Namazda ayakta durmak)',
        'Kıraat (Ayakta bir miktar Kur\'an okumak)',
        'Rükû (Eller dizlere ulaşacak şekilde eğilmek)',
        'Sücûd / Secde (Her rekatta iki defa alnı ve burnu yere koymak)',
        'Kâde-i Âhire (Son oturuşta Ettehiyyâtü okuyacak kadar oturmak)',
      ],
    ),
    _FarzGrubu(
      baslik: 'Abdestin Farzları (4)',
      altBaslik: 'Mâide Suresi, 6. Ayet',
      ikon: Icons.water_drop_outlined,
      maddeler: [
        'Yüzü bir defa yıkamak',
        'Elleri ve kolları dirseklerle beraber bir defa yıkamak',
        'Başın en az dörtte birini meshetmek',
        'Ayakları topuklarla beraber bir defa yıkamak',
      ],
    ),
    _FarzGrubu(
      baslik: 'Guslün Farzları (3)',
      altBaslik: 'Boy abdesti',
      ikon: Icons.shower_outlined,
      maddeler: [
        'Ağza su verip iyice çalkalamak (Mazmaza)',
        'Burna genze kadar su çekip temizlemek (İstinşak)',
        'İğne ucu kadar kuru yer kalmayacak şekilde bütün bedeni yıkamak',
      ],
    ),
    _FarzGrubu(
      baslik: 'Teyemmümün Farzları (2)',
      altBaslik: 'Su bulunamadığında veya kullanılamadığında',
      ikon: Icons.landscape_outlined,
      maddeler: [
        'Teyemmüm etmeye niyet etmek',
        'Elleri temiz toprağa iki kez vurup ilkinde yüzü, ikincisinde kolları dirseklerle beraber meshetmek',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList('otuziki_farz_ezber') ?? [];
    if (mounted) {
      setState(() => _ezberlenenler.addAll(liste));
    }
  }

  Future<void> _degistir(String anahtar) async {
    setState(() {
      if (_ezberlenenler.contains(anahtar)) {
        _ezberlenenler.remove(anahtar);
      } else {
        _ezberlenenler.add(anahtar);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('otuziki_farz_ezber', _ezberlenenler.toList());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final toplam = _gruplar.fold<int>(0, (s, g) => s + g.maddeler.length);
    final tamamlanan = _ezberlenenler.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('32 Farz Rehberi'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0D5C4A), Color(0xFF062E25)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFF0C75E).withValues(alpha: 0.65),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFFF6D97A),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Her Müslümanın Bilmesi Gereken 32 Farz',
                        style: TextStyle(
                          color: Color(0xFFF6D97A),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$tamamlanan / $toplam',
                        style: const TextStyle(
                          color: Color(0xFFFFE082),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Öğrendiğiniz veya ezberlediğiniz maddelerin üzerine dokunarak işaretleyebilirsiniz (6+5+12+4+3+2 = 32 Farz).',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: toplam > 0 ? tamamlanan / toplam : 0,
                    minHeight: 7,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFF0C75E)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(_gruplar.length, (gi) {
            final g = _gruplar[gi];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            const Color(0xFF0B5D4B).withValues(alpha: 0.16),
                        child: Icon(
                          g.ikon,
                          size: 20,
                          color: koyu
                              ? const Color(0xFF7CE8C4)
                              : const Color(0xFF0B5D4B),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              g.baslik,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              g.altBaslik,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(g.maddeler.length, (mi) {
                    final key = '${gi}_$mi';
                    final ok = _ezberlenenler.contains(key);
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _degistir(key),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              ok
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: ok
                                  ? const Color(0xFF10B981)
                                  : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${mi + 1}. ${g.maddeler[mi]}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      height: 1.42,
                                      fontWeight: ok ? FontWeight.w600 : FontWeight.normal,
                                      color: ok ? const Color(0xFF047857) : null,
                                    ),
                              ),
                            ),
                            if (ok)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Öğrenildi ✓',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
