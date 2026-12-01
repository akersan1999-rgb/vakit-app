import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';
import 'camiler_ekrani.dart';
import 'kaza_ekrani.dart';
import 'kible_ekrani.dart';
import 'kuran_ekrani.dart';
import 'zikir_ekrani.dart';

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
      title: 'Vakit Rehberi',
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
          const ZikirEkrani(),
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
            icon: Icon(Icons.fingerprint),
            label: 'Zikir',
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
  static const _gununSozleri = [
    ('Şüphesiz güçlükle beraber bir kolaylık vardır.', 'İnşirah, 5'),
    ('Beni anın ki ben de sizi anayım.', 'Bakara, 152'),
    ('Rabbiniz şöyle buyurdu: Bana dua edin, duanıza cevap vereyim.', 'Mümin, 60'),
    ('Allah sabredenlerle beraberdir.', 'Bakara, 153'),
    ('Kalpler ancak Allah\'ı anmakla huzur bulur.', 'Ra\'d, 28'),
    ('Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver.', 'Bakara, 201'),
    ('Rabbim! İlmimi artır.', 'Tâhâ, 114'),
    ('Şükrederseniz elbette size nimetimi artırırım.', 'İbrahim, 7'),
  ];

  double _lat = 41.0082;
  double _lng = 28.9784;
  String _konumDurumu = 'Varsayılan konum (İstanbul)';
  bool _yukleniyor = false;
  bool _bildirimAktif = true;
  int _onceDakika = 0;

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

  String _hicriTarih(DateTime d) {
    const aylar = [
      'Muharrem',
      'Safer',
      'Rebiülevvel',
      'Rebiülahir',
      'Cemaziyelevvel',
      'Cemaziyelahir',
      'Recep',
      'Şaban',
      'Ramazan',
      'Şevval',
      'Zilkade',
      'Zilhicce',
    ];
    final jd = ((1461 * (d.year + 4800 + ((d.month - 14) ~/ 12))) ~/ 4) +
        ((367 * (d.month - 2 - 12 * ((d.month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((d.year + 4900 + ((d.month - 14) ~/ 12)) ~/ 100)) ~/ 4) +
        d.day -
        32075;
    int l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final ay = (24 * l) ~/ 709;
    final gun = l - (709 * ay) ~/ 24;
    final yil = 30 * n + j - 30;
    return '$gun ${aylar[(ay - 1).clamp(0, 11)]} $yil';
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
                              content: Text(
                                '5 saniye içinde test bildirimi gelecek.',
                              ),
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
    final toplamSn =
        _sonrakiVakitZamani.difference(_oncekiVakitZamani).inSeconds;
    final gecenSn =
        DateTime.now().difference(_oncekiVakitZamani).inSeconds;
    final ilerleme =
        toplamSn > 0 ? (gecenSn / toplamSn).clamp(0.0, 1.0) : 0.0;
    final gununIndex = DateTime.now().day % _gununSozleri.length;
    final (soz, kaynak) = _gununSozleri[gununIndex];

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
        title: const Text('Vakit Rehberi'),
        centerTitle: true,
        leading: IconButton(
          onPressed: widget.onTemaDegistir,
          icon: Icon(widget.koyuMod ? Icons.light_mode : Icons.dark_mode),
          tooltip: 'Tema değiştir',
        ),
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
                        '${DateFormat('dd.MM.yyyy').format(DateTime.now())}  •  ${_hicriTarih(DateTime.now())}',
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
                      const SizedBox(height: 10),
                      Text(
                        _konumDurumu,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CamilerEkrani(lat: _lat, lng: _lng),
                      ),
                    );
                  },
                  icon: const Icon(Icons.mosque),
                  label: const Text('Yakındaki Camiler'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _bildirimAyarlariniAc,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(
                    _onceDakika == 0 ? 'Vaktinde' : '$_onceDakika dk önce',
                  ),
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
                    Icon(Icons.auto_awesome, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Günün Ayeti / Duası',
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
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
                Text('"$soz"', style: Theme.of(context).textTheme.bodyMedium),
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
