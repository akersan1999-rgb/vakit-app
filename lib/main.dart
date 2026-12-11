import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar_ekrani.dart';
import 'bildirim_servisi.dart';
import 'camiler_ekrani.dart';
import 'dualar_ekrani.dart';
import 'esma_ve_gunler.dart';
import 'guncelleme_servisi.dart';
import 'gunun_sozleri.dart';
import 'kaza_ekrani.dart';
import 'kible_ekrani.dart';
import 'kuran_ekrani.dart';
import 'namaz_rehberi_ekrani.dart';
import 'paylasim_karti.dart';
import 'sehirler.dart';
import 'takvim_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VakitApp());
}

class VakitApp extends StatefulWidget {
  const VakitApp({super.key});

  @override
  State<VakitApp> createState() => _VakitAppState();
}

class _VakitAppState extends State<VakitApp> {
  ThemeMode _temaModu = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _temaYukle();
  }

  Future<void> _temaYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final koyu = prefs.getBool('koyu_tema');
    if (koyu != null) {
      setState(() => _temaModu = koyu ? ThemeMode.dark : ThemeMode.light);
    }
  }

  Future<void> _temaDegistir() async {
    final yeniKoyu = _temaModu != ThemeMode.dark;
    setState(() => _temaModu = yeniKoyu ? ThemeMode.dark : ThemeMode.light);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('koyu_tema', yeniKoyu);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Huzur Vakti',
      debugShowCheckedModeBanner: false,
      themeMode: _temaModu,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B5D4B),
          secondary: const Color(0xFFC59B27),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B5D4B),
          secondary: const Color(0xFFD4AF37),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: AnaIskelet(
        koyuMod: _temaModu == ThemeMode.dark,
        onTemaDegistir: _temaDegistir,
      ),
    );
  }
}

class AnaIskelet extends StatefulWidget {
  final bool koyuMod;
  final VoidCallback onTemaDegistir;

  const AnaIskelet({
    super.key,
    required this.koyuMod,
    required this.onTemaDegistir,
  });

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  int _seciliSekme = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        GuncellemeServisi.kontrolEt(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _seciliSekme,
        children: [
          VakitlerEkrani(
            koyuMod: widget.koyuMod,
            onTemaDegistir: widget.onTemaDegistir,
          ),
          const KuranEkrani(),
          const DualarEkrani(),
          const KazaEkrani(),
          const KibleEkrani(),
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
            icon: Icon(Icons.menu_book),
            label: "Kur'an",
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            label: 'Dualar',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist),
            label: 'Kaza',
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
  final bool koyuMod;
  final VoidCallback onTemaDegistir;

  const VakitlerEkrani({
    super.key,
    required this.koyuMod,
    required this.onTemaDegistir,
  });

  @override
  State<VakitlerEkrani> createState() => _VakitlerEkraniState();
}

class _VakitlerEkraniState extends State<VakitlerEkrani> {
  double _lat = 41.0082;
  double _lng = 28.9784;
  String _konumDurumu = 'İstanbul';
  bool _yukleniyor = false;
  bool _bildirimAktif = true;
  int _onceDakika = 10;
  bool _ozelSes = true;
  int _sozOfset = 0;

  late PrayerTimes _bugunVakitleri;
  late DateTime _sonrakiVakitZamani;
  late DateTime _oncekiVakitZamani;
  late String _sonrakiVakitAdi;
  Duration _kalanSure = Duration.zero;
  Timer? _sayac;

  @override
  void initState() {
    super.initState();
    _vakitleriHesapla();
    _ayarlariYukleVePlanla();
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
    final manuelMod = prefs.getBool('manuel_sehir_modu') ?? false;
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 10;
      _ozelSes = prefs.getBool('bildirim_ozel_ses') ?? true;
      _lat = prefs.getDouble('secili_lat') ?? _lat;
      _lng = prefs.getDouble('secili_lng') ?? _lng;
      _konumDurumu = prefs.getString('secili_sehir') ?? _konumDurumu;
    });
    _vakitleriHesapla();
    await _bildirimleriGuncelle();

    // Kullanıcı manuel şehir seçtiyse konum izni isteme veya üzerine yazma
    if (!manuelMod) {
      await _konumuGuncelle(izinIste: false);
    }
  }

  Future<void> _bildirimleriGuncelle() async {
    await BildirimServisi.vakitleriPlanla(
      lat: _lat,
      lng: _lng,
      onceDakika: _onceDakika,
      aktif: _bildirimAktif,
      ozelSes: _ozelSes,
    );
  }

  Future<void> _manuelSehirSec(String ad, double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('secili_lat', lat);
    await prefs.setDouble('secili_lng', lng);
    await prefs.setString('secili_sehir', ad);
    await prefs.setBool('manuel_sehir_modu', true);
    setState(() {
      _lat = lat;
      _lng = lng;
      _konumDurumu = ad;
    });
    _vakitleriHesapla();
    await _bildirimleriGuncelle();
  }

  void _vakitleriHesapla() {
    final coordinates = Coordinates(_lat, _lng);
    final params = CalculationMethod.turkey.getParameters();
    final today = PrayerTimes.today(coordinates, params);

    final next = today.nextPrayer();
    final current = today.currentPrayer();
    DateTime nextTime;
    DateTime prevTime;
    String nextName;

    if (next == Prayer.none) {
      final yarin = DateTime.now().add(const Duration(days: 1));
      final yarinVakit = PrayerTimes(
        coordinates,
        DateComponents.from(yarin),
        params,
      );
      nextTime = yarinVakit.fajr;
      prevTime = today.isha;
      nextName = 'İmsak';
    } else {
      nextTime = today.timeForPrayer(next) ?? today.fajr;
      prevTime = current == Prayer.none
          ? today.fajr.subtract(const Duration(hours: 6))
          : (today.timeForPrayer(current) ??
              today.fajr.subtract(const Duration(hours: 6)));
      nextName = _vakitAdi(next);
    }

    setState(() {
      _bugunVakitleri = today;
      _sonrakiVakitZamani = nextTime;
      _oncekiVakitZamani = prevTime;
      _sonrakiVakitAdi = nextName;
      _kalanSure = nextTime.difference(DateTime.now());
    });
  }

  void _geriSayimiGuncelle() {
    final fark = _sonrakiVakitZamani.difference(DateTime.now());
    if (fark.isNegative) {
      _vakitleriHesapla();
    } else {
      setState(() => _kalanSure = fark);
    }
  }

  Future<void> _konumuGuncelle({bool izinIste = true}) async {
    setState(() => _yukleniyor = true);
    try {
      final servisAcik = await Geolocator.isLocationServiceEnabled();
      if (!servisAcik) return;
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied && izinIste) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('manuel_sehir_modu', false);
      await prefs.setDouble('secili_lat', pos.latitude);
      await prefs.setDouble('secili_lng', pos.longitude);
      final etiket =
          'GPS (${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)})';
      await prefs.setString('secili_sehir', etiket);

      _lat = pos.latitude;
      _lng = pos.longitude;
      _konumDurumu = etiket;
      _vakitleriHesapla();
      await _bildirimleriGuncelle();
    } catch (_) {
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
    final toplamSn =
        _sonrakiVakitZamani.difference(_oncekiVakitZamani).inSeconds;
    final gecenSn = DateTime.now().difference(_oncekiVakitZamani).inSeconds;
    final ilerleme =
        toplamSn > 0 ? (gecenSn / toplamSn).clamp(0.0, 1.0) : 0.0;
    final yilinGunu =
        DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    final (soz, kaynak) =
        gununSozleri[(yilinGunu + _sozOfset) % gununSozleri.length];

    final vakitListesi = [
      (Prayer.fajr, 'İmsak', Icons.nights_stay_outlined, _bugunVakitleri.fajr),
      (Prayer.sunrise, 'Güneş', Icons.wb_twilight, _bugunVakitleri.sunrise),
      (Prayer.dhuhr, 'Öğle', Icons.wb_sunny_outlined, _bugunVakitleri.dhuhr),
      (Prayer.asr, 'İkindi', Icons.sunny_snowing, _bugunVakitleri.asr),
      (Prayer.maghrib, 'Akşam', Icons.wb_twilight, _bugunVakitleri.maghrib),
      (Prayer.isha, 'Yatsı', Icons.bedtime_outlined, _bugunVakitleri.isha),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Huzur Vakti'),
        centerTitle: true,
        leading: IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AyarlarEkrani(
                  koyuMod: widget.koyuMod,
                  onTemaDegistir: widget.onTemaDegistir,
                  mevcutSehir: _konumDurumu,
                  onSehirSecildi: _manuelSehirSec,
                ),
              ),
            ).then((_) => _ayarlariYukleVePlanla());
          },
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Ayarlar & Hakkında',
        ),
        actions: [
          IconButton(
            onPressed: _yukleniyor ? null : () => _konumuGuncelle(izinIste: true),
            icon: _yukleniyor
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            tooltip: 'GPS konumunu güncelle',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B5D4B), Color(0xFF062E25)],
                ),
              ),
              child: CustomPaint(
                painter: _IslamiDesenPainter(),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        '${DateFormat('dd.MM.yyyy').format(DateTime.now())}  •  ${TakvimEkrani.hicriTarih(DateTime.now())}',
                        style: const TextStyle(
                          color: Color(0xFFE8D5A3),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: ilerleme),
                        duration: const Duration(milliseconds: 600),
                        builder: (context, val, _) => Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 150,
                              height: 150,
                              child: CircularProgressIndicator(
                                value: val,
                                strokeWidth: 7,
                                backgroundColor: Colors.white12,
                                color: const Color(0xFFFFD54F),
                              ),
                            ),
                            Column(
                              children: [
                                Text(
                                  _sonrakiVakitAdi,
                                  style: const TextStyle(
                                    color: Color(0xFFE8D5A3),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _sureFormatla(_kalanSure),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'kaldı',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Konum izinsiz doğrudan 81 il seçilebilen buton
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => sehirSeciciGoster(
                          context: context,
                          mevcutSehir: _konumDurumu,
                          onSehirSecildi: _manuelSehirSec,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFF0C75E)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 15,
                                color: Color(0xFFFFD54F),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _konumDurumu,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Hızlı Erişim Butonları (3 satır x 2)
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NamazRehberiEkrani(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: const Text('Namaz Rehberi'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TakvimEkrani(
                          lat: _lat,
                          lng: _lng,
                          sehirAdi: _konumDurumu,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: const Text('Takvim & İmsakiye'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CamilerEkrani(lat: _lat, lng: _lng),
                      ),
                    );
                  },
                  icon: const Icon(Icons.mosque, size: 18),
                  label: const Text('Yakındaki Camiler'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EsmaVeGunlerEkrani(baslangicSekme: 0),
                      ),
                    );
                  },
                  icon: const Icon(Icons.format_list_numbered, size: 18),
                  label: const Text('Esmaül Hüsna'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EsmaVeGunlerEkrani(baslangicSekme: 1),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: const Text('Dini Günler'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AyarlarEkrani(
                          koyuMod: widget.koyuMod,
                          onTemaDegistir: widget.onTemaDegistir,
                          mevcutSehir: _konumDurumu,
                          onSehirSecildi: _manuelSehirSec,
                        ),
                      ),
                    ).then((_) => _ayarlariYukleVePlanla());
                  },
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Ayarlar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(vakitListesi.length, (i) {
            final (vakit, ad, ikon, zaman) = vakitListesi[i];
            final aktif = vakit == suAnki;
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 220 + i * 60),
              builder: (context, val, child) => Opacity(
                opacity: val,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - val)),
                  child: child,
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: aktif
                      ? cs.primaryContainer
                      : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  border: aktif
                      ? Border.all(color: cs.primary, width: 1.5)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(ikon, color: aktif ? cs.primary : cs.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ad,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight:
                                  aktif ? FontWeight.bold : FontWeight.w500,
                            ),
                      ),
                    ),
                    Text(
                      saatFormat.format(zaman),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: aktif ? cs.primary : null,
                          ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Günün Ayeti / Hadisi',
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Kart olarak paylaş',
                      onPressed: () => paylasimKartiGoster(
                        context: context,
                        kategori: 'Günün Ayeti / Hadisi',
                        metin: soz,
                        kaynak: kaynak,
                      ),
                      icon: const Icon(Icons.share, size: 18),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Yeni söz göster',
                      onPressed: () => setState(() => _sozOfset++),
                      icon: const Icon(Icons.refresh, size: 18),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Kopyala',
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: '"$soz" ($kaynak)'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Kopyalandı.')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18),
                    ),
                  ],
                ),
                Text('“$soz”', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  kaynak,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IslamiDesenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final merkez = Offset(size.width * 0.85, size.height * 0.25);
    for (int i = 0; i < 8; i++) {
      final aci = i * math.pi / 4;
      canvas.drawCircle(
        Offset(
          merkez.dx + 28 * math.cos(aci),
          merkez.dy + 28 * math.sin(aci),
        ),
        28,
        paint,
      );
    }
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.82), 42, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
