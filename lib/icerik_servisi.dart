import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OzelGunPaylasimi {
  final String anahtar;
  final String baslik;
  final String arapca;
  final String mesaj;
  final String altNot;

  const OzelGunPaylasimi({
    required this.anahtar,
    required this.baslik,
    required this.arapca,
    required this.mesaj,
    required this.altNot,
  });

  factory OzelGunPaylasimi.fromJson(Map<String, dynamic> m) => OzelGunPaylasimi(
        anahtar: (m['anahtar'] ?? '').toString(),
        baslik: (m['baslik'] ?? '').toString(),
        arapca: (m['arapca'] ?? '').toString(),
        mesaj: (m['mesaj'] ?? '').toString(),
        altNot: (m['altNot'] ?? 'Huzur Vakti').toString(),
      );
}

class DiniGunKaydi {
  final String ad;
  final DateTime tarih;
  final String hicri;
  final String? paylasimAnahtar;

  const DiniGunKaydi({
    required this.ad,
    required this.tarih,
    required this.hicri,
    this.paylasimAnahtar,
  });
}

class UzakHikayeKaydi {
  final String id;
  final String kategori;
  final String baslik;
  final String altBaslik;
  final String arapcaHat;
  final String metin;
  final String ders;
  final String kaynak;
  final String sahne; // 'colHilal' | 'camiKubbe' | 'yildizliGece' | 'zeytinBahcesi'
  final String sesUrl;
  final String anlatici;

  const UzakHikayeKaydi({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.altBaslik,
    required this.arapcaHat,
    required this.metin,
    required this.ders,
    required this.kaynak,
    this.sahne = 'camiKubbe',
    this.sesUrl = '',
    this.anlatici = 'Huzur Vakti Hoca Anlatıcısı',
  });

  factory UzakHikayeKaydi.fromJson(Map<String, dynamic> m) => UzakHikayeKaydi(
        id: (m['id'] ?? '').toString(),
        kategori: (m['kategori'] ?? 'İbretlik').toString(),
        baslik: (m['baslik'] ?? '').toString(),
        altBaslik: (m['altBaslik'] ?? m['ozet'] ?? 'İnternetten Güncel Kıssa').toString(),
        arapcaHat: (m['arapcaHat'] ?? 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ').toString(),
        metin: (m['metin'] ?? m['icerik'] ?? '').toString(),
        ders: (m['ders'] ?? m['ibret'] ?? '').toString(),
        kaynak: (m['kaynak'] ?? 'Huzur Vakti Arşivi').toString(),
        sahne: (m['sahne'] ?? 'camiKubbe').toString(),
        sesUrl: (m['sesUrl'] ?? '').toString(),
        anlatici: (m['anlatici'] ?? 'Huzur Vakti Hoca Anlatıcısı').toString(),
      );
}

class UzakDuaKaydi {
  final String id;
  final String kategori;
  final String baslik;
  final String arapca;
  final String okunus;
  final String anlam;
  final String kaynak;
  final String sesUrl;

  const UzakDuaKaydi({
    required this.id,
    required this.kategori,
    required this.baslik,
    required this.arapca,
    required this.okunus,
    required this.anlam,
    required this.kaynak,
    this.sesUrl = '',
  });

  factory UzakDuaKaydi.fromJson(Map<String, dynamic> m) => UzakDuaKaydi(
        id: (m['id'] ?? '').toString(),
        kategori: (m['kategori'] ?? 'Genel').toString(),
        baslik: (m['baslik'] ?? '').toString(),
        arapca: (m['arapca'] ?? '').toString(),
        okunus: (m['okunus'] ?? '').toString(),
        anlam: (m['anlam'] ?? '').toString(),
        kaynak: (m['kaynak'] ?? '').toString(),
        sesUrl: (m['sesUrl'] ?? m['audio'] ?? '').toString(),
      );
}

/// Dualar, dini günler, günün sözleri ve önemli gün/gece paylaşımlarını
/// internetten (icerik.json) günlük olarak otomatik güncelleyen servis.
/// İnternet yoksa veya uzak dosya henüz yüklenmemişse yerleşik verileri kullanır.
class IcerikServisi {
  static const String icerikUrl =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/icerik.json';

  static const String _cacheVeriKey = 'uzak_icerik_json_v1';
  static const String _cacheGunKey = 'uzak_icerik_gun_v1';

  static bool internettenGuncel = false;
  static String aylikAnlaticiBandi =
      'Aylık Yeni Anlatıcılar • Her ay yeni Hoca seslendirmeleri, kıssalar ve dualar otomatik eklenir.';
  static List<UzakDuaKaydi> ekDualar = [];
  static List<UzakHikayeKaydi> ekHikayeler = [];
  static List<UzakDuaKaydi> hisnDualar = [];
  static List<(String, String)> hisnSesIndeksi = [];
  static List<(String, String)> ekSozler = [];
  static List<DiniGunKaydi> diniGunler = List.of(varsayilanDiniGunler);
  static List<OzelGunPaylasimi> ozelPaylasimlar =
      List.of(varsayilanOzelPaylasimlar);

  static final List<DiniGunKaydi> varsayilanDiniGunler = [
    DiniGunKaydi(
      ad: 'Miraç Kandili (2026)',
      tarih: DateTime(2026, 1, 15),
      hicri: '26 Recep 1447',
    ),
    DiniGunKaydi(
      ad: 'Berat Kandili (2026)',
      tarih: DateTime(2026, 2, 2),
      hicri: '14 Şaban 1447',
    ),
    DiniGunKaydi(
      ad: 'Ramazan Başlangıcı (2026)',
      tarih: DateTime(2026, 2, 19),
      hicri: '1 Ramazan 1447',
    ),
    DiniGunKaydi(
      ad: 'Kadir Gecesi (2026)',
      tarih: DateTime(2026, 3, 16),
      hicri: '26 Ramazan 1447',
    ),
    DiniGunKaydi(
      ad: 'Ramazan Bayramı (2026)',
      tarih: DateTime(2026, 3, 20),
      hicri: '1 Şevval 1447',
    ),
    DiniGunKaydi(
      ad: 'Kurban Bayramı (2026)',
      tarih: DateTime(2026, 5, 27),
      hicri: '10 Zilhicce 1447',
    ),
    DiniGunKaydi(
      ad: 'Hicri Yılbaşı (1448)',
      tarih: DateTime(2026, 6, 16),
      hicri: '1 Muharrem 1448',
    ),
    DiniGunKaydi(
      ad: 'Aşure Günü (2026)',
      tarih: DateTime(2026, 6, 25),
      hicri: '10 Muharrem 1448',
    ),
    DiniGunKaydi(
      ad: 'Mevlid Kandili (2026)',
      tarih: DateTime(2026, 8, 24),
      hicri: '11 Rebiülevvel 1448',
    ),
    DiniGunKaydi(
      ad: 'Üç Aylar Başlangıcı (2026)',
      tarih: DateTime(2026, 12, 10),
      hicri: '1 Recep 1448',
    ),
    DiniGunKaydi(
      ad: 'Regaip Kandili (2026)',
      tarih: DateTime(2026, 12, 10),
      hicri: '1 Recep 1448',
    ),
    DiniGunKaydi(
      ad: 'Miraç Kandili',
      tarih: DateTime(2027, 1, 4),
      hicri: '26 Receb 1448',
      paylasimAnahtar: 'mirac',
    ),
    DiniGunKaydi(
      ad: 'Berat Kandili',
      tarih: DateTime(2027, 1, 22),
      hicri: '14 Şaban 1448',
      paylasimAnahtar: 'berat',
    ),
    DiniGunKaydi(
      ad: 'Ramazan Başlangıcı',
      tarih: DateTime(2027, 2, 8),
      hicri: '1 Ramazan 1448',
      paylasimAnahtar: 'ramazan',
    ),
    DiniGunKaydi(
      ad: 'Kadir Gecesi',
      tarih: DateTime(2027, 3, 5),
      hicri: '26 Ramazan 1448',
      paylasimAnahtar: 'kadir',
    ),
    DiniGunKaydi(
      ad: 'Ramazan Bayramı (1. Gün)',
      tarih: DateTime(2027, 3, 9),
      hicri: '1 Şevval 1448',
      paylasimAnahtar: 'ramazan_bayrami',
    ),
    DiniGunKaydi(
      ad: 'Kurban Bayramı (1. Gün)',
      tarih: DateTime(2027, 5, 16),
      hicri: '10 Zilhicce 1448',
      paylasimAnahtar: 'kurban_bayrami',
    ),
    DiniGunKaydi(
      ad: 'Hicri Yılbaşı',
      tarih: DateTime(2027, 6, 6),
      hicri: '1 Muharrem 1449',
      paylasimAnahtar: 'hicri_yilbasi',
    ),
    DiniGunKaydi(
      ad: 'Aşure Günü',
      tarih: DateTime(2027, 6, 15),
      hicri: '10 Muharrem 1449',
      paylasimAnahtar: 'asure',
    ),
    DiniGunKaydi(
      ad: 'Mevlid Kandili',
      tarih: DateTime(2027, 8, 13),
      hicri: '11 Rebiülevvel 1449',
      paylasimAnahtar: 'mevlid',
    ),
    DiniGunKaydi(
      ad: 'Üç Ayların Başlangıcı',
      tarih: DateTime(2027, 11, 29),
      hicri: '1 Receb 1449',
      paylasimAnahtar: 'uc_aylar',
    ),
    DiniGunKaydi(
      ad: 'Regaib Kandili',
      tarih: DateTime(2027, 12, 2),
      hicri: '4 Receb 1449',
      paylasimAnahtar: 'regaib',
    ),
    DiniGunKaydi(
      ad: 'Miraç Kandili',
      tarih: DateTime(2027, 12, 24),
      hicri: '26 Receb 1449',
      paylasimAnahtar: 'mirac',
    ),
  ];

  static const List<OzelGunPaylasimi> varsayilanOzelPaylasimlar = [
    OzelGunPaylasimi(
      anahtar: 'cuma',
      baslik: 'Hayırlı Cumalar',
      arapca: 'جُمُعَةٌ مُبَارَكَةٌ',
      mesaj:
          'Gönüllerin huzurla dolduğu, duaların kabul olduğu bereketli ve hayırlı bir Cuma günü dilerim. Cumanız mübarek olsun.',
      altNot: 'Cuma Tebriği',
    ),
    OzelGunPaylasimi(
      anahtar: 'regaib',
      baslik: 'Regaib Kandiliniz Mübarek Olsun',
      arapca: 'اللَّهُمَّ بَارِكْ لَنَا فِي رَجَبَ وَشَعْبَانَ وَبَلِّغْنَا رَمَضَانَ',
      mesaj:
          'Rahmet ve mağfiret kapılarının açıldığı bu mübarek gecede dualarınız kabul, gönlünüz huzurla dolsun. Regaib Kandiliniz mübarek olsun.',
      altNot: 'Regaib Kandili',
    ),
    OzelGunPaylasimi(
      anahtar: 'mirac',
      baslik: 'Miraç Kandiliniz Mübarek Olsun',
      arapca: 'سُبْحَانَ الَّذِي أَسْرَىٰ بِعَبْدِهِ لَيْلًا',
      mesaj:
          'Gönüllerimizin arındığı, namazın müminlere hediye edildiği bu kutlu gecede tüm dualarınız makbul olsun. Miraç Kandiliniz mübarek olsun.',
      altNot: 'Miraç Kandili',
    ),
    OzelGunPaylasimi(
      anahtar: 'berat',
      baslik: 'Berat Kandiliniz Mübarek Olsun',
      arapca: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ كَرِيمٌ تُحِبُّ الْعَفْوَ فَاعْفُ عَنَّا',
      mesaj:
          'Bağışlanma, arınma ve kurtuluş gecesi olan Berat Kandiliniz mübarek olsun. Rabbim hanenize sağlık, huzur ve bereket nasip etsin.',
      altNot: 'Berat Kandili',
    ),
    OzelGunPaylasimi(
      anahtar: 'ramazan',
      baslik: 'Hoş Geldin Ya Şehr-i Ramazan',
      arapca: 'شَهْرُ رَمَضَانَ الَّذِي أُنْزِلَ فِيهِ الْقُرْآنُ',
      mesaj:
          'On bir ayın sultanı Ramazan-ı Şerif hanenize bereket, kalbinize huzur ve sofranıza bolluk getirsin. Hayırlı Ramazanlar.',
      altNot: 'Ramazan-ı Şerif',
    ),
    OzelGunPaylasimi(
      anahtar: 'kadir',
      baslik: 'Kadir Geceniz Mübarek Olsun',
      arapca: 'لَيْلَةُ الْقَدْرِ خَيْرٌ مِنْ أَلْفِ شَهْرٍ',
      mesaj:
          'Bin aydan daha hayırlı olan Kadir Gecesi\'nde yapılan tüm dualar kabul, günahlar affolsun. Kadir Geceniz mübarek olsun.',
      altNot: 'Kadir Gecesi',
    ),
    OzelGunPaylasimi(
      anahtar: 'ramazan_bayrami',
      baslik: 'Ramazan Bayramınız Mübarek Olsun',
      arapca: 'عِيدُكُمْ مُبَارَكٌ وَكُلُّ عَامٍ وَأَنْتُمْ بِخَيْرٍ',
      mesaj:
          'Sevdiklerinizle birlikte sağlık, neşe ve huzur içinde geçecek nice güzel bayramlar dilerim. Ramazan Bayramınız mübarek olsun.',
      altNot: 'Ramazan Bayramı',
    ),
    OzelGunPaylasimi(
      anahtar: 'kurban_bayrami',
      baslik: 'Kurban Bayramınız Mübarek Olsun',
      arapca: 'تَقَبَّلَ اللَّهُ مِنَّا وَمِنْكُمْ',
      mesaj:
          'Paylaşmanın, kardeşliğin ve şükrün bayramında dualarınız kabul, sofranız bereketli olsun. Kurban Bayramınız mübarek olsun.',
      altNot: 'Kurban Bayramı',
    ),
    OzelGunPaylasimi(
      anahtar: 'mevlid',
      baslik: 'Mevlid Kandiliniz Mübarek Olsun',
      arapca: 'وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِلْعَالَمِينَ',
      mesaj:
          'Âlemlere rahmet olarak gönderilen Peygamber Efendimiz\'in (s.a.v.) dünyayı teşrifinin yıl dönümü mübarek olsun. Dualarda buluşmak dileğiyle.',
      altNot: 'Mevlid Kandili',
    ),
    OzelGunPaylasimi(
      anahtar: 'hicri_yilbasi',
      baslik: 'Hicri Yeni Yılınız Mübarek Olsun',
      arapca: 'عَامٌ هِجْرِيٌّ سَعِيدٌ',
      mesaj:
          'Yeni Hicri yılın tüm İslam âlemine ve sevdiklerinize sağlık, barış, huzur ve bereket getirmesini dilerim.',
      altNot: 'Hicri Yılbaşı',
    ),
    OzelGunPaylasimi(
      anahtar: 'asure',
      baslik: 'Aşure Gününüz Mübarek Olsun',
      arapca: 'بَارَكَ اللَّهُ لَكُمْ فِي يَوْمِ عَاشُورَاءَ',
      mesaj:
          'Bereketin, paylaşmanın ve muhabbetin sembolü Aşure Gününüz mübarek olsun. Hanenizden bolluk ve huzur eksik olmasın.',
      altNot: 'Aşure Günü',
    ),
    OzelGunPaylasimi(
      anahtar: 'uc_aylar',
      baslik: 'Üç Aylarınız Mübarek Olsun',
      arapca: 'اللَّهُمَّ بَارِكْ لَنَا فِي رَجَبَ وَشَعْبَانَ',
      mesaj:
          'Manevi iklimin başlangıcı olan mübarek Üç Aylar gönlünüze ferahlık, hayatınıza bereket getirsin.',
      altNot: 'Üç Aylar',
    ),
  ];

  static Future<void> guncelle({bool zorla = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final bugunKey = '${DateFormat('yyyy-MM-dd').format(now)}_h${now.hour ~/ 6}';

    // Önce önbellekteki veriyi hemen uygula
    final kayitli = prefs.getString(_cacheVeriKey);
    if (kayitli != null) {
      _uygulaJson(kayitli);
    }

    // Bugün zaten güncellendiyse ve zorla değilse tekrar ağa çıkma
    if (!zorla && prefs.getString(_cacheGunKey) == bugunKey && kayitli != null) {
      internettenGuncel = true;
      await _hisnDualariYukle(prefs, zorla: false);
      return;
    }

    try {
      final res = await http
          .get(Uri.parse('$icerikUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes);
        _uygulaJson(body);
        await prefs.setString(_cacheVeriKey, body);
        await prefs.setString(_cacheGunKey, bugunKey);
        internettenGuncel = true;
      }
    } catch (_) {
      // Çevrimdışıysa yerleşik veya önbellekteki veriler sorunsuz çalışır
    }
    await _hisnDualariYukle(prefs, zorla: zorla);
  }

  static Future<void> _hisnDualariYukle(
    SharedPreferences prefs, {
    required bool zorla,
  }) async {
    const cacheTrKey = 'hisn_tr_cache_v2';
    const cacheArKey = 'hisn_ar_cache_v2';

    final kayitliTr = prefs.getString(cacheTrKey);
    final kayitliAr = prefs.getString(cacheArKey);
    if (kayitliTr != null && kayitliAr != null) {
      _hisnParseEt(kayitliTr, kayitliAr);
      if (!zorla && hisnDualar.isNotEmpty) return;
    }

    const trUrls = [
      'https://cdn.jsdelivr.net/gh/YousefAsalya/Islamic-Pro-azkar-API@main/data/tr.json',
      'https://raw.githubusercontent.com/YousefAsalya/Islamic-Pro-azkar-API/main/data/tr.json',
    ];
    const arUrls = [
      'https://cdn.jsdelivr.net/gh/YousefAsalya/Islamic-Pro-azkar-API@main/data/ar.json',
      'https://raw.githubusercontent.com/YousefAsalya/Islamic-Pro-azkar-API/main/data/ar.json',
    ];

    for (int i = 0; i < trUrls.length; i++) {
      try {
        final trRes = await http
            .get(Uri.parse(trUrls[i]))
            .timeout(const Duration(seconds: 10));
        final arRes = await http
            .get(Uri.parse(arUrls[i]))
            .timeout(const Duration(seconds: 10));
        if (trRes.statusCode == 200 && arRes.statusCode == 200) {
          final trBody = utf8.decode(trRes.bodyBytes);
          final arBody = utf8.decode(arRes.bodyBytes);
          _hisnParseEt(trBody, arBody);
          if (hisnDualar.isNotEmpty) {
            await prefs.setString(cacheTrKey, trBody);
            await prefs.setString(cacheArKey, arBody);
            internettenGuncel = true;
            return;
          }
        }
      } catch (_) {}
    }
  }

  static bool _bozukCeviriMi(String s) {
    final u = s.toUpperCase();
    return u.contains('MYMEMORY') ||
        u.contains('TRANSLATED.NET') ||
        u.contains('USAGELIMITS') ||
        u.contains('WARNING:') ||
        u.contains('AVAILABLE FREE') ||
        u.contains('HTTP://') ||
        u.contains('HTTPS://');
  }

  static String _arapcaSadelestir(String s) {
    return s
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll(RegExp(r'[^\u0621-\u064A]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
  }

  static void _hisnParseEt(String trRaw, String arRaw) {
    try {
      final trList = jsonDecode(trRaw) as List<dynamic>;
      final arList = jsonDecode(arRaw) as List<dynamic>;
      final arMap = <int, List<dynamic>>{};
      for (final c in arList) {
        if (c is Map<String, dynamic> && c['id'] is int && c['array'] is List) {
          arMap[c['id'] as int] = c['array'] as List<dynamic>;
        }
      }

      final sonuc = <UzakDuaKaydi>[];
      for (final c in trList) {
        if (c is! Map<String, dynamic>) continue;
        final catId = c['id'];
        final catName = (c['category'] ?? '').toString().trim();
        final arr = c['array'];
        if (catId is! int || catName.isEmpty || arr is! List) continue;
        if (_bozukCeviriMi(catName)) continue;
        final arArr = arMap[catId] ?? [];

        for (int idx = 0; idx < arr.length; idx++) {
          final item = arr[idx];
          if (item is! Map<String, dynamic>) continue;
          final trText = (item['text'] ?? '').toString().trim();
          if (trText.isEmpty || _bozukCeviriMi(trText)) continue;
          final count = item['count'] is int ? item['count'] as int : 1;
          String arText = '';
          String rawAudio = (item['audio'] ?? '').toString().trim();
          if (idx < arArr.length && arArr[idx] is Map<String, dynamic>) {
            final arItem = arArr[idx] as Map<String, dynamic>;
            arText = (arItem['text'] ?? '').toString().trim();
            if (rawAudio.isEmpty) {
              rawAudio = (arItem['audio'] ?? '').toString().trim();
            }
          }
          String sesUrl = '';
          if (rawAudio.isNotEmpty) {
            if (rawAudio.startsWith('http')) {
              sesUrl = rawAudio;
            } else {
              final p = rawAudio.startsWith('/') ? rawAudio : '/$rawAudio';
              sesUrl = 'https://cdn.jsdelivr.net/gh/YousefAsalya/Islamic-Pro-azkar-API@main$p';
            }
          }
          final temizBaslik = catName
              .replaceAll('(namaza çağrı)', '')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          final baslik = arr.length > 1 ? '$temizBaslik (${idx + 1})' : temizBaslik;
          final temizArapca = arText
              .replaceAll('((', '')
              .replaceAll('))', '')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          final temizTr = trText
              .replaceAll('Müthin', 'Müezzin')
              .replaceAll('müthin', 'müezzin')
              .replaceAll('bevannamesi', 'beyannamesi')
              .replaceAll('((', '')
              .replaceAll('))', '')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          sonuc.add(
            UzakDuaKaydi(
              id: 'hisn_${catId}_$idx',
              kategori: "Hisnü'l-Müslim",
              baslik: baslik,
              arapca: temizArapca,
              okunus: count > 1 ? 'Tavsiye edilen tekrar: $count kez' : '',
              anlam: temizTr,
              kaynak: "Hisnü'l-Müslim",
              sesUrl: sesUrl,
            ),
          );
        }
      }
      if (sonuc.isNotEmpty) {
        hisnDualar = sonuc;
        hisnSesIndeksi = sonuc
            .where((d) => d.sesUrl.isNotEmpty && d.arapca.isNotEmpty)
            .map((d) => (_arapcaSadelestir(d.arapca), d.sesUrl))
            .where((e) => e.$1.length >= 10)
            .toList();
      }
    } catch (_) {}
  }

  static void _uygulaJson(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;

      final band = (map['aylikAnlaticiBandi'] ?? '').toString().trim();
      if (band.isNotEmpty) aylikAnlaticiBandi = band;

      if (map['ekDualar'] is List) {
        ekDualar = (map['ekDualar'] as List)
            .whereType<Map<String, dynamic>>()
            .map(UzakDuaKaydi.fromJson)
            .where((d) => d.id.isNotEmpty && d.baslik.isNotEmpty)
            .toList();
      }

      if (map['ekSozler'] is List) {
        ekSozler = (map['ekSozler'] as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => (
                  (e['soz'] ?? '').toString(),
                  (e['kaynak'] ?? '').toString(),
                ))
            .where((s) => s.$1.isNotEmpty)
            .toList();
      }

      if (map['diniGunler'] is List) {
        final liste = <DiniGunKaydi>[];
        for (final item in map['diniGunler'] as List) {
          if (item is! Map<String, dynamic>) continue;
          final tarih = DateTime.tryParse((item['tarih'] ?? '').toString());
          if (tarih == null) continue;
          liste.add(
            DiniGunKaydi(
              ad: (item['ad'] ?? '').toString(),
              tarih: tarih,
              hicri: (item['hicri'] ?? '').toString(),
              paylasimAnahtar: item['paylasimAnahtar']?.toString(),
            ),
          );
        }
        if (liste.isNotEmpty) diniGunler = liste;
      }

      final yeniHikayeler = <UzakHikayeKaydi>[];
      if (map['ekHikayeler'] is List) {
        yeniHikayeler.addAll(
          (map['ekHikayeler'] as List)
              .whereType<Map<String, dynamic>>()
              .map(UzakHikayeKaydi.fromJson)
              .where((h) => h.id.isNotEmpty && h.baslik.isNotEmpty && h.metin.isNotEmpty),
        );
      }
      if (map['haftalikHikayeler'] is List) {
        yeniHikayeler.addAll(
          (map['haftalikHikayeler'] as List)
              .whereType<Map<String, dynamic>>()
              .map(UzakHikayeKaydi.fromJson)
              .where((h) => h.id.isNotEmpty && h.baslik.isNotEmpty && h.metin.isNotEmpty),
        );
      }
      if (yeniHikayeler.isNotEmpty) {
        ekHikayeler = yeniHikayeler;
      }

      if (map['ozelPaylasimlar'] is List) {
        final liste = (map['ozelPaylasimlar'] as List)
            .whereType<Map<String, dynamic>>()
            .map(OzelGunPaylasimi.fromJson)
            .where((p) => p.baslik.isNotEmpty && p.mesaj.isNotEmpty)
            .toList();
        if (liste.isNotEmpty) ozelPaylasimlar = liste;
      }
    } catch (_) {}
  }

  /// Bugün özel bir kandil, bayram veya Cuma günü ise ilgili paylaşım kartını döndürür.
  static OzelGunPaylasimi? bugununOzelGunu([DateTime? tarih]) {
    final simdi = tarih ?? DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);

    for (final g in diniGunler) {
      final gTarih = DateTime(g.tarih.year, g.tarih.month, g.tarih.day);
      if (gTarih == bugun && g.paylasimAnahtar != null) {
        for (final p in ozelPaylasimlar) {
          if (p.anahtar == g.paylasimAnahtar) return p;
        }
      }
    }

    if (simdi.weekday == DateTime.friday) {
      for (final p in ozelPaylasimlar) {
        if (p.anahtar == 'cuma') return p;
      }
    }
    return null;
  }

  static OzelGunPaylasimi? anahtarlaBul(String? anahtar) {
    if (anahtar == null) return null;
    for (final p in ozelPaylasimlar) {
      if (p.anahtar == anahtar) return p;
    }
    return null;
  }
}
