import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vakit_app/ayarlar_ekrani.dart';
import 'package:vakit_app/cami_forum_ekrani.dart';
import 'package:vakit_app/camiler_ekrani.dart';
import 'package:vakit_app/diyanet_vakit_servisi.dart';
import 'package:vakit_app/dualar_ekrani.dart';
import 'package:vakit_app/esma_ve_gunler.dart';
import 'package:vakit_app/hikayeler_ekrani.dart';
import 'package:vakit_app/kaza_ekrani.dart';
import 'package:vakit_app/kible_ekrani.dart';
import 'package:vakit_app/kuran_ekrani.dart';
import 'package:vakit_app/main.dart';
import 'package:vakit_app/namaz_rehberi_ekrani.dart';
import 'package:vakit_app/otuz_iki_farz_ekrani.dart';
import 'package:vakit_app/peygamberler_ekrani.dart';
import 'package:vakit_app/saat_modu_ekrani.dart';
import 'package:vakit_app/takvim_ekrani.dart';
import 'package:vakit_app/tecvid_rehberi_ekrani.dart';
import 'package:vakit_app/zekat_ekrani.dart';

const String _profil = String.fromEnvironment(
  'TEST_PROFILE',
  defaultValue: 'acik_buyuk',
);
const bool _koyuTema = bool.fromEnvironment(
  'TEST_DARK',
  defaultValue: false,
);
const String _yaziOlcegiStr = String.fromEnvironment(
  'TEST_TEXT_SCALE',
  defaultValue: '1.0',
);

Widget _ekranSarmalayici({
  required Widget child,
  required bool koyu,
  required double yaziOlcegi,
}) {
  return MaterialApp(
    title: 'Huzur Vakti',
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
      ).copyWith(
        primary: const Color(0xFF5EEAD4),
        onSurface: const Color(0xFFF5F8F6),
        onSurfaceVariant: const Color(0xFFD2E0DA),
        surface: const Color(0xFF0D1512),
        surfaceContainerHighest: const Color(0xFF1A2622),
        outlineVariant: const Color(0xFF354A42),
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
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final double yaziOlcegi = double.tryParse(_yaziOlcegiStr) ?? 1.0;

  testWidgets('Tum ekranlarin ekran goruntulerini al ($_profil)', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sehir_adi', 'Bandırma');
    await prefs.setDouble('sehir_lat', 40.3522);
    await prefs.setDouble('sehir_lng', 27.9767);
    await prefs.setBool('koyu_tema', _koyuTema);
    await DiyanetVakitServisi.onbellekYukle();

    final ekranListesi = <(String ad, Widget widget)>[
      ('01_vakitler', VakitlerEkrani(koyuMod: _koyuTema, onTemaDegistir: () {})),
      ('02_kuran', const KuranEkrani()),
      ('03_dualar', const DualarEkrani()),
      ('04_kaza', const KazaEkrani()),
      ('05_kible', const KibleEkrani()),
      (
        '06_ayarlar',
        AyarlarEkrani(
          koyuMod: _koyuTema,
          onTemaDegistir: () {},
          mevcutSehir: 'Bandırma',
          onSehirSecildi: (_, _, _) {},
        ),
      ),
      ('07_takvim', const TakvimEkrani(lat: 40.3522, lng: 27.9767, sehirAdi: 'Bandırma')),
      ('08_namaz_rehberi', const NamazRehberiEkrani()),
      ('09_esma_ve_gunler', const EsmaVeGunlerEkrani()),
      ('10_zekat', const ZekatEkrani()),
      ('11_otuz_iki_farz', const OtuzIkiFarzEkrani()),
      ('12_peygamberler', const PeygamberlerEkrani()),
      ('13_tecvid_rehberi', const TecvidRehberiEkrani()),
      ('14_hikayeler', const HikayelerEkrani()),
      ('15_cami_forum', const CamiForumEkrani(sehirAdi: 'Bandırma')),
      ('16_saat_modu', const SaatModuEkrani(lat: 40.3522, lng: 27.9767, sehirAdi: 'Bandırma')),
      ('17_camiler', const CamilerEkrani(lat: 40.3522, lng: 27.9767)),
    ];

    final hatalar = <String>[];
    final oncekiOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      hatalar.add('${details.exceptionAsString()}');
      oncekiOnError?.call(details);
    };

    try {
      await binding.convertFlutterSurfaceToImage();

      for (final (ad, ekran) in ekranListesi) {
        await tester.pumpWidget(
          _ekranSarmalayici(
            child: ekran,
            koyu: _koyuTema,
            yaziOlcegi: yaziOlcegi,
          ),
        );
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 300));
        await binding.takeScreenshot('${_profil}_$ad');
      }
    } finally {
      FlutterError.onError = oncekiOnError;
    }

    expect(
      hatalar,
      isEmpty,
      reason: 'Ekranda tasma veya Flutter hatasi tespit edildi:\n${hatalar.join('\n')}',
    );
  });
}
