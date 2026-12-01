import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ZikirEkrani extends StatefulWidget {
  const ZikirEkrani({super.key});

  @override
  State<ZikirEkrani> createState() => _ZikirEkraniState();
}

class _ZikirEkraniState extends State<ZikirEkrani> {
  static const _hazirZikirler = [
    ('Sübhanallah', 33),
    ('Elhamdülillah', 33),
    ('Allahu Ekber', 33),
    ('Lâ ilâhe illallah', 100),
    ('Estağfirullah', 100),
  ];

  int _secili = 0;
  int _sayac = 0;
  int _toplam = 0;
  bool _basili = false;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _sayac = prefs.getInt('zikir_sayac') ?? 0;
      _toplam = prefs.getInt('zikir_toplam') ?? 0;
    });
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('zikir_sayac', _sayac);
    await prefs.setInt('zikir_toplam', _toplam);
  }

  Future<void> _artir() async {
    final hedef = _hazirZikirler[_secili].$2;
    setState(() {
      _sayac++;
      _toplam++;
      _basili = true;
    });
    if (_sayac % hedef == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    await _kaydet();
    await Future.delayed(const Duration(milliseconds: 90));
    if (mounted) setState(() => _basili = false);
  }

  Future<void> _sifirla() async {
    setState(() => _sayac = 0);
    await _kaydet();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (ad, hedef) = _hazirZikirler[_secili];
    final ilerleme = ((_sayac % hedef) / hedef).clamp(0.0, 1.0);
    final tur = _sayac ~/ hedef;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zikirmatik'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _sifirla,
            icon: const Icon(Icons.refresh),
            tooltip: 'Sayacı sıfırla',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_hazirZikirler.length, (i) {
                  final (zAd, zHedef) = _hazirZikirler[i];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$zAd ($zHedef)'),
                      selected: _secili == i,
                      onSelected: (_) {
                        setState(() {
                          _secili = i;
                          _sayac = 0;
                        });
                        _kaydet();
                      },
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),
            Text(
              ad,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Hedef: $hedef  •  Tamamlanan tur: $tur'),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _artir,
              child: AnimatedScale(
                scale: _basili ? 0.94 : 1.0,
                duration: const Duration(milliseconds: 90),
                child: SizedBox(
                  width: 230,
                  height: 230,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 230,
                        height: 230,
                        child: CircularProgressIndicator(
                          value: ilerleme == 0 && _sayac > 0 ? 1.0 : ilerleme,
                          strokeWidth: 12,
                          backgroundColor: cs.surfaceContainerHighest,
                        ),
                      ),
                      Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [cs.primary, cs.secondary],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: cs.primary.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$_sayac',
                              style: const TextStyle(
                                fontSize: 54,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              'DOKUN',
                              style: TextStyle(
                                color: Colors.white70,
                                letterSpacing: 2,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Toplam zikir: $_toplam',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
