import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vakit_app/ayarlar_ekrani.dart';
import 'package:vakit_app/cami_forum_ekrani.dart';
import 'package:vakit_app/diyanet_vakit_servisi.dart';
import 'package:vakit_app/dualar_ekrani.dart';
import 'package:vakit_app/esma_ve_gunler.dart';
import 'package:vakit_app/hikayeler_ekrani.dart';
import 'package:vakit_app/kaza_ekrani.dart';
import 'package:vakit_app/kible_ekrani.dart';
import 'package:vakit_app/kuran_ekrani.dart';
import 'package:vakit_app/main.dart';
import 'package:vakit_app/moderasyon_servisi.dart';
import 'package:vakit_app/namaz_rehberi_ekrani.dart';
import 'package:vakit_app/otuz_iki_farz_ekrani.dart';
import 'package:vakit_app/peygamberler_ekrani.dart';
import 'package:vakit_app/saat_modu_ekrani.dart';
import 'package:vakit_app/takvim_ekrani.dart';
import 'package:vakit_app/tecvid_rehberi_ekrani.dart';
import 'package:vakit_app/zekat_ekrani.dart';
import 'package:vakit_app/kuran_gelismis_servisi.dart';
import 'package:vakit_app/ramazan_ve_ibadet_ekrani.dart';
import 'package:vakit_app/yedekleme_servisi.dart';

Widget _testCercevesi({
  required Widget child,
  bool koyu = false,
  double yaziOlcegi = 1.0,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    themeMode: koyu ? ThemeMode.dark : ThemeMode.light,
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
        secondary: const Color(0xFFFFD54F),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    builder: (context, widget) {
      final mq = MediaQuery.of(context);
      return MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(yaziOlcegi)),
        child: widget ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'sehir_adi': 'Bandırma',
      'sehir_lat': 40.3522,
      'sehir_lng': 27.9767,
    });
    ModerasyonServisi.testSifirla();
    await DiyanetVakitServisi.onbellegiTemizle();
  });

  group('DiyanetVakitServisi birim testleri', () {
    test('Cevrimdisi yedek vakitler kronolojik sirada hesaplanir', () {
      final kayit = DiyanetVakitServisi.senkronVakitGetir(
        lat: 40.3522,
        lng: 27.9767,
        tarih: DateTime(2026, 6, 15),
      );

      expect(kayit.imsak.isBefore(kayit.gunes), isTrue);
      expect(kayit.gunes.isBefore(kayit.ogle), isTrue);
      expect(kayit.ogle.isBefore(kayit.ikindi), isTrue);
      expect(kayit.ikindi.isBefore(kayit.aksam), isTrue);
      expect(kayit.aksam.isBefore(kayit.yatsi), isTrue);
    });

    test('Sunucu ayarlari kaydedilir ve geri okunur', () async {
      await DiyanetVakitServisi.sunucuAyarlariniKaydet(
        proxyUrl: 'https://ornek.workers.dev',
        ilceKodu: '9268',
      );

      expect(await DiyanetVakitServisi.proxyUrlOku(), 'https://ornek.workers.dev');
      expect(await DiyanetVakitServisi.ilceKoduOku(), '9268');
    });
  });

  group('ModerasyonServisi birim testleri', () {
    test('Masum Turkce kelimeler beyaz listede engellenmez', () {
      final sonuc1 = ModerasyonServisi.kontrolEt(
        'Aksam namazindan sonra salata yedik amca ile',
        hizKontrolu: false,
      );
      final sonuc2 = ModerasyonServisi.kontrolEt(
        'Bugun biraz sikinti var ama hamdolsun',
        hizKontrolu: false,
      );

      expect(sonuc1.izinli, isTrue);
      expect(sonuc2.izinli, isTrue);
    });

    test('Harf oyunlu hakaret ve reklam baglantilari engellenir', () {
      final kufur = ModerasyonServisi.kontrolEt(
        's.a.l.a.k herif',
        hizKontrolu: false,
      );
      final link = ModerasyonServisi.kontrolEt(
        'Hemen tikla https://spam-ornek.com',
        hizKontrolu: false,
      );

      expect(kufur.izinli, isFalse);
      expect(link.izinli, isFalse);
    });
  });

  group('Ana uygulama ve ekran smoke testleri', () {
    testWidgets('VakitApp acilir ve 5 alt sekme gorunur', (tester) async {
      await tester.pumpWidget(const VakitApp());
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
    });

    testWidgets('Temel ekranlar kucuk ekran + koyu tema + %130 yazi boyutunda cokmez',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ekranlar = <Widget>[
        VakitlerEkrani(koyuMod: true, onTemaDegistir: () {}),
        const KuranEkrani(),
        const DualarEkrani(),
        const KazaEkrani(),
        const KibleEkrani(),
        AyarlarEkrani(
          koyuMod: true,
          onTemaDegistir: () {},
          mevcutSehir: 'Bandırma',
          onSehirSecildi: (_, _, _) {},
        ),
        const TakvimEkrani(lat: 40.3522, lng: 27.9767, sehirAdi: 'Bandırma'),
        const NamazRehberiEkrani(),
        const EsmaVeGunlerEkrani(),
        const ZekatEkrani(),
        const OtuzIkiFarzEkrani(),
        const PeygamberlerEkrani(),
        const TecvidRehberiEkrani(),
        const HikayelerEkrani(),
        const CamiForumEkrani(sehirAdi: 'Bandırma'),
        const SaatModuEkrani(lat: 40.3522, lng: 27.9767, sehirAdi: 'Bandırma'),
        const RamazanVeIbadetEkrani(lat: 40.3522, lng: 27.9767, sehirAdi: 'Bandırma'),
      ];

      for (final ekran in ekranlar) {
        await tester.pumpWidget(
          _testCercevesi(child: ekran, koyu: true, yaziOlcegi: 1.30),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(Scaffold), findsAtLeastNWidgets(1));
      }
    });
  });

  group('Kelime zamanlama ve Yedekleme testleri', () {
    test('KelimeSegmenti dogru milisaniyede aktif kelimeyi bulur', () {
      const ayet = AyetZamanlama(
        ayetAnahtari: '36:1',
        baslangicMs: 0,
        bitisMs: 2000,
        kelimeler: [
          KelimeSegmenti(kelimeIndex: 1, baslangicMs: 0, bitisMs: 900),
          KelimeSegmenti(kelimeIndex: 2, baslangicMs: 901, bitisMs: 1900),
        ],
      );
      expect(ayet.aktifKelimeIndex(500), 1);
      expect(ayet.aktifKelimeIndex(1200), 2);
      expect(ayet.aktifKelimeIndex(2500), isNull);
    });

    test('YedeklemeServisi JSON disa ve ice aktarir', () async {
      final jsonStr = await YedeklemeServisi.yedekOlustur();
      final (ok, _) = await YedeklemeServisi.yedekGeriYukle(jsonStr);
      expect(ok, isTrue);
    });
  });

}
