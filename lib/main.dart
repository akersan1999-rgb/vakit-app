import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar_ekrani.dart';
import 'bildirim_servisi.dart';
import 'diyanet_vakit_servisi.dart';
import 'camiler_ekrani.dart';
import 'dualar_ekrani.dart';
import 'esma_ve_gunler.dart';
import 'guncelleme_servisi.dart';
import 'firebase_canli_servisi.dart';
import 'hata_rapor_servisi.dart';
import 'hikayeler_ekrani.dart';
import 'gunun_sozleri.dart';
import 'icerik_servisi.dart';
import 'kaza_ekrani.dart';
import 'kible_ekrani.dart';
import 'kuran_ekrani.dart';
import 'namaz_rehberi_ekrani.dart';
import 'ozel_gun_tema.dart';
import 'paylasim_karti.dart';
import 'sehirler.dart';
import 'ramazan_ve_ibadet_ekrani.dart';
import 'tema.dart';
import 'takvim_ekrani.dart';
import 'widget_servisi.dart';
import 'cami_forum_ekrani.dart';
import 'otuz_iki_farz_ekrani.dart';
import 'peygamberler_ekrani.dart';
import 'tecvid_rehberi_ekrani.dart';
import 'zekat_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HataRaporServisi.baslat();
  await DiyanetVakitServisi.onbellekYukle();
  await FirebaseCanliServisi.baslat();
  runApp(const VakitApp());
}

class VakitApp extends StatefulWidget {
  const VakitApp({super.key});

  @override
  State<VakitApp> createState() => _VakitAppState();
}

/// Uygulama geneli erişilebilirlik & mod bildirimleri (Ayarlar'dan anlık güncellenir)
final ValueNotifier<bool> buyukYaziModuNotifier = ValueNotifier<bool>(false);
final ValueNotifier<bool> cocukModuNotifier = ValueNotifier<bool>(false);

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
    buyukYaziModuNotifier.value = prefs.getBool('buyuk_yazi_modu') ?? false;
    cocukModuNotifier.value = prefs.getBool('cocuk_modu') ?? false;
    if (koyu != null) {
      if (!mounted) return;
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
      theme: HuzurTema.acikTema,
      darkTheme: HuzurTema.koyuTema,
      builder: (context, child) {
        return ValueListenableBuilder<bool>(
          valueListenable: buyukYaziModuNotifier,
          builder: (context, buyukYazi, _) {
            final mq = MediaQuery.of(context);
            final baseScale = mq.textScaler.scale(1.0);
            final hedefScale = buyukYazi
                ? (baseScale < 1.22 ? 1.22 : baseScale)
                : baseScale;
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(hedefScale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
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
  bool _sabitBildirim = false;
  int _sonSabitDakika = -1;
  int _sozOfset = 0;
  String _temaOnizleme = 'oto';

  // Günlük otomatik yenileme + 5 vakit çetele & seri
  String _sonYenilenenGun = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final Set<String> _bugunKilinanlar = {};
  int _seriGun = 0;

  late PrayerTimes _bugunVakitleri;
  late DateTime _sonrakiVakitZamani;
  late DateTime _oncekiVakitZamani;
  late String _sonrakiVakitAdi;
  Duration _kalanSure = Duration.zero;
  Timer? _sayac;

  static const _besVakitAnahtarlar = {
    Prayer.fajr: 'sabah',
    Prayer.dhuhr: 'ogle',
    Prayer.asr: 'ikindi',
    Prayer.maghrib: 'aksam',
    Prayer.isha: 'yatsi',
  };

  @override
  void initState() {
    super.initState();
    _vakitleriHesapla();
    _ayarlariYukleVePlanla();
    _namazTakibiniYukle();
    IcerikServisi.guncelle().then((_) {
      if (mounted) setState(() {});
    });
    _sayac = Timer.periodic(const Duration(seconds: 1), (_) {
      _geriSayimiGuncelle();
    });
  }

  @override
  void dispose() {
    _sayac?.cancel();
    super.dispose();
  }

  Future<void> _namazTakibiniYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final bugunKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dunKey = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().subtract(const Duration(days: 1)));
    final kayitli = prefs.getStringList('namaz_takip_$bugunKey') ?? [];
    final sonTamGun = prefs.getString('namaz_seri_son_tam_gun') ?? '';
    int seri = prefs.getInt('namaz_seri_gun') ?? 0;

    // Dün veya bugün tamamlanmadıysa seri sıfırlanır
    if (sonTamGun != bugunKey && sonTamGun != dunKey) {
      seri = 0;
    }

    if (mounted) {
      setState(() {
        _bugunKilinanlar
          ..clear()
          ..addAll(kayitli);
        _seriGun = seri;
      });
    }
  }

  Future<void> _vakitKilindiDegistir(String anahtar) async {
    final prefs = await SharedPreferences.getInstance();
    final bugunKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dunKey = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().subtract(const Duration(days: 1)));

    if (!mounted) return;
    setState(() {
      if (_bugunKilinanlar.contains(anahtar)) {
        _bugunKilinanlar.remove(anahtar);
      } else {
        _bugunKilinanlar.add(anahtar);
      }
    });
    HapticFeedback.selectionClick();
    await prefs.setStringList('namaz_takip_$bugunKey', _bugunKilinanlar.toList());

    final sonTamGun = prefs.getString('namaz_seri_son_tam_gun') ?? '';
    if (_bugunKilinanlar.length == 5 && sonTamGun != bugunKey) {
      final yeniSeri = (sonTamGun == dunKey) ? _seriGun + 1 : 1;
      await prefs.setInt('namaz_seri_gun', yeniSeri);
      await prefs.setString('namaz_seri_son_tam_gun', bugunKey);
      if (mounted) setState(() => _seriGun = yeniSeri);
    }
  }

  Future<void> _ayarlariYukleVePlanla() async {
    final prefs = await SharedPreferences.getInstance();
    final manuelMod = prefs.getBool('manuel_sehir_modu') ?? false;
    final onizleme = await OzelGunTemaStili.onizlemeKoduOku();
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 10;
      _ozelSes = prefs.getBool('bildirim_ozel_ses') ?? true;
      _sabitBildirim = prefs.getBool('sabit_vakit_bildirimi') ?? false;
      _lat = prefs.getDouble('secili_lat') ?? _lat;
      _lng = prefs.getDouble('secili_lng') ?? _lng;
      final kayitliSehir = prefs.getString('secili_sehir') ?? _konumDurumu;
      _konumDurumu = kayitliSehir.startsWith('GPS (')
          ? KonumServisi.enYakinYerAdi(_lat, _lng)
          : kayitliSehir;
      _temaOnizleme = onizleme;
    });
    _vakitleriHesapla();
    await _bildirimleriGuncelle();

    // Kullanıcı manuel şehir seçtiyse konum izni isteme veya üzerine yazma
    if (!manuelMod) {
      await _konumuGuncelle(izinIste: false);
    }
  }

  Future<void> _widgetVeSabitGuncelle() async {
    final fmt = DateFormat('HH:mm');
    final saat = _kalanSure.inHours;
    final dk = _kalanSure.inMinutes % 60;
    final kalanKisa = saat > 0 ? '${saat}s ${dk}dk kaldı' : '${dk}dk kaldı';
    final siradakiSaat = fmt.format(_sonrakiVakitZamani);

    final imsak = fmt.format(_bugunVakitleri.fajr);
    final gunes = fmt.format(_bugunVakitleri.sunrise);
    final ogle = fmt.format(_bugunVakitleri.dhuhr);
    final ikindi = fmt.format(_bugunVakitleri.asr);
    final aksam = fmt.format(_bugunVakitleri.maghrib);
    final yatsi = fmt.format(_bugunVakitleri.isha);

    const vakitIndeksleri = {
      'İmsak': 0,
      'Güneş': 1,
      'Öğle': 2,
      'İkindi': 3,
      'Akşam': 4,
      'Yatsı': 5,
    };
    final siradakiIndex = vakitIndeksleri[_sonrakiVakitAdi] ?? -1;
    final hicri = TakvimEkrani.hicriTarih(DateTime.now());

    await WidgetServisi.guncelle(
      sehir: _konumDurumu,
      hicri: hicri,
      siradaki: '$_sonrakiVakitAdi  •  $siradakiSaat',
      kalan: kalanKisa,
      siradakiIndex: siradakiIndex,
      imsak: imsak,
      gunes: gunes,
      ogle: ogle,
      ikindi: ikindi,
      aksam: aksam,
      yatsi: yatsi,
    );

    await BildirimServisi.sabitVakitBildirimiGuncelle(
      sehir: _konumDurumu,
      siradakiAd: _sonrakiVakitAdi,
      siradakiSaat: siradakiSaat,
      kalanMetin: kalanKisa,
      siradakiZaman: _sonrakiVakitZamani,
      ozetSatir:
          'İmsak $imsak • Güneş $gunes • Öğle $ogle\nİkindi $ikindi • Akşam $aksam • Yatsı $yatsi',
      aktif: _sabitBildirim,
    );
  }

  Future<void> _bildirimleriGuncelle() async {
    await BildirimServisi.vakitleriPlanla(
      lat: _lat,
      lng: _lng,
      onceDakika: _onceDakika,
      aktif: _bildirimAktif,
      ozelSes: _ozelSes,
    );
    await _widgetVeSabitGuncelle();
  }

  Future<void> _manuelSehirSec(String ad, double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('secili_lat', lat);
    await prefs.setDouble('secili_lng', lng);
    await prefs.setString('secili_sehir', ad);
    await prefs.setBool('manuel_sehir_modu', true);
    if (!mounted) return;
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
    final simdi = DateTime.now();
    final bugunStr = DateFormat('yyyy-MM-dd').format(simdi);

    // Gece yarısı yeni güne geçildiğinde tüm vakitleri, takibi ve bildirimleri yenile
    if (bugunStr != _sonYenilenenGun) {
      _sonYenilenenGun = bugunStr;
      _sozOfset = 0;
      _vakitleriHesapla();
      _namazTakibiniYukle();
      _bildirimleriGuncelle();
      IcerikServisi.guncelle(zorla: true).then((_) {
        if (mounted) setState(() {});
      });
      return;
    }

    final fark = _sonrakiVakitZamani.difference(simdi);
    if (fark.isNegative) {
      _vakitleriHesapla();
      _widgetVeSabitGuncelle();
    } else {
      setState(() => _kalanSure = fark);
      if (simdi.minute != _sonSabitDakika) {
        _sonSabitDakika = simdi.minute;
        _widgetVeSabitGuncelle();
      }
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
      final etiket = await KonumServisi.koordinattanYerAdi(
        pos.latitude,
        pos.longitude,
      );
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

  Widget _hizliKart({
    required BuildContext context,
    required IconData ikon,
    required String baslik,
    required VoidCallback onTap,
    bool vurgulu = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: vurgulu
                ? cs.primaryContainer.withValues(alpha: 0.7)
                : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: vurgulu
                  ? cs.primary.withValues(alpha: 0.35)
                  : cs.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                ikon,
                size: 19,
                color: vurgulu ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final tumSozler = [...gununSozleri, ...IcerikServisi.ekSozler];
    final (soz, kaynak) =
        tumSozler[(yilinGunu + _sozOfset) % tumSozler.length];
    final ozelGun = IcerikServisi.bugununOzelGunu();
    final aktifTema = OzelGunTemaStili.aktifStiliBul(onizlemeKodu: _temaOnizleme);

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
                  lat: _lat,
                  lng: _lng,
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
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: aktifTema.gradient,
                ),
              ),
              child: CustomPaint(
                painter: OzelGunHeroPainter(
                  tip: aktifTema.tip,
                  vurgu: aktifTema.vurgu,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      if (aktifTema.rozet != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: aktifTema.vurgu.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: aktifTema.vurgu.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                aktifTema.rozetIkon,
                                size: 14,
                                color: aktifTema.vurgu,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                aktifTema.rozet!,
                                style: TextStyle(
                                  color: aktifTema.vurgu,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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
                                    color: Color(0xFFF3CF6B),
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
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
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => sehirSeciciGoster(
                          context: context,
                          mevcutSehir: _konumDurumu,
                          onSehirSecildi: _manuelSehirSec,
                          onGpsSec: _konumuGuncelle,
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
          if (ozelGun != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF145343), Color(0xFF0A3329)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.7),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.nights_stay_rounded,
                        color: Color(0xFFFFD54F),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ozelGun.baslik,
                          style: const TextStyle(
                            color: Color(0xFFF6D97A),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ozelGun.mesaj,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF0C75E),
                        foregroundColor: const Color(0xFF062E25),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => paylasimKartiGoster(
                        context: context,
                        kategori: ozelGun.baslik,
                        arapca: ozelGun.arapca,
                        metin: ozelGun.mesaj,
                        kaynak: ozelGun.altNot,
                      ),
                      icon: const Icon(Icons.share, size: 16),
                      label: const Text('Tebrik Kartı Paylaş'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Hızlı Erişim Kartları — Öne Çıkan Ramazan & İbadet Takibi
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.nights_stay_rounded,
                baslik: 'Ramazan & İbadet',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RamazanVeIbadetEkrani(
                      lat: _lat,
                      lng: _lng,
                      sehirAdi: _konumDurumu,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.forum_outlined,
                baslik: 'Canlı Cami Forumu',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CamiForumEkrani(sehirAdi: _konumDurumu),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.calendar_today_outlined,
                baslik: 'Takvim & İmsakiye',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TakvimEkrani(
                      lat: _lat,
                      lng: _lng,
                      sehirAdi: _konumDurumu,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.menu_book_outlined,
                baslik: 'Abdest & Namaz',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NamazRehberiEkrani(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.calculate_outlined,
                baslik: 'Zekât Hesapla',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ZekatEkrani()),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.mosque,
                baslik: 'Yakındaki Camiler',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CamilerEkrani(lat: _lat, lng: _lng),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.format_list_numbered,
                baslik: 'Esmaül Hüsna',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EsmaVeGunlerEkrani(baslangicSekme: 0),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.calendar_month,
                baslik: 'Dini Günler',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EsmaVeGunlerEkrani(baslangicSekme: 1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.verified_outlined,
                baslik: '32 Farz Rehberi',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OtuzIkiFarzEkrani(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.auto_stories_outlined,
                baslik: cocukModuNotifier.value
                    ? 'Çocuk Hikayeleri'
                    : 'Kıssalar & Hikayeler',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HikayelerEkrani(
                      cocukModu: cocukModuNotifier.value,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _hizliKart(
                context: context,
                ikon: Icons.pause_circle_outline_rounded,
                baslik: 'Tecvid & Vakıf',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TecvidRehberiEkrani(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _hizliKart(
                context: context,
                ikon: Icons.forum_outlined,
                baslik: 'Cami Forumu',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CamiForumEkrani(sehirAdi: _konumDurumu),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Günlük 5 Vakit Namaz Takip Çubuğu + Seri
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_outlined, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Bugünkü Namaz Takibi: ${_bugunKilinanlar.length}/5',
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    if (_seriGun > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC59B27).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 15,
                              color: Color(0xFFD49B00),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$_seriGun gün seri',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB58000),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _bugunKilinanlar.length / 5.0,
                    minHeight: 6,
                    backgroundColor: cs.primary.withValues(alpha: 0.14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 6 Vakit Satırları + 5 Farz Namaz İçin Kılındı İşaretçisi
          ...List.generate(vakitListesi.length, (i) {
            final (vakit, ad, ikon, zaman) = vakitListesi[i];
            final aktif = vakit == suAnki;
            final takipAnahtar = _besVakitAnahtarlar[vakit];
            final kilindi =
                takipAnahtar != null && _bugunKilinanlar.contains(takipAnahtar);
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
                  horizontal: 14,
                  vertical: 10,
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
                    const SizedBox(width: 8),
                    if (takipAnahtar != null)
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _vakitKilindiDegistir(takipAnahtar),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            kilindi
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: kilindi
                                ? Colors.green.shade600
                                : cs.outline.withValues(alpha: 0.6),
                            size: 22,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 30),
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

