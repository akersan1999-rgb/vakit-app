import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';
import 'firebase_canli_servisi.dart';
import 'moderasyon_servisi.dart';
import 'profil_ekrani.dart';

const bool kHuzurTestMode = bool.fromEnvironment('TEST_MODE', defaultValue: false);

class _CamiMesaj {
  final String id;
  final String docYol;
  final String yazarUid;
  final String yazarAvatar;
  final String kanal;
  final String gonderen;
  final String rol;
  final String metin;
  final String saat;
  final bool benden;
  final bool duzenlendi;
  final bool sabitlendi;
  final String? yanitYazar;
  final String? yanitOzet;
  final Map<String, int> tepkiler;
  final List<String> benimTepkiler;

  _CamiMesaj({
    required this.id,
    this.docYol = '',
    this.yazarUid = '',
    this.yazarAvatar = '',
    required this.kanal,
    required this.gonderen,
    required this.rol,
    required this.metin,
    required this.saat,
    required this.benden,
    this.duzenlendi = false,
    this.sabitlendi = false,
    this.yanitYazar,
    this.yanitOzet,
    Map<String, int>? tepkiler,
    List<String>? benimTepkiler,
  })  : tepkiler = tepkiler ?? {},
        benimTepkiler = benimTepkiler ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'kanal': kanal,
        'gonderen': gonderen,
        'rol': rol,
        'yazarAvatar': yazarAvatar,
        'metin': metin,
        'saat': saat,
        'benden': benden,
        'yanitYazar': yanitYazar,
        'yanitOzet': yanitOzet,
        'tepkiler': tepkiler,
        'benimTepkiler': benimTepkiler,
      };

  factory _CamiMesaj.fromJson(Map<String, dynamic> m) {
    final rawTepki = (m['tepkiler'] as Map?) ?? {};
    final tepkiMap = <String, int>{};
    for (final e in rawTepki.entries) {
      final v = int.tryParse(e.value.toString()) ?? 0;
      if (v > 0) tepkiMap[e.key.toString()] = v;
    }
    return _CamiMesaj(
      id: (m['id'] ?? '').toString(),
      kanal: (m['kanal'] ?? 'Mahalle Sohbeti').toString(),
      gonderen: (m['gonderen'] ?? 'Üye').toString(),
      rol: (m['rol'] ?? 'Üye').toString(),
      yazarAvatar: (m['yazarAvatar'] ?? '').toString(),
      metin: (m['metin'] ?? '').toString(),
      saat: (m['saat'] ?? '').toString(),
      benden: m['benden'] == true,
      yanitYazar: m['yanitYazar']?.toString(),
      yanitOzet: m['yanitOzet']?.toString(),
      tepkiler: tepkiMap,
      benimTepkiler: (m['benimTepkiler'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class CamiForumEkrani extends StatefulWidget {
  final String sehirAdi;
  final String? baslangicCami;
  final double lat;
  final double lng;
  const CamiForumEkrani({
    super.key,
    this.sehirAdi = 'Mahalle Camii',
    this.baslangicCami,
    this.lat = 0.0,
    this.lng = 0.0,
  });

  @override
  State<CamiForumEkrani> createState() => _CamiForumEkraniState();
}

class _CamiForumEkraniState extends State<CamiForumEkrani> {
  static const _devKey = 'cami_forum_dev_mode_v1';
  static const _chatKey = 'cami_forum_chat_v3';
  static const _camiKey = 'cami_forum_secili_cami_v3';

  static const _kanallar = [
    ('Duyurular', Icons.campaign_rounded),
    ('Mahalle Sohbeti', Icons.chat_bubble_rounded),
    ('Mukabele', Icons.menu_book_rounded),
    ('Yardımlaşma & İkram', Icons.volunteer_activism_rounded),
    ('Soru & Cevap', Icons.help_outline_rounded),
  ];

  static const _hizliTepkiler = ['🤲', '❤️', '👍', '🕌'];

  bool _testModuAcik = true;
  int _gizliDokunma = 0;
  String _seciliKanal = 'Duyurular';
  bool _aramaAcik = false;
  String _aramaSorgu = '';
  String _seciliBolum = 'genel';
  String _kullaniciAdi = '';
  String _benimAvatar = '';
  String? _kilitliCinsiyet; // Kayıtta seçilen cinsiyet — sonradan değiştirilemez!
  String _kullaniciRol = 'cemaat'; // 'bas_yonetici' | 'yonetici' | 'cemaat'
  bool _yazmaIzni = false; // Cemaat varsayılan olarak sadece görüntüleyebilir!
  bool _susturuldu = false;
  bool _gonderiliyor = false;
  bool _telefonDogrulandi = false;
  static const MethodChannel _guvenlikKanali = MethodChannel('com.ersanak.huzurvakti/widget');
  StreamSubscription<Map<String, dynamic>?>? _profilSub;
  StreamSubscription<Map<String, dynamic>>? _forumDurumSub;
  bool _forumAktif = true;
  String _bakimMesaji = '';
  bool _ilkCanliYukleme = true;
  final Set<String> _gorulenMesajIdler = {};
  int _ihlalSayisi = 0;
  int _yasakBitisMs = 0;
  bool _kaliciBan = false;
  OverlayEntry? _ustToastEntry;
  Timer? _ustToastTimer;
  late String _seciliCami;
  List<String> _gpsCamiler = [];
  bool _gpsCamilerYukleniyor = false;
  List<_CamiMesaj> _mesajlar = [];
  List<String> _katilinanCamiler = [];
  static const int _maxCamiKatilim = 5;
  String get _katilinanlarKey => 'cami_forum_katilinanlar_v2_${FirebaseAuth.instance.currentUser?.uid ?? "misafir"}';
  StreamSubscription<List<Map<String, dynamic>>>? _bulutSub;
  _CamiMesaj? _yanitlanan;
  bool _sabitDuyuruAcik = true;
  bool _kvkkOnayli = false;
  final Set<String> _engellenenler = {};

  final TextEditingController _mesajCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  Future<void> _ekranKorumaAyarla(bool aktif) async {
    try {
      await _guvenlikKanali.invokeMethod('setSecureScreen', {'enable': aktif});
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _ekranKorumaAyarla(true);
    _seciliCami = (widget.baslangicCami != null && widget.baslangicCami!.trim().isNotEmpty)
        ? widget.baslangicCami!.trim()
        : '${widget.sehirAdi} Merkez Camii';
    _yukle();
  }

  @override
  void dispose() {
    _ustToastTimer?.cancel();
    _ustToastEntry?.remove();
    _ustToastEntry = null;
    _ekranKorumaAyarla(false);
    _bulutSub?.cancel();
    _profilSub?.cancel();
    _forumDurumSub?.cancel();
    _mesajCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<_CamiMesaj> _varsayilanMesajlar() => [
        _CamiMesaj(
          id: 'm1',
          kanal: 'Duyurular',
          gonderen: 'Cami İmam Hatibi',
          rol: 'Görevli',
          metin:
              'Selamün aleyküm kıymetli cemaatimiz. Bu Pazar sabah namazı sonrası avlumuzda sıcak çorba ikramı ve kısa tefsir sohbetimiz olacaktır. Tüm komşularımız davetlidir.',
          saat: '09:15',
          benden: false,
          tepkiler: {'🤲': 14, '🕌': 9, '❤️': 6},
        ),
        _CamiMesaj(
          id: 'm2',
          kanal: 'Duyurular',
          gonderen: 'Aspar',
          rol: 'Geliştirici',
          metin:
              'Huzur Vakti Cami Topluluğu canlı mesajlaşma altyapısı test ortamında aktif edildi. Kanallar arası geçiş, yanıt alıntılama ve tepki bırakma özellikleri hazır.',
          saat: '10:02',
          benden: true,
          tepkiler: {'👍': 5, '❤️': 4},
        ),
        _CamiMesaj(
          id: 'm3',
          kanal: 'Mahalle Sohbeti',
          gonderen: 'Mehmet Amca',
          rol: 'Üye',
          metin:
              'Esselamü aleyküm komşular, hayırlı günler. Akşam namazından sonra çay ocağımız açık olacak, müsait olanları bekleriz.',
          saat: '14:20',
          benden: false,
          tepkiler: {'❤️': 7, '👍': 4},
        ),
        _CamiMesaj(
          id: 'm4',
          kanal: 'Mahalle Sohbeti',
          gonderen: 'Hakan K.',
          rol: 'Üye',
          metin:
              'Aleykümselam Mehmet abi, Allah razı olsun. Akşam cemaatine yetişip mutlaka uğrayacağım.',
          saat: '14:24',
          benden: false,
          yanitYazar: 'Mehmet Amca',
          yanitOzet: 'Akşam namazından sonra çay ocağımız açık olacak...',
          tepkiler: {'🤲': 3},
        ),
        _CamiMesaj(
          id: 'm5',
          kanal: 'Mukabele',
          gonderen: 'Hatim Koordinatörü',
          rol: 'Görevli',
          metin:
              'Yeni haftanın ortak hatim listesi açıldı. 1. ve 5. cüzler arası alındı; 6. cüzden itibaren almak isteyen kardeşlerimiz buraya yazabilir.',
          saat: '11:40',
          benden: false,
          tepkiler: {'🤲': 11, '🕌': 4},
        ),
        _CamiMesaj(
          id: 'm6',
          kanal: 'Yardımlaşma & İkram',
          gonderen: 'Mahalle Dayanışma',
          rol: 'Gönüllü',
          metin:
              'Cuma çıkışı lokma ve ayran ikramı için hayırsever komşumuz destek oldu. Dağıtımda yardımcı olabilecek 2 genç kardeşimiz yazabilir mi?',
          saat: '12:05',
          benden: false,
          tepkiler: {'❤️': 12, '🤲': 8},
        ),
        _CamiMesaj(
          id: 'm7',
          kanal: 'Soru & Cevap',
          gonderen: 'Yusuf D.',
          rol: 'Üye',
          metin:
              'Selamün aleyküm, ikindi namazı sonrası yapılan tecvid dersleri haftanın hangi günleri devam ediyor?',
          saat: '15:10',
          benden: false,
          tepkiler: {'👍': 2},
        ),
      ];


  void _profilDinle() {
    _profilSub?.cancel();
    _profilSub = FirebaseCanliServisi.kullaniciProfiliAkisi().listen((p) {
      if (!mounted || p == null) return;
      final cinsiyet = (p['cinsiyet'] ?? 'erkek').toString();
      final rol = (p['rol'] ?? 'cemaat').toString();
      final yazma = p['yazmaIzni'] == true || rol == 'bas_yonetici' || rol == 'yonetici';
      final sustur = p['susturuldu'] == true;
      final telOk = p['telefonDogrulandi'] == true ||
          (FirebaseAuth.instance.currentUser?.phoneNumber?.isNotEmpty == true);
      final ad = (p['kullaniciAdi'] ?? '').toString();
      final bulutKalici = p['kaliciBan'] == true;
      final bulutIhlal = (p['ihlalSayisi'] is int) ? p['ihlalSayisi'] as int : 0;
      final bulutYasakMs = (p['yasakBitisMs'] is int) ? p['yasakBitisMs'] as int : 0;
      final oncekiKabul = _uyeKabulEdildi;
      const bolumDegisti = false;
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('cami_forum_rol_v1', rol);
        prefs.setBool('cami_forum_yazma_izni_v1', yazma);
        prefs.setBool('cami_forum_susturuldu_v1', sustur || bulutKalici);
        if (bulutKalici) prefs.setBool('cami_forum_kalici_ban_v1', true);
        if (bulutIhlal > _ihlalSayisi) prefs.setInt('cami_forum_ihlal_v1', bulutIhlal);
        if (bulutYasakMs > _yasakBitisMs) prefs.setInt('cami_forum_yasak_ms_v1', bulutYasakMs);
        if (ad.isNotEmpty) prefs.setString('cami_forum_kullanici_adi_v1', ad);
      });
      setState(() {
        _kilitliCinsiyet = cinsiyet;
        _kullaniciRol = rol;
        _yazmaIzni = yazma;
        _susturuldu = sustur || bulutKalici;
        if (bulutKalici) _kaliciBan = true;
        if (bulutIhlal > _ihlalSayisi) _ihlalSayisi = bulutIhlal;
        if (bulutYasakMs > _yasakBitisMs) _yasakBitisMs = bulutYasakMs;
        _telefonDogrulandi = telOk;
        if (ad.isNotEmpty) _kullaniciAdi = ad;
        if (p['katilinanCamiler'] is List) {
          final bc = (p['katilinanCamiler'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
          if (bc.isNotEmpty) _katilinanCamiler = bc;
        }
      });
      if (bolumDegisti || oncekiKabul != _uyeKabulEdildi) _bulutDinle();
    });
  }

  bool get _ustYoneticiMi {
    final u = FirebaseAuth.instance.currentUser;
    return (u != null && FirebaseCanliServisi.kurucuMu(u.email)) ||
        _kullaniciRol == 'bas_yonetici';
  }

  Future<void> _gpsCamileriYukle({bool kullaniciTetikledi = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final onbellek = prefs.getStringList('gps_camiler_v1') ?? [];
    if (onbellek.isNotEmpty && mounted) {
      setState(() {
        _gpsCamiler = onbellek;
        if (_katilinanCamiler.isNotEmpty && !_katilinanCamiler.contains(_seciliCami)) {
          _seciliCami = _katilinanCamiler.first;
        }
      });
      _bulutDinle();
    }
    try {
      if (mounted) setState(() => _gpsCamilerYukleniyor = true);
      final servisAcik = await Geolocator.isLocationServiceEnabled();
      if (!servisAcik) {
        if (kullaniciTetikledi && mounted) {
          _ustBildirimGoster(
            'Telefonunuzun Konum (GPS) servisi kapalı. Lütfen konumu açıp tekrar deneyin.',
            hata: true,
          );
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        if (kullaniciTetikledi && mounted) {
          _ustBildirimGoster(
            'Yakındaki 5 km camileri taramak için konum izni gereklidir.',
            hata: true,
          );
        }
        return;
      }
      if (perm == LocationPermission.deniedForever) {
        if (kullaniciTetikledi && mounted) {
          _ustBildirimGoster(
            'Konum izni kalıcı olarak reddedilmiş. Uygulama Ayarları üzerinden konum iznini açın.',
            hata: true,
          );
          await Geolocator.openAppSettings();
        }
        return;
      }
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) {
        if (kullaniciTetikledi && mounted) {
          _ustBildirimGoster(
            'GPS konumu alınamadı. Açık alanda tekrar deneyin veya cami adını manuel ekleyin.',
            hata: true,
          );
        }
        return;
      }

      final query =
          '[out:json][timeout:12];(node["amenity"="place_of_worship"]["religion"="muslim"](around:5000,${pos.latitude},${pos.longitude});way["amenity"="place_of_worship"]["religion"="muslim"](around:5000,${pos.latitude},${pos.longitude}););out center 50;';
      final adlar = <String>[];
      const ucler = [
        'https://overpass-api.de/api/interpreter',
        'https://overpass.kumi.systems/api/interpreter',
      ];
      for (final endpoint in ucler) {
        try {
          final res = await http
              .post(
                Uri.parse(endpoint),
                headers: const {
                  'User-Agent': 'HuzurVakti/10.14 (aspardeveloper@gmail.com)',
                  'Accept': 'application/json',
                },
                body: {'data': query},
              )
              .timeout(const Duration(seconds: 12));
          if (res.statusCode == 200) {
            final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
            final els = (data['elements'] as List? ?? []);
            final sirali = <(String, double)>[];
            for (final el in els) {
              final tags = (el['tags'] as Map?) ?? {};
              final ad = (tags['name'] ?? '').toString().trim();
              if (ad.isEmpty) continue;
              final cLat = (el['lat'] as num?)?.toDouble() ??
                  ((el['center'] as Map?)?['lat'] as num?)?.toDouble();
              final cLng = (el['lon'] as num?)?.toDouble() ??
                  ((el['center'] as Map?)?['lon'] as num?)?.toDouble();
              final mesafe = (cLat != null && cLng != null)
                  ? Geolocator.distanceBetween(pos.latitude, pos.longitude, cLat, cLng)
                  : 99999.0;
              sirali.add((ad, mesafe));
            }
            sirali.sort((a, b) => a.$2.compareTo(b.$2));
            for (final item in sirali) {
              if (!adlar.contains(item.$1)) adlar.add(item.$1);
            }
            if (adlar.isNotEmpty) break;
          }
        } catch (_) {}
      }

      if (adlar.isEmpty) {
        try {
          final nomRes = await http
              .get(
                Uri.parse(
                  'https://nominatim.openstreetmap.org/search?format=json&q=cami&limit=25&bounded=1&viewbox=${pos.longitude - 0.05},${pos.latitude + 0.05},${pos.longitude + 0.05},${pos.latitude - 0.05}',
                ),
                headers: const {
                  'User-Agent': 'HuzurVakti/10.14 (aspardeveloper@gmail.com)',
                },
              )
              .timeout(const Duration(seconds: 10));
          if (nomRes.statusCode == 200) {
            final liste = jsonDecode(nomRes.body) as List? ?? [];
            for (final item in liste) {
              final raw = (item['display_name'] ?? '').toString().split(',').first.trim();
              if (raw.isNotEmpty && !adlar.contains(raw)) adlar.add(raw);
            }
          }
        } catch (_) {}
      }

      if (adlar.isNotEmpty) {
        await prefs.setStringList('gps_camiler_v1', adlar);
        if (mounted) {
          setState(() {
            _gpsCamiler = adlar;
            if (_katilinanCamiler.isNotEmpty && !_katilinanCamiler.contains(_seciliCami)) {
              _seciliCami = _katilinanCamiler.first;
            }
          });
          _bulutDinle();
          if (kullaniciTetikledi) {
            _ustBildirimGoster('5 km çevrenizde ${adlar.length} cami bulundu.');
          }
        }
      } else if (kullaniciTetikledi && mounted) {
        _ustBildirimGoster(
          '5 km çevrede haritada kayıtlı cami dönmedi. "+ Cami Ekle" ile caminizi ekleyebilirsiniz.',
          hata: true,
        );
      }
    } catch (_) {
      if (kullaniciTetikledi && mounted) {
        _ustBildirimGoster(
          'Cami taraması sırasında bağlantı hatası oluştu. "+ Cami Ekle" ile devam edebilirsiniz.',
          hata: true,
        );
      }
    } finally {
      if (mounted) setState(() => _gpsCamilerYukleniyor = false);
    }
  }

  Future<void> _manuelCamiEkleDialog() async {
    final ustYonetici = _ustYoneticiMi;
    if (!ustYonetici) {
      _ustBildirimGoster(
        'Rastgele cami oluşturma kapalıdır. Üyeler yalnızca haritada doğrulanmış 5 km çevresindeki camilere katılabilir; yeni forum sayfasını yalnızca Üst Yönetici açabilir.',
        hata: true,
      );
      return;
    }

    final adCtrl = TextEditingController();
    final ilceCtrl = TextEditingController();
    final sonuc = await showDialog<String?>(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(
              ustYonetici ? Icons.admin_panel_settings_rounded : Icons.mosque_rounded,
              color: const Color(0xFFE5C158),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ustYonetici ? 'Cami Ekle / Aç (Üst Yönetici)' : 'Cami Ekle (5 km Çevre)',
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ustYonetici
                  ? 'Üst Yönetici olarak GPS kısıtına takılmadan Türkiye genelindeki herhangi bir camiyi doğrudan ekleyip forumunu açabilirsiniz.'
                  : '5 km çevrenizdeki cami haritada çıkmadıysa adını ve ilçe/mahalle bilgisini girerek ekleyebilirsiniz (toplam 5 cami sınırı geçerlidir).',
              style: const TextStyle(fontSize: 12.8, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: adCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Cami Adı (örn: Haydar Çavuş Camii)',
                prefixIcon: Icon(Icons.mosque_outlined, size: 18),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ilceCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'İlçe / Şehir (isteğe bağlı, örn: Bandırma)',
                prefixIcon: Icon(Icons.location_city_rounded, size: 18),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, null),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            onPressed: () {
              final hamAd = adCtrl.text.trim();
              if (hamAd.length < 3) {
                ScaffoldMessenger.of(dCtx).showSnackBar(
                  const SnackBar(content: Text('Lütfen geçerli bir cami adı girin.')),
                );
                return;
              }
              final mod = ModerasyonServisi.kontrolEt(hamAd);
              if (!mod.izinli) {
                ScaffoldMessenger.of(dCtx).showSnackBar(
                  SnackBar(content: Text(mod.sebep ?? 'Uygunsuz cami adı tespit edildi.')),
                );
                return;
              }
              final ilce = ilceCtrl.text.trim();
              final tamAd = ilce.isEmpty ? hamAd : '$hamAd ($ilce)';
              Navigator.pop(dCtx, tamAd);
            },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Ekle ve Aç'),
          ),
        ],
      ),
    );
    adCtrl.dispose();
    ilceCtrl.dispose();
    if (sonuc == null || sonuc.isEmpty) return;

    if (!_gpsCamiler.contains(sonuc)) {
      final prefs = await SharedPreferences.getInstance();
      final guncel = [sonuc, ..._gpsCamiler];
      await prefs.setStringList('gps_camiler_v1', guncel);
      if (mounted) setState(() => _gpsCamiler = guncel);
    }
    await _camiyeKatil(sonuc);
  }

  Future<void> _camiyeKatil(String camiAdi) async {
    if (_katilinanCamiler.contains(camiAdi)) return;
    final u = FirebaseAuth.instance.currentUser;
    final yoneticiMi = (u != null && FirebaseCanliServisi.kurucuMu(u.email)) ||
        _kullaniciRol == 'bas_yonetici' ||
        _kullaniciRol == 'yonetici';

    if (!yoneticiMi) {
      if (u == null || u.isAnonymous || !u.emailVerified) {
        if (!mounted) return;
        _ustBildirimGoster(
          'Hemen katılım kapalıdır. Önce e-posta hesabınızla giriş yapıp e-postanızı doğrulayın.',
          hata: true,
        );
        _uyelikDogrulamaSheetAc();
        return;
      }

    }

    final prefs = await SharedPreferences.getInstance();
    if (!_ustYoneticiMi) {
      final simdiMs = DateTime.now().millisecondsSinceEpoch;
      // 1. Aynı camiden ayrıldıktan sonra 24 saat tekrar katılım kilidi
      final ayrilmaKey = 'cami_ayrilma_${camiAdi.toLowerCase().hashCode}';
      final sonAyrilma = prefs.getInt(ayrilmaKey) ?? 0;
      if (sonAyrilma > 0 && (simdiMs - sonAyrilma) < const Duration(hours: 24).inMilliseconds) {
        final kalanSaat = (24 - ((simdiMs - sonAyrilma) / 3600000)).ceil().clamp(1, 24);
        _ustBildirimGoster(
          'Gir-çık koruması: Ayrıldığınız "$camiAdi" topluluğuna $kalanSaat saat geçmeden tekrar katılamazsınız.',
          hata: true,
        );
        return;
      }
      // 2. Herhangi bir camiden ayrıldıktan sonra 6 saat genel bekleme
      final sonGenelAyrilma = prefs.getInt('cami_son_ayrilma_genel_v1') ?? 0;
      if (sonGenelAyrilma > 0 && (simdiMs - sonGenelAyrilma) < const Duration(hours: 6).inMilliseconds) {
        final kalanSaat = (6 - ((simdiMs - sonGenelAyrilma) / 3600000)).ceil().clamp(1, 6);
        _ustBildirimGoster(
          'Cami değişikliği koruması: Yeni bir camiye katılmak için $kalanSaat saat beklemelisiniz.',
          hata: true,
        );
        return;
      }
      // 3. Haftalık en fazla 3 cami değişikliği + gir-çık spamı otomatik 24 saat ban
      final haftaOnce = simdiMs - const Duration(days: 7).inMilliseconds;
      final degisimler = (prefs.getStringList('cami_degisim_ts_v1') ?? [])
          .map((e) => int.tryParse(e) ?? 0)
          .where((t) => t > haftaOnce)
          .toList();
      if (degisimler.length >= 3) {
        final gunOnce = simdiMs - const Duration(hours: 24).inMilliseconds;
        final son24 = degisimler.where((t) => t > gunOnce).length;
        if (son24 >= 4) {
          await FirebaseCanliServisi.otomatikBanKaydet(
            ihlalSayisi: son24 + 1,
            yasakBitisMs: simdiMs + const Duration(hours: 24).inMilliseconds,
            kaliciBan: false,
            sonSebep: 'Sürekli cami gir-çık (spam) girişimi',
          );
          _ustBildirimGoster(
            'Sürekli cami değiştirme/gir-çık tespit edildi. Forum erişiminiz 24 saat kısıtlandı.',
            hata: true,
          );
          return;
        }
        _ustBildirimGoster(
          '7 gün içinde en fazla 3 kez cami değişikliği yapabilirsiniz. Farklı şehirdeyseniz yalnızca Duyurular sekmesini salt okunur izleyebilirsiniz.',
          hata: true,
        );
        return;
      }
      if (_katilinanCamiler.length >= _maxCamiKatilim) {
        if (!mounted) return;
        _ustBildirimGoster(
          'En fazla 5 camiye katılabilirsiniz. Yeni cami için önce mevcut bir camiden ayrılın (6 saat bekleme uygulanır).',
          hata: true,
        );
        _katilinanCamileriYonetSheetAc();
        return;
      }
      degisimler.add(simdiMs);
      await prefs.setStringList('cami_degisim_ts_v1', degisimler.map((e) => '$e').toList());
    }

    setState(() {
      _katilinanCamiler.add(camiAdi);
      _seciliCami = camiAdi;
    });
    await prefs.setStringList(_katilinanlarKey, _katilinanCamiler);
    await FirebaseCanliServisi.kullaniciCamileriKaydet(_katilinanCamiler);
    _bulutDinle();
    if (mounted) {
      _ustBildirimGoster(
        _uyeKabulEdildi || _ustYoneticiMi
            ? '$camiAdi topluluğuna katıldınız (${_katilinanCamiler.length}/$_maxCamiKatilim).'
            : '$camiAdi için üyelik başvurunuz alındı (${_katilinanCamiler.length}/$_maxCamiKatilim). Yönetici onayından sonra kanallar açılacaktır.',
      );
    }
  }

  Future<void> _camidenAyril(String camiAdi) async {
    final prefs = await SharedPreferences.getInstance();
    if (!_ustYoneticiMi) {
      final simdiMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('cami_ayrilma_${camiAdi.toLowerCase().hashCode}', simdiMs);
      await prefs.setInt('cami_son_ayrilma_genel_v1', simdiMs);
      final degisimler = (prefs.getStringList('cami_degisim_ts_v1') ?? []);
      degisimler.add('$simdiMs');
      await prefs.setStringList('cami_degisim_ts_v1', degisimler);
    }
    setState(() {
      _katilinanCamiler.remove(camiAdi);
      if (_seciliCami == camiAdi) _mesajlar = [];
    });
    await prefs.setStringList(_katilinanlarKey, _katilinanCamiler);
    await FirebaseCanliServisi.kullaniciCamileriKaydet(_katilinanCamiler);
    _bulutDinle();
    if (mounted && !_ustYoneticiMi) {
      _ustBildirimGoster(
        '$camiAdi topluluğundan ayrıldınız. Yeni camiye katılmak için 6 saat bekleme süresi uygulanır.',
      );
    }
  }

  void _katilinanCamileriYonetSheetAc() {
    String arama = '';
    final aramaCtrl = TextEditingController();
    final manuelCtrl = TextEditingController();
    bool taraniyor = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cs = Theme.of(ctx).colorScheme;
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final q = arama.trim().toLowerCase();
          final filtrelenmisGps = _gpsCamiler.where((c) {
            if (q.isEmpty) return true;
            return c.toLowerCase().contains(q);
          }).toList();
          final limitDoldu = _katilinanCamiler.length >= _maxCamiKatilim;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                4,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.80,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.mosque_rounded, color: Color(0xFFE5C158), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Camilerim & Yeni Cami Ekle (${_katilinanCamiler.length}/$_maxCamiKatilim)',
                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  'Kayıtlı camileriniz arasında geçiş yapın veya yenisini ekleyin',
                                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // BÖLÜM 1: KAYITLI CAMİLERİM
                      Text(
                        'Kayıtlı Camilerim',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_katilinanCamiler.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Henüz eklediğiniz bir cami yok. Aşağıdan çevrenizdeki camileri arayıp ekleyebilirsiniz.',
                            style: TextStyle(fontSize: 12),
                          ),
                        )
                      else
                        ..._katilinanCamiler.map((c) {
                          final aktifMi = c == _seciliCami;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: aktifMi
                                  ? cs.primary.withValues(alpha: 0.14)
                                  : (isDark ? const Color(0xFF132520) : const Color(0xFFF6F9F8)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: aktifMi
                                    ? const Color(0xFFE5C158)
                                    : cs.outlineVariant.withValues(alpha: 0.35),
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                aktifMi ? Icons.check_circle_rounded : Icons.mosque_rounded,
                                color: aktifMi ? const Color(0xFFE5C158) : cs.primary,
                                size: 20,
                              ),
                              title: Text(
                                c,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              subtitle: aktifMi
                                  ? const Text('Aktif forum odası', style: TextStyle(fontSize: 11))
                                  : const Text('Geçmek için dokunun', style: TextStyle(fontSize: 11)),
                              trailing: TextButton(
                                onPressed: () async {
                                  await _camidenAyril(c);
                                  if (mounted) setSheet(() {});
                                },
                                child: const Text('Ayrıl', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _seciliCami = c;
                                  _yanitlanan = null;
                                });
                                _bulutDinle();
                              },
                            ),
                          );
                        }),

                      const SizedBox(height: 14),

                      // BÖLÜM 2: YENİ CAMİ ARA & EKLE
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Yeni Cami Ara & Ekle',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: taraniyor
                                ? null
                                : () async {
                                    setSheet(() => taraniyor = true);
                                    await _gpsCamileriYukle(kullaniciTetikledi: true);
                                    if (ctx.mounted) setSheet(() => taraniyor = false);
                                  },
                            icon: taraniyor
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.my_location_rounded, size: 15),
                            label: Text(
                              taraniyor ? 'Taranıyor...' : 'Yakını Tara',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: aramaCtrl,
                        onChanged: (v) => setSheet(() => arama = v),
                        decoration: InputDecoration(
                          hintText: 'Cami adı ara (mesaja geçmez, sadece listeler)...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 19),
                          suffixIcon: arama.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    aramaCtrl.clear();
                                    setSheet(() => arama = '');
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: isDark ? const Color(0xFF132520) : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      if (filtrelenmisGps.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _gpsCamiler.isEmpty
                                ? 'Yakındaki camileri görmek için "Yakını Tara" butonuna basın veya aşağıdan cami adını yazıp ekleyin.'
                                : 'Aramanıza uyan yakındaki cami bulunamadı.',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                          ),
                        )
                      else
                        ...filtrelenmisGps.take(12).map((camiAd) {
                          final zatenVar = _katilinanCamiler.contains(camiAd);
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: zatenVar ? const Color(0xFF22C55E) : cs.primary,
                            ),
                            title: Text(camiAd, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            trailing: zatenVar
                                ? const Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text('Ekli ✓', style: TextStyle(fontSize: 11)),
                                  )
                                : FilledButton.tonal(
                                    onPressed: limitDoldu
                                        ? null
                                        : () async {
                                            await _camiyeKatil(camiAd);
                                            if (mounted) setSheet(() {});
                                          },
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                    ),
                                    child: const Text('+ Ekle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                  ),
                          );
                        }),

                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: manuelCtrl,
                              decoration: InputDecoration(
                                hintText: 'Listede yoksa cami adını yaz...',
                                isDense: true,
                                filled: true,
                                fillColor: isDark ? const Color(0xFF132520) : Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: limitDoldu
                                ? null
                                : () async {
                                    final ad = manuelCtrl.text.trim();
                                    if (ad.length < 3) return;
                                    manuelCtrl.clear();
                                    await _camiyeKatil(ad);
                                    if (mounted) setSheet(() {});
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0B5D4B),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 17, color: Color(0xFFE5C158)),
                            label: const Text('Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _gorselEkleSheetAc() async {
    if (!_yazmaYetkisiVar) {
      _yetkiUyariGoster('Kart ve mesaj paylaşımı yalnızca Üst Yönetici ve Alt Yöneticilere aittir.');
      return;
    }
    const onayliKartlar = [
      ('Kâbe-i Muazzama', 'kabe', 'assets/kabe_banner.jpg'),
      ('Mescid-i Nebevî', 'medine', 'assets/medine_banner.jpg'),
      ('Mescid-i Aksa', 'kudus', 'assets/kudus_banner.jpg'),
      ('Osmanlı Camii', 'cami', 'assets/cami_banner.jpg'),
      ('Seher Vakti', 'seher', 'assets/seher_banner.jpg'),
      ('Hilal & Avlu', 'hilal', 'assets/hero_cami_gece.jpg'),
      ('Cuma & Kandil', 'cuma_bereket', 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/kartlar/forum_cuma_bereket.jpg'),
      ('Hatim & Tezhip', 'hatim_dua', 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/kartlar/forum_hatim_dua.jpg'),
    ];
    const hizliEmojiler = ['🕌', '🕋', '🤲', '📿', '🌙', '✨', '💚', '📖'];
    const hizliSelamlar = [
      'Selamün Aleyküm',
      'Hayırlı Cumalar',
      'Allah kabul etsin, Âmin',
      'Cuma Hutbesi ve Namaz Hatırlatması',
      'Yeni Hatim Cüz Paylaşımı Başladı',
      'Kandiliniz Mübarek Olsun',
    ];

    final secim = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.shield_rounded, color: Color(0xFFE5C158), size: 22),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Onaylı İslami Kartlar & Emojiler',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E7A61).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE5C158).withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  'Mahremiyet ve topluluk güvenliği gereği telefon galerisinden fotoğraf veya ekran görüntüsü paylaşımı kapalıdır. Yalnızca aşağıdaki onaylı İslami kartları ve emojileri paylaşabilirsiniz.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Onaylı İslami Görsel Kartlar',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.15,
                children: onayliKartlar.map((item) {
                  final (ad, kod, yol) = item;
                  return GestureDetector(
                    onTap: () => Navigator.pop(ctx, 'kart:$kod'),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        image: DecorationImage(
                          image: yol.startsWith('http')
                              ? NetworkImage(yol) as ImageProvider
                              : AssetImage(yol),
                          fit: BoxFit.cover,
                          colorFilter: const ColorFilter.mode(
                            Color(0x55041410),
                            BlendMode.darken,
                          ),
                        ),
                        border: Border.all(
                          color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                        ),
                      ),
                      alignment: Alignment.bottomCenter,
                      padding: const EdgeInsets.all(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          ad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'Hızlı Emojiler',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: hizliEmojiler
                    .map(
                      (em) => ActionChip(
                        label: Text(em, style: const TextStyle(fontSize: 18)),
                        onPressed: () => Navigator.pop(ctx, 'emoji:$em'),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              const Text(
                'Hızlı Selamlaşma & Dua',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: hizliSelamlar
                    .map(
                      (s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 12.5)),
                        onPressed: () => Navigator.pop(ctx, 'metin:$s'),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
    if (secim == null || !mounted) return;
    if (secim.startsWith('kart:')) {
      final kod = secim.substring(5);
      _mesajCtrl.text = '[GORSEL:$kod] ${_mesajCtrl.text.trim()}'.trim();
      await _mesajGonder();
    } else if (secim.startsWith('emoji:')) {
      final em = secim.substring(6);
      _mesajCtrl.text = '${_mesajCtrl.text}$em';
    } else if (secim.startsWith('metin:')) {
      _mesajCtrl.text = secim.substring(6);
      await _mesajGonder();
    }
  }

  void _bulutDinle() {
    _bulutSub?.cancel();
    if (mounted) setState(() => _mesajlar = []);
    if (!_katilinanCamiler.contains(_seciliCami) || (!_uyeKabulEdildi && !_duyuruOkuyabilir)) return;
    _bulutSub = FirebaseCanliServisi.camiMesajlariAkisi(_seciliCami, bolum: _seciliBolum).listen(
      (bulutListesi) {
        if (!mounted) return;
        if (bulutListesi.isEmpty) {
          setState(() => _mesajlar = []);
          return;
        }
        final aktifUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final yeniMesajlar = bulutListesi.map((m) {
          final ms = (m['istemciMs'] as num?)?.toInt();
          final dt = ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : DateTime.now();
          final saat = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
          final hamTepki = m['tepkiler'];
          final hamVeren = m['tepkiVerenler'];
          final tepkiMap = <String, int>{};
          final benimTepkiList = <String>[];
          if (hamVeren is Map && hamVeren.isNotEmpty) {
            hamVeren.forEach((k, v) {
              if (v is List) {
                final uidler = v.map((e) => e.toString()).toSet();
                if (uidler.isNotEmpty) {
                  tepkiMap[k.toString()] = uidler.length;
                }
                if (aktifUid.isNotEmpty && uidler.contains(aktifUid)) {
                  benimTepkiList.add(k.toString());
                }
              }
            });
          } else if (hamTepki is Map) {
            hamTepki.forEach((k, v) {
              final sayi = (v is num) ? v.toInt() : 0;
              if (sayi > 0) tepkiMap[k.toString()] = sayi;
            });
          }
          final yUid = (m['yazarUid'] ?? '').toString();
          final hamAd = (m['yazarAd'] ?? '').toString().trim();
          final temizAd = (hamAd.isEmpty || hamAd == 'Üye') ? 'Üye' : hamAd;
          final msgId = (m['id'] ?? '').toString();
          final yanitHedef = (m['yanitHedefUid'] ?? '').toString();
          if (!_ilkCanliYukleme &&
              msgId.isNotEmpty &&
              !_gorulenMesajIdler.contains(msgId) &&
              aktifUid.isNotEmpty &&
              yUid != aktifUid) {
            _yeniMesajBildirimiKontrolEt(
              msgId: msgId,
              yazar: temizAd,
              metin: (m['metin'] ?? '').toString(),
              banaYanitMi: yanitHedef == aktifUid,
            );
          }
          if (msgId.isNotEmpty) _gorulenMesajIdler.add(msgId);
          return _CamiMesaj(
            id: msgId,
            docYol: (m['yol'] ?? '').toString(),
            yazarUid: yUid,
            yazarAvatar: (m['yazarAvatar'] ?? '').toString(),
            kanal: (m['kategori'] ?? 'Mahalle Sohbeti').toString(),
            gonderen: temizAd,
            rol: (m['yazarRol'] ?? 'Üye').toString(),
            metin: (m['metin'] ?? '').toString(),
            saat: saat,
            benden: aktifUid.isNotEmpty && yUid == aktifUid,
            duzenlendi: m['duzenlendi'] == true,
            sabitlendi: m['sabitlendi'] == true,
            yanitYazar: m['yanitYazar']?.toString(),
            yanitOzet: m['yanitOzet']?.toString(),
            tepkiler: tepkiMap,
            benimTepkiler: benimTepkiList,
          );
        }).toList();
        _ilkCanliYukleme = false;
        setState(() {
          _mesajlar = yeniMesajlar;
        });
      },
      onError: (_) {},
    );
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final dev = prefs.getBool(_devKey) ?? false;
    _kullaniciAdi = prefs.getString('cami_forum_kullanici_adi_v1') ?? '';
    final hamAv = prefs.getString('profil_avatar_gorsel') ?? '';
    _benimAvatar = hamAv.startsWith('assets/') ? hamAv : '';
    _kullaniciRol = prefs.getString('cami_forum_rol_v1') ?? 'cemaat';
    _yazmaIzni = prefs.getBool('cami_forum_yazma_izni_v1') ?? false;
    _susturuldu = prefs.getBool('cami_forum_susturuldu_v1') ?? false;
    _seciliBolum = 'genel';
    _ihlalSayisi = prefs.getInt('cami_forum_ihlal_v1') ?? 0;
    _yasakBitisMs = prefs.getInt('cami_forum_yasak_ms_v1') ?? 0;
    _kaliciBan = prefs.getBool('cami_forum_kalici_ban_v1') ?? false;
    if (_kaliciBan) _susturuldu = true;
    final engelliList = prefs.getStringList('cami_forum_engellenenler_v1') ?? [];
    _engellenenler
      ..clear()
      ..addAll(engelliList);
    _forumDurumSub?.cancel();
    final ilkForumDurum = await FirebaseCanliServisi.forumDurumGetir();
    if (mounted) {
      setState(() {
        _forumAktif = ilkForumDurum['forumAktif'] != false;
        _bakimMesaji = (ilkForumDurum['bakimMesaji'] ?? '').toString();
      });
    }
    _forumDurumSub = FirebaseCanliServisi.forumDurumAkisi().listen((durum) {
      if (!mounted) return;
      setState(() {
        _forumAktif = durum['forumAktif'] != false;
        _bakimMesaji = (durum['bakimMesaji'] ?? '').toString();
      });
    }, onError: (_) {});
    User? aktifUser = FirebaseAuth.instance.currentUser;
    if (aktifUser != null && !aktifUser.isAnonymous) {
      try {
        await aktifUser.reload().timeout(const Duration(seconds: 4));
        aktifUser = FirebaseAuth.instance.currentUser;
      } catch (_) {}
    }
    if (aktifUser != null && !aktifUser.isAnonymous) {
      if (FirebaseCanliServisi.kurucuMu(aktifUser.email)) {
        _kullaniciRol = 'bas_yonetici';
        _yazmaIzni = true;
      }
      final canliProfil = await FirebaseCanliServisi.kullaniciProfiliGetir();
      if (canliProfil != null) {
        _kullaniciRol = (canliProfil['rol'] ?? _kullaniciRol).toString();
        _yazmaIzni = canliProfil['yazmaIzni'] == true ||
            _kullaniciRol == 'bas_yonetici' ||
            _kullaniciRol == 'yonetici';
        _susturuldu = canliProfil['susturuldu'] == true;
        final pAd = (canliProfil['kullaniciAdi'] ?? '').toString();
        if (pAd.isNotEmpty) _kullaniciAdi = pAd;
        final ihtarOkunmadi = canliProfil['ihtarOkundu'] == false;
        final ihtarMsg = (canliProfil['sonIhtarMesaji'] ?? '').toString().trim();
        final ihtarSay = (canliProfil['ihtarSayisi'] as num?)?.toInt() ?? 0;
        if (ihtarOkunmadi && ihtarMsg.isNotEmpty && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dCtx) => AlertDialog(
                title: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Resmi Yönetici İhtarı ($ihtarSay/3)')),
                  ],
                ),
                content: Text(
                  '$ihtarMsg\n\nLütfen topluluk kurallarına riayet edin. 3. ihtarda forum erişiminiz otomatik olarak kısıtlanır.',
                  style: const TextStyle(height: 1.45),
                ),
                actions: [
                  FilledButton(
                    onPressed: () async {
                      await FirebaseCanliServisi.ihtarOkunduIsaretle();
                      if (dCtx.mounted) Navigator.pop(dCtx);
                    },
                    child: const Text('Okudum, Anladım'),
                  ),
                ],
              ),
            );
          });
        }
        await prefs.setString('cami_forum_rol_v1', _kullaniciRol);
        await prefs.setBool('cami_forum_yazma_izni_v1', _yazmaIzni);
        await prefs.setBool('cami_forum_susturuldu_v1', _susturuldu);
        if (_kullaniciAdi.isNotEmpty) {
          await prefs.setString('cami_forum_kullanici_adi_v1', _kullaniciAdi);
        }
      }
    }
    if (widget.baslangicCami != null && widget.baslangicCami!.trim().isNotEmpty) {
      await prefs.setString(_camiKey, widget.baslangicCami!.trim());
    }
    final cami = prefs.getString(_camiKey);
    final katilinanlar = prefs.getStringList(_katilinanlarKey) ?? [];
    final raw = prefs.getString(_chatKey);
    List<_CamiMesaj> liste;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        liste = decoded
            .whereType<Map<String, dynamic>>()
            .map(_CamiMesaj.fromJson)
            .toList();
      } catch (_) {
        liste = _varsayilanMesajlar();
      }
    } else {
      liste = _varsayilanMesajlar();
    }
    if (mounted) {
      setState(() {
        _testModuAcik = true;
        if (cami != null && cami.trim().isNotEmpty) _seciliCami = cami.trim();
        _katilinanCamiler = List<String>.from(katilinanlar);
        _mesajlar = liste;
      });
      _bulutDinle();
    }
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_devKey, _testModuAcik);
    await prefs.setString(_camiKey, _seciliCami);
    await prefs.setString(
      _chatKey,
      jsonEncode(_mesajlar.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _rozetDokun() async {
    // Test modu yalnızca geliştirme derlemesinde açılabilir.
    if (!kDebugMode) return;
    _gizliDokunma++;
    if (_gizliDokunma >= 5) {
      _gizliDokunma = 0;
      final pinCtrl = TextEditingController();
      final onay = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Yönetici Gelişmiş Modu'),
          content: TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Yönetici Erişim Kodu',
              hintText: 'Yalnızca TEST_MODE=true derlemesinde aktiftir',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, kHuzurTestMode),
              child: const Text('Aç'),
            ),
          ],
        ),
      );
      if (onay == true && mounted) {
        setState(() => _testModuAcik = true);
        await _kaydet();
      }
    }
  }

  Future<void> _camiDegistir() async {
    _katilinanCamileriYonetSheetAc();
  }

  int _rolSeviyesi(String rol) {
    final r = rol.trim().toLowerCase();
    if (r == 'bas_yonetici' ||
        r == 'ust_yonetici' ||
        r == 'kurucu' ||
        r.contains('üst yönetici') ||
        r.contains('baş yönetici') ||
        r.contains('ust yonetici') ||
        r.contains('bas yonetici')) {
      return 3;
    }
    if (r == 'yonetici' ||
        r == 'alt_yonetici' ||
        r == 'imam' ||
        r == 'gorevli' ||
        r == 'cami_gorevlisi' ||
        r.contains('alt yönetici') ||
        r.contains('alt yonetici') ||
        r.contains('yönetici')) {
      return 2;
    }
    return 1;
  }

  /// Mesajdaki onaylı İslami kart kodunu asset yoluna çevirir.
  String? _gorselAssetYolu(String metin) {
    final match = RegExp(r'\[GORSEL:([^\]]+)\]').firstMatch(metin);
    if (match == null) return null;
    final tag = match.group(1)!.trim();
    const assetMap = <String, String>{
      'kabe': 'assets/kabe_banner.jpg',
      'medine': 'assets/medine_banner.jpg',
      'cami': 'assets/cami_banner.jpg',
      'kudus': 'assets/kudus_banner.jpg',
      'seher': 'assets/seher_banner.jpg',
      'hilal': 'assets/hero_cami_gece.jpg',
    };
    return assetMap[tag];
  }

  /// Mesajın önizleme metnini ham [GORSEL:...] / [IMG:...] etiketlerinden temizler.
  String _mesajOnizlemeMetni(String metin) {
    final gMatch = RegExp(r'\[GORSEL:([^\]]+)\]').firstMatch(metin);
    final temiz = metin
        .replaceAll(RegExp(r'\[GORSEL:[^\]]+\]'), '')
        .replaceAll(RegExp(r'\[IMG:[^\]]+\]'), '')
        .trim();
    if (temiz.isNotEmpty) return temiz;
    if (gMatch != null) {
      final tag = gMatch.group(1)!.trim();
      const basliklar = <String, String>{
        'kabe': 'Kâbe-i Muazzama Kartı',
        'medine': 'Mescid-i Nebevî Kartı',
        'cami': 'Osmanlı Camii Kartı',
        'kudus': 'Mescid-i Aksa Kartı',
        'seher': 'Seher Vakti Kartı',
        'hilal': 'Hilal & Avlu Kartı',
        'cuma_bereket': 'Cuma & Kandil Kartı',
        'hatim_dua': 'Hatim & Tezhip Kartı',
      };
      return basliklar[tag] ?? 'İslami Paylaşım Kartı';
    }
    if (metin.contains('[IMG:')) return 'Paylaşım Kartı';
    return metin.trim();
  }

  void _sabitlenenMesajlarSheetAc(List<_CamiMesaj> sabitler) {
    if (sabitler.isEmpty) return;
    final cs = Theme.of(context).colorScheme;
    final yonetici = _benimRolSeviyem >= 2;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.push_pin_rounded,
                      size: 18,
                      color: Color(0xFFE5C158),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sabitler.length == 1
                              ? 'Sabitlenen Mesaj'
                              : 'Sabitlenen Mesajlar (${sabitler.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_seciliCami • $_seciliKanal',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.58,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: sabitler.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final m = sabitler[sabitler.length - 1 - idx];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE5C158).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      m.gonderen,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    _rolRozetiOlustur(m.rol, cs),
                                  ],
                                ),
                              ),
                              Text(
                                m.saat,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _mesajIcerikWidget(m.metin, cs),
                          if (yonetici && m.docYol.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () async {
                                  Navigator.pop(ctx);
                                  await FirebaseCanliServisi.mesajSabitle(
                                    docYol: m.docYol,
                                    sabitlendi: false,
                                  );
                                  if (mounted) {
                                    _ustBildirimGoster('Sabitleme kaldırıldı.', ikon: Icons.push_pin_outlined);
                                  }
                                },
                                icon: const Icon(
                                  Icons.push_pin_outlined,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                                label: const Text(
                                  'Sabitlemeyi Kaldır',
                                  style: TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int get _benimRolSeviyem {
    final u = FirebaseAuth.instance.currentUser;
    if (u != null && FirebaseCanliServisi.kurucuMu(u.email)) return 3;
    return _rolSeviyesi(_kullaniciRol);
  }

  /// Üyeler Alt/Üst Yöneticileri, Alt Yöneticiler ise Üst Yöneticileri (veya
  /// kendi üstündeki/eşdeğer yöneticileri) ASLA şikayet edemez ve engelleyemez.
  bool _sikayetVeEngelYapabilirMi(_CamiMesaj m) {
    if (m.benden) return false;
    final hedefSeviye = _rolSeviyesi(m.rol);
    if (hedefSeviye >= 3) return false; // Üst Yönetici asla şikayet/engel edilemez
    final benimSeviye = _benimRolSeviyem;
    if (hedefSeviye >= 2 && hedefSeviye >= benimSeviye) return false;
    return true;
  }

  /// E-postasını doğrulamış her aktif üye yönetici onayı beklemeden Duyurular kanalını okuyabilir.
  bool get _duyuruOkuyabilir {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return false;
    if (FirebaseCanliServisi.kurucuMu(u.email)) return true;
    if (_kullaniciRol == 'bas_yonetici' || _kullaniciRol == 'yonetici') return true;
    if (_susturuldu || DateTime.now().millisecondsSinceEpoch < _yasakBitisMs) return false;
    return u.emailVerified;
  }

  /// Duyurular'a yalnızca yöneticiler; diğer kanallara yöneticiler ve onaylı üyeler yazabilir.
  bool get _forumYazabilir {
    final u = FirebaseAuth.instance.currentUser;
    final oturumAcik = u != null && !u.isAnonymous;
    if (!oturumAcik) return false;
    final kurucu = FirebaseCanliServisi.kurucuMu(u.email);
    if (!kurucu && !u.emailVerified) return false;
    if (_susturuldu || DateTime.now().millisecondsSinceEpoch < _yasakBitisMs) {
      return false;
    }
    if (kurucu || _kullaniciRol == 'bas_yonetici' || _kullaniciRol == 'yonetici') {
      return true;
    }
    return _yazmaIzni && _seciliKanal != 'Duyurular';
  }

  bool get _uyeKabulEdildi {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return false;
    if (FirebaseCanliServisi.kurucuMu(u.email)) return true;
    if (_kullaniciRol == 'bas_yonetici' || _kullaniciRol == 'yonetici') return true;
    return u.emailVerified && _yazmaIzni && !_susturuldu;
  }

  bool get _duyuruKilitli {
    if (_seciliKanal != 'Duyurular') return false;
    final u = FirebaseAuth.instance.currentUser;
    final kurucu = u != null && FirebaseCanliServisi.kurucuMu(u.email);
    return !kurucu &&
        _kullaniciRol != 'bas_yonetici' &&
        _kullaniciRol != 'yonetici';
  }

  String get _kilitAciklamasi {
    final u = FirebaseAuth.instance.currentUser;
    final dogrulanmis = u != null && !u.isAnonymous && (u.emailVerified || FirebaseCanliServisi.kurucuMu(u.email));
    if (!dogrulanmis) {
      return 'E-posta doğrulaması bekleniyor • Posta kutunuzdaki linke tıklayıp yenileyin.';
    }
    if (_susturuldu || DateTime.now().millisecondsSinceEpoch < _yasakBitisMs) {
      return 'Forum erişiminiz kısıtlandı.';
    }
    if (_seciliKanal == 'Duyurular') {
      return 'Duyurular kanalına yalnızca cami yöneticileri paylaşım yapabilir • Okuyabilir ve beğenebilirsiniz.';
    }
    return 'Diğer kanallara yazabilmek için cami yöneticinizin üye onayı gereklidir.';
  }

  Future<void> _uyelikDogrulamaSheetAc() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const UyelikEkrani(baslangicKayitModu: true),
      ),
    );
    if (ok == true && mounted) {
      await _yukle();
      _profilDinle();
      _bulutDinle();
    }
  }

  Future<void> _mesajGonder() async {
    if (_gonderiliyor) return;
    final txt = _mesajCtrl.text.trim();
    if (txt.isEmpty) return;

    // 1. Yalnızca Üst Yönetici ve Alt Yöneticiler mesaj yazabilir
    if (!_forumYazabilir) {
      if (!FirebaseCanliServisi.dogrulanmisKullanici) {
        await _uyelikDogrulamaSheetAc();
      } else {
        _yetkiUyariGoster(
          'Yalnızca Üst Yönetici ve Alt Yöneticiler mesaj yazabilir. Üyeler mesajları okuyabilir ve beğenebilir.',
        );
      }
      return;
    }

    if (_duyuruKilitli) {
      _ustBildirimGoster(
        'Duyurular kanalına yalnızca yetkilendirilmiş yöneticiler duyuru paylaşabilir.',
        hata: true,
      );
      return;
    }

    // Duyurular kanalı resmi format kuralı (selam/sohbet mesajı engeli)
    if (_seciliKanal == 'Duyurular') {
      final sade = txt.toLowerCase().replaceAll(RegExp(r'[^a-zçğıöşü\s]'), '').trim();
      const yasakliSohbet = {
        'selam', 'selamlar', 'slm', 'sa', 's a', 'as', 'a s', 'merhaba', 'mrb',
        'gunaydin', 'günaydın', 'iyi aksamlar', 'iyi akşamlar', 'iyi geceler',
        'naber', 'nasilsin', 'nasılsın', 'test', 'deneme', 'hey', 'alo',
      };
      if (yasakliSohbet.contains(sade) || txt.length < 25) {
        _ustBildirimGoster(
          'Duyurular kanalı sohbet değil, resmi cami duyuruları içindir. Lütfen en az 25 karakterli bilgilendirici bir duyuru metni yazın.',
          hata: true,
        );
        return;
      }
    }

    // 2. Yasaklama (ban) kontrolü
    final simdiMs = DateTime.now().millisecondsSinceEpoch;
    if (_yasakBitisMs > simdiMs) {
      final kalanSaat =
          ((_yasakBitisMs - simdiMs) / (1000 * 60 * 60)).ceil();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFB91C1C),
            content: Text(
              'Topluluk kuralları ihlali nedeniyle mesaj gönderiminiz $kalanSaat saat süreyle durdurulmuştur.',
            ),
          ),
        );
      }
      return;
    }

    // 3. Sıfır toleranslı moderasyon filtresi & kademeli otomatik ban sistemi
    final kontrol = ModerasyonServisi.kontrolEt(txt);
    if (!kontrol.izinli) {
      await _ihlalKaydetVeCezalandir(kontrol);
      return;
    }
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    final saat =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final rolEtiket = _kullaniciRol == 'bas_yonetici'
        ? 'Üst Yönetici'
        : (_kullaniciRol == 'yonetici' ? 'Alt Yönetici' : 'Üye');
    final yYazar = _yanitlanan?.gonderen;
    final yHedefUid = _yanitlanan?.yazarUid;
    final yTemiz = _yanitlanan == null ? '' : _mesajOnizlemeMetni(_yanitlanan!.metin);
    final yOzet = _yanitlanan == null
        ? null
        : (yTemiz.length > 56 ? '${yTemiz.substring(0, 56)}...' : yTemiz);
    final yeni = _CamiMesaj(
      id: now.millisecondsSinceEpoch.toString(),
      yazarUid: FirebaseAuth.instance.currentUser?.uid ?? '',
      yazarAvatar: _benimAvatar,
      kanal: _seciliKanal,
      gonderen: _kullaniciAdi.trim().isNotEmpty ? _kullaniciAdi.trim() : 'Üye',
      rol: rolEtiket,
      metin: txt,
      saat: saat,
      benden: true,
      yanitYazar: yYazar,
      yanitOzet: yOzet,
    );
    setState(() {
      _gonderiliyor = true;
      _mesajlar.add(yeni);
      _mesajCtrl.clear();
      _yanitlanan = null;
    });
    try {
      await _kaydet();
      await FirebaseCanliServisi.camiMesajiGonder(
        camiAdi: _seciliCami,
        yazarAd: _kullaniciAdi.trim().isNotEmpty ? _kullaniciAdi.trim() : 'Üye',
        metin: txt,
        kategori: _seciliKanal,
        bolum: _seciliBolum,
        yazarRol: rolEtiket,
        yanitYazar: yYazar,
        yanitOzet: yOzet,
        yanitHedefUid: yHedefUid,
        yazarAvatar: _benimAvatar,
      );
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Mesaj, yanıt ve kart paylaşımı: SADECE Üst Yönetici ve Alt Yöneticiler.
  bool get _yazmaYetkisiVar => _forumYazabilir;

  /// Beğeni / tepki: Yasaklı veya susturulmuş olmayan tüm doğrulanmış üyeler beğenebilir.
  bool get _begeniYetkisiVar {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return false;
    final kurucu = FirebaseCanliServisi.kurucuMu(u.email);
    if (!kurucu && !u.emailVerified) return false;
    return !_susturuldu &&
        DateTime.now().millisecondsSinceEpoch >= _yasakBitisMs;
  }

  /// Kademeli Otomatik Ban & Kalıcı Forum Kapatma Motoru:
  /// - 1. İhlal: Kesin uyarı (1/2)
  /// - 2. İhlal: Son uyarı (2/2 — bir sonrakinde otomatik ban!)
  /// - 3. İhlal: 1 SAAT otomatik forum banı (ekran anında kilitlenir)
  /// - 4. İhlal: 24 SAAT otomatik forum banı (ekran anında kilitlenir)
  /// - 5+ İhlal: KALICI FORUM KAPATMA (yerel + Firestore senkron)
  Future<void> _ihlalKaydetVeCezalandir(ModerasyonSonuc kontrol) async {
    HapticFeedback.heavyImpact();
    final sebep = kontrol.sebep ?? 'Mesajınız topluluk kurallarına aykırı olduğu için engellendi.';
    if (!kontrol.ihlalSayilir) {
      _yetkiUyariGoster(sebep);
      return;
    }
    _ihlalSayisi++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cami_forum_ihlal_v1', _ihlalSayisi);

    String uyariMetni;
    if (_ihlalSayisi == 1) {
      uyariMetni = '$sebep (Uyarı 1/2 — Tekrarında otomatik ban uygulanır)';
    } else if (_ihlalSayisi == 2) {
      uyariMetni = '$sebep (SON UYARI 2/2 — Bir sonraki ihlalde 1 saat otomatik ban!)';
    } else if (_ihlalSayisi == 3) {
      _yasakBitisMs = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch;
      await prefs.setInt('cami_forum_yasak_ms_v1', _yasakBitisMs);
      uyariMetni = 'OTOMATİK BAN (1 SAAT): Tekrarlanan küfür/kural ihlali nedeniyle forum 1 saat kapatıldı.';
      await FirebaseCanliServisi.otomatikBanKaydet(
        ihlalSayisi: _ihlalSayisi,
        yasakBitisMs: _yasakBitisMs,
        kaliciBan: false,
        sonSebep: sebep,
      );
    } else if (_ihlalSayisi == 4) {
      _yasakBitisMs = DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch;
      await prefs.setInt('cami_forum_yasak_ms_v1', _yasakBitisMs);
      uyariMetni = 'OTOMATİK BAN (24 SAAT): Kural ihlali tekrarlandığı için forum 24 saat kapatıldı. Bir sonraki ihlalde KALICI olarak kapatılacaktır!';
      await FirebaseCanliServisi.otomatikBanKaydet(
        ihlalSayisi: _ihlalSayisi,
        yasakBitisMs: _yasakBitisMs,
        kaliciBan: false,
        sonSebep: sebep,
      );
    } else {
      _kaliciBan = true;
      _susturuldu = true;
      await prefs.setBool('cami_forum_kalici_ban_v1', true);
      await prefs.setBool('cami_forum_susturuldu_v1', true);
      uyariMetni = 'KALICI ENGEL: Tekrarlanan küfür/kural ihlali nedeniyle Cami Forumu erişiminiz kalıcı olarak kapatıldı!';
      await FirebaseCanliServisi.otomatikBanKaydet(
        ihlalSayisi: _ihlalSayisi,
        yasakBitisMs: _yasakBitisMs,
        kaliciBan: true,
        sonSebep: sebep,
      );
    }

    if (mounted) {
      setState(() {}); // Ban/kalıcı kilit ekranını ANINDA devreye al
      _ustBildirimGoster(
        uyariMetni,
        hata: true,
        ikon: Icons.gavel_rounded,
        sure: const Duration(milliseconds: 3000),
      );
    }
  }

  /// Mesaj yazma alanını ASLA kapatmayan, üstte çıkan küçük ve estetik bildirim hapı.
  void _ustBildirimGoster(
    String mesaj, {
    bool hata = false,
    IconData? ikon,
    Duration? sure,
  }) {
    if (!mounted) return;
    _ustToastTimer?.cancel();
    _ustToastEntry?.remove();
    _ustToastEntry = null;

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight + 8;
    final bgColor = hata
        ? const Color(0xFF991B1B).withValues(alpha: 0.96)
        : const Color(0xFF0A3A2D).withValues(alpha: 0.96);
    final borderColor = hata
        ? const Color(0xFFFCA5A5).withValues(alpha: 0.65)
        : const Color(0xFFE5C158).withValues(alpha: 0.65);

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: topPad,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: GestureDetector(
              onTap: () {
                _ustToastTimer?.cancel();
                _ustToastEntry?.remove();
                _ustToastEntry = null;
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderColor, width: 1.1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ikon ?? (hata ? Icons.gavel_rounded : Icons.check_circle_outline_rounded),
                        color: hata ? const Color(0xFFFEE2E2) : const Color(0xFFE5C158),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          mesaj,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _ustToastEntry = entry;
    overlay.insert(entry);
    _ustToastTimer = Timer(
      sure ?? Duration(milliseconds: hata ? 2600 : 1800),
      () {
        _ustToastEntry?.remove();
        _ustToastEntry = null;
      },
    );
  }

  void _yetkiUyariGoster(String mesaj) {
    _ustBildirimGoster(mesaj, hata: true, ikon: Icons.lock_outline_rounded);
  }

  void _yanitBaslat(_CamiMesaj m) {
    if (!_yazmaYetkisiVar) {
      _yetkiUyariGoster(
        'Yalnızca Üst Yönetici ve Alt Yöneticiler mesaj ve yanıt yazabilir. Üyeler mesajları okuyabilir ve beğenebilir.',
      );
      return;
    }
    setState(() => _yanitlanan = m);
  }

  Future<void> _tepkiToggle(_CamiMesaj m, String emoji) async {
    if (!_begeniYetkisiVar) {
      _yetkiUyariGoster(
        'Beğeni verebilmek için doğrulanmış ve aktif bir üye olmanız gerekir.',
      );
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if (m.benimTepkiler.contains(emoji)) {
        m.benimTepkiler.remove(emoji);
        final yeni = (m.tepkiler[emoji] ?? 1) - 1;
        if (yeni <= 0) {
          m.tepkiler.remove(emoji);
        } else {
          m.tepkiler[emoji] = yeni;
        }
      } else {
        m.benimTepkiler.add(emoji);
        m.tepkiler[emoji] = (m.tepkiler[emoji] ?? 0) + 1;
      }
    });
    await _kaydet();
    if (m.docYol.isNotEmpty) {
      await FirebaseCanliServisi.mesajTepkiGuncelle(
        docYol: m.docYol,
        emoji: emoji,
        ekle: m.benimTepkiler.contains(emoji),
      );
    }
  }

  Future<void> _mesajDuzenleDialog(_CamiMesaj m) async {
    final ctrl = TextEditingController(text: m.metin);
    final yeniMetin = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit_rounded, color: Color(0xFF0E7A61), size: 22),
            SizedBox(width: 8),
            Text('Mesajı Düzenle'),
          ],
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'Mesajınızı güncelleyin...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, ctrl.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (yeniMetin == null || yeniMetin.isEmpty || yeniMetin == m.metin) return;

    final kontrol = ModerasyonServisi.kontrolEt(yeniMetin);
    if (!kontrol.izinli) {
      await _ihlalKaydetVeCezalandir(kontrol);
      return;
    }

    if (m.docYol.isNotEmpty) {
      final ok = await FirebaseCanliServisi.mesajDuzenle(
        docYol: m.docYol,
        yeniMetin: yeniMetin,
      );
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mesaj güncellenemedi. Bağlantınızı kontrol edin.')),
        );
        return;
      }
    }
    if (mounted) {
      setState(() {
        final idx = _mesajlar.indexWhere((x) => x.id == m.id);
        if (idx >= 0) {
          _mesajlar[idx] = _CamiMesaj(
            id: m.id,
            docYol: m.docYol,
            yazarUid: m.yazarUid,
            kanal: m.kanal,
            gonderen: m.gonderen,
            rol: m.rol,
            metin: yeniMetin,
            saat: m.saat,
            benden: m.benden,
            duzenlendi: true,
            sabitlendi: m.sabitlendi,
            yanitYazar: m.yanitYazar,
            yanitOzet: m.yanitOzet,
            tepkiler: m.tepkiler,
            benimTepkiler: m.benimTepkiler,
          );
        }
      });
      await _kaydet();
      if (mounted) {
        _ustBildirimGoster('Mesajınız güncellendi.');
      }
    }
  }

  Future<void> _mesajSilOnay(_CamiMesaj m) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Mesajı Sil'),
        content: Text(
          m.benden
              ? 'Bu mesajı herkesten kalıcı olarak silmek istiyor musunuz?'
              : '${m.gonderen} kullanıcısının mesajını kanaldan kalıcı olarak silmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
            ),
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (onay != true) return;
    if (m.docYol.isNotEmpty) {
      await FirebaseCanliServisi.mesajSil(m.docYol);
    }
    if (mounted) {
      setState(() {
        _mesajlar.removeWhere((x) => x.id == m.id);
      });
      await _kaydet();
      if (mounted) {
        _ustBildirimGoster('Mesaj silindi.');
      }
    }
  }

  void _mesajMenuAc(_CamiMesaj m) {
    final yonetici = _kullaniciRol == 'bas_yonetici' || _kullaniciRol == 'yonetici';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: _hizliTepkiler.map((e) {
                  final secili = m.benimTepkiler.contains(e);
                  return InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      Navigator.pop(ctx);
                      _tepkiToggle(m, e);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: secili
                            ? Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.2)
                            : Theme.of(context).colorScheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              if (_yazmaYetkisiVar)
                ListTile(
                  leading: const Icon(Icons.reply_rounded),
                  title: const Text('Bu Mesajı Yanıtla'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _yanitBaslat(m);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Metni Kopyala'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: _mesajOnizlemeMetni(m.metin)));
                  _ustBildirimGoster('Mesaj kopyalandı.', ikon: Icons.copy_rounded);
                },
              ),
              if (m.benden && !m.metin.startsWith('[IMG:') && !m.metin.contains('[GORSEL:'))
                ListTile(
                  leading: const Icon(Icons.edit_rounded, color: Color(0xFF0E7A61)),
                  title: const Text('Mesajı Düzenle'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _mesajDuzenleDialog(m);
                  },
                ),
              if (yonetici && m.docYol.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.push_pin_rounded, color: Color(0xFFD97706)),
                  title: Text(m.sabitlendi ? 'Sabitlemeyi Kaldır' : 'Mesajı Kanala Sabitle'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final yeniDurum = !m.sabitlendi;
                    await FirebaseCanliServisi.mesajSabitle(
                      docYol: m.docYol,
                      sabitlendi: yeniDurum,
                    );
                    if (mounted) {
                      _ustBildirimGoster(
                        yeniDurum ? 'Mesaj sabitlendi.' : 'Sabitleme kaldırıldı.',
                        ikon: Icons.push_pin_rounded,
                      );
                    }
                  },
                ),
              if (m.benden || yonetici)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                  title: const Text('Mesajı Sil', style: TextStyle(color: Color(0xFFDC2626))),
                  onTap: () {
                    Navigator.pop(ctx);
                    _mesajSilOnay(m);
                  },
                ),
              if (_sikayetVeEngelYapabilirMi(m)) ...[
                ListTile(
                  leading: const Icon(Icons.flag_outlined, color: Color(0xFFD97706)),
                  title: const Text('Mesajı Şikayet Et'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (!_sikayetVeEngelYapabilirMi(m)) {
                      _yetkiUyariGoster(
                        'Üst yöneticileri ve yetkilileri şikayet edemezsiniz.',
                      );
                      return;
                    }
                    await FirebaseCanliServisi.sikayetGonder(
                      camiAdi: _seciliCami,
                      mesajMetni: '${m.gonderen}: ${m.metin}',
                      sebep: 'Kullanıcı şikayeti',
                    );
                    if (mounted) {
                      _ustBildirimGoster('${m.gonderen} şikayeti yöneticiye iletildi.', ikon: Icons.flag_outlined);
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.block_rounded, color: Color(0xFFDC2626)),
                  title: Text('${m.gonderen} Kullanıcısını Engelle'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (!_sikayetVeEngelYapabilirMi(m)) {
                      _yetkiUyariGoster(
                        'Üst yöneticileri ve yetkilileri engelleyemezsiniz.',
                      );
                      return;
                    }
                    setState(() => _engellenenler.add(m.gonderen));
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setStringList(
                      'cami_forum_engellenenler_v1',
                      _engellenenler.toList(),
                    );
                    await FirebaseCanliServisi.bulutVerileriniYedekle();
                    if (mounted) {
                      _ustBildirimGoster('${m.gonderen} engellendi.', ikon: Icons.block_rounded);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _kvkkOnayDialogu() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('KVKK & Topluluk Kuralları'),
        content: const SingleChildScrollView(
          child: Text(
            'Cami Topluluğu kanallarında:\n'
            '• Küfür, argo, hakaret, siyasi propaganda ve spam otomatik filtreyle engellenir.\n'
            '• Kural ihlallerinde geçici veya kalıcı erişim kısıtlaması uygulanır; kısıtlamalara itiraz hakkınız saklıdır.\n'
            '• 6698 sayılı KVKK kapsamında yalnızca gönüllü paylaştığınız mesajlar işlenir, üçüncü taraflarla reklam amaçlı paylaşılmaz.',
            style: TextStyle(height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Okudum, Kabul Ediyorum'),
          ),
        ],
      ),
    );
    if (onay == true && mounted) {
      setState(() => _kvkkOnayli = true);
      return true;
    }
    return false;
  }

  Color _avatarRengi(String ad) {
    const renkler = [
      Color(0xFF0E7A61),
      Color(0xFF1D4ED8),
      Color(0xFFB45309),
      Color(0xFF7C3AED),
      Color(0xFFBE185D),
    ];
    final idx = ad.codeUnits.fold<int>(0, (a, b) => a + b) % renkler.length;
    return renkler[idx];
  }


  Future<void> _yeniMesajBildirimiKontrolEt({
    required String msgId,
    required String yazar,
    required String metin,
    required bool banaYanitMi,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final mesajAcik = prefs.getBool('forum_bildirim_mesaj') ?? true;
    final yanitAcik = prefs.getBool('forum_bildirim_yanit') ?? true;
    final kisa = metin.startsWith('[GORSEL]') ? 'Bir görsel paylaştı' : metin;
    if (banaYanitMi && yanitAcik) {
      await BildirimServisi.forumBildirimiGoster(
        id: msgId.hashCode,
        baslik: 'Mesajınıza yanıt geldi • $yazar',
        icerik: kisa,
      );
    } else if (mesajAcik) {
      await BildirimServisi.forumBildirimiGoster(
        id: msgId.hashCode,
        baslik: '$_seciliCami • $yazar',
        icerik: kisa,
      );
    }
  }

  bool _turkiyeIcindeMi() {
    if (widget.lat == 0.0 && widget.lng == 0.0) return true;
    return widget.lat >= 35.8 &&
        widget.lat <= 42.2 &&
        widget.lng >= 25.6 &&
        widget.lng <= 44.9;
  }

  Widget _rolRozetiOlustur(String hamRol, ColorScheme cs) {
    final r = hamRol.toLowerCase();
    final bool ust = r.contains('baş') || r.contains('üst') || r.contains('geliştirici') || r == 'bas_yonetici';
    final bool alt = !ust && (r.contains('yönetici') || r.contains('alt') || r == 'yonetici');
    final String etiket = ust ? 'Üst Yönetici' : (alt ? 'Alt Yönetici' : 'Üye');
    final IconData ikon = ust
        ? Icons.workspace_premium_rounded
        : (alt ? Icons.verified_user_rounded : Icons.person_rounded);
    final Color renk = ust
        ? const Color(0xFFF5CF6B)
        : (alt ? const Color(0xFF34D399) : const Color(0xFF94A3B8));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: renk.withValues(alpha: 0.45), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 11.5, color: renk),
          const SizedBox(width: 3.5),
          Text(
            etiket,
            style: TextStyle(
              fontSize: 10,
              color: renk,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }


  Widget _forumKurallariKarti(ColorScheme cs) {
    const kurallar = [
      (
        Icons.my_location_rounded,
        'GPS ile Gerçek Cami Doğrulaması',
        'Rastgele cami atanmaz. Üyeler GPS konumlarıyla yalnızca kendi mahallelerindeki camiyi seçip doğrulayarak katılır.'
      ),
      (
        Icons.visibility_off_rounded,
        'Üst Düzey Mahremiyet & Ekran Koruması',
        'Forum boyunca ekran görüntüsü ve ekran kaydı engellidir. E-posta, telefon ve konum bilgileriniz diğer üyelere asla gösterilmez.'
      ),
      (
        Icons.no_accounts_rounded,
        'Özel Mesajlaşma (DM) Kapalıdır',
        'Huzur Vakti yalnızca topluluk forumu olarak çalışır; kullanıcılar birbirine özel mesaj atamaz.'
      ),
      (
        Icons.photo_filter_rounded,
        'Yalnızca Onaylı Kartlar & Emojiler',
        'Mahremiyet ve güvenlik gereği telefon galerisinden fotoğraf veya ekran görüntüsü paylaşımı kapalıdır; sadece uygulamanın onaylı İslami kartları ve emojileri paylaşılabilir.'
      ),
      (
        Icons.admin_panel_settings_rounded,
        'Yetki Hiyerarşisi & Paylaşım Düzeni',
        'Mesaj, yanıt ve onaylı kart paylaşımı yalnızca Üst Yönetici ve Alt Yöneticilere aittir. Üyeler mesajları okuyabilir ve beğenebilir (kullanıcı başına 1 beğeni). Üyeler ve Alt Yöneticiler üst yetkilileri şikayet edemez veya engelleyemez.'
      ),
      (
        Icons.shield_outlined,
        'Tarikat, İzinsiz Oluşum & Örgütlenme Yasağı',
        'Hiçbir tarikat, izinsiz oluşum, örgütlenme, gizli toplantı çağrısı veya Telegram/WhatsApp harici grup daveti kesinlikle yasaktır. Güvenlik filtresi bu içerikleri anında engeller.'
      ),
      (
        Icons.gavel_rounded,
        'Sıfır Tolerans & 3 Aşamalı İhtar / Otomatik Ban',
        'Küfür, hakaret, cinsel/+18 içerik, siyasi propaganda, IBAN/bağış/para talebi, bahis ve harici link paylaşımı yasaktır. Kural ihlalinde resmî uyarı bildirimi gider; tekrarı hâlinde 3. ihtarda hesap otomatik kalıcı banlanır.'
      ),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE5C158).withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.policy_rounded, color: Color(0xFFE5C158), size: 20),
              SizedBox(width: 8),
              Text(
                'Cami Forumu Kuralları & Mahremiyet',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...kurallar.map(
            (k) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(k.$1, size: 17, color: const Color(0xFFE5C158)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k.$2,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          k.$3,
                          style: TextStyle(
                            fontSize: 11.8,
                            color: cs.onSurfaceVariant,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _kurallarSheetAc() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _forumKurallariKarti(cs),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Anladım'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kapaliDurumEkrani({
    required String baslik,
    required String altBaslik,
    required String aciklama,
    required String gorselYol,
    required IconData ikon,
    required String butonMetin,
    required VoidCallback onButon,
  }) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cami Topluluğu & Forum'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              image: DecorationImage(
                image: AssetImage(gorselYol),
                fit: BoxFit.cover,
              ),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                width: 1.4,
              ),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xB8041712), Color(0xE003100C)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                        border: Border.all(color: const Color(0xFFE5C158), width: 1.4),
                      ),
                      child: Icon(ikon, size: 34, color: const Color(0xFFF5CF6B)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      baslik,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      altBaslik,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFF5CF6B),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      aciklama,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE5C158),
                          foregroundColor: const Color(0xFF061E18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: onButon,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: Text(
                          butonMetin,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _forumKurallariKarti(Theme.of(context).colorScheme),
        ],
      ),
    ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aktifKullanici = FirebaseAuth.instance.currentUser;
    final bool ustYonetici = FirebaseCanliServisi.kurucuMu(aktifKullanici?.email);

    // 1. ÜYE OLMAYAN KİŞİ FORUM EKRANINI GÖREMEZ
    if (aktifKullanici == null || aktifKullanici.isAnonymous) {
      return _kapaliDurumEkrani(
        baslik: 'Cami Topluluğu Üyelere Özeldir',
        altBaslik: 'Güvenli ve Doğrulanmış Mahalle Cemaati',
        aciklama:
            'Cami Forumu mesajlarını görüntülemek, duyuruları takip etmek ve mahallenizdeki cami cemaatine katılmak için ücretsiz üyelik oluşturmanız veya giriş yapmanız gerekmektedir.',
        gorselYol: 'assets/hero_cami_gece.jpg',
        ikon: Icons.lock_person_rounded,
        butonMetin: 'Üye Ol / Giriş Yap',
        onButon: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UyelikEkrani()),
          );
          if (mounted) _yukle();
        },
      );
    }

    // 2. YURT DIŞI GPS KONUMUNDA FORUM KAPALI (ÇOK YAKINDA)
    if (!ustYonetici && !_turkiyeIcindeMi()) {
      return _kapaliDurumEkrani(
        baslik: 'Bölgenizde Çok Yakında!',
        altBaslik: 'Yurt Dışı Cami Topluluğu Hazırlanıyor',
        aciklama:
            'Cami Forumu şu anda yalnızca Türkiye\'deki camiler ve mahalle cemaatleri için aktiftir. Bulunduğunuz bölge için altyapı çalışmalarımız devam ediyor; en kısa sürede bölgenizde de yayında olacağız.',
        gorselYol: 'assets/kudus_banner.jpg',
        ikon: Icons.public_rounded,
        butonMetin: 'Vakitlere Dön',
        onButon: () => Navigator.pop(context),
      );
    }

    // 3. BANLI, KALICI ENGELLİ VEYA SUSTURULMUŞ KULLANICIYA FORUM TAMAMEN KAPATILIR
    final simdiMs = DateTime.now().millisecondsSinceEpoch;
    final geciciBanli = simdiMs < _yasakBitisMs;
    if (!ustYonetici && (_kaliciBan || _susturuldu || geciciBanli)) {
      final kalanDkToplam = geciciBanli ? ((_yasakBitisMs - simdiMs) / 60000).ceil() : 0;
      final kalanSaat = kalanDkToplam ~/ 60;
      final kalanDk = kalanDkToplam % 60;
      final sureMetin = kalanSaat > 0
          ? '$kalanSaat saat $kalanDk dk kaldı'
          : '$kalanDkToplam dk kaldı';
      return _kapaliDurumEkrani(
        baslik: _kaliciBan
            ? 'Forum Erişiminiz Kalıcı Olarak Kapatıldı'
            : 'Forum Erişiminiz Kısıtlandı',
        altBaslik: _kaliciBan
            ? 'Tekrarlanan Küfür / Kural İhlali • Otomatik Kalıcı Engel'
            : _susturuldu
                ? 'Yönetici Kararıyla Hesap Susturuldu / Engellendi'
                : 'Otomatik Sistem Banı ($sureMetin)',
        aciklama: _kaliciBan
            ? 'Uyarı ve geçici uzaklaştırmalara rağmen küfür, hakaret, siyasi veya dini değerlere saygısızlık denemesi tekrarlandığı için Cami Forumu erişiminiz otomatik sistem tarafından kalıcı olarak kapatılmıştır.'
            : _susturuldu
                ? 'Topluluk kurallarına aykırı davranış tespit edildiği için Cami Forumu erişiminiz yönetici tarafından kapatılmıştır. Kurallar tüm üyeler için kesin ve bağlayıcıdır.'
                : 'Tekrarlanan kural ihlali nedeniyle otomatik sistem tarafından Cami Forumu erişiminiz geçici olarak kapatılmıştır ($sureMetin). Tekrarında erişiminiz kalıcı olarak kapatılacaktır.',
        gorselYol: 'assets/hero_cami_gece.jpg',
        ikon: Icons.block_rounded,
        butonMetin: 'Ana Ekrana Dön',
        onButon: () => Navigator.pop(context),
      );
    }

    // 4. ÜST YÖNETİCİ FORUMU BAKIM / İYİLEŞTİRME NEDENİYLE KAPATTIYSA
    if (!_forumAktif && !ustYonetici) {
      return _kapaliDurumEkrani(
        baslik: 'Cami Forumu Bakım / Güncelleme Sürecinde',
        altBaslik: 'Yakında Yeniden Açılacak',
        aciklama: _bakimMesaji.isNotEmpty
            ? _bakimMesaji
            : 'Cami Forumu şu anda bakım ve güncelleme sürecindedir. Sizlere daha hızlı ve güvenli bir deneyim sunmak için çalışıyoruz; çok yakında yeniden açılacaktır.',
        gorselYol: 'assets/medine_banner.jpg',
        ikon: Icons.construction_rounded,
        butonMetin: 'Ana Ekrana Dön',
        onButon: () => Navigator.pop(context),
      );
    }

    if (!_testModuAcik) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cami Topluluğu & Forum'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0D5C4A), Color(0xFF062E25)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.7),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0B5D4B).withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _rozetDokun,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF0C75E)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.hourglass_top_rounded,
                            color: Color(0xFFFFE082),
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'ÇOK YAKINDA • GELİŞTİRİLİYOR',
                            style: TextStyle(
                              color: Color(0xFFFFE082),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Icon(
                    Icons.forum_rounded,
                    size: 62,
                    color: Color(0xFFF6D97A),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Cami Cemaati Mesajlaşma & Forum',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Mahallenizdeki cami cemaatiyle kanal bazlı sohbet edebileceğiniz, duyuruları ve mukabele halkalarını anlık takip edebileceğiniz güvenli mesajlaşma alanı hazırlanıyor.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _ozellikSatiri(
              context,
              Icons.campaign_rounded,
              'Sabitlenen Cami Duyuruları',
              'Teravih, kandil programları, sabah namazı buluşmaları ve ders saatleri tek ekranda.',
            ),
            _ozellikSatiri(
              context,
              Icons.chat_bubble_rounded,
              'Kanallı Canlı Cemaat Sohbeti',
              'Alıntılı yanıtlar, hızlı tepkiler ve komşularla güvenli sohbet odaları.',
            ),
            _ozellikSatiri(
              context,
              Icons.menu_book_rounded,
              'Ortak Hatim & Mukabele Takibi',
              'Cüz paylaşımı ve günlük mukabele hatırlatmaları.',
            ),
            _ozellikSatiri(
              context,
              Icons.volunteer_activism_rounded,
              'Mahalle Yardımlaşma & İkram Panosu',
              'İhtiyaç sahipleri ve hayır organizasyonları için dayanışma kanalı.',
            ),
          ],
        ),
      );
    }

    final q = _aramaSorgu.trim().toLowerCase();
    final kanalMesajlari = _mesajlar
        .where((m) =>
            m.kanal == _seciliKanal &&
            (_rolSeviyesi(m.rol) >= 2 || !_engellenenler.contains(m.gonderen)) &&
            (q.isEmpty ||
                m.metin.toLowerCase().contains(q) ||
                m.gonderen.toLowerCase().contains(q)))
        .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _camiDegistir,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: cs.primary.withValues(alpha: 0.18),
                  child: Icon(Icons.mosque_rounded, color: cs.primary, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _seciliCami,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down_rounded, size: 18),
                        ],
                      ),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF22C55E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Canlı Topluluk • $_seciliKanal',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Camilerim & Cami Ekle',
            onPressed: _katilinanCamileriYonetSheetAc,
            icon: const Icon(Icons.add_location_alt_rounded, color: Color(0xFFE5C158)),
          ),
          PopupMenuButton<String>(
            tooltip: 'Forum Menüsü',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (sec) {
              if (sec == 'mesaj_ara') {
                setState(() {
                  _aramaAcik = !_aramaAcik;
                  if (!_aramaAcik) _aramaSorgu = '';
                });
              } else if (sec == 'kurallar') {
                _kurallarSheetAc();
              } else if (sec == 'yenile') {
                _bulutDinle();
                _ustBildirimGoster('Cami forumu canlı bağlantısı yenilendi.');
              } else if (sec == 'camiler') {
                _katilinanCamileriYonetSheetAc();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'camiler',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.mosque_rounded, size: 19),
                  title: Text('Camilerim & Cami Ekle'),
                ),
              ),
              PopupMenuItem(
                value: 'mesaj_ara',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_aramaAcik ? Icons.close_rounded : Icons.search_rounded, size: 19),
                  title: Text(_aramaAcik ? 'Mesaj Aramasını Kapat' : 'Mesajlarda Ara'),
                ),
              ),
              const PopupMenuItem(
                value: 'kurallar',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.policy_outlined, size: 19),
                  title: Text('Forum Kuralları & Mahremiyet'),
                ),
              ),
              const PopupMenuItem(
                value: 'yenile',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.refresh_rounded, size: 19),
                  title: Text('Canlı Bağlantıyı Yenile'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Kompakt Kullanıcı Kimliği & Katıldığım Camiler Şeridi
          Container(
            margin: const EdgeInsets.fromLTRB(10, 3, 10, 2),
            padding: const EdgeInsets.fromLTRB(9, 5, 9, 5),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF10221D) : const Color(0xFFF4EFE2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: isDark ? 0.28 : 0.42),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: _ustYoneticiMi
                          ? const Color(0xFFD4A024)
                          : cs.primary.withValues(alpha: 0.18),
                      child: Icon(
                        _ustYoneticiMi
                            ? Icons.admin_panel_settings_rounded
                            : (_kullaniciRol == 'yonetici'
                                ? Icons.verified_user_rounded
                                : Icons.person_rounded),
                        size: 14,
                        color: _ustYoneticiMi ? const Color(0xFF0A1412) : cs.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _kullaniciAdi.trim().isEmpty ? 'Misafir' : _kullaniciAdi.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: _ustYoneticiMi
                            ? const Color(0xFFD4A024).withValues(alpha: 0.20)
                            : (_yazmaYetkisiVar
                                ? const Color(0xFF10B981).withValues(alpha: 0.16)
                                : cs.surfaceContainerHighest),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _ustYoneticiMi
                            ? 'Üst Yönetici'
                            : (_kullaniciRol == 'yonetici'
                                ? 'Alt Yönetici'
                                : (_yazmaYetkisiVar ? 'Onaylı Üye' : 'Üye')),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: _ustYoneticiMi
                              ? const Color(0xFFE5C158)
                              : (_yazmaYetkisiVar ? const Color(0xFF10B981) : cs.onSurfaceVariant),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    InkWell(
                      onTap: () {
                        final kisiler = <String, String>{};
                        for (final m in _mesajlar) {
                          if (m.gonderen.trim().isNotEmpty) {
                            kisiler[m.gonderen.trim()] = m.rol;
                          }
                        }
                        if (_kullaniciAdi.trim().isNotEmpty) {
                          kisiler[_kullaniciAdi.trim()] = _ustYoneticiMi
                              ? 'Üst Yönetici'
                              : (_kullaniciRol == 'yonetici' ? 'Alt Yönetici' : 'Üye');
                        }
                        showModalBottomSheet(
                          context: context,
                          showDragHandle: true,
                          builder: (ctx) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.groups_rounded, color: cs.primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$_seciliCami • Aktif Katılımcılar (${kisiler.length})',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Flexible(
                                  child: ListView(
                                    shrinkWrap: true,
                                    children: kisiler.entries.map((e) {
                                      return ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        leading: CircleAvatar(
                                          radius: 16,
                                          backgroundColor: cs.primary.withValues(alpha: 0.16),
                                          child: Text(
                                            e.key.substring(0, 1).toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: cs.primary,
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          e.key,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cs.primary.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            e.value,
                                            style: TextStyle(
                                              fontSize: 10.8,
                                              fontWeight: FontWeight.w700,
                                              color: cs.primary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.38),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.groups_rounded, size: 13, color: Color(0xFF10B981)),
                            SizedBox(width: 3),
                            Text(
                              'Aktifler',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    InkWell(
                      onTap: _katilinanCamileriYonetSheetAc,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: cs.primary.withValues(alpha: 0.30)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_location_alt_rounded, size: 13, color: cs.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Cami Ekle (${_katilinanCamiler.length}/$_maxCamiKatilim)',
                              style: TextStyle(
                                fontSize: 10.8,
                                fontWeight: FontWeight.w800,
                                color: cs.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_katilinanCamiler.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 30,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _katilinanCamiler.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final camiAd = _katilinanCamiler[idx];
                        final aktifMi = camiAd == _seciliCami;
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            if (aktifMi) return;
                            setState(() {
                              _seciliCami = camiAd;
                              _yanitlanan = null;
                            });
                            _bulutDinle();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: aktifMi
                                  ? cs.primary
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : Colors.black.withValues(alpha: 0.05)),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: aktifMi
                                    ? const Color(0xFFE5C158)
                                    : cs.outlineVariant.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.mosque_rounded,
                                  size: 12,
                                  color: aktifMi ? Colors.white : cs.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  camiAd,
                                  style: TextStyle(
                                    fontSize: 11.2,
                                    fontWeight: aktifMi ? FontWeight.w800 : FontWeight.w600,
                                    color: aktifMi ? Colors.white : cs.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_aramaAcik)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _aramaSorgu = v),
                decoration: InputDecoration(
                  hintText: 'Mesaj veya yazar ara...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 19),
                  isDense: true,
                  filled: true,
                  fillColor: cs.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          // Kanal çubuğu
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _kanallar.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final (ad, ikon) = _kanallar[idx];
                final secili = ad == _seciliKanal;
                final adet = _mesajlar.where((m) => m.kanal == ad).length;
                return ChoiceChip(
                  avatar: Icon(
                    ikon,
                    size: 16,
                    color: secili ? cs.onPrimary : cs.primary,
                  ),
                  label: Text('$ad ($adet)'),
                  selected: secili,
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: secili ? cs.onPrimary : cs.onSurface,
                  ),
                  onSelected: (_) => setState(() {
                    _seciliKanal = ad;
                    _yanitlanan = null;
                  }),
                );
              },
            ),
          ),

          // Sabitlenen duyuru şeridi
          if (_sabitDuyuruAcik)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 2, 12, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0C75E).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.push_pin_rounded,
                    size: 16,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Pazar sabah namazı buluşması & çorba ikramı — tüm mahallemiz davetlidir.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _sabitDuyuruAcik = false),
                    child: const Icon(Icons.close_rounded, size: 16),
                  ),
                ],
              ),
            ),

          // Mesaj akışı (GPS ile Cami Seçimi ve Doğrulama — rastgele cami atanmaz!)
          Expanded(
            child: (_seciliCami.isEmpty || !_katilinanCamiler.contains(_seciliCami))
                ? ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFE5C158).withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _ustYoneticiMi
                                  ? Icons.admin_panel_settings_rounded
                                  : Icons.my_location_rounded,
                              size: 40,
                              color: const Color(0xFFE5C158),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _ustYoneticiMi
                                  ? 'Üst Yönetici — Tüm Camilere Tam Erişim'
                                  : '5 km Çevrenizdeki Caminizi Seçin',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _ustYoneticiMi
                                  ? 'Üst Yönetici olarak GPS zorunluluğundan muafsınız. Haritadaki 5 km camileri tarayabilir veya istisnai olarak yeni bir forum sayfası açabilirsiniz.'
                                  : 'Güvenlik ve doğruluk için yalnızca haritada (Maps/OSM) doğrulanmış, 5 km çevrenizdeki gerçek camilere katılabilirsiniz. Yeni forum sayfası açma yetkisi yalnızca Üst Yöneticiye aittir.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.8,
                                color: cs.onSurfaceVariant,
                                height: 1.42,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (_ustYoneticiMi)
                                  FilledButton.icon(
                                    onPressed: _manuelCamiEkleDialog,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFD4A024),
                                      foregroundColor: const Color(0xFF0A1412),
                                    ),
                                    icon: const Icon(Icons.add_business_rounded, size: 17),
                                    label: const Text('Yeni Forum Sayfası Aç (Üst Yönetici)'),
                                  ),
                                FilledButton.tonalIcon(
                                  onPressed: () => _gpsCamileriYukle(kullaniciTetikledi: true),
                                  icon: const Icon(Icons.gps_fixed_rounded, size: 16),
                                  label: const Text('5 km Doğrulanmış Camileri Tara'),
                                ),
                                if (_katilinanCamiler.isNotEmpty)
                                  TextButton.icon(
                                    onPressed: _katilinanCamileriYonetSheetAc,
                                    icon: const Icon(Icons.mosque_rounded, size: 16),
                                    label: Text('Camilerim (${_katilinanCamiler.length})'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _forumKurallariKarti(cs),
                      const SizedBox(height: 12),
                      if (_gpsCamilerYukleniyor)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_gpsCamiler.isEmpty && !_ustYoneticiMi)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Haritada doğrulanmış 5 km çevrenizdeki camileri listelemek için "5 km Doğrulanmış Camileri Tara" butonuna dokunun.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ..._gpsCamiler.map(
                          (camiAd) => Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.25),
                              ),
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF0E4D3E),
                                child: Icon(
                                  Icons.mosque_rounded,
                                  color: Color(0xFFF5CF6B),
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                camiAd,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: const Text(
                                'GPS ile doğrulandı • Seçmek için dokunun',
                                style: TextStyle(fontSize: 11.5),
                              ),
                              trailing: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE5C158),
                                  foregroundColor: const Color(0xFF061E18),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                ),
                                onPressed: () async {
                                  setState(() => _seciliCami = camiAd);
                                  await _camiyeKatil(camiAd);
                                },
                                child: const Text(
                                  'Seç & Doğrula',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  )
                : (!_duyuruOkuyabilir || (_seciliKanal != 'Duyurular' && !_uyeKabulEdildi))
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _duyuruOkuyabilir
                                      ? Icons.lock_clock_rounded
                                      : Icons.mark_email_unread_rounded,
                                  size: 40,
                                  color: const Color(0xFFE5C158),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _duyuruOkuyabilir
                                      ? 'Bu Kanal İçin Yönetici Onayı Gerekir'
                                      : 'E-posta Doğrulaması Bekleniyor',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _duyuruOkuyabilir
                                      ? 'Duyurular kanalı şu an size açıktır. $_seciliKanal ve diğer topluluk kanalları cami yöneticinizin üye onayından sonra açılır.'
                                      : 'E-posta adresinize gönderilen doğrulama linkine tıkladıktan sonra "Durumu Yenile" butonuna dokunun; Duyurular kanalı anında açılacaktır.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: cs.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (_duyuruOkuyabilir)
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(0xFFE5C158),
                                          foregroundColor: const Color(0xFF071A15),
                                        ),
                                        onPressed: () => setState(() {
                                          _seciliKanal = 'Duyurular';
                                          _yanitlanan = null;
                                        }),
                                        icon: const Icon(Icons.campaign_rounded, size: 17),
                                        label: const Text(
                                          'Duyurulara Geç',
                                          style: TextStyle(fontWeight: FontWeight.w800),
                                        ),
                                      )
                                    else
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(0xFFE5C158),
                                          foregroundColor: const Color(0xFF071A15),
                                        ),
                                        onPressed: _uyelikDogrulamaSheetAc,
                                        icon: const Icon(Icons.mark_email_read_rounded, size: 17),
                                        label: const Text(
                                          'E-posta Doğrula',
                                          style: TextStyle(fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    OutlinedButton.icon(
                                      onPressed: () async {
                                        await _yukle();
                                        _profilDinle();
                                        _bulutDinle();
                                        if (mounted) {
                                          _ustBildirimGoster('Doğrulama ve üyelik durumu yenilendi.');
                                        }
                                      },
                                      icon: const Icon(Icons.refresh_rounded, size: 17),
                                      label: const Text('Durumu Yenile'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : kanalMesajlari.isEmpty
                    ? Center(
                        child: Text(
                          '$_seciliCami • $_seciliKanal kanalında henüz mesaj yok.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      )
                    : Column(
                        children: [
                          if (kanalMesajlari.any((x) => x.sabitlendi))
                            Builder(
                              builder: (_) {
                                final sabitler = kanalMesajlari.where((x) => x.sabitlendi).toList();
                                final sabit = sabitler.last;
                                final kartAsset = _gorselAssetYolu(sabit.metin);
                                final onizleme = _mesajOnizlemeMetni(sabit.metin);
                                final yonetici = _benimRolSeviyem >= 2;
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => _sabitlenenMesajlarSheetAc(sabitler),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: isDark
                                                ? [
                                                    const Color(0xFF0E3E31).withValues(alpha: 0.92),
                                                    const Color(0xFF102A23).withValues(alpha: 0.92),
                                                  ]
                                                : [
                                                    const Color(0xFF0E6B53).withValues(alpha: 0.11),
                                                    const Color(0xFFE5C158).withValues(alpha: 0.10),
                                                  ],
                                          ),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: const Color(0xFFE5C158).withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 3.5,
                                              height: kartAsset != null ? 42 : 34,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE5C158),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            if (kartAsset != null) ...[
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Image.asset(
                                                  kartAsset,
                                                  width: 42,
                                                  height: 42,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                            ],
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      const Icon(
                                                        Icons.push_pin_rounded,
                                                        size: 13,
                                                        color: Color(0xFFE5C158),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Flexible(
                                                        child: Text(
                                                          'Sabitlenen Mesaj • ${sabit.gonderen}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w800,
                                                            color: Color(0xFFE5C158),
                                                          ),
                                                        ),
                                                      ),
                                                      if (sabitler.length > 1) ...[
                                                        const SizedBox(width: 6),
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 1,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color: const Color(0xFFE5C158)
                                                                .withValues(alpha: 0.2),
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: Text(
                                                            '${sabitler.length}',
                                                            style: const TextStyle(
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.w800,
                                                              color: Color(0xFFE5C158),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    onizleme,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      height: 1.3,
                                                      fontWeight: FontWeight.w500,
                                                      color: cs.onSurface,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            if (yonetici && sabit.docYol.isNotEmpty)
                                              IconButton(
                                                tooltip: 'Sabitlemeyi Kaldır',
                                                visualDensity: VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(
                                                  minWidth: 32,
                                                  minHeight: 32,
                                                ),
                                                onPressed: () async {
                                                  await FirebaseCanliServisi.mesajSabitle(
                                                    docYol: sabit.docYol,
                                                    sabitlendi: false,
                                                  );
                                                  if (mounted) {
                                                    _ustBildirimGoster('Sabitleme kaldırıldı.', ikon: Icons.push_pin_outlined);
                                                  }
                                                },
                                                icon: Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              )
                                            else
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                                color: cs.onSurfaceVariant,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          Expanded(
                            child: ListView.builder(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                              itemCount: kanalMesajlari.length,
                              itemBuilder: (_, idx) =>
                                  _mesajBalonu(kanalMesajlari[idx], cs, isDark),
                            ),
                          ),
                        ],
                      ),
          ),

          // Yanıtlanan mesaj önizlemesi
          if (_yanitlanan != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                border: Border(
                  top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
                  left: BorderSide(color: cs.primary, width: 4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_yanitlanan!.gonderen} yanıtlanıyor',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: cs.primary,
                          ),
                        ),
                        Text(
                          _mesajOnizlemeMetni(_yanitlanan!.metin),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _yanitlanan = null),
                  ),
                ],
              ),
            ),

          // Alt mesaj yazma çubuğu (doğrulanmamış kullanıcılar sadece okuyabilir)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(
                  top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                ),
              ),
              child: !_forumYazabilir
                  ? Row(
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 18, color: cs.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _kilitAciklamasi,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (!_duyuruOkuyabilir) ...[
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () async {
                              await _yukle();
                              _profilDinle();
                              _bulutDinle();
                              if (!_duyuruOkuyabilir && mounted) {
                                await _uyelikDogrulamaSheetAc();
                              }
                            },
                            child: const Text('Doğrula / Yenile'),
                          ),
                        ],
                      ],
                    )
                  : !_katilinanCamiler.contains(_seciliCami)
                      ? const SizedBox.shrink()
                      : _duyuruKilitli
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE5C158).withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.campaign_rounded,
                                    size: 19,
                                    color: Color(0xFFE5C158),
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Duyurular kanalına yalnızca cami yöneticileri mesaj yazabilir.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Row(
                      children: [
                        IconButton(
                          tooltip: 'Görsel Ekle',
                          onPressed: _gorselEkleSheetAc,
                          icon: const Icon(
                            Icons.add_photo_alternate_rounded,
                            color: Color(0xFFE5C158),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _mesajCtrl,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _mesajGonder(),
                            decoration: InputDecoration(
                              hintText:
                                  '$_seciliKanal kanalına mesaj yazın...',
                              filled: true,
                              fillColor: cs.surfaceContainerHighest,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: cs.primary,
                          child: IconButton(
                            onPressed: _mesajGonder,
                            icon: Icon(
                              Icons.send_rounded,
                              color: cs.onPrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mesajIcerikWidget(String metin, ColorScheme cs) {
    final match = RegExp(r'\[GORSEL:([^\]]+)\]').firstMatch(metin);
    final temizYazi = metin.replaceAll(RegExp(r'\[GORSEL:[^\]]+\]'), '').trim();
    Widget? gorsel;
    if (match != null) {
      final tag = match.group(1)!.trim();
      final assetMap = <String, String>{
        'kabe': 'assets/kabe_banner.jpg',
        'medine': 'assets/medine_banner.jpg',
        'cami': 'assets/cami_banner.jpg',
        'kudus': 'assets/kudus_banner.jpg',
        'seher': 'assets/seher_banner.jpg',
        'hilal': 'assets/hero_cami_gece.jpg',
      };
      String? seciliAsset = assetMap[tag];
      if (seciliAsset == null && tag.startsWith('asset:assets/')) {
        final hamYol = tag.substring(6);
        if (assetMap.values.contains(hamYol)) {
          seciliAsset = hamYol;
        }
      }
      const netMap = <String, String>{
        'cuma_bereket': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/kartlar/forum_cuma_bereket.jpg',
        'hatim_dua': 'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/kartlar/forum_hatim_dua.jpg',
      };
      final netUrl = netMap[tag];
      if (seciliAsset != null) {
        gorsel = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            seciliAsset,
            height: 144,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      } else if (netUrl != null) {
        gorsel = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            netUrl,
            height: 144,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/cami_banner.jpg',
              height: 144,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gorsel != null) ...[gorsel, if (temizYazi.isNotEmpty) const SizedBox(height: 6)],
        if (temizYazi.isNotEmpty)
          Text(
            temizYazi,
            style: TextStyle(fontSize: 14, color: cs.onSurface, height: 1.38),
          ),
      ],
    );
  }


  Widget _mesajAvatarWidget(_CamiMesaj m) {
    final gorselVar = m.yazarAvatar.startsWith('assets/');
    return GestureDetector(
      onTap: () => _mahremiyetProfilKartiGoster(m),
      child: Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFE5C158).withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: CircleAvatar(
          radius: 16,
          backgroundColor: _avatarRengi(m.gonderen),
          backgroundImage: gorselVar ? AssetImage(m.yazarAvatar) : null,
          child: gorselVar
              ? null
              : Text(
                  m.gonderen.isNotEmpty ? m.gonderen[0].toUpperCase() : 'Ü',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }

  void _mahremiyetProfilKartiGoster(_CamiMesaj m) {
    final cs = Theme.of(context).colorScheme;
    final gorselVar = m.yazarAvatar.startsWith('assets/');
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE5C158), width: 2),
              ),
              child: CircleAvatar(
                radius: 38,
                backgroundColor: _avatarRengi(m.gonderen),
                backgroundImage: gorselVar ? AssetImage(m.yazarAvatar) : null,
                child: gorselVar
                    ? null
                    : Text(
                        m.gonderen.isNotEmpty ? m.gonderen[0].toUpperCase() : 'Ü',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            _rolRozetiOlustur(m.rol, cs),
            const SizedBox(height: 6),
            Text(
              m.gonderen,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFFE5C158)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mahremiyet esastır: Kişisel veriler gizlidir, ekran görüntüsü ve kayıt engellidir, kullanıcılar arası özel mesajlaşma (DM) bulunmamaktadır.',
                      style: TextStyle(fontSize: 11.5, height: 1.38),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_sikayetVeEngelYapabilirMi(m))
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dCtx);
                _mesajMenuAc(m);
              },
              icon: const Icon(Icons.flag_outlined, size: 17),
              label: const Text('Bildir / Engelle'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Widget _mesajBalonu(_CamiMesaj m, ColorScheme cs, bool isDark) {
    final balonRenk = m.benden
        ? (isDark ? const Color(0xFF0E4D3E) : const Color(0xFF0B6B54))
        : (isDark ? const Color(0xFF13221D) : cs.surfaceContainerHighest);
    final metinRenk = m.benden ? Colors.white : cs.onSurface;
    final altRenk =
        m.benden ? Colors.white70 : cs.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            m.benden ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!m.benden) ...[
            _mesajAvatarWidget(m),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: GestureDetector(
              onTap: () => _mesajMenuAc(m),
              onLongPress: () => _mesajMenuAc(m),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.76,
                ),
                child: Column(
                  crossAxisAlignment: m.benden
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                      decoration: BoxDecoration(
                        color: m.benden
                            ? balonRenk
                            : (isDark ? const Color(0xFF112620) : balonRenk),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(15),
                          topRight: const Radius.circular(15),
                          bottomLeft: Radius.circular(m.benden ? 15 : 4),
                          bottomRight: Radius.circular(m.benden ? 4 : 15),
                        ),
                        border: m.benden
                            ? null
                            : Border.all(
                                color: (m.rol == 'Baş Yönetici' ||
                                        m.rol == 'Yönetici' ||
                                        m.rol == 'Görevli' ||
                                        m.rol == 'Geliştirici')
                                    ? const Color(0xFFE5C158).withValues(alpha: 0.6)
                                    : cs.outlineVariant.withValues(alpha: 0.4),
                                width: (m.rol == 'Baş Yönetici' || m.rol == 'Yönetici') ? 1.2 : 1,
                              ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                GestureDetector(
                                  onTap: () => _mahremiyetProfilKartiGoster(m),
                                  child: Text(
                                    m.gonderen == 'Üye' ? 'Üye' : m.gonderen,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: m.benden
                                          ? const Color(0xFFFFE082)
                                          : cs.primary,
                                    ),
                                  ),
                                ),
                                _rolRozetiOlustur(m.rol, cs),
                              ],
                            ),
                          ),
                          if (m.yanitYazar != null && m.yanitOzet != null)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                                border: const Border(
                                  left: BorderSide(
                                    color: Color(0xFFF0C75E),
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.yanitYazar!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFFFE082),
                                    ),
                                  ),
                                  Text(
                                    m.yanitOzet!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: altRenk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          _mesajIcerikWidget(m.metin, cs),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (m.sabitlendi) ...[
                                const Icon(
                                  Icons.push_pin_rounded,
                                  size: 12,
                                  color: Color(0xFFE5C158),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                m.duzenlendi ? '${m.saat} • düzenlendi' : m.saat,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontStyle: m.duzenlendi ? FontStyle.italic : FontStyle.normal,
                                  color: altRenk,
                                ),
                              ),
                              if (m.benden) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.done_all_rounded,
                                  size: 14,
                                  color: Color(0xFF7CE8C4),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _tepkiToggle(m, '❤️'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: m.benimTepkiler.contains('❤️')
                                    ? Colors.red.withValues(alpha: 0.16)
                                    : cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    m.benimTepkiler.contains('❤️')
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    size: 13,
                                    color: m.benimTepkiler.contains('❤️')
                                        ? Colors.red
                                        : cs.onSurfaceVariant,
                                  ),
                                  if ((m.tepkiler['❤️'] ?? 0) > 0) ...[
                                    const SizedBox(width: 3),
                                    Text(
                                      '${m.tepkiler['❤️']}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _yanitBaslat(m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.reply_rounded,
                                    size: 13,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Yanıtla',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ...m.tepkiler.entries
                              .where((e) => e.key != '❤️')
                              .map((e) {
                            final secili = m.benimTepkiler.contains(e.key);
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _tepkiToggle(m, e.key),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: secili
                                      ? cs.primary.withValues(alpha: 0.22)
                                      : cs.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: secili
                                        ? cs.primary
                                        : cs.outlineVariant
                                            .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      e.key == '🤲'
                                          ? Icons.volunteer_activism_rounded
                                          : e.key == '🕌'
                                              ? Icons.mosque_rounded
                                              : Icons.thumb_up_alt_rounded,
                                      size: 13,
                                      color: secili ? cs.primary : cs.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${e.value}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: secili ? cs.primary : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (m.benden) ...[
            const SizedBox(width: 7),
            _mesajAvatarWidget(m),
          ],
        ],
      ),
    );
  }

  Widget _ozellikSatiri(
    BuildContext context,
    IconData ikon,
    String baslik,
    String aciklama,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: cs.primary.withValues(alpha: 0.14),
            child: Icon(ikon, color: cs.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  aciklama,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
