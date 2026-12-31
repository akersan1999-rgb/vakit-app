import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar_ekrani.dart';
import 'profil_ekrani.dart';
import 'tavaf_say_ekrani.dart';
import 'umre_rehberi_ekrani.dart';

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
import 'otuz_iki_farz_ekrani.dart';
import 'mevlid_ekrani.dart';
import 'hutbeler_ekrani.dart';
import 'cami_forum_ekrani.dart';
import 'peygamberler_ekrani.dart';
import 'tecvid_rehberi_ekrani.dart';
import 'sure_isimleri.dart';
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
final ValueNotifier<bool> otoGunesKoyuNotifier = ValueNotifier<bool>(true);
final ValueNotifier<ThemeMode?> gunesTemaNotifier = ValueNotifier<ThemeMode?>(null);

class _VakitAppState extends State<VakitApp> {
  ThemeMode _temaModu = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    gunesTemaNotifier.addListener(_gunesTemasiniUygula);
    _temaYukle();
  }

  @override
  void dispose() {
    gunesTemaNotifier.removeListener(_gunesTemasiniUygula);
    super.dispose();
  }

  void _gunesTemasiniUygula() {
    if (!otoGunesKoyuNotifier.value) return;
    final hedef = gunesTemaNotifier.value;
    if (hedef != null && hedef != _temaModu && mounted) {
      setState(() => _temaModu = hedef);
    }
  }

  Future<void> _temaYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitliPalet = prefs.getString('tema_palet_stili_v1');
    if (kayitliPalet != null && kayitliPalet.isNotEmpty) {
      temaPaletiNotifier.value = kayitliPalet;
    }
    final koyu = prefs.getBool('koyu_tema');
    // Kullanıcı daha önce elle tema seçtiyse (koyu != null) otomatik güneş geçişini varsayılan kapalı tut
    final otoGunes = prefs.getBool('oto_koyu_gunes_bati') ?? (koyu == null);
    otoGunesKoyuNotifier.value = otoGunes;
    buyukYaziModuNotifier.value = prefs.getBool('buyuk_yazi_modu') ?? false;
    cocukModuNotifier.value = prefs.getBool('cocuk_modu') ?? false;
    animasyonlarAktifNotifier.value = prefs.getBool('animasyonlar_aktif_v1') ?? true;
    await DilServisi.yukle();
    if (otoGunes && gunesTemaNotifier.value != null) {
      if (!mounted) return;
      setState(() => _temaModu = gunesTemaNotifier.value!);
    } else if (koyu != null) {
      if (!mounted) return;
      setState(() => _temaModu = koyu ? ThemeMode.dark : ThemeMode.light);
    } else {
      final h = DateTime.now().hour;
      if (!mounted) return;
      setState(() => _temaModu = (h >= 18 || h < 6) ? ThemeMode.dark : ThemeMode.light);
    }
    // Üst Yönetici canlı filtreleme modülü ayarlarını arka planda yükle
    FirebaseCanliServisi.moderasyonAyarlariGetir();
  }

  Future<void> _temaDegistir() async {
    final yeniKoyu = _temaModu != ThemeMode.dark;
    otoGunesKoyuNotifier.value = false;
    setState(() => _temaModu = yeniKoyu ? ThemeMode.dark : ThemeMode.light);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('oto_koyu_gunes_bati', false);
    await prefs.setBool('koyu_tema', yeniKoyu);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: dilNotifier,
      builder: (context, dilKod, _) => ValueListenableBuilder<String>(
      valueListenable: temaPaletiNotifier,
      builder: (context, paletKod, _) => MaterialApp(
      title: DilServisi.t('app_title'),
      locale: DilServisi.locale,
      debugShowCheckedModeBanner: false,
      themeMode: _temaModu,
      theme: HuzurTema.acikTemaStili(paletKod),
      darkTheme: HuzurTema.koyuTemaStili(paletKod),
      builder: (context, child) {
        return ValueListenableBuilder<bool>(
          valueListenable: buyukYaziModuNotifier,
          builder: (context, buyukYazi, _) {
            final mq = MediaQuery.of(context);
            final baseScale = mq.textScaler.scale(1.0);
            final hedefScale = buyukYazi
                ? (baseScale < 1.22 ? 1.22 : baseScale)
                : baseScale;
            return Directionality(
              textDirection: DilServisi.isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(hedefScale)),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
      home: AnaIskelet(
        koyuMod: _temaModu == ThemeMode.dark,
        onTemaDegistir: _temaDegistir,
      ),
      ),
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
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: const Color(0xFFE5C158).withValues(alpha: widget.koyuMod ? 0.22 : 0.30),
              width: 0.9,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: widget.koyuMod ? 0.34 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          height: 66,
          elevation: 0,
          selectedIndex: _seciliSekme,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _seciliSekme = i);
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.schedule_outlined, size: 22),
              selectedIcon: const Icon(Icons.schedule_rounded, size: 23),
              label: DilServisi.t('nav_vakitler'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined, size: 22),
              selectedIcon: const Icon(Icons.menu_book_rounded, size: 23),
              label: DilServisi.t('nav_kuran'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.volunteer_activism_outlined, size: 22),
              selectedIcon: const Icon(Icons.volunteer_activism_rounded, size: 23),
              label: DilServisi.t('nav_dualar'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.task_alt_outlined, size: 22),
              selectedIcon: const Icon(Icons.task_alt_rounded, size: 23),
              label: DilServisi.t('nav_kaza'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined, size: 22),
              selectedIcon: const Icon(Icons.explore_rounded, size: 23),
              label: DilServisi.t('nav_kible'),
            ),
          ],
        ),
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
  int? _havaDerece;
  int? _havaKodu;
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
  bool _mazeretModu = false;

  late GunlukVakitKaydi _bugunVakitleri;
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
    _havaDurumuYukle();
    Future.delayed(const Duration(seconds: 3), () => FirebaseCanliServisi.kullaniciSehirGuncelle(_konumDurumu));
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

  Future<void> _mazeretModuDegistir() async {
    final yeni = !_mazeretModu;
    setState(() => _mazeretModu = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('namaz_mazeret_modu', yeni);
  }

  DateTime? _vakitZamaniAnahtardan(String anahtar) {
    switch (anahtar) {
      case 'imsak':
      case 'sabah':
        return _bugunVakitleri.fajr;
      case 'ogle':
        return _bugunVakitleri.dhuhr;
      case 'ikindi':
        return _bugunVakitleri.asr;
      case 'aksam':
        return _bugunVakitleri.maghrib;
      case 'yatsi':
        return _bugunVakitleri.isha;
      default:
        return null;
    }
  }

  void _besVakitTebrikGoster(int seri) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.72, end: 1.0),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: HuzurTema.anaGradyan(),
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.25),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE5C158).withValues(alpha: 0.18),
                    border: Border.all(
                      color: const Color(0xFFE5C158),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.nights_stay_rounded,
                    color: Color(0xFFE5C158),
                    size: 38,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Elhamdülillah!',
                  style: TextStyle(
                    color: Color(0xFFE5C158),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bugünün 5 vakit namazını eksiksiz tamamladınız. Yüce Rabbimiz kabul ve makbul eylesin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5C158).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$seri Günlük Namaz Serisi',
                    style: const TextStyle(
                      color: Color(0xFFFFE599),
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE5C158),
                      foregroundColor: const Color(0xFF071A15),
                    ),
                    onPressed: () => Navigator.pop(dCtx),
                    child: const Text(
                      'Âmin',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _vakitKilindiDegistir(String anahtar) async {
    final prefs = await SharedPreferences.getInstance();
    final bugunKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dunKey = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().subtract(const Duration(days: 1)));

    final isaretli = _bugunKilinanlar.contains(anahtar);
    if (!isaretli) {
      final vZaman = _vakitZamaniAnahtardan(anahtar);
      if (vZaman != null && DateTime.now().isBefore(vZaman)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bu vakit henüz girmedi; vakti girdiğinde işaretleyebilirsiniz.'),
            ),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      if (isaretli) {
        _bugunKilinanlar.remove(anahtar);
      } else {
        _bugunKilinanlar.add(anahtar);
      }
    });
    HapticFeedback.selectionClick();
    await prefs.setStringList('namaz_takip_$bugunKey', _bugunKilinanlar.toList());

    final sonTamGun = prefs.getString('namaz_seri_son_tam_gun') ?? '';
    if (_bugunKilinanlar.length == 5 && sonTamGun != bugunKey) {
      // Önceki seriyi yedekle ki yanlışlıkla tıklandıysa geri alınabilsin
      await prefs.setInt('namaz_seri_onceki_gun', _seriGun);
      await prefs.setString('namaz_seri_onceki_tam_gun', sonTamGun);
      final yeniSeri = (sonTamGun == dunKey) ? _seriGun + 1 : 1;
      await prefs.setInt('namaz_seri_gun', yeniSeri);
      await prefs.setString('namaz_seri_son_tam_gun', bugunKey);
      FirebaseCanliServisi.namazSeriBulutaKaydet(
        seriGun: yeniSeri,
        bugunKilinan: _bugunKilinanlar.length,
      );
      if (mounted) {
        setState(() => _seriGun = yeniSeri);
        _besVakitTebrikGoster(yeniSeri);
      }
    } else if (_bugunKilinanlar.length < 5 && sonTamGun == bugunKey) {
      // Yanlışlıkla doldurulup geri alındıysa bugünün serisini temizce geri al
      final oncekiSeri = prefs.getInt('namaz_seri_onceki_gun') ?? 0;
      final oncekiTamGun = prefs.getString('namaz_seri_onceki_tam_gun') ?? '';
      await prefs.setInt('namaz_seri_gun', oncekiSeri);
      await prefs.setString('namaz_seri_son_tam_gun', oncekiTamGun);
      if (mounted) setState(() => _seriGun = oncekiSeri);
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
        // Güneş batınca (Akşam ezanı sonrası / Güneş doğumu öncesi) otomatik Koyu Tema kontrolü
    if (otoGunesKoyuNotifier.value) {
      final simdiGunes = DateTime.now();
      final geceMi = simdiGunes.isAfter(_bugunVakitleri.maghrib) ||
          simdiGunes.isBefore(_bugunVakitleri.sunrise);
      final hedefMod = geceMi ? ThemeMode.dark : ThemeMode.light;
      if (gunesTemaNotifier.value != hedefMod) {
        gunesTemaNotifier.value = hedefMod;
      }
    }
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
    _havaDurumuYukle(zorla: true);
    FirebaseCanliServisi.kullaniciSehirGuncelle(ad);
    await _bildirimleriGuncelle();
  }

  IconData _havaIkonu(int? kod) {
    if (kod == null) return Icons.cloud_outlined;
    if (kod == 0) return Icons.wb_sunny_rounded;
    if (kod <= 3) return Icons.wb_cloudy_rounded;
    if (kod == 45 || kod == 48) return Icons.foggy;
    if ((kod >= 51 && kod <= 67) || (kod >= 80 && kod <= 82)) return Icons.water_drop_rounded;
    if ((kod >= 71 && kod <= 77) || kod == 85 || kod == 86) return Icons.ac_unit_rounded;
    if (kod >= 95) return Icons.thunderstorm_rounded;
    return Icons.cloud_rounded;
  }

  Future<void> _havaDurumuYukle({bool zorla = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sonMs = prefs.getInt('hava_son_ms') ?? 0;
      final sonSehir = prefs.getString('hava_son_sehir') ?? '';
      final simdiMs = DateTime.now().millisecondsSinceEpoch;
      if (!zorla && sonSehir == _konumDurumu && (simdiMs - sonMs) < 3600000) {
        final kayitliD = prefs.getInt('hava_derece');
        final kayitliK = prefs.getInt('hava_kod');
        if (kayitliD != null && mounted) {
          setState(() {
            _havaDerece = kayitliD;
            _havaKodu = kayitliK;
          });
          return;
        }
      }
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${_lat.toStringAsFixed(4)}&longitude=${_lng.toStringAsFixed(4)}&current_weather=true',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) return;
      final data = jsonDecode(resp.body);
      final cw = data is Map ? data['current_weather'] : null;
      if (cw is Map && cw['temperature'] is num) {
        final d = (cw['temperature'] as num).round();
        final k = (cw['weathercode'] is num) ? (cw['weathercode'] as num).toInt() : 0;
        await prefs.setInt('hava_derece', d);
        await prefs.setInt('hava_kod', k);
        await prefs.setInt('hava_son_ms', simdiMs);
        await prefs.setString('hava_son_sehir', _konumDurumu);
        if (mounted) {
          setState(() {
            _havaDerece = d;
            _havaKodu = k;
          });
        }
      }
    } catch (_) {
      // Çevrimdışıysa sessizce atla
    }
  }

  void _vakitleriHesapla() {
    final today = DiyanetVakitServisi.senkronVakitGetir(lat: _lat, lng: _lng);

    final next = today.nextPrayer();
    final current = today.currentPrayer();
    DateTime nextTime;
    DateTime prevTime;
    String nextName;

    if (next == Prayer.none) {
      final yarin = DateTime.now().add(const Duration(days: 1));
      final yarinVakit = DiyanetVakitServisi.senkronVakitGetir(
        lat: _lat,
        lng: _lng,
        tarih: yarin,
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

    // Arka planda Diyanet (Method 13) aylık vakitlerini çekip çevrimdışı önbelleğe kaydet
    if (!today.diyanetMi) {
      DiyanetVakitServisi.otomatikDiyanetSenkronla(lat: _lat, lng: _lng)
          .then((guncellendi) {
        if (guncellendi && mounted) {
          _vakitleriHesapla();
        }
      });
    }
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
      _havaDurumuYukle(zorla: true);
      FirebaseCanliServisi.kullaniciSehirGuncelle(etiket);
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

  Widget _menuGrupBasligi(BuildContext context, IconData ikon, String baslik, String altBilgi) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 7, left: 2, right: 2),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: const Color(0xFFE5C158).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(ikon, size: 15, color: const Color(0xFFE5C158)),
          ),
          const SizedBox(width: 8),
          Text(
            baslik,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
          ),
          const Spacer(),
          Text(
            altBilgi,
            style: TextStyle(
              fontSize: 11,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuKaresi({
    required BuildContext context,
    required IconData ikon,
    required String baslik,
    required VoidCallback onTap,
    bool vurgulu = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: koyu ? cs.surfaceContainerLow : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: koyu ? 0.50 : 0.65),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: koyu ? 0.16 : 0.04),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: cs.primary.withValues(alpha: koyu ? 0.16 : 0.10),
                ),
                child: Icon(
                  ikon,
                  size: 20,
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                baslik,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      color: cs.onSurface,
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFE5C158).withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.65),
                ),
              ),
              child: const Icon(
                Icons.nights_stay_rounded,
                size: 16,
                color: Color(0xFFE5C158),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Huzur Vakti',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  _havaDerece != null ? '$_konumDurumu • $_havaDerece°C' : _konumDurumu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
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
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CamiForumEkrani(sehirAdi: _konumDurumu, lat: _lat, lng: _lng),
              ),
            ),
            icon: const Icon(Icons.forum_rounded),
            tooltip: 'Cami Forumu',
          ),
          IconButton(
            tooltip: 'Profilim & Hesabım',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfilEkrani(
                  onTemaDegisti: () async {
                    final prefs = await SharedPreferences.getInstance();
                    final oto = prefs.getBool('oto_koyu_gunes_bati') ?? false;
                    otoGunesKoyuNotifier.value = oto;
                    if (oto) {
                      final h = DateTime.now().hour;
                      gunesTemaNotifier.value =
                          (h >= 18 || h < 6) ? ThemeMode.dark : ThemeMode.light;
                    }
                  },
                ),
              ),
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Builder(
            builder: (context) {
              final saat = DateTime.now().hour;
              final String heroGorsel;
              if (saat >= 4 && saat < 10) {
                heroGorsel = 'assets/seher_banner.jpg';
              } else if (saat >= 10 && saat < 17) {
                heroGorsel = 'assets/kudus_banner.jpg';
              } else {
                heroGorsel = 'assets/hero_cami_gece.jpg';
              }
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.36),
                      blurRadius: 20,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          heroGorsel,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x9E031410),
                                Color(0x70062019),
                                Color(0xD403110D),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: OzelGunCanliEfektKatmani(
                          tip: aktifTema.tip,
                          vurgu: aktifTema.vurgu,
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (aktifTema.rozet != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: aktifTema.vurgu.withValues(alpha: 0.7),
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
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.32),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE5C158)
                                        .withValues(alpha: 0.32),
                                  ),
                                ),
                                child: Text(
                                  '${DateFormat('dd.MM.yyyy').format(DateTime.now())} • ${TakvimEkrani.hicriTarih(DateTime.now())}',
                                  style: const TextStyle(
                                    color: Color(0xFFF3E2AE),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (_havaDerece != null)
                                GestureDetector(
                                  onTap: () => _havaDurumuYukle(zorla: true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.36),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xFFE5C158)
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _havaIkonu(_havaKodu),
                                          size: 13,
                                          color: const Color(0xFFFFD54F),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$_havaDerece°C',
                                          style: const TextStyle(
                                            color: Color(0xFFFFE082),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: ilerleme),
                            duration: const Duration(milliseconds: 600),
                            builder: (context, val, _) => Container(
                              width: 162,
                              height: 162,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const RadialGradient(
                                  colors: [Color(0xAA0C3A2E), Color(0xCC041612)],
                                ),
                                border: Border.all(
                                  color: const Color(0xFFE5C158).withValues(alpha: 0.42),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFE5C158)
                                        .withValues(alpha: 0.24),
                                    blurRadius: 26,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 152,
                                    height: 152,
                                    child: CircularProgressIndicator(
                                      value: val,
                                      strokeWidth: 7.5,
                                      strokeCap: StrokeCap.round,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.14),
                                      color: const Color(0xFFFFD54F),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _sonrakiVakitAdi,
                                        style: const TextStyle(
                                          color: Color(0xFFF3E2AE),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _sureFormatla(_kalanSure),
                                        style: const TextStyle(
                                          color: Color(0xFFFFDA6B),
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.0,
                                          shadows: [
                                            Shadow(
                                              color: Color(0xAA000000),
                                              blurRadius: 8,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Text(
                                        'kaldı',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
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
                                horizontal: 15,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.42),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: const Color(0xFFF0C75E)
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 15,
                                    color: Color(0xFFFFD54F),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _konumDurumu,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 17,
                                    color: Color(0xFFF3E2AE),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.48),
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            },
          ),
          if (ozelGun != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: HuzurTema.anaGradyan(),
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
          // Anlık 6 Vakit Hızlı Şeridi (kaydırmadan tüm vakitler bir bakışta)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: vakitListesi.map((item) {
                final (vakit, ad, ikon, zaman) = item;
                final aktif = vakit == suAnki;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                    decoration: BoxDecoration(
                      gradient: aktif
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: HuzurTema.anaGradyan(),
                            )
                          : null,
                      borderRadius: BorderRadius.circular(13),
                      border: aktif
                          ? Border.all(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.85),
                              width: 1.1,
                            )
                          : null,
                      boxShadow: aktif
                          ? [
                              BoxShadow(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.22),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ikon,
                          size: 13.5,
                          color: aktif
                              ? const Color(0xFFF6D97A)
                              : cs.onSurfaceVariant.withValues(alpha: 0.72),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.8,
                            fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                            color: aktif
                                ? const Color(0xFFF6D97A)
                                : cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          saatFormat.format(zaman),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: aktif ? Colors.white : cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          // Kâbe • Tavaf & Sa'y Lüks Vitrin Kartı
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF07211A),
              image: const DecorationImage(
                image: AssetImage('assets/kabe_banner.jpg'),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Color(0xA6061C16),
                  BlendMode.darken,
                ),
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '• UMRE & HAC REHBERİ',
                        style: TextStyle(
                          color: Color(0xFFE5C158),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const UmreRehberiEkrani(),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Text(
                            'Kutsal Mekânlar',
                            style: TextStyle(
                              color: Color(0xFFE5C158),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: Color(0xFFE5C158),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kâbe-i Muazzama',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  "7 şavt tavaf sayacı, köşe duaları, Safa–Merve Sa'y ve Umre hazırlık listesi.",
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE5C158),
                          foregroundColor: const Color(0xFF07211A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TavafSayEkrani(baslangicSekme: 0),
                          ),
                        ),
                        icon: const Icon(Icons.loop_rounded, size: 18),
                        label: const Text(
                          'Tavafa Başla',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TavafSayEkrani(baslangicSekme: 1),
                          ),
                        ),
                        icon: const Icon(Icons.directions_walk_rounded, size: 18),
                        label: const Text(
                          "Sa'ye Başla",
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Orta Ekran: Kâbe 7/24 Canlı Yayını (Mescid-i Harâm)
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              final yt = Uri.parse('https://www.youtube.com/SaudiQuranTv/live');
              if (!await launchUrl(yt, mode: LaunchMode.externalApplication)) {
                await launchUrl(
                  Uri.parse('https://aloula.sba.sa/en/live/quran'),
                  mode: LaunchMode.externalApplication,
                );
              }
            },
            child: Container(
              height: 76,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF061B15),
                borderRadius: BorderRadius.circular(18),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                  width: 1.1,
                ),
              ),
              child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/kabe_banner.jpg', fit: BoxFit.cover),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            const Color(0xFF061B15).withValues(alpha: 0.90),
                            const Color(0xFF0B3D2E).withValues(alpha: 0.72),
                            const Color(0xFF061B15).withValues(alpha: 0.82),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.fiber_manual_record, color: Colors.white, size: 9),
                                SizedBox(width: 4),
                                Text(
                                  'CANLI',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 11),
                          const Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kâbe-i Muazzama 7/24 Canlı Yayın',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.8,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Mescid-i Harâm resmi yayını • İzlemek için dokunun',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Color(0xFFE8DFC8),
                                    fontSize: 11.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.play_circle_fill_rounded,
                            color: Color(0xFFE5C158),
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ),
          const SizedBox(height: 14),
          // 1. GRUP: İbadet & Vakitler (4)
          _menuGrupBasligi(context, Icons.mosque_rounded, 'İbadet & Vakitler', ''),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.96,
            children: [
              _menuKaresi(
                context: context,
                ikon: Icons.campaign_rounded,
                baslik: 'Diyanet Hutbe',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HutbelerEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.mosque_rounded,
                baslik: 'Camiler',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CamilerEkrani(lat: _lat, lng: _lng)),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.nights_stay_rounded,
                baslik: 'Ramazan',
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
              _menuKaresi(
                context: context,
                ikon: Icons.calendar_month_rounded,
                baslik: 'İmsakiye',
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
            ],
          ),

          // 2. GRUP: İlim & Rehber (Yâsîn-i Şerif & Elif Bâ dahil)
          _menuGrupBasligi(context, Icons.menu_book_rounded, DilServisi.t('grp_ilim'), ''),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.96,
            children: [
              _menuKaresi(
                context: context,
                ikon: Icons.auto_stories_rounded,
                baslik: DilServisi.t('menu_yasin'),
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const YasinEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.school_rounded,
                baslik: DilServisi.t('menu_elifba'),
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ElifBaEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.menu_book_rounded,
                baslik: DilServisi.t('menu_namaz'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NamazRehberiEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.verified_rounded,
                baslik: DilServisi.t('menu_32farz'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OtuzIkiFarzEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.graphic_eq_rounded,
                baslik: DilServisi.t('menu_tecvid'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TecvidRehberiEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.calculate_rounded,
                baslik: DilServisi.t('menu_zekat'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ZekatEkrani()),
                ),
              ),
            ],
          ),

          // 3. GRUP: Maneviyat, Hadis & Arşiv (Dengeli 4+4)
          _menuGrupBasligi(context, Icons.auto_stories_rounded, DilServisi.t('grp_maneviyat'), ''),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.96,
            children: [
              _menuKaresi(
                context: context,
                ikon: Icons.auto_stories_rounded,
                baslik: 'Hadisler',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HadislerEkrani()),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.volunteer_activism_rounded,
                baslik: cocukModuNotifier.value ? 'Mevlid & Dua' : 'Mevlid & Cenaze',
                vurgulu: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MevlidEkrani(
                      baslangicSekme: 0,
                      cocukModu: cocukModuNotifier.value,
                    ),
                  ),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.headphones_rounded,
                baslik: cocukModuNotifier.value ? 'Hikayeler' : 'Kıssalar',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HikayelerEkrani(
                      cocukModu: cocukModuNotifier.value,
                    ),
                  ),
                ),
              ),
              _menuKaresi(
                context: context,
                ikon: Icons.stars_rounded,
                baslik: 'Esma & Günler',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EsmaVeGunlerEkrani(baslangicSekme: 0),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 3.1,
            children: [
              HuzurKart(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PeygamberlerEkrani()),
                ),
                child: Row(
                  children: [
                    Icon(Icons.history_edu_rounded, size: 20, color: cs.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Peygamberler Tarihi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              HuzurKart(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HadislerEkrani()),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_outlined, size: 20, color: cs.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Kütüb-i Sitte Hadisler',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Günlük 5 Vakit Namaz Takip Çubuğu + Seri (İhtişamlı Zümrüt-Altın)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: HuzurTema.anaGradyan(),
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                width: 1.1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.verified_rounded, size: 16, color: Color(0xFFF6D97A)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _mazeretModu ? 'Namaz Takibi Duraklatıldı' : 'Bugünkü Namaz Takibi • ${_bugunKilinanlar.length}/5',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _mazeretModuDegistir,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: _mazeretModu
                              ? const Color(0xFFE5C158).withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE5C158).withValues(alpha: 0.38),
                          ),
                        ),
                        child: Text(
                          _mazeretModu ? 'Devam Et' : 'Mazeret',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF6D97A),
                          ),
                        ),
                      ),
                    ),
                    if (_seriGun > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5C158).withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 14,
                              color: Color(0xFFF6D97A),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$_seriGun gün',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFF6D97A),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _bugunKilinanlar.length / 5.0,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF6D97A)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 6 Vakit Satırları + 5 Farz Namaz İçin Kılındı İşaretçisi (İslami Zümrüt-Altın Kartlar)
          ...List.generate(vakitListesi.length, (i) {
            final (vakit, ad, ikon, zaman) = vakitListesi[i];
            final aktif = vakit == suAnki;
            final takipAnahtar = _besVakitAnahtarlar[vakit];
            final kilindi =
                takipAnahtar != null && _bugunKilinanlar.contains(takipAnahtar);
            final koyu = Theme.of(context).brightness == Brightness.dark;
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 220 + i * 50),
              builder: (context, val, child) => Opacity(
                opacity: val,
                child: Transform.translate(
                  offset: Offset(0, 10 * (1 - val)),
                  child: child,
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: aktif
                      ? LinearGradient(
                          colors: HuzurTema.anaGradyan(),
                        )
                      : null,
                  color: aktif
                      ? null
                      : (koyu ? cs.surfaceContainerLow : Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: aktif
                        ? const Color(0xFFE5C158)
                        : const Color(0xFFE5C158).withValues(alpha: koyu ? 0.24 : 0.34),
                    width: aktif ? 1.35 : 0.9,
                  ),
                  boxShadow: aktif
                      ? [
                          BoxShadow(
                            color: const Color(0xFFE5C158).withValues(alpha: 0.18),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: aktif
                            ? const Color(0xFFE5C158).withValues(alpha: 0.22)
                            : cs.primary.withValues(alpha: 0.12),
                      ),
                      child: Icon(
                        ikon,
                        size: 18,
                        color: aktif ? const Color(0xFFF6D97A) : cs.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            ad,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                              color: aktif ? Colors.white : cs.onSurface,
                            ),
                          ),
                          if (aktif) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5C158),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ŞU AN',
                                style: TextStyle(
                                  color: Color(0xFF062820),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Text(
                      saatFormat.format(zaman),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: aktif ? const Color(0xFFF6D97A) : cs.onSurface,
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
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: kilindi
                                ? const Color(0xFF22C55E)
                                : (aktif ? Colors.white54 : cs.outline.withValues(alpha: 0.55)),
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
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF10241E)
                  : const Color(0xFFFDFBF4),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.42),
                width: 1.0,
              ),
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

