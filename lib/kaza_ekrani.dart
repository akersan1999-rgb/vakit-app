import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KazaEkrani extends StatefulWidget {
  const KazaEkrani({super.key});

  @override
  State<KazaEkrani> createState() => _KazaEkraniState();
}

class _KazaEkraniState extends State<KazaEkrani> {
  static const _vakitler = [
    ('sabah', 'Sabah'),
    ('ogle', 'Öğle'),
    ('ikindi', 'İkindi'),
    ('aksam', 'Akşam'),
    ('yatsi', 'Yatsı'),
    ('vitir', 'Vitir'),
  ];

  final Map<String, int> _borclar = {
    'sabah': 0,
    'ogle': 0,
    'ikindi': 0,
    'aksam': 0,
    'yatsi': 0,
    'vitir': 0,
  };

  int _bugunKilinan = 0;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  String get _bugunAnahtari => DateFormat('yyyy-MM-dd').format(DateTime.now());

  int get _toplamKalan =>
      _borclar.values.fold(0, (toplam, deger) => toplam + deger);

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitliTarih = prefs.getString('kaza_son_tarih') ?? '';
    final bugun = _bugunAnahtari;

    setState(() {
      for (final (anahtar, _) in _vakitler) {
        _borclar[anahtar] = prefs.getInt('kaza_$anahtar') ?? 0;
      }
      _bugunKilinan =
          kayitliTarih == bugun ? (prefs.getInt('kaza_bugun') ?? 0) : 0;
    });
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    for (final (anahtar, _) in _vakitler) {
      await prefs.setInt('kaza_$anahtar', _borclar[anahtar] ?? 0);
    }
    await prefs.setString('kaza_son_tarih', _bugunAnahtari);
    await prefs.setInt('kaza_bugun', _bugunKilinan);
  }

  Future<void> _kazaKil(String anahtar) async {
    final mevcut = _borclar[anahtar] ?? 0;
    if (mevcut <= 0) return;
    setState(() {
      _borclar[anahtar] = mevcut - 1;
      _bugunKilinan += 1;
    });
    await _kaydet();
  }

  Future<void> _borcEkle(String anahtar, int miktar) async {
    final yeni = (_borclar[anahtar] ?? 0) + miktar;
    setState(() {
      _borclar[anahtar] = yeni < 0 ? 0 : yeni;
    });
    await _kaydet();
  }

  Future<void> _birGunlukKazaKil() async {
    int dusulen = 0;
    setState(() {
      for (final (anahtar, _) in _vakitler) {
        final mevcut = _borclar[anahtar] ?? 0;
        if (mevcut > 0) {
          _borclar[anahtar] = mevcut - 1;
          dusulen++;
        }
      }
      _bugunKilinan += dusulen;
    });
    await _kaydet();
    if (mounted && dusulen > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('1 günlük ($dusulen vakit) kaza düşüldü.')),
      );
    }
  }

  void _topluBorcGirDialog() {
    final gunController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Toplu Kaza Borcu Ekle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kaç günlük kaza borcu eklemek istersin? (Örn. 1 yıl için 365 yaz; 6 vakte birden eklenir.)',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: gunController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Gün sayısı',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () async {
                final gun = int.tryParse(gunController.text.trim()) ?? 0;
                if (gun > 0) {
                  setState(() {
                    for (final (anahtar, _) in _vakitler) {
                      _borclar[anahtar] = (_borclar[anahtar] ?? 0) + gun;
                    }
                  });
                  await _kaydet();
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Ekle'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kaza Namazı Takibi'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _topluBorcGirDialog,
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Toplu borç ekle',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        'Kalan Toplam',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: cs.onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_toplamKalan',
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cs.onPrimaryContainer,
                                ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        'Bugün Kılınan',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: cs.onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_bugunKilinan',
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cs.onPrimaryContainer,
                                ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _topluBorcGirDialog,
                    icon: const Icon(Icons.edit_calendar),
                    label: const Text('Borç Gir (Gün)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _toplamKalan > 0 ? _birGunlukKazaKil : null,
                    icon: const Icon(Icons.done_all),
                    label: const Text('1 Gün Kıldım'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: _vakitler.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final (anahtar, ad) = _vakitler[index];
                  final kalan = _borclar[anahtar] ?? 0;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ad,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Kalan: $kalan',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _borcEkle(anahtar, 1),
                          icon: const Icon(Icons.add),
                          tooltip: '1 borç ekle',
                        ),
                        FilledButton.tonal(
                          onPressed: kalan > 0 ? () => _kazaKil(anahtar) : null,
                          child: const Text('Kıldım (-1)'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
