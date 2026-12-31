import 'dart:ui' show Color;
import 'package:adhan/adhan.dart';
import 'diyanet_vakit_servisi.dart';
import 'tema.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class BildirimServisi {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _baslatildi = false;

  static const String _ozelKanalId = 'huzur_vakti_sesli_v3';
  static const String _neyKanalId = 'huzur_vakti_ney_v3';
  static const String _sabahKanalId = 'huzur_vakti_sabah_v3';
  static const String _gongKanalId = 'huzur_vakti_gong_v3';
  static const String _sistemKanalId = 'huzur_vakti_sistem_v3';
  static const String _sessizKanalId = 'huzur_vakti_sessiz_v3';
  static const String _sabitKanalId = 'huzur_vakti_sabit_v3';
  static const int _sabitBildirimId = 777;
  static const String _forumKanalId = 'huzur_vakti_forum_v1';

  static const List<(String kod, String ad)> sesProfilleri = [
    ('ezan_bildirim', 'Huzur Ezan Uyarısı (Varsayılan)'),
    ('ney_huzur', 'Hicaz Ney Huzur Tonu'),
    ('sabah_uyari', 'Seher / Sabah Sesi'),
    ('kisa_gong', 'Zarif Kısa Zil'),
    ('sistem', 'Telefon Varsayılan Sesi'),
    ('sessiz', 'Sessiz (Yalnızca Titreşim)'),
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
    if (p == 'sessiz') {
      return const AndroidNotificationDetails(
        _sessizKanalId,
        'Namaz Vakti (Sessiz / Titreşim)',
        channelDescription: 'Ses çalmadan yalnızca titreşimli vakit bildirimi',
        icon: 'ic_stat_huzur',
        color: Color(0xFF0B5D4B),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false,
        enableVibration: true,
        visibility: NotificationVisibility.public,
      );
    }
    if (p == 'sistem' || !ozelSes) {
      return const AndroidNotificationDetails(
        _sistemKanalId,
        'Namaz Vakti (Sistem Sesi)',
        channelDescription:
            'Telefon ve Wear OS akıllı saat için varsayılan sesli vakit bildirimleri',
        icon: 'ic_stat_huzur',
        color: Color(0xFF0B5D4B),
        importance: Importance.high,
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
          'Telefon ve Wear OS akıllı saat için sesli vakit bildirimleri',
      icon: 'ic_stat_huzur',
      color: const Color(0xFF0B5D4B),
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      sound: RawResourceAndroidNotificationSound(rawAd),
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
  }

  /// Cami Forumu yeni mesaj ve yanıt bildirimini anında gösterir.
  static Future<void> forumBildirimiGoster({
    required int id,
    required String baslik,
    required String icerik,
  }) async {
    try {
      await baslat();
      const androidDetay = AndroidNotificationDetails(
        _forumKanalId,
        'Cami Forumu Bildirimleri',
        channelDescription: 'Yeni cami forumu mesajları ve yanıt bildirimleri',
        icon: 'ic_stat_huzur',
        color: Color(0xFF0B5D4B),
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
      );
      await _plugin.show(
        id: 8000 + (id.abs() % 900),
        title: DilServisi.kod == 'tr' ? baslik : '$ad • $vakitOnce ${DilServisi.t('bildirim_dakika_kaldi')}',
        body: icerik,
        notificationDetails: const NotificationDetails(android: androidDetay),
      );
    } catch (_) {}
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
        importance: Importance.high,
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
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _sabitKanalId,
        'Durum Çubuğu Vakit Kartı',
        description: 'İsteğe bağlı sessiz sabit vakit özeti',
        importance: Importance.min,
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
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound(rawAd),
        ),
      );
    }
    _baslatildi = true;
  }

  /// İsteğe bağlı (varsayılan kapalı) sessiz sabit vakit kartı.
  /// Negatif kronometre hatası yapmaması için sade metin gösterir.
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

    final baslik = '${DilServisi.t('bildirim_siradaki')}: $siradakiAd • $siradakiSaat';
    final altBilgi = '$sehir • ${DilServisi.t('bildirim_kalan')}: $kalanMetin';

    final detay = NotificationDetails(
      android: AndroidNotificationDetails(
        _sabitKanalId,
        'Durum Çubuğu Vakit Kartı',
        channelDescription: 'İsteğe bağlı sessiz sabit vakit özeti',
        icon: 'ic_stat_huzur',
        color: const Color(0xFF0B5D4B),
        importance: Importance.min,
        priority: Priority.min,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        silent: true,
        playSound: false,
        enableVibration: false,
        showWhen: false,
        usesChronometer: false,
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
      title: DilServisi.t('bildirim_test_baslik'),
      body: sesOzel
          ? DilServisi.t('bildirim_test_govde')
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
    for (int i = 100; i < 260; i++) {
      await _plugin.cancel(id: i);
    }
    if (!aktif) return 0;

    final prefs = await SharedPreferences.getInstance();
    final sesOzel = ozelSes ?? (prefs.getBool('bildirim_ozel_ses') ?? true);
    final detay = NotificationDetails(android: _kanalDetay(sesOzel));

    final imsakAcik = prefs.getBool('bildirim_vakit_imsak') ?? true;
    final gunesAcik = prefs.getBool('bildirim_vakit_gunes') ?? false;
    final ogleAcik = prefs.getBool('bildirim_vakit_ogle') ?? true;
    final ikindiAcik = prefs.getBool('bildirim_vakit_ikindi') ?? true;
    final aksamAcik = prefs.getBool('bildirim_vakit_aksam') ?? true;
    final yatsiAcik = prefs.getBool('bildirim_vakit_yatsi') ?? true;

    // 60 saniye güvenlik payı: uygulama açılışında veya geçmiş dakikalarda anlık bildirim atmaz.
    final enErken = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 60));
    int id = 100;
    int planlanan = 0;

    // Ana ekran, widget ve saatle AYNI vakit kaynağını (DiyanetVakitServisi) kullanır.
    // Uygulama birkaç gün açılmasa da bildirimler sürsün (10 günlük planlama).
    for (int gun = 0; gun < 10; gun++) {
      final tarih = DateTime.now().add(Duration(days: gun));
      final gunVakit = await DiyanetVakitServisi.bugununVakitleriniGetir(
        lat: lat,
        lng: lng,
        tarih: tarih,
      );

      final liste = [
        ('imsak', DilServisi.t('vakit_imsak'), gunVakit.imsak, imsakAcik, true),
        ('gunes', DilServisi.t('vakit_gunes'), gunVakit.gunes, gunesAcik, false),
        ('ogle', DilServisi.t('vakit_ogle'), gunVakit.ogle, ogleAcik, true),
        ('ikindi', DilServisi.t('vakit_ikindi'), gunVakit.ikindi, ikindiAcik, true),
        ('aksam', DilServisi.t('vakit_aksam'), gunVakit.aksam, aksamAcik, true),
        ('yatsi', DilServisi.t('vakit_yatsi'), gunVakit.yatsi, yatsiAcik, true),
      ];

      for (final (anahtar, ad, zaman, vakitAcik, girisGonder) in liste) {
        if (!vakitAcik) continue;

        final vakitSes = prefs.getString('bildirim_ses_$anahtar');
        final vakitOnce = prefs.getInt('bildirim_once_$anahtar') ?? onceDakika;
        final vakitDetay = vakitSes != null
            ? NotificationDetails(
                android: _kanalDetay(vakitSes != 'sistem', profil: vakitSes),
              )
            : detay;

        if (girisGonder) {
          final tzGiris = tz.TZDateTime.from(zaman, tz.local);
          if (tzGiris.isAfter(enErken)) {
            await _plugin.zonedSchedule(
              id: id++,
              title: DilServisi.kod == 'ar' ? '${DilServisi.t('bildirim_vakit_girdi')} $ad' : '$ad ${DilServisi.t('bildirim_vakit_girdi')}',
              body: '$ad namazı vakti girdi. Hayırlı ibadetler.',
              scheduledDate: tzGiris,
              notificationDetails: vakitDetay,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            planlanan++;
          }
        }

        if (vakitOnce > 0) {
          final onceZaman = zaman.subtract(Duration(minutes: vakitOnce));
          final tzOnce = tz.TZDateTime.from(onceZaman, tz.local);
          if (tzOnce.isAfter(enErken)) {
            final baslik = ad == 'Güneş'
                ? 'Sabah Namazı Vakti Çıkıyor'
                : '$ad Vaktine $vakitOnce dk Kaldı';
            final mesaj = ad == 'Güneş'
                ? 'Güneş doğmasına ve sabah namazı vaktinin çıkmasına $vakitOnce dakika kaldı.'
                : '$ad namazı vaktinin girmesine $vakitOnce dakika kaldı.';
            await _plugin.zonedSchedule(
              id: id++,
              title: baslik,
              body: mesaj,
              scheduledDate: tzOnce,
              notificationDetails: vakitDetay,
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
