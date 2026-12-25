import 'dart:ui' show Color;
import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class BildirimServisi {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _baslatildi = false;

  static const String _ozelKanalId = 'huzur_vakti_sesli_v2';
  static const String _neyKanalId = 'huzur_vakti_ney_v2';
  static const String _sabahKanalId = 'huzur_vakti_sabah_v2';
  static const String _gongKanalId = 'huzur_vakti_gong_v2';
  static const String _sistemKanalId = 'huzur_vakti_sistem_v2';
  static const String _sabitKanalId = 'huzur_vakti_sabit_v2';
  static const int _sabitBildirimId = 777;

  static const List<(String kod, String ad)> sesProfilleri = [
    ('ezan_bildirim', 'Huzur Ezan Uyarısı (Varsayılan)'),
    ('ney_huzur', 'Hicaz Ney Huzur Tonu'),
    ('sabah_uyari', 'Seher / Sabah Sesi'),
    ('kisa_gong', 'Zarif Kısa Zil'),
    ('sistem', 'Telefon Varsayılan Sesi'),
  ];

  static String _seciliSesProfili = 'ezan_bildirim';

  static Future<void> sesProfiliAyarla(String kod) async {
    _seciliSesProfili = kod;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bildirim_ses_profili', kod);
    await prefs.setBool('bildirim_ozel_ses', kod != 'sistem');
  }

  static AndroidNotificationDetails _kanalDetay(bool ozelSes, {String? profil}) {
    final p = profil ?? (ozelSes ? _seciliSesProfili : 'sistem');
    if (p == 'sistem' || !ozelSes) {
      return const AndroidNotificationDetails(
        _sistemKanalId,
        'Namaz Vakti (Sistem Sesi)',
        channelDescription:
            'Telefon ve Samsung Watch için varsayılan sesli vakit bildirimleri',
        icon: 'ic_stat_huzur',
        color: Color(0xFF0B5D4B),
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
      );
    }
    final (kanalId, kanalAd, rawAd) = switch (p) {
      'ney_huzur' => (_neyKanalId, 'Huzur Vakti (Hicaz Ney)', 'ney_huzur'),
      'sabah_uyari' => (_sabahKanalId, 'Huzur Vakti (Seher Sesi)', 'sabah_uyari'),
      'kisa_gong' => (_gongKanalId, 'Huzur Vakti (Zarif Zil)', 'kisa_gong'),
      _ => (_ozelKanalId, 'Huzur Vakti Sesli Bildirimler', 'ezan_bildirim'),
    };
    return AndroidNotificationDetails(
      kanalId,
      kanalAd,
      channelDescription:
          'Telefon ve Samsung Galaxy Watch (Wear OS) için sesli vakit bildirimleri',
      icon: 'ic_stat_huzur',
      color: const Color(0xFF0B5D4B),
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      sound: RawResourceAndroidNotificationSound(rawAd),
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
  }

  static Future<void> baslat() async {
    if (_baslatildi) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const androidAyar = AndroidInitializationSettings('@drawable/ic_stat_huzur');
    const ayarlar = InitializationSettings(android: androidAyar);
    await _plugin.initialize(settings: ayarlar);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _ozelKanalId,
        'Huzur Vakti Sesli Bildirimler',
        description:
            'Özel huzur sesiyle namaz vakti ve hatırlatma bildirimleri',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound('ezan_bildirim'),
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _sistemKanalId,
        'Namaz Vakti (Sistem Sesi)',
        description: 'Telefonun varsayılan bildirim sesiyle vakit bildirimleri',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _sabitKanalId,
        'Kilit Ekranı Canlı Vakit Kartı',
        description:
            'Kilit ekranında ve durum çubuğunda canlı geri sayımlı vakit kartı',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    _seciliSesProfili = prefs.getString('bildirim_ses_profili') ?? 'ezan_bildirim';
    for (final (kId, kAd, rawAd) in const [
      (_neyKanalId, 'Huzur Vakti (Hicaz Ney)', 'ney_huzur'),
      (_sabahKanalId, 'Huzur Vakti (Seher Sesi)', 'sabah_uyari'),
      (_gongKanalId, 'Huzur Vakti (Zarif Zil)', 'kisa_gong'),
    ]) {
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          kId,
          kAd,
          description: 'Namaz vakti ve akıllı saat sesli bildirimi',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound(rawAd),
        ),
      );
    }
    _baslatildi = true;
  }

  /// Kilit ekranında canlı geri sayım (chronometer) ve 6 vakit özetiyle
  /// şık, sessiz, her zaman görünür vakit kartı gösterir.
  static Future<void> sabitVakitBildirimiGuncelle({
    required String sehir,
    required String siradakiAd,
    required String siradakiSaat,
    required String kalanMetin,
    required String ozetSatir,
    required bool aktif,
    DateTime? siradakiZaman,
  }) async {
    await baslat();
    if (!aktif) {
      await _plugin.cancel(id: _sabitBildirimId);
      return;
    }

    final canliKronometre =
        siradakiZaman != null && siradakiZaman.isAfter(DateTime.now());

    final baslik = '$siradakiAd  •  $siradakiSaat';
    final altBilgi = '$sehir  •  Kalan: $kalanMetin';

    final detay = NotificationDetails(
      android: AndroidNotificationDetails(
        _sabitKanalId,
        'Kilit Ekranı Canlı Vakit Kartı',
        channelDescription:
            'Kilit ekranında ve durum çubuğunda canlı geri sayımlı vakit kartı',
        icon: 'ic_stat_huzur',
        color: const Color(0xFF0B5D4B),
        colorized: true,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
        showWhen: canliKronometre,
        when: canliKronometre ? siradakiZaman.millisecondsSinceEpoch : null,
        usesChronometer: canliKronometre,
        chronometerCountDown: canliKronometre,
        subText: sehir,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(
          ozetSatir,
          contentTitle: baslik,
          summaryText: altBilgi,
        ),
      ),
    );

    await _plugin.show(
      id: _sabitBildirimId,
      title: baslik,
      body: ozetSatir,
      notificationDetails: detay,
    );
  }

  static Future<void> testBildirimiPlanla({bool? ozelSes}) async {
    await baslat();
    final prefs = await SharedPreferences.getInstance();
    final sesOzel = ozelSes ?? (prefs.getBool('bildirim_ozel_ses') ?? true);
    final hedef = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _plugin.zonedSchedule(
      id: 999,
      title: 'Huzur Vakti • Test Bildirimi',
      body: sesOzel
          ? 'Özel bildirim sesi ve vakit uyarıları sorunsuz çalışıyor.'
          : 'Sistem sesiyle vakit bildirimleri sorunsuz çalışıyor.',
      scheduledDate: hedef,
      notificationDetails: NotificationDetails(android: _kanalDetay(sesOzel)),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<int> vakitleriPlanla({
    required double lat,
    required double lng,
    required int onceDakika,
    required bool aktif,
    bool? ozelSes,
  }) async {
    await baslat();
    for (int i = 100; i < 160; i++) {
      await _plugin.cancel(id: i);
    }
    if (!aktif) return 0;

    final prefs = await SharedPreferences.getInstance();
    final sesOzel = ozelSes ?? (prefs.getBool('bildirim_ozel_ses') ?? true);
    final detay = NotificationDetails(android: _kanalDetay(sesOzel));

    final coordinates = Coordinates(lat, lng);
    final params = CalculationMethod.turkey.getParameters();
    final simdi = tz.TZDateTime.now(tz.local);
    int id = 100;
    int planlanan = 0;

    for (int gun = 0; gun < 3; gun++) {
      final tarih = DateTime.now().add(Duration(days: gun));
      final vakitler = PrayerTimes(
        coordinates,
        DateComponents.from(tarih),
        params,
      );

      final liste = [
        ('İmsak', vakitler.fajr, 'Yatsı', true),
        ('Güneş', vakitler.sunrise, 'Sabah', false),
        ('Öğle', vakitler.dhuhr, null, true),
        ('İkindi', vakitler.asr, 'Öğle', true),
        ('Akşam', vakitler.maghrib, 'İkindi', true),
        ('Yatsı', vakitler.isha, 'Akşam', true),
      ];

      for (final (ad, zaman, cikan, girisGonder) in liste) {
        if (girisGonder) {
          final tzGiris = tz.TZDateTime.from(zaman, tz.local);
          if (tzGiris.isAfter(simdi)) {
            await _plugin.zonedSchedule(
              id: id++,
              title: '$ad Vakti Girdi',
              body: '$ad namazı vakti girdi. Hayırlı ibadetler.',
              scheduledDate: tzGiris,
              notificationDetails: detay,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            planlanan++;
          }
        }

        if (onceDakika > 0) {
          final onceZaman = zaman.subtract(Duration(minutes: onceDakika));
          final tzOnce = tz.TZDateTime.from(onceZaman, tz.local);
          if (tzOnce.isAfter(simdi)) {
            final baslik = ad == 'Güneş'
                ? 'Sabah Vakti Çıkıyor'
                : '$ad Vaktine $onceDakika dk Kaldı';
            final mesaj = cikan != null
                ? '$cikan vakti $onceDakika dakika sonra çıkacak.'
                : '$ad vaktinin girmesine $onceDakika dakika kaldı.';
            await _plugin.zonedSchedule(
              id: id++,
              title: baslik,
              body: mesaj,
              scheduledDate: tzOnce,
              notificationDetails: detay,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            planlanan++;
          }
        }
      }
    }
    return planlanan;
  }
}
