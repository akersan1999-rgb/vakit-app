import 'package:flutter/material.dart';

class _RekatBilgi {
  final String ad;
  final int toplam;
  final List<(String, int, Color)> parcalar;
  final String not;

  const _RekatBilgi({
    required this.ad,
    required this.toplam,
    required this.parcalar,
    required this.not,
  });
}

class _NafileBilgi {
  final String ad;
  final String vakit;
  final String rekat;
  final String aciklama;

  const _NafileBilgi({
    required this.ad,
    required this.vakit,
    required this.rekat,
    required this.aciklama,
  });
}

class NamazRehberiEkrani extends StatelessWidget {
  const NamazRehberiEkrani({super.key});

  static const _farzRenk = Color(0xFF0B5D4B);
  static const _sunnetRenk = Color(0xFFC59B27);
  static const _vacipRenk = Color(0xFF3A5A98);

  static const _rekatlar = [
    _RekatBilgi(
      ad: 'Sabah Namazı',
      toplam: 4,
      parcalar: [
        ('2 Sünnet', 2, _sunnetRenk),
        ('2 Farz', 2, _farzRenk),
      ],
      not: 'İmsak vaktinin girmesiyle başlar, güneş doğmadan önce kılınır.',
    ),
    _RekatBilgi(
      ad: 'Öğle Namazı',
      toplam: 10,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
        ('2 Son Sünnet', 2, _sunnetRenk),
      ],
      not: 'İlk sünnet ve farz 4\'er rekat, son sünnet 2 rekattır.',
    ),
    _RekatBilgi(
      ad: 'İkindi Namazı',
      toplam: 8,
      parcalar: [
        ('4 Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
      ],
      not: 'İkindi sünneti gayr-i müekked sünnettir; ilk oturuşta Salli-Bârik okunur.',
    ),
    _RekatBilgi(
      ad: 'Akşam Namazı',
      toplam: 5,
      parcalar: [
        ('3 Farz', 3, _farzRenk),
        ('2 Sünnet', 2, _sunnetRenk),
      ],
      not: 'Önce 3 rekat farz, ardından 2 rekat sünnet kılınır.',
    ),
    _RekatBilgi(
      ad: 'Yatsı ve Vitir Namazı',
      toplam: 13,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('4 Farz', 4, _farzRenk),
        ('2 Son Sünnet', 2, _sunnetRenk),
        ('3 Vitir (Vacip)', 3, _vacipRenk),
      ],
      not: 'Vitir namazının 3. rekatında tekbir alınıp Kunut duaları okunur.',
    ),
    _RekatBilgi(
      ad: 'Cuma Namazı',
      toplam: 10,
      parcalar: [
        ('4 İlk Sünnet', 4, _sunnetRenk),
        ('2 Farz', 2, _farzRenk),
        ('4 Son Sünnet', 4, _sunnetRenk),
      ],
      not: 'Cuma günü öğle vaktinde cemaatle kılınır; hutbe dinlemek vaciptir.',
    ),
    _RekatBilgi(
      ad: 'Teravih Namazı',
      toplam: 20,
      parcalar: [
        ('20 Sünnet', 20, _sunnetRenk),
      ],
      not: 'Ramazan gecelerinde yatsı namazından sonra 2\'şer veya 4\'er rekat halinde kılınır.',
    ),
    _RekatBilgi(
      ad: 'Bayram Namazı',
      toplam: 2,
      parcalar: [
        ('2 Vacip', 2, _vacipRenk),
      ],
      not: 'Ramazan ve Kurban Bayramı sabahlarında güneş doğduktan ~45 dk sonra cemaatle kılınır.',
    ),
  ];

  static const _nafileler = [
    _NafileBilgi(
      ad: 'Teheccüd Namazı',
      vakit: 'Gece uyandıktan sonra, imsak vaktine kadar',
      rekat: '2 ile 8 rekat arası (2\'şer rekat)',
      aciklama: 'Gece namazı olarak bilinir; duaların kabulüne vesile olan en faziletli nafile namazlardandır.',
    ),
    _NafileBilgi(
      ad: 'Kuşluk (Duhâ) Namazı',
      vakit: 'Güneş doğduktan ~45 dk sonra, öğleden ~45 dk öncesine kadar',
      rekat: '2, 4, 8 veya 12 rekat',
      aciklama: 'Günün bereketi ve şükür niyetiyle kılınan sünnet bir nafile namazdır.',
    ),
    _NafileBilgi(
      ad: 'Evvâbîn Namazı',
      vakit: 'Akşam namazının sünnetinden sonra',
      rekat: '2 ile 6 rekat arası',
      aciklama: 'Allah\'a çokça yönelenlerin namazı olarak anılır; 2\'şer rekat şeklinde kılınması kolaydır.',
    ),
    _NafileBilgi(
      ad: 'İşrâk Namazı',
      vakit: 'Güneş doğduktan yaklaşık 45 dakika sonra',
      rekat: '2 rekat',
      aciklama: 'Sabah namazından sonra zikir ve tefekkürle bekleyip kerahet vakti çıkınca kılınır.',
    ),
    _NafileBilgi(
      ad: 'Tesbih Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '4 rekat',
      aciklama: 'Her rekatta 75, toplamda 300 defa "Sübhânallâhi velhamdülillâhi velâ ilâhe illallâhü vallâhü ekber" tesbihi okunarak kılınır.',
    ),
    _NafileBilgi(
      ad: 'Hâcet Namazı',
      vakit: 'Kerahet vakitleri dışında, özellikle yatsı sonrası',
      rekat: '2 veya 4 rekat',
      aciklama: 'Meşru bir dilek veya ihtiyacın hayırla sonuçlanması için kılınır, ardından hamd, salavat ve dua edilir.',
    ),
    _NafileBilgi(
      ad: 'İstihâre Namazı',
      vakit: 'Önemli bir karar öncesinde (tercihen gece)',
      rekat: '2 rekat',
      aciklama: 'Hayırlı olanı Allah\'tan istemek için kılınır; 1. rekatta Kâfirûn, 2. rekatta İhlâs okunup istihare duası edilir.',
    ),
    _NafileBilgi(
      ad: 'Tövbe Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '2 rekat',
      aciklama: 'Bir hata sonrası güzelce abdest alıp 2 rekat namaz kılmak ve samimiyetle istiğfar etmek sünnettir.',
    ),
    _NafileBilgi(
      ad: 'Şükür Namazı',
      vakit: 'Kerahet vakitleri dışında her zaman',
      rekat: '2 rekat',
      aciklama: 'Bir nimete kavuşulduğunda veya sıkıntıdan kurtulduğunda Allah\'a şükür amacıyla kılınır.',
    ),
    _NafileBilgi(
      ad: 'Tahiyyetü\'l-Mescid',
      vakit: 'Camiye girildiğinde oturmadan önce (kerahet vakti hariç)',
      rekat: '2 rekat',
      aciklama: 'Mescide hürmet ve selamlama niyetiyle kılınan nafile namazdır.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Namaz Rehberi'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.format_list_numbered), text: 'Rekat Sayıları'),
              Tab(icon: Icon(Icons.nights_stay_outlined), text: 'Nafile Namazlar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rekatlar.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = _rekatlar[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.ad,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Toplam ${r.toplam} Rekat',
                              style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: r.parcalar.map((p) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.$3.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: p.$3.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              p.$1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : p.$3,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        r.not,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(height: 1.4),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _nafileler.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = _nafileler[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.mosque_outlined, color: cs.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              n.ad,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.schedule, size: 15, color: cs.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Vakit: ${n.vakit}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.repeat, size: 15, color: cs.secondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Rekat: ${n.rekat}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        n.aciklama,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.45),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
