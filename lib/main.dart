import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';
import 'kaza_ekrani.dart';
import 'kible_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VakitApp());
}

class VakitApp extends StatelessWidget {
  const VakitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vakit Rehberi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6B5B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const AnaIskelet(),
    );
  }
}


class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key});

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  int _seciliSekme = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _seciliSekme,
        children: const [
          VakitlerEkrani(),
          KazaEkrani(),
          KibleEkrani(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seciliSekme,
        onDestinationSelected: (i) => setState(() => _seciliSekme = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.access_time),
            label: 'Vakitler',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist),
            label: 'Kaza Takibi',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore),
            label: 'Kıble',
          ),
        ],
      ),
    );
  }
}

class VakitlerEkrani extends StatefulWidget {
  const VakitlerEkrani({super.key});

  @override
  State<VakitlerEkrani> createState() => _VakitlerEkraniState();
}

class _VakitlerEkraniState extends State<VakitlerEkrani> {
  double _lat = 41.0082;
  double _lng = 28.9784;
  String _konumDurumu = 'Varsayılan konum (İstanbul)';
  bool _yukleniyor = false;
  bool _bildirimAktif = true;
  int _onceDakika = 0;

  late PrayerTimes _bugunVakitleri;
  late DateTime _sonrakiVakitZamani;
  late String _sonrakiVakitAdi;
  Duration _kalanSure = Duration.zero;
  Timer? _sayac;

  @override
  void initState() {
    super.initState();
    _vakitleriHesapla();
    _ayarlariYukleVePlanla();
    _konumuGuncelle();
    _sayac = Timer.periodic(const Duration(seconds: 1), (_) {
      _geriSayimiGuncelle();
    });
  }

  @override
  void dispose() {
    _sayac?.cancel();
    super.dispose();
  }

  Future<void> _ayarlariYukleVePlanla() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 0;
    });
    await _bildirimleriGuncelle();
  }

  Future<void> _bildirimleriGuncelle({bool mesajGoster = false}) async {
    final sayi = await BildirimServisi.vakitleriPlanla(
      lat: _lat,
      lng: _lng,
      onceDakika: _onceDakika,
      aktif: _bildirimAktif,
    );
    if (mesajGoster && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _bildirimAktif
                ? 'Önümüzdeki 3 gün için $sayi vakit bildirimi planlandı.'
                : 'Vakit bildirimleri kapatıldı.',
          ),
        ),
      );
    }
  }

  void _vakitleriHesapla() {
    final coordinates = Coordinates(_lat, _lng);
    final params = CalculationMethod.turkey.getParameters();
    final today = PrayerTimes.today(coordinates, params);

    final next = today.nextPrayer();
    DateTime nextTime;
    String nextName;

    if (next == Prayer.none) {
      final yarin = DateTime.now().add(const Duration(days: 1));
      final yarinVakit = PrayerTimes(
        coordinates,
        DateComponents.from(yarin),
        params,
      );
      nextTime = yarinVakit.fajr;
      nextName = 'İmsak';
    } else {
      nextTime = today.timeForPrayer(next) ?? today.fajr;
      nextName = _vakitAdi(next);
    }

    setState(() {
      _bugunVakitleri = today;
      _sonrakiVakitZamani = nextTime;
      _sonrakiVakitAdi = nextName;
      _kalanSure = nextTime.difference(DateTime.now());
    });
  }

  void _geriSayimiGuncelle() {
    final fark = _sonrakiVakitZamani.difference(DateTime.now());
    if (fark.isNegative) {
      _vakitleriHesapla();
    } else {
      setState(() {
        _kalanSure = fark;
      });
    }
  }

  Future<void> _konumuGuncelle() async {
    setState(() => _yukleniyor = true);
    try {
      final servisAcik = await Geolocator.isLocationServiceEnabled();
      if (!servisAcik) {
        setState(() => _konumDurumu = 'Konum servisi kapalı (İstanbul)');
        return;
      }

      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }

      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        setState(() => _konumDurumu = 'Konum izni yok (İstanbul)');
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      _lat = pos.latitude;
      _lng = pos.longitude;
      _konumDurumu =
          'GPS: ${_lat.toStringAsFixed(3)}, ${_lng.toStringAsFixed(3)}';
      _vakitleriHesapla();
      await _bildirimleriGuncelle();
    } catch (_) {
      setState(() => _konumDurumu = 'Konum alınamadı (İstanbul)');
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _bildirimAyarlariniAc() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bildirim Ayarları',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vakit bildirimleri aktif'),
                    value: _bildirimAktif,
                    onChanged: (val) async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('bildirim_aktif', val);
                      setState(() => _bildirimAktif = val);
                      setModalState(() {});
                      await _bildirimleriGuncelle(mesajGoster: true);
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text('Ne zaman hatırlatsın?'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [0, 5, 10, 15, 30].map((dk) {
                      return ChoiceChip(
                        label: Text(dk == 0 ? 'Tam vaktinde' : '$dk dk önce'),
                        selected: _onceDakika == dk,
                        onSelected: (_) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt('bildirim_once_dk', dk);
                          setState(() => _onceDakika = dk);
                          setModalState(() {});
                          await _bildirimleriGuncelle(mesajGoster: true);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await BildirimServisi.testBildirimiPlanla();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('5 saniye içinde test bildirimi gelecek.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.notifications_active),
                      label: const Text('Test Bildirimi Gönder (5 sn)'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _vakitAdi(Prayer prayer) {
    switch (prayer) {
      case Prayer.fajr:
        return 'İmsak';
      case Prayer.sunrise:
        return 'Güneş';
      case Prayer.dhuhr:
        return 'Öğle';
      case Prayer.asr:
        return 'İkindi';
      case Prayer.maghrib:
        return 'Akşam';
      case Prayer.isha:
        return 'Yatsı';
      case Prayer.none:
        return 'İmsak';
    }
  }

  String _sureFormatla(Duration d) {
    final saat = d.inHours.toString().padLeft(2, '0');
    final dakika = (d.inMinutes % 60).toString().padLeft(2, '0');
    final saniye = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$saat:$dakika:$saniye';
  }

  @override
  Widget build(BuildContext context) {
    final saatFormat = DateFormat('HH:mm');
    final cs = Theme.of(context).colorScheme;
    final suAnki = _bugunVakitleri.currentPrayer();

    final vakitListesi = [
      (Prayer.fajr, 'İmsak', _bugunVakitleri.fajr),
      (Prayer.sunrise, 'Güneş', _bugunVakitleri.sunrise),
      (Prayer.dhuhr, 'Öğle', _bugunVakitleri.dhuhr),
      (Prayer.asr, 'İkindi', _bugunVakitleri.asr),
      (Prayer.maghrib, 'Akşam', _bugunVakitleri.maghrib),
      (Prayer.isha, 'Yatsı', _bugunVakitleri.isha),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Namaz Vakitleri'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _bildirimAyarlariniAc,
            icon: Icon(
              _bildirimAktif
                  ? Icons.notifications_active
                  : Icons.notifications_off,
            ),
            tooltip: 'Bildirim ayarları',
          ),
          IconButton(
            onPressed: _yukleniyor ? null : _konumuGuncelle,
            icon: _yukleniyor
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            tooltip: 'Konumu güncelle',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    '$_sonrakiVakitAdi vaktine kalan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: cs.onPrimaryContainer,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _sureFormatla(_kalanSure),
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _konumDurumu,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onPrimaryContainer,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: vakitListesi.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final (vakit, ad, zaman) = vakitListesi[index];
                  final aktif = vakit == suAnki;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: aktif
                          ? cs.secondaryContainer
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          ad,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: aktif
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                  ),
                        ),
                        Text(
                          saatFormat.format(zaman),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Vakitler Türkiye / Diyanet hesaplama yöntemiyle cihazda hesaplanır.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
