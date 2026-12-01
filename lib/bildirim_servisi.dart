import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class BildirimServisi {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _baslatildi = false;

  static const _kanal = AndroidNotificationDetails(
    'vakit_bildirim_kanali',
    'Namaz Vakti Bildirimleri',
    channelDescription: 'Namaz vakti hatırlatma ve ezan bildirimleri',
    importance: Importance.max,
    priority: Priority.high,
  );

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
    _baslatildi = true;
  }

  static Future<void> testBildirimiPlanla() async {
    await baslat();
    final hedef = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _plugin.zonedSchedule(
      id: 999,
      title: 'Test Bildirimi',
      body: 'Vakit bildirimleri sorunsuz çalışıyor.',
      scheduledDate: hedef,
      notificationDetails: const NotificationDetails(android: _kanal),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<int> vakitleriPlanla({
    required double lat,
    required double lng,
    required int onceDakika,
    required bool aktif,
  }) async {
    await baslat();
    await _plugin.cancelAll();
    if (!aktif) return 0;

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
        ('İmsak', vakitler.fajr),
        ('Öğle', vakitler.dhuhr),
        ('İkindi', vakitler.asr),
        ('Akşam', vakitler.maghrib),
        ('Yatsı', vakitler.isha),
      ];

      for (final (ad, zaman) in liste) {
        final bildirimZamani =
            zaman.subtract(Duration(minutes: onceDakika));
        final tzZaman = tz.TZDateTime.from(bildirimZamani, tz.local);
        if (tzZaman.isAfter(simdi)) {
          final mesaj = onceDakika == 0
              ? '$ad vakti girdi.'
              : '$ad vaktine $onceDakika dakika kaldı.';
          await _plugin.zonedSchedule(
            id: id++,
            title: '$ad Vakti',
            body: mesaj,
            scheduledDate: tzZaman,
            notificationDetails: const NotificationDetails(android: _kanal),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
          planlanan++;
        }
      }
    }
    return planlanan;
  }
}
