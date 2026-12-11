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
  static const String _sistemKanalId = 'huzur_vakti_sistem_v2';

  static AndroidNotificationDetails _kanalDetay(bool ozelSes) {
    if (ozelSes) {
      return const AndroidNotificationDetails(
        _ozelKanalId,
        'Huzur Vakti Sesli Bildirimler',
        channelDescription: 'Özel huzur sesiyle namaz vakti ve hatırlatma bildirimleri',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound('ezan_bildirim'),
        audioAttributesUsage: AudioAttributesUsage.notification,
      );
    }
    return const AndroidNotificationDetails(
      _sistemKanalId,
      'Namaz Vakti (Sistem Sesi)',
      channelDescription: 'Telefonun varsayılan bildirim sesiyle vakit bildirimleri',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
  }

  static Future<void> baslat() async {
    if (_baslatildi) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const androidAyar = AndroidInitializationSettings('@mipmap/ic_launcher');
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
        description: 'Özel huzur sesiyle namaz vakti ve hatırlatma bildirimleri',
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

    _baslatildi = true;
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
    await _plugin.cancelAll();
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

      // (vakitAdi, girisZamani, cikanVakit, girisBildirimiGonder)
      final liste = [
        ('İmsak', vakitler.fajr, 'Yatsı', true),
        ('Güneş', vakitler.sunrise, 'Sabah', false),
        ('Öğle', vakitler.dhuhr, null, true),
        ('İkindi', vakitler.asr, 'Öğle', true),
        ('Akşam', vakitler.maghrib, 'İkindi', true),
        ('Yatsı', vakitler.isha, 'Akşam', true),
      ];

      for (final (ad, zaman, cikan, girisGonder) in liste) {
        // 1) Vakit girişi bildirimi (tam vaktinde)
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

        // 2) Vakit öncesi / çıkış uyarısı (5, 10, 15, 30 dk önce seçiliyse)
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
