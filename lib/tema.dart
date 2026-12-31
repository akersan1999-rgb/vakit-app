import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Huzur Vakti tek merkezli tasarım ve tema sistemi.
/// Renk paleti: Derin Zümrüt (#0B3D2E), Sıcak Altın (#C59B27), Ferah Krem (#FAF6EE).
final ValueNotifier<String> temaPaletiNotifier = ValueNotifier<String>('zumrut');
final ValueNotifier<bool> animasyonlarAktifNotifier = ValueNotifier<bool>(true);

final ValueNotifier<String> dilNotifier = ValueNotifier<String>('tr');

/// Çoklu Dil (TR / EN / AR) ve Arapça RTL düzen servisi.
class DilServisi {
  DilServisi._();

  static const String _prefKey = 'uygulama_dili_v1';

  static String get kod => dilNotifier.value;
  static bool get isRtl => dilNotifier.value == 'ar';
  static Locale get locale => Locale(dilNotifier.value);

  static Future<void> yukle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = prefs.getString(_prefKey) ?? 'tr';
      if (k == 'tr' || k == 'en' || k == 'ar') {
        dilNotifier.value = k;
      }
    } catch (_) {}
  }

  static Future<void> degistir(String yeniKod) async {
    if (yeniKod != 'tr' && yeniKod != 'en' && yeniKod != 'ar') return;
    dilNotifier.value = yeniKod;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, yeniKod);
    } catch (_) {}
  }

  static String dilAdi(String k) {
    switch (k) {
      case 'en':
        return 'English';
      case 'ar':
        return 'العربية';
      default:
        return 'Türkçe';
    }
  }

  static const Map<String, Map<String, String>> _sozluk = {
    'app_title': {'tr': 'Huzur Vakti', 'en': 'Huzur Vakti', 'ar': 'وقت السكينة'},
    'nav_vakitler': {'tr': 'Vakitler', 'en': 'Prayers', 'ar': 'المواقيت'},
    'nav_kuran': {'tr': "Kur'an", 'en': 'Quran', 'ar': 'القرآن'},
    'nav_dualar': {'tr': 'Dualar', 'en': 'Duas', 'ar': 'الأدعية'},
    'nav_kaza': {'tr': 'Kaza', 'en': 'Qada', 'ar': 'القضاء'},
    'nav_kible': {'tr': 'Kıble', 'en': 'Qibla', 'ar': 'القبلة'},
    'grp_ibadet': {'tr': 'İbadet & Vakitler', 'en': 'Worship & Times', 'ar': 'العبادة والمواقيت'},
    'grp_ilim': {'tr': 'İlim & Rehber', 'en': 'Learning & Guide', 'ar': 'العلم والدليل'},
    'grp_maneviyat': {'tr': 'Maneviyat, Hadis & Arşiv', 'en': 'Spirituality & Hadith', 'ar': 'الروحانيات والحديث'},
    'menu_yasin': {'tr': 'Yâsîn-i Şerif', 'en': 'Surah Yasin', 'ar': 'سورة يس'},
    'menu_elifba': {'tr': 'Elif Bâ', 'en': 'Elif Ba', 'ar': 'ألف باء'},
    'menu_hadisler': {'tr': 'Hadisler', 'en': 'Hadiths', 'ar': 'الأحاديث'},
    'menu_namaz': {'tr': 'Namaz', 'en': 'Prayer Guide', 'ar': 'دليل الصلاة'},
    'menu_32farz': {'tr': '32 Farz', 'en': '32 Fard', 'ar': '٣٢ فرضاً'},
    'menu_tecvid': {'tr': 'Tecvid', 'en': 'Tajweed', 'ar': 'التجويد'},
    'menu_zekat': {'tr': 'Zekât', 'en': 'Zakat', 'ar': 'الزكاة'},
    'menu_mevlid': {'tr': 'Mevlid & Cenaze', 'en': 'Mawlid & Duas', 'ar': 'المولد والأدعية'},
    'menu_kissalar': {'tr': 'Kıssalar', 'en': 'Stories', 'ar': 'القصص'},
    'menu_esma': {'tr': 'Esma & Günler', 'en': '99 Names', 'ar': 'الأسماء الحسنى'},
    'vakit_imsak': {'tr': 'İmsak', 'en': 'Fajr', 'ar': 'الفجر'},
    'vakit_gunes': {'tr': 'Güneş', 'en': 'Sunrise', 'ar': 'الشروق'},
    'vakit_ogle': {'tr': 'Öğle', 'en': 'Dhuhr', 'ar': 'الظهر'},
    'vakit_ikindi': {'tr': 'İkindi', 'en': 'Asr', 'ar': 'العصر'},
    'vakit_aksam': {'tr': 'Akşam', 'en': 'Maghrib', 'ar': 'المغرب'},
    'vakit_yatsi': {'tr': 'Yatsı', 'en': 'Isha', 'ar': 'العشاء'},
    'bildirim_siradaki': {'tr': 'Sıradaki', 'en': 'Next', 'ar': 'التالي'},
    'bildirim_kalan': {'tr': 'Kalan', 'en': 'Left', 'ar': 'المتبقي'},
    'bildirim_vakit_girdi': {'tr': 'vakti girdi', 'en': 'time has started', 'ar': 'حان الآن وقت صلاة'},
    'bildirim_dakika_kaldi': {'tr': 'dakika kaldı', 'en': 'minutes left', 'ar': 'دقيقة متبقية'},
    'bildirim_test_baslik': {'tr': 'Huzur Vakti • Test Bildirimi', 'en': 'Huzur Vakti • Test Notification', 'ar': 'وقت السكينة • إشعار تجريبي'},
    'bildirim_test_govde': {'tr': 'Seçili bildirim sesi ve vakit uyarıları sorunsuz çalışıyor.', 'en': 'Prayer notifications and alert sounds are working properly.', 'ar': 'إشعارات الصلاة والأصوات تعمل بشكل سليم.'},
    'dil_secimi': {'tr': 'Uygulama Dili', 'en': 'App Language', 'ar': 'لغة التطبيق'},
    'dil_alt': {'tr': 'Türkçe, İngilizce veya Arapça (sağdan sola)', 'en': 'Turkish, English, or Arabic (RTL)', 'ar': 'التركية أو الإنجليزية أو العربية (من اليمين لليسار)'},
    'profil_baslik': {'tr': 'Profilim & Manevi Takip', 'en': 'My Profile & Progress', 'ar': 'ملفي الشخصي والتقدم'},
    'ogrenme_ilerlemesi': {'tr': 'Öğrenme İlerlemesi', 'en': 'Learning Progress', 'ar': 'تقدم التعلم'},
    'kaydedilenler': {'tr': 'Kaydedilenler & Kısayollar', 'en': 'Saved & Shortcuts', 'ar': 'المحفوظات والاختصارات'},
    'hizli_ayarlar': {'tr': 'Hızlı Ayarlar (Dil & Tema)', 'en': 'Quick Settings (Language & Theme)', 'ar': 'الإعدادات السريعة (اللغة والمظهر)'},
    'tema_modu': {'tr': 'Koyu Tema', 'en': 'Dark Theme', 'ar': 'الوضع الداكن'},
    'tekrar_dene': {'tr': 'Tekrar Dene', 'en': 'Try Again', 'ar': 'إعادة المحاولة'},
    'yukleniyor': {'tr': 'Yükleniyor...', 'en': 'Loading...', 'ar': 'جاري التحميل...'},
  };

  static String t(String anahtar) {
    final map = _sozluk[anahtar];
    if (map == null) return anahtar;
    return map[kod] ?? map['tr'] ?? anahtar;
  }
}


class HuzurTema {
  HuzurTema._();

  static const Color zumrutKoyu = Color(0xFF0B3D2E);
  static const Color zumrutOrta = Color(0xFF0E5A45);
  static const Color zumrutAcik = Color(0xFFE5C158);
  static const Color altin = Color(0xFFC59B27);
  static const Color altinParlak = Color(0xFFE5C158);
  static const Color kremZemin = Color(0xFFFAF6EE);
  static const Color kremKart = Color(0xFFFFFFFF);
  static const Color geceZemin = Color(0xFF071A15);
  static const Color geceKart = Color(0xFF0E2A22);
  static const Color geceKenar = Color(0xFF1E3F35);

  static const List<(String kod, String ad, Color anaRenk, Color vurguRenk)> temaStilleri = [
    ('zumrut', 'Osmanlı Zümrüt', Color(0xFF0B3D2E), Color(0xFFE5C158)),
    ('safir', 'Medine Safir', Color(0xFF0F2C4C), Color(0xFFE5C158)),
    ('kehribar', 'Kudüs Kehribar', Color(0xFF523418), Color(0xFFE5B84B)),
    ('yakut', 'Endülüs Bordo', Color(0xFF4E1626), Color(0xFFE5C158)),
  ];

  /// Seçili tema paletine göre tüm ekranlarda ortak kullanılacak ana koyu gradyan.
  static List<Color> anaGradyan([String? stil]) {
    switch (stil ?? temaPaletiNotifier.value) {
      case 'safir':
        return const [Color(0xFF13365D), Color(0xFF091B30)];
      case 'kehribar':
        return const [Color(0xFF5A391B), Color(0xFF2B1A0C)];
      case 'yakut':
        return const [Color(0xFF5B1B2E), Color(0xFF2B0B15)];
      default:
        return const [Color(0xFF0E4537), Color(0xFF08261E)];
    }
  }

  /// Seçili tema paletine göre koyu mod kart zemini.
  static Color aktifKoyuKart([String? stil]) {
    switch (stil ?? temaPaletiNotifier.value) {
      case 'safir':
        return const Color(0xFF0E2038);
      case 'kehribar':
        return const Color(0xFF281C11);
      case 'yakut':
        return const Color(0xFF2A1018);
      default:
        return geceKart;
    }
  }

  static ThemeData acikTemaStili(String stil) {
    if (stil == 'zumrut') return acikTema;
    final es = temaStilleri.firstWhere(
      (e) => e.$1 == stil,
      orElse: () => temaStilleri.first,
    );
    final base = acikTema;
    final cs = ColorScheme.fromSeed(
      seedColor: es.$3,
      primary: es.$3,
      secondary: es.$4,
      surface: kremZemin,
      brightness: Brightness.light,
    ).copyWith(
      surfaceContainerLowest: kremKart,
      surfaceContainerLow: const Color(0xFFF5EFE3),
      surfaceContainer: const Color(0xFFEFE7D6),
      surfaceContainerHighest: const Color(0xFFE6DCC8),
      outlineVariant: const Color(0xFFD6C8AA),
    );
    return base.copyWith(
      colorScheme: cs,
      appBarTheme: base.appBarTheme.copyWith(foregroundColor: es.$3),
    );
  }

  static ThemeData koyuTemaStili(String stil) {
    if (stil == 'zumrut') return koyuTema;
    final es = temaStilleri.firstWhere(
      (e) => e.$1 == stil,
      orElse: () => temaStilleri.first,
    );
    final zemin = stil == 'safir'
        ? const Color(0xFF071324)
        : (stil == 'kehribar'
            ? const Color(0xFF18110B)
            : const Color(0xFF1A0910));
    final kart = stil == 'safir'
        ? const Color(0xFF0E2038)
        : (stil == 'kehribar'
            ? const Color(0xFF281C11)
            : const Color(0xFF2A1018));
    final base = koyuTema;
    final cs = ColorScheme.fromSeed(
      seedColor: es.$3,
      primary: es.$4,
      secondary: es.$4,
      surface: zemin,
      brightness: Brightness.dark,
    ).copyWith(
      surfaceContainerLowest: zemin,
      surfaceContainerLow: kart,
      surfaceContainer: kart,
      surfaceContainerHighest: kart,
    );
    return base.copyWith(
      colorScheme: cs,
      scaffoldBackgroundColor: zemin,
    );
  }

  static ThemeData get acikTema {
    final scheme = ColorScheme.fromSeed(
      seedColor: zumrutKoyu,
      primary: zumrutKoyu,
      secondary: altin,
      surface: kremZemin,
      brightness: Brightness.light,
    ).copyWith(
      surfaceContainerLowest: kremKart,
      surfaceContainerLow: const Color(0xFFF5EFE3),
      surfaceContainer: const Color(0xFFEFE7D6),
      surfaceContainerHighest: const Color(0xFFE6DCC8),
      outlineVariant: const Color(0xFFD6C8AA),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: kremZemin,
      splashFactory: InkRipple.splashFactory,
      splashColor: const Color(0xFFE5C158).withValues(alpha: 0.14),
      highlightColor: const Color(0xFFE5C158).withValues(alpha: 0.06),
      listTileTheme: const ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: zumrutKoyu,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: kremKart,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: altin.withValues(alpha: 0.22)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: kremKart,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: altin.withValues(alpha: 0.30)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF6F1E5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: altin.withValues(alpha: 0.30)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: altin.withValues(alpha: 0.28)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: zumrutKoyu, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 10,
        backgroundColor: const Color(0xFF0E3B2C),
        contentTextStyle: const TextStyle(
          color: Color(0xFFFDFBF7),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        actionTextColor: altinParlak,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: altinParlak.withValues(alpha: 0.55), width: 1.2),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        dismissDirection: DismissDirection.horizontal,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: kremKart,
        indicatorColor: zumrutKoyu.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? zumrutKoyu : const Color(0xFF4F635C),
          );
        }),
      ),
    );
  }

  static ThemeData get koyuTema {
    final scheme = ColorScheme.fromSeed(
      seedColor: zumrutKoyu,
      secondary: altinParlak,
      brightness: Brightness.dark,
    ).copyWith(
      primary: zumrutAcik,
      secondary: altinParlak,
      surface: geceZemin,
      onSurface: const Color(0xFFF5F8F6),
      onSurfaceVariant: const Color(0xFFCADBD4),
      surfaceContainerLowest: const Color(0xFF060F0D),
      surfaceContainerLow: const Color(0xFF0D1B17),
      surfaceContainer: geceKart,
      surfaceContainerHighest: const Color(0xFF193029),
      outlineVariant: geceKenar,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: geceZemin,
      splashFactory: InkRipple.splashFactory,
      splashColor: const Color(0xFFE5C158).withValues(alpha: 0.14),
      highlightColor: const Color(0xFFE5C158).withValues(alpha: 0.06),
      listTileTheme: const ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFF5F8F6),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: geceKart,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: altinParlak.withValues(alpha: 0.22)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF0E231D),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: const Color(0xFFE5C158).withValues(alpha: 0.32),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0B1C17),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: const Color(0xFFE5C158).withValues(alpha: 0.28),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: const Color(0xFFE5C158).withValues(alpha: 0.25),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFE5C158),
            width: 1.6,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 12,
        backgroundColor: const Color(0xFF102C24),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF5F8F6),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        actionTextColor: altinParlak,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: altinParlak.withValues(alpha: 0.55), width: 1.2),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        dismissDirection: DismissDirection.horizontal,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? geceZemin : const Color(0xFF9EB5AD)),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? altinParlak : const Color(0xFF1E3F35)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: altinParlak,
        unselectedLabelColor: Color(0xFF9EB5AD),
        indicatorColor: altinParlak,
      ),
      chipTheme: ChipThemeData(
        selectedColor: altinParlak.withValues(alpha: 0.22),
        checkmarkColor: altinParlak,
        side: BorderSide(color: altinParlak.withValues(alpha: 0.25)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0B1915),
        indicatorColor: altinParlak.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? altinParlak : const Color(0xFF9EB5AD),
          );
        }),
      ),
    );
  }

  /// Vakte göre değişen canlı gökyüzü geçişi (İmsak, Güneş, Öğle, İkindi, Akşam, Yatsı).
  static LinearGradient vakteGoreGokyuzu(String vakitAdi, {required bool koyu}) {
    final v = vakitAdi.toLowerCase();
    if (v.contains('imsak') || v.contains('sabah')) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: koyu
            ? const [Color(0xFF0A1628), Color(0xFF12323D), Color(0xFF2B3E38)]
            : const [Color(0xFF14284B), Color(0xFF1D4E56), Color(0xFF8C6D3F)],
      );
    }
    if (v.contains('güneş') || v.contains('gunes')) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: koyu
            ? const [Color(0xFF1A2924), Color(0xFF2E4738), Color(0xFF5A4924)]
            : const [Color(0xFF0E4D3A), Color(0xFF28735B), Color(0xFFC59B27)],
      );
    }
    if (v.contains('öğle') || v.contains('ogle')) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: koyu
            ? const [Color(0xFF0B2B22), Color(0xFF124638), Color(0xFF1A5A48)]
            : const [Color(0xFF0B4635), Color(0xFF136850), Color(0xFF2E8B6E)],
      );
    }
    if (v.contains('ikindi')) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: koyu
            ? const [Color(0xFF162C24), Color(0xFF2F4A38), Color(0xFF6B5323)]
            : const [Color(0xFF0E4836), Color(0xFF3E6B48), Color(0xFFB8892B)],
      );
    }
    if (v.contains('akşam') || v.contains('aksam')) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: koyu
            ? const [Color(0xFF0C1D24), Color(0xFF17362E), Color(0xFF4A3520)]
            : const [Color(0xFF13293D), Color(0xFF1B4332), Color(0xFF9E5A2B)],
      );
    }
    // Yatsı / Gece
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF06110E), Color(0xFF0B2620), Color(0xFF12362C)],
    );
  }
}

/// Selçuklu sekiz köşeli yıldız geometrik arka plan deseni (insan/figür tasviri içermez).
class GeometrikDesenPainter extends CustomPainter {
  final Color renk;
  final double boyut;

  const GeometrikDesenPainter({
    this.renk = const Color(0x18E5C158),
    this.boyut = 56,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final adim = boyut;
    for (double y = 0; y < size.height + adim; y += adim) {
      for (double x = 0; x < size.width + adim; x += adim) {
        _yildizCiz(canvas, Offset(x, y), adim * 0.34, paint);
      }
    }
  }

  void _yildizCiz(Canvas canvas, Offset merkez, double r, Paint paint) {
    final path = Path();
    const kose = 8;
    for (int i = 0; i < kose * 2; i++) {
      final aci = (i * math.pi) / kose;
      final yaricap = i.isEven ? r : r * 0.45;
      final px = merkez.dx + yaricap * math.cos(aci);
      final py = merkez.dy + yaricap * math.sin(aci);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant GeometrikDesenPainter oldDelegate) =>
      oldDelegate.renk != renk || oldDelegate.boyut != boyut;
}

/// Yumuşak animasyonlu, dokunma tepkili, altın ince çerçeveli standart Huzur Vakti kartı.
class HuzurKart extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool vurgulu;
  final VoidCallback? onTap;

  const HuzurKart({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.vurgulu = false,
    this.onTap,
  });

  @override
  State<HuzurKart> createState() => _HuzurKartState();
}

class _HuzurKartState extends State<HuzurKart> {
  bool _basili = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final zemin = widget.vurgulu
        ? (koyu ? Color.alphaBlend(cs.primary.withValues(alpha: 0.08), cs.surfaceContainerLow) : const Color(0xFFFDF8EA))
        : (koyu ? cs.surfaceContainerLow : HuzurTema.kremKart);
    final kenar = widget.vurgulu
        ? cs.secondary.withValues(alpha: koyu ? 0.65 : 0.75)
        : cs.outlineVariant.withValues(alpha: koyu ? 0.45 : 0.55);

    final animAcik = animasyonlarAktifNotifier.value;
    final icerik = Container(
      clipBehavior: Clip.antiAlias,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: zemin,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kenar, width: widget.vurgulu ? 1.35 : 1.0),
      ),
      child: widget.child,
    );

    if (widget.onTap == null) return icerik;
    final tiklanabilir = Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onHighlightChanged: animAcik
            ? (v) {
                if (mounted && _basili != v) setState(() => _basili = v);
              }
            : null,
        onTap: widget.onTap,
        child: icerik,
      ),
    );
    if (!animAcik) return tiklanabilir;
    return AnimatedScale(
      scale: _basili ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: tiklanabilir,
    );
  }
}

/// Akıcı giriş animasyonu (yumuşak opaklık + yukarı süzülme).
class HuzurGirisAnim extends StatelessWidget {
  final Widget child;
  final int gecikmeMs;

  const HuzurGirisAnim({
    super.key,
    required this.child,
    this.gecikmeMs = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (!animasyonlarAktifNotifier.value) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 380 + gecikmeMs.clamp(0, 360)),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 14),
          child: c,
        ),
      ),
      child: child,
    );
  }
}
