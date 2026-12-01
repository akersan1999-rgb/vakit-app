import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

void main() {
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
      home: const VakitlerEkrani(),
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

  late PrayerTimes _bugunVakitleri;
  late DateTime _sonrakiVakitZamani;
  late String _sonrakiVakitAdi;
  Duration _kalanSure = Duration.zero;
  Timer? _sayac;

  @override
  void initState() {
    super.initState();
    _vakitleriHesapla();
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
    } catch (_) {
      setState(() => _konumDurumu = 'Konum alınamadı (İstanbul)');
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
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
                separatorBuilder: (_, __) => const SizedBox(height: 8),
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
