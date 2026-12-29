import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  int _orucBorc = 0;
  int _orucTutulan = 0;
  List<String> _arsiv = [];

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

    if (!mounted) return;
    setState(() {
      for (final (anahtar, _) in _vakitler) {
        _borclar[anahtar] = prefs.getInt('kaza_$anahtar') ?? 0;
      }
      _bugunKilinan =
          kayitliTarih == bugun ? (prefs.getInt('kaza_bugun') ?? 0) : 0;
      _orucBorc = prefs.getInt('kaza_oruc_borc') ?? 0;
      _orucTutulan = prefs.getInt('kaza_oruc_tutulan') ?? 0;
      _arsiv = prefs.getStringList('kaza_arsiv') ?? [];
    });
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    for (final (anahtar, _) in _vakitler) {
      await prefs.setInt('kaza_$anahtar', _borclar[anahtar] ?? 0);
    }
    await prefs.setString('kaza_son_tarih', _bugunAnahtari);
    await prefs.setInt('kaza_bugun', _bugunKilinan);
    await prefs.setInt('kaza_oruc_borc', _orucBorc);
    await prefs.setInt('kaza_oruc_tutulan', _orucTutulan);
    await prefs.setStringList('kaza_arsiv', _arsiv.take(150).toList());
  }

  void _arsiveEkle(String kayit) {
    final zaman = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
    _arsiv.insert(0, '$zaman  •  $kayit');
  }

  Future<void> _borcAyarla(String anahtar, String ad, int fark) async {
    final mevcut = _borclar[anahtar] ?? 0;
    final yeni = (mevcut + fark).clamp(0, 100000);
    if (yeni == mevcut) return;
    HapticFeedback.selectionClick();
    setState(() {
      _borclar[anahtar] = yeni;
      if (fark > 0) {
        _arsiveEkle('+$fark $ad kaza namazı eklendi');
      } else {
        _arsiveEkle('$ad kazası düzeltildi ($fark)');
      }
    });
    await _kaydet();
  }

  Future<void> _kazaKil(String anahtar, String ad) async {
    final mevcut = _borclar[anahtar] ?? 0;
    if (mevcut <= 0) return;
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() {
      _borclar[anahtar] = mevcut - 1;
      _bugunKilinan += 1;
      _arsiveEkle('$ad kazası kılındı (-1)');
    });
    await _kaydet();
  }

  Future<void> _birGunlukKazaKil() async {
    int dusulen = 0;
    if (!mounted) return;
    setState(() {
      for (final (anahtar, _) in _vakitler) {
        final mevcut = _borclar[anahtar] ?? 0;
        if (mevcut > 0) {
          _borclar[anahtar] = mevcut - 1;
          dusulen++;
        }
      }
      if (dusulen > 0) {
        _bugunKilinan += dusulen;
        _arsiveEkle('1 günlük tam kaza kılındı ($dusulen vakit)');
      }
    });
    if (dusulen > 0) HapticFeedback.mediumImpact();
    await _kaydet();
  }

  void _tekVakitDuzenleDialog(String anahtar, String ad) {
    final ctrl = TextEditingController(text: '${_borclar[anahtar] ?? 0}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$ad Kazasınu Düzenle'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Yeni kalan kaza sayısı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              final deger = int.tryParse(ctrl.text.trim()) ?? 0;
              setState(() => _borclar[anahtar] = deger < 0 ? 0 : deger);
              await _kaydet();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _sifirlaDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kazaları Sıfırla'),
        content: const Text(
          'Tüm kaza namazı kayıtları ve bugünkü sayaç sıfırlansın mı? (Arşiv kayıtlarınız korunur.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () async {
              setState(() {
                for (final (anahtar, _) in _vakitler) {
                  _borclar[anahtar] = 0;
                }
                _bugunKilinan = 0;
                _arsiveEkle('Kaza namazı kayıtları sıfırlandı');
              });
              await _kaydet();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
  }

  void _topluBorcGirDialog() {
    final gunController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Toplu Kaza Namazı Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Kaç günlük kaza eklensin? (Örn. 1 yıl = 365)'),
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
                  _arsiveEkle('+$gun günlük toplu kaza eklendi');
                });
                await _kaydet();
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  void _orucBorcDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kaza Orucu Ekle'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Eklenecek gün sayısı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              final gun = int.tryParse(ctrl.text.trim()) ?? 0;
              if (gun > 0) {
                setState(() {
                  _orucBorc += gun;
                  _arsiveEkle('+$gun gün kaza orucu eklendi');
                });
                await _kaydet();
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tahminiGun = (_toplamKalan / 6).ceil();
    final bitisTarihi = DateTime.now().add(Duration(days: tahminiGun));
    final bitisMetni = tahminiGun == 0
        ? 'Kaza namazınız bulunmuyor.'
        : 'Günde 1 gün kaza ile tahmini bitiş: ${DateFormat('dd.MM.yyyy').format(bitisTarihi)} ($tahminiGun gün)';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available_rounded, size: 19, color: Color(0xFFE5C158)),
              SizedBox(width: 8),
              Text('Kaza Takibi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ],
          ),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: _sifirlaDialog,
              icon: const Icon(Icons.restart_alt),
              tooltip: 'Kazaları sıfırla',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Namaz'),
              Tab(text: 'Oruç'),
              Tab(text: 'Arşiv'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.asset(
                              'assets/seher_banner.jpg',
                              fit: BoxFit.cover,
                            ),
                          ),
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xD605241D), Color(0xE8041712)],
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text('Kalan Vakit',
                                    style: TextStyle(color: Colors.white70)),
                                Text(
                                  '$_toplamKalan',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('Bugün Kılınan',
                                    style: TextStyle(color: Colors.white70)),
                                Text(
                                  '$_bugunKilinan',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFFD54F),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          bitisMetni,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: const Color(0xFFE5C158).withValues(alpha: 0.42),
                                    width: 1.15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _topluBorcGirDialog,
                          icon: const Icon(Icons.edit_calendar),
                          label: const Text('Kaza Gir'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              _toplamKalan > 0 ? _birGunlukKazaKil : null,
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
                        final koyuKart = Theme.of(context).brightness == Brightness.dark;
                        return Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: koyuKart
                                  ? const [Color(0xFF10241F), Color(0xFF0A1A16)]
                                  : const [Color(0xFFFFFFFF), Color(0xFFF6F1E6)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: kalan > 0
                                  ? const Color(0xFFE5C158).withValues(alpha: 0.55)
                                  : const Color(0xFFE5C158).withValues(alpha: 0.22),
                              width: kalan > 0 ? 1.3 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ad,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 17,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          kalan == 0
                                              ? 'Kaza yok'
                                              : '$kalan vakit kaza bekliyor',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 12.5,
                                                color: kalan > 0
                                                    ? cs.primary
                                                    : cs.onSurfaceVariant,
                                                fontWeight: kalan > 0
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF0B6E57),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: kalan > 0
                                        ? () => _kazaKil(anahtar, ad)
                                        : null,
                                    icon: const Icon(Icons.check_rounded,
                                        size: 18),
                                    label: const Text(
                                      'Kıldım',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.surface.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Kaza Ayarla:',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: 12.5,
                                            color: cs.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const Spacer(),
                                    IconButton.filledTonal(
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(38, 38),
                                        padding: EdgeInsets.zero,
                                      ),
                                      tooltip: 'Kazası 1 azalt (düzeltme)',
                                      onPressed: kalan > 0
                                          ? () => _borcAyarla(anahtar, ad, -1)
                                          : null,
                                      icon: const Icon(Icons.remove, size: 18),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: () =>
                                            _tekVakitDuzenleDialog(anahtar, ad),
                                        child: Container(
                                          constraints: const BoxConstraints(
                                              minWidth: 58),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cs.primaryContainer,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            child: Text(
                                              '$kalan',
                                              key: ValueKey(kalan),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.bold,
                                                color: cs.onPrimaryContainer,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(38, 38),
                                        padding: EdgeInsets.zero,
                                      ),
                                      tooltip: 'Kazası 1 artır',
                                      onPressed: () =>
                                          _borcAyarla(anahtar, ad, 1),
                                      icon: const Icon(Icons.add, size: 18),
                                    ),
                                  ],
                                ),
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
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Text('Kalan Kaza Orucu',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(
                          '$_orucBorc gün',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text('Toplam tutulan: $_orucTutulan gün'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _orucBorcDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Kaza Ekle'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _orucBorc > 0
                              ? () async {
                                  HapticFeedback.mediumImpact();
                                  setState(() {
                                    _orucBorc--;
                                    _orucTutulan++;
                                    _arsiveEkle('1 gün kaza orucu tutuldu');
                                  });
                                  await _kaydet();
                                }
                              : null,
                          icon: const Icon(Icons.check),
                          label: const Text('1 Gün Tuttum'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      setState(() {
                        _orucBorc = 0;
                        _arsiveEkle('Kaza orucu kayıtları sıfırlandı');
                      });
                      await _kaydet();
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Kaza Orucunu Sıfırla'),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                if (_arsiv.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        setState(() => _arsiv.clear());
                        await _kaydet();
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Arşivi Temizle'),
                    ),
                  ),
                Expanded(
                  child: _arsiv.isEmpty
                      ? const Center(
                          child: Text(
                            'Henüz kaza geçmişi yok.\nKaza kıldıkça burada tarihli arşiv oluşur.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _arsiv.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.history, color: cs.primary, size: 20),
                                const SizedBox(width: 10),
                                Expanded(child: Text(_arsiv[i])),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
