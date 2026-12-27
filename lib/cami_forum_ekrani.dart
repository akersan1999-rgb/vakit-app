import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_canli_servisi.dart';
import 'moderasyon_servisi.dart';
import 'profil_ekrani.dart';

const bool kHuzurTestMode = bool.fromEnvironment('TEST_MODE', defaultValue: false);

class _CamiMesaj {
  final String id;
  final String docYol;
  final String kanal;
  final String gonderen;
  final String rol;
  final String metin;
  final String saat;
  final bool benden;
  final String? yanitYazar;
  final String? yanitOzet;
  final Map<String, int> tepkiler;
  final List<String> benimTepkiler;

  _CamiMesaj({
    required this.id,
    this.docYol = '',
    required this.kanal,
    required this.gonderen,
    required this.rol,
    required this.metin,
    required this.saat,
    required this.benden,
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
  const CamiForumEkrani({
    super.key,
    this.sehirAdi = 'Mahalle Camii',
    this.baslangicCami,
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
  String _seciliBolum = 'erkek'; // 'erkek' | 'hanim' (tamamen ayrı odalar)
  String _kullaniciAdi = '';
  String? _kilitliCinsiyet; // Kayıtta seçilen cinsiyet — sonradan değiştirilemez!
  String _kullaniciRol = 'cemaat'; // 'bas_yonetici' | 'yonetici' | 'cemaat'
  bool _yazmaIzni = false; // Cemaat varsayılan olarak sadece görüntüleyebilir!
  bool _susturuldu = false;
  bool _telefonDogrulandi = false;
  static const MethodChannel _guvenlikKanali = MethodChannel('com.ersanak.huzurvakti/widget');
  StreamSubscription<Map<String, dynamic>?>? _profilSub;
  int _ihlalSayisi = 0;
  int _yasakBitisMs = 0;
  late String _seciliCami;
  List<String> _gpsCamiler = [];
  bool _gpsCamilerYukleniyor = false;
  List<_CamiMesaj> _mesajlar = [];
  List<String> _katilinanCamiler = [];
  static const int _maxCamiKatilim = 5;
  static const _katilinanlarKey = 'cami_forum_katilinanlar_v1';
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
    _ekranKorumaAyarla(false);
    _bulutSub?.cancel();
    _profilSub?.cancel();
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
      final oncekiKabul = _uyeKabulEdildi;
      final bolumDegisti = _seciliBolum != cinsiyet;
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('cami_forum_rol_v1', rol);
        prefs.setBool('cami_forum_yazma_izni_v1', yazma);
        prefs.setBool('cami_forum_susturuldu_v1', sustur);
        if (ad.isNotEmpty) prefs.setString('cami_forum_kullanici_adi_v1', ad);
      });
      setState(() {
        _kilitliCinsiyet = cinsiyet;
        _kullaniciRol = rol;
        _yazmaIzni = yazma;
        _susturuldu = sustur;
        _telefonDogrulandi = telOk;
        if (ad.isNotEmpty) _kullaniciAdi = ad;
      });
      if (bolumDegisti || oncekiKabul != _uyeKabulEdildi) _bulutDinle();
    });
  }

  Future<void> _gpsCamileriYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final onbellek = prefs.getStringList('gps_camiler_v1') ?? [];
    if (onbellek.isNotEmpty && mounted) {
      setState(() {
        _gpsCamiler = onbellek;
        if (widget.baslangicCami == null && !_gpsCamiler.contains(_seciliCami)) {
          _seciliCami = _gpsCamiler.first;
        }
      });
      _bulutDinle();
    }
    try {
      if (mounted) setState(() => _gpsCamilerYukleniyor = true);
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsCamilerYukleniyor = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final query =
          '[out:json][timeout:10];(node["amenity"="place_of_worship"]["religion"="muslim"](around:4000,${pos.latitude},${pos.longitude});way["amenity"="place_of_worship"]["religion"="muslim"](around:4000,${pos.latitude},${pos.longitude}););out center 40;';
      final res = await http
          .post(
            Uri.parse('https://overpass-api.de/api/interpreter'),
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final els = (data['elements'] as List? ?? []);
        final adlar = <String>[];
        for (final el in els) {
          final tags = (el['tags'] as Map?) ?? {};
          final ad = (tags['name'] ?? '').toString().trim();
          if (ad.isNotEmpty && !adlar.contains(ad)) adlar.add(ad);
        }
        if (adlar.isNotEmpty) {
          await prefs.setStringList('gps_camiler_v1', adlar);
          if (mounted) {
            setState(() {
              _gpsCamiler = adlar;
              if (widget.baslangicCami == null && !adlar.contains(_seciliCami)) {
                _seciliCami = adlar.first;
              }
            });
            _bulutDinle();
          }
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _gpsCamilerYukleniyor = false);
    }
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Hemen katılım kapalıdır. Önce e-posta hesabınızla giriş yapıp e-postanızı doğrulayın.',
            ),
          ),
        );
        _uyelikDogrulamaSheetAc();
        return;
      }
      if (!_telefonDogrulandi) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Başvuru için önce Profilim ekranından SMS ile telefon doğrulamasını tamamlayın.',
            ),
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfilEkrani()),
        );
        return;
      }
    }

    if (_katilinanCamiler.length >= _maxCamiKatilim) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'En fazla 5 camiye başvurabilirsiniz. Yeni cami için önce mevcut bir camiden ayrılın.',
          ),
        ),
      );
      _katilinanCamileriYonetSheetAc();
      return;
    }
    setState(() => _katilinanCamiler.add(camiAdi));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_katilinanlarKey, _katilinanCamiler);
    _bulutDinle();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _uyeKabulEdildi
                ? '$camiAdi topluluğuna katıldınız (${_katilinanCamiler.length}/$_maxCamiKatilim).'
                : '$camiAdi için üyelik başvurunuz alındı (${_katilinanCamiler.length}/$_maxCamiKatilim). Yönetici onayından sonra kanallar açılacaktır.',
          ),
        ),
      );
    }
  }

  Future<void> _camidenAyril(String camiAdi) async {
    setState(() {
      _katilinanCamiler.remove(camiAdi);
      if (_seciliCami == camiAdi) _mesajlar = [];
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_katilinanlarKey, _katilinanCamiler);
    _bulutDinle();
  }

  void _katilinanCamileriYonetSheetAc() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Katıldığım Camiler (${_katilinanCamiler.length}/$_maxCamiKatilim)',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'GPS bölgenizde en fazla 5 cami topluluğuna katılabilirsiniz.',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                if (_katilinanCamiler.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Henüz katıldığınız bir cami yok.'),
                  )
                else
                  ..._katilinanCamiler.map(
                    (c) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.mosque_rounded, color: Color(0xFFE5C158)),
                      title: Text(c, style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: TextButton(
                        onPressed: () async {
                          await _camidenAyril(c);
                          setSheet(() {});
                        },
                        child: const Text('Ayrıl', style: TextStyle(color: Colors.redAccent)),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() => _seciliCami = c);
                        _bulutDinle();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _gorselEkleSheetAc() async {
    final urlCtrl = TextEditingController();
    final secim = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          6,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mesaja Görsel Ekle',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE5C158),
                foregroundColor: const Color(0xFF071A15),
              ),
              onPressed: () async {
                try {
                  final picked = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 480,
                    imageQuality: 55,
                  );
                  if (picked != null) {
                    final bytes = await picked.readAsBytes();
                    if (bytes.length <= 180000) {
                      final b64 = base64Encode(bytes);
                      if (ctx.mounted) Navigator.pop(ctx, 'b64:$b64');
                    } else if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Fotoğraf boyutu çok büyük, daha küçük bir görsel seçin.'),
                        ),
                      );
                    }
                  }
                } catch (_) {}
              },
              icon: const Icon(Icons.photo_library_rounded, size: 18),
              label: const Text(
                'Telefon Galerisinden Fotoğraf Seç',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, '[GORSEL:kabe]'),
                    child: const Text('Kâbe Kartı'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, '[GORSEL:medine]'),
                    child: const Text('Medine'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, '[GORSEL:cami]'),
                    child: const Text('Camii'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Veya Görsel Bağlantısı (https://...)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () {
                final u = urlCtrl.text.trim();
                if (u.startsWith('https://')) {
                  Navigator.pop(ctx, '[GORSEL:$u]');
                }
              },
              child: const Text('Bağlantıyı Ekle'),
            ),
          ],
        ),
      ),
    );
    if (secim != null && secim.isNotEmpty) {
      final mevcut = _mesajCtrl.text.trim();
      _mesajCtrl.text = mevcut.isEmpty ? secim : '$mevcut\n$secim';
      _mesajGonder();
    }
  }

  void _bulutDinle() {
    _bulutSub?.cancel();
    if (mounted) setState(() => _mesajlar = []);
    if (!_katilinanCamiler.contains(_seciliCami) || !_uyeKabulEdildi) return;
    _bulutSub = FirebaseCanliServisi.camiMesajlariAkisi(_seciliCami, bolum: _seciliBolum).listen(
      (bulutListesi) {
        if (!mounted) return;
        if (bulutListesi.isEmpty) {
          setState(() => _mesajlar = []);
          return;
        }
        final yeniMesajlar = bulutListesi.map((m) {
          final ms = (m['istemciMs'] as num?)?.toInt();
          final dt = ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : DateTime.now();
          final saat = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
          final hamTepki = m['tepkiler'];
          final tepkiMap = <String, int>{};
          if (hamTepki is Map) {
            hamTepki.forEach((k, v) {
              final sayi = (v is num) ? v.toInt() : 0;
              if (sayi > 0) tepkiMap[k.toString()] = sayi;
            });
          }
          return _CamiMesaj(
            id: (m['id'] ?? '').toString(),
            docYol: (m['yol'] ?? '').toString(),
            kanal: (m['kategori'] ?? 'Mahalle Sohbeti').toString(),
            gonderen: (m['yazarAd'] ?? 'Üye').toString(),
            rol: 'Üye',
            metin: (m['metin'] ?? '').toString(),
            saat: saat,
            benden: false,
            tepkiler: tepkiMap,
          );
        }).toList();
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
    _kullaniciRol = prefs.getString('cami_forum_rol_v1') ?? 'cemaat';
    _yazmaIzni = prefs.getBool('cami_forum_yazma_izni_v1') ?? false;
    _susturuldu = prefs.getBool('cami_forum_susturuldu_v1') ?? false;
    _seciliBolum = prefs.getString('cami_forum_bolum_v1') ?? 'erkek';
    _ihlalSayisi = prefs.getInt('cami_forum_ihlal_v1') ?? 0;
    _yasakBitisMs = prefs.getInt('cami_forum_yasak_ms_v1') ?? 0;
    final aktifUser = FirebaseAuth.instance.currentUser;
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
          title: const Text('Geliştirici Test Modu'),
          content: TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Özel Test Modu (--dart-define=TEST_MODE=true)',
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
    final hazirCamiler = _gpsCamiler.isNotEmpty
        ? _gpsCamiler
        : <String>[_seciliCami];
    final ozelCtrl = TextEditingController(text: _seciliCami);
    final secilen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          6,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cami Topluluğu Seçin',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...hazirCamiler.map(
              (c) => ListTile(
                dense: true,
                leading: const Icon(Icons.mosque_rounded),
                title: Text(c),
                trailing: c == _seciliCami
                    ? const Icon(Icons.check_circle_rounded)
                    : null,
                onTap: () => Navigator.pop(ctx, c),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE5C158).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.my_location_rounded, size: 16, color: Color(0xFFE5C158)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Yalnızca GPS konumunuzdaki gerçek camiler listelenir (en yakından uzağa).',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (secilen != null && secilen.isNotEmpty && mounted) {
      setState(() => _seciliCami = secilen);
      await _kaydet();
      _bulutDinle();
    }
  }

  bool get _forumYazabilir {
    final u = FirebaseAuth.instance.currentUser;
    final oturumAcik = u != null && !u.isAnonymous;
    if (!oturumAcik) return false;
    final kurucu = FirebaseCanliServisi.kurucuMu(u.email);
    if (!kurucu && !u.emailVerified) return false;
    if (_susturuldu) return false;
    if (!_yazmaIzni &&
        !kurucu &&
        _kullaniciRol != 'bas_yonetici' &&
        _kullaniciRol != 'yonetici') {
      return false;
    }
    return true;
  }

  bool get _uyeKabulEdildi {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return false;
    if (FirebaseCanliServisi.kurucuMu(u.email)) return true;
    if (_kullaniciRol == 'bas_yonetici' || _kullaniciRol == 'yonetici') return true;
    final telOk = _telefonDogrulandi || (u.phoneNumber?.isNotEmpty == true);
    return u.emailVerified && telOk && _yazmaIzni && !_susturuldu;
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
    if (!FirebaseCanliServisi.dogrulanmisKullanici || _kullaniciAdi.trim().length < 3) {
      return 'Yalnızca Görüntüleme Modu • Üye olup e-postanızı doğrulayın.';
    }
    if (_susturuldu) {
      return 'Yönetici tarafından susturuldunuz (Yalnızca Görüntüleme).';
    }
    if (!_yazmaIzni && _kullaniciRol == 'cemaat') {
      return 'Üyeliğiniz doğrulandı • Yönetici yazma izni verene kadar yalnızca görüntüleyebilirsiniz.';
    }
    if (_kilitliCinsiyet != null && _kilitliCinsiyet != _seciliBolum) {
      return 'Kayıtlı bölümünüz dışındaki odalara mesaj yazılamaz.';
    }
    return '';
  }

  Future<void> _uyelikDogrulamaSheetAc() async {
    final adCtrl = TextEditingController(text: _kullaniciAdi);
    final epostaCtrl = TextEditingController(
      text: FirebaseCanliServisi.kullaniciEposta ?? '',
    );
    final telefonCtrl = TextEditingController();
    final sifreCtrl = TextEditingController();
    bool sozlesmeOnay = _kvkkOnayli;
    bool kayitModu = true;
    bool islemde = false;
    String secilenCinsiyet = _kilitliCinsiyet ?? 'belirtilmedi';
    String? durumMesaji;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final u = FirebaseAuth.instance.currentUser;
          final bekleyenMail =
              u != null && !u.isAnonymous && !u.emailVerified ? u.email : null;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              6,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Cami Üyeliği • E-posta & Telefon Doğrulama',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Üyeliğiniz Alt Yönetici tarafından kabul edilene kadar GPS bölgenizdeki camilerin yalnızca Duyurular kanalını görebilirsiniz. E-posta ve telefon numaranız gizli tutulur; forumda sadece Kullanıcı Adınız görünür.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  if (bekleyenMail != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade700),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Doğrulama bekleniyor: $bekleyenMail',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'E-posta kutunuza (ve Spam klasörüne) gelen bağlantıya tıkladıktan sonra aşağıdaki düğmeye basın.',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              FilledButton.icon(
                                onPressed: islemde
                                    ? null
                                    : () async {
                                        setModalState(() => islemde = true);
                                        try {
                                          await FirebaseAuth.instance.currentUser
                                              ?.reload();
                                          final guncel = FirebaseAuth
                                              .instance.currentUser;
                                          if (guncel != null &&
                                              guncel.emailVerified) {
                                            if (ctx.mounted) Navigator.pop(ctx);
                                            if (mounted) {
                                              setState(() {});
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'E-postanız doğrulandı! Artık foruma yazabilirsiniz.',
                                                  ),
                                                ),
                                              );
                                            }
                                          } else {
                                            setModalState(() {
                                              durumMesaji =
                                                  'Henüz doğrulanmadı. E-postadaki bağlantıya tıklayıp tekrar deneyin.';
                                            });
                                          }
                                        } finally {
                                          if (ctx.mounted) {
                                            setModalState(() => islemde = false);
                                          }
                                        }
                                      },
                                icon: const Icon(Icons.verified_user_rounded,
                                    size: 16),
                                label: const Text('Doğrulamayı Kontrol Et'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: islemde
                                    ? null
                                    : () async {
                                        await FirebaseAuth.instance.currentUser
                                            ?.sendEmailVerification();
                                        setModalState(() {
                                          durumMesaji =
                                              'Doğrulama e-postası yeniden gönderildi.';
                                        });
                                      },
                                child: const Text('Tekrar Gönder'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Yeni Üyelik')),
                      ButtonSegment(value: false, label: Text('Giriş Yap')),
                    ],
                    selected: {kayitModu},
                    onSelectionChanged: (v) =>
                        setModalState(() => kayitModu = v.first),
                  ),
                  const SizedBox(height: 12),
                  if (kayitModu && _kilitliCinsiyet == null) ...[
                    const Text(
                      'Cinsiyet (İsteğe Bağlı):',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'belirtilmedi',
                          label: Text('Belirtme'),
                        ),
                        ButtonSegment(
                          value: 'erkek',
                          label: Text('Erkek'),
                        ),
                        ButtonSegment(
                          value: 'hanim',
                          label: Text('Hanım'),
                        ),
                      ],
                      selected: {secilenCinsiyet},
                      onSelectionChanged: (v) =>
                          setModalState(() => secilenCinsiyet = v.first),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: adCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kullanıcı Adı (Forumda görünecek ad)',
                      hintText: 'örn. Ahmet_B, ZeynepHanim',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: epostaCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Gerçek E-posta Adresi (Gizli tutulur)',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (kayitModu)
                    TextField(
                      controller: telefonCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Telefon Numarası (Gizli • Doğrulama için)',
                        hintText: '05XX XXX XX XX',
                        prefixIcon: Icon(Icons.phone_android_rounded),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: sifreCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Şifre (en az 6 karakter)',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: sozlesmeOnay,
                    onChanged: (v) =>
                        setModalState(() => sozlesmeOnay = v ?? false),
                    title: const Text(
                      'Topluluk, Ahlak ve Mahremiyet Sözleşmesini kabul ediyorum',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Küfür, argo, siyaset, kavga, saygısızlık, telefon paylaşımı ve yasa dışı/şifreli ifadeler kesinlikle yasaktır. Erkekler ve Hanımlar bölümleri ayrıdır; ihlalde derhal yasaklama uygulanır.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                  if (durumMesaji != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      durumMesaji!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: islemde
                        ? null
                        : () async {
                            final ad = adCtrl.text.trim();
                            final mail = epostaCtrl.text.trim();
                            final sifre = sifreCtrl.text.trim();
                            if (ad.length < 3) {
                              setModalState(() => durumMesaji =
                                  'Kullanıcı adı en az 3 karakter olmalıdır.');
                              return;
                            }
                            if (!ModerasyonServisi.kontrolEt(ad,
                                    hizKontrolu: false)
                                .izinli) {
                              setModalState(() => durumMesaji =
                                  'Kullanıcı adı topluluk kurallarına uygun olmalıdır.');
                              return;
                            }
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(mail)) {
                              setModalState(() => durumMesaji =
                                  'Lütfen geçerli ve gerçek bir e-posta adresi girin.');
                              return;
                            }
                            final telRakam = telefonCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                            if (kayitModu && telRakam.length < 10) {
                              setModalState(() => durumMesaji =
                                  'Lütfen doğrulama için geçerli bir telefon numarası girin (örn. 05XX...).');
                              return;
                            }
                            if (sifre.length < 6) {
                              setModalState(() => durumMesaji =
                                  'Şifre en az 6 karakter olmalıdır.');
                              return;
                            }
                            if (!sozlesmeOnay) {
                              setModalState(() => durumMesaji =
                                  'Devam etmek için Topluluk Sözleşmesini onaylamalısınız.');
                              return;
                            }
                            setModalState(() {
                              islemde = true;
                              durumMesaji = null;
                            });
                            try {
                              if (!FirebaseCanliServisi.hazir) {
                                await FirebaseCanliServisi.baslat();
                              }
                              UserCredential cred;
                              if (kayitModu) {
                                cred = await FirebaseAuth.instance
                                    .createUserWithEmailAndPassword(
                                  email: mail,
                                  password: sifre,
                                );
                                await cred.user?.sendEmailVerification();
                              } else {
                                cred = await FirebaseAuth.instance
                                    .signInWithEmailAndPassword(
                                  email: mail,
                                  password: sifre,
                                );
                              }
                              final profil = await FirebaseCanliServisi
                                  .kullaniciProfiliKaydet(
                                kullaniciAdi: ad,
                                cinsiyet: secilenCinsiyet,
                                telefon: telefonCtrl.text.trim(),
                              );
                              final prefs =
                                  await SharedPreferences.getInstance();
                              await prefs.setString(
                                  'cami_forum_kullanici_adi_v1', ad);
                              await prefs.setBool(
                                  'cami_forum_kvkk_v1', true);
                              if (profil != null) {
                                final kCinsiyet =
                                    (profil['cinsiyet'] ?? secilenCinsiyet)
                                        .toString();
                                await prefs.setString(
                                    'cami_forum_bolum_v1', kCinsiyet);
                                if (mounted) {
                                  setState(() {
                                    _kilitliCinsiyet = kCinsiyet;
                                    _seciliBolum = kCinsiyet;
                                    _kullaniciRol =
                                        (profil['rol'] ?? 'cemaat').toString();
                                    _yazmaIzni = profil['yazmaIzni'] == true;
                                    _susturuldu = profil['susturuldu'] == true;
                                  });
                                  _profilDinle();
                                  _bulutDinle();
                                }
                              }
                              if (mounted) {
                                setState(() {
                                  _kullaniciAdi = ad;
                                  _kvkkOnayli = true;
                                });
                              }
                              if (cred.user?.emailVerified == true) {
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Hoş geldiniz $ad! Doğrulanmış hesabınızla foruma yazabilirsiniz.',
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                setModalState(() {
                                  durumMesaji =
                                      'Doğrulama bağlantısı $mail adresine gönderildi. Bağlantıya tıkladıktan sonra "Doğrulamayı Kontrol Et" düğmesine basın.';
                                });
                              }
                            } on FirebaseAuthException catch (e) {
                              setModalState(() {
                                durumMesaji = e.code == 'email-already-in-use'
                                    ? 'Bu e-posta zaten kayıtlı. Yukarıdan "Giriş Yap" sekmesini seçin.'
                                    : (e.message ?? 'Giriş/kayıt başarısız.');
                              });
                            } catch (e) {
                              setModalState(
                                  () => durumMesaji = 'Bağlantı hatası: $e');
                            } finally {
                              if (ctx.mounted) {
                                setModalState(() => islemde = false);
                              }
                            }
                          },
                    icon: const Icon(Icons.verified_rounded),
                    label: Text(kayitModu
                        ? 'Kaydol & Doğrulama E-postası Gönder'
                        : 'Giriş Yap'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _mesajGonder() async {
    final txt = _mesajCtrl.text.trim();
    if (txt.isEmpty) return;

    // 1. E-posta doğrulaması olmayan kullanıcılar ASLA mesaj yazamaz (sadece okuma)
    if (!_forumYazabilir) {
      await _uyelikDogrulamaSheetAc();
      return;
    }

    if (_duyuruKilitli) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF0E4D3B),
            content: Text('Duyurular kanalına yalnızca yöneticiler mesaj yazabilir.'),
          ),
        );
      }
      return;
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

    // 3. Katı moderasyon filtresi (küfür, argo, siyaset, telefon, yasa dışı ifade)
    final kontrol = ModerasyonServisi.kontrolEt(txt);
    if (!kontrol.izinli) {
      HapticFeedback.heavyImpact();
      _ihlalSayisi++;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('cami_forum_ihlal_v1', _ihlalSayisi);
      if (_ihlalSayisi >= 3) {
        _yasakBitisMs =
            DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch;
        await prefs.setInt('cami_forum_yasak_ms_v1', _yasakBitisMs);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFB91C1C),
            duration: const Duration(seconds: 4),
            content: Text(
              _ihlalSayisi >= 3
                  ? 'KESİN UYARI: Tekrarlanan kural ihlali nedeniyle 24 saat forumdan uzaklaştırıldınız.'
                  : '${kontrol.sebep ?? "Mesaj topluluk kurallarına aykırı."} (Uyarı $_ihlalSayisi/3)',
            ),
          ),
        );
      }
      return;
    }
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    final saat =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final yeni = _CamiMesaj(
      id: now.millisecondsSinceEpoch.toString(),
      kanal: _seciliKanal,
      gonderen: _kullaniciAdi.trim().isNotEmpty ? _kullaniciAdi.trim() : 'Üye',
      rol: _seciliBolum == 'hanim' ? 'Hanımlar Bölümü' : 'Erkekler Bölümü',
      metin: txt,
      saat: saat,
      benden: true,
      yanitYazar: _yanitlanan?.gonderen,
      yanitOzet: _yanitlanan == null
          ? null
          : (_yanitlanan!.metin.length > 56
              ? '${_yanitlanan!.metin.substring(0, 56)}...'
              : _yanitlanan!.metin),
    );
    setState(() {
      _mesajlar.add(yeni);
      _mesajCtrl.clear();
      _yanitlanan = null;
    });
    await _kaydet();
    await FirebaseCanliServisi.camiMesajiGonder(
      camiAdi: _seciliCami,
      yazarAd: _kullaniciAdi.trim().isNotEmpty ? _kullaniciAdi.trim() : 'Üye',
      metin: txt,
      kategori: _seciliKanal,
      bolum: _seciliBolum,
    );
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

  Future<void> _tepkiToggle(_CamiMesaj m, String emoji) async {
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

  void _mesajMenuAc(_CamiMesaj m) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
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
            ListTile(
              leading: const Icon(Icons.reply_rounded),
              title: const Text('Bu Mesajı Yanıtla'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _yanitlanan = m);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Metni Kopyala'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: m.metin));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mesaj kopyalandı.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            if (!m.benden) ...[
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Color(0xFFD97706)),
                title: const Text('Mesajı Şikayet Et'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '\${m.gonderen} kullanıcısının mesajı moderasyon incelemesine alındı.',
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Color(0xFFDC2626)),
                title: Text('\${m.gonderen} Kullanıcısını Engelle'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _engellenenler.add(m.gonderen));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '\${m.gonderen} engellendi. Mesajları artık gösterilmeyecek.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            !_engellenenler.contains(m.gonderen) &&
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
            tooltip: 'Mesajlarda Ara',
            onPressed: () => setState(() {
              _aramaAcik = !_aramaAcik;
              if (!_aramaAcik) _aramaSorgu = '';
            }),
            icon: Icon(_aramaAcik ? Icons.close_rounded : Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'Canlı Mesajları Yenile',
            onPressed: () {
              _bulutDinle();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Cami forumu canlı bağlantısı yenilendi'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Osmanlı Camii Görsel Başlık Banner'ı
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            height: 82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.42),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/cami_banner.jpg',
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          const Color(0xFF071A15).withValues(alpha: 0.90),
                          const Color(0xFF0B3D2E).withValues(alpha: 0.72),
                          const Color(0xFF071A15).withValues(alpha: 0.84),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                            ),
                          ),
                          child: const Icon(
                            Icons.mosque_rounded,
                            color: Color(0xFFE5C158),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _seciliCami,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _gpsCamilerYukleniyor
                                    ? 'GPS bölgenizdeki camiler taranıyor...'
                                    : 'Bölgenizde ${_gpsCamiler.isEmpty ? 1 : _gpsCamiler.length} cami • Duyurular yalnızca yöneticilere açıktır',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _katilinanCamileriYonetSheetAc,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5C158).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '${_katilinanCamiler.length}/$_maxCamiKatilim Cami',
                              style: const TextStyle(
                                color: Color(0xFFFFE599),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
            height: 46,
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

          // Mesaj akışı (Camiye Katıl kapısı — katılmadan mesajlar görünmez)
          Expanded(
            child: !_katilinanCamiler.contains(_seciliCami)
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.mosque_rounded,
                              size: 44,
                              color: Color(0xFFE5C158),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _seciliCami,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Güvenlik gereği hemen katılım kapalıdır. E-posta ve SMS telefon doğrulamanızı tamamlayıp başvuru gönderebilirsiniz; tüm kanallar Yönetici onayından sonra açılır. Bu ekranda ekran görüntüsü koruması aktiftir.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Katıldığınız Cami: ${_katilinanCamiler.length} / $_maxCamiKatilim',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFE5C158),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFE5C158),
                                foregroundColor: const Color(0xFF071A15),
                              ),
                              onPressed: () => _camiyeKatil(_seciliCami),
                              icon: const Icon(Icons.group_add_rounded, size: 19),
                              label: const Text(
                                'Üyelik Başvurusu Gönder',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (_katilinanCamiler.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: _katilinanCamileriYonetSheetAc,
                                child: Text('Katıldığım Camiler (${_katilinanCamiler.length}/$_maxCamiKatilim)'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                : (!_uyeKabulEdildi)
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
                                const Icon(
                                  Icons.verified_user_rounded,
                                  size: 42,
                                  color: Color(0xFFE5C158),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Üyelik Onayı Bekleniyor',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Topluluk güvenliği için tüm kanallar yalnızca E-posta + SMS doğrulaması tamamlanan ve Yönetici tarafından onaylanan üyelere açıktır. Ekran görüntüsü alma ve kayıt koruması aktiftir.',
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
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFFE5C158),
                                        foregroundColor: const Color(0xFF071A15),
                                      ),
                                      onPressed: _uyelikDogrulamaSheetAc,
                                      icon: const Icon(Icons.mark_email_read_rounded, size: 17),
                                      label: const Text(
                                        'E-posta & Telefon Doğrula',
                                        style: TextStyle(fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const ProfilEkrani()),
                                      ),
                                      icon: const Icon(Icons.sms_rounded, size: 17),
                                      label: const Text('SMS Doğrula'),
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
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        itemCount: kanalMesajlari.length,
                        itemBuilder: (_, idx) =>
                            _mesajBalonu(kanalMesajlari[idx], cs, isDark),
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
                          _yanitlanan!.metin,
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
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _uyelikDogrulamaSheetAc,
                          child: const Text('Doğrula'),
                        ),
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
                                  '${_seciliBolum == "hanim" ? "Hanımlar" : "Erkekler"} • $_seciliKanal...',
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
      if (tag.startsWith('b64:')) {
        try {
          final bytes = base64Decode(tag.substring(4));
          gorsel = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(bytes, height: 170, width: double.infinity, fit: BoxFit.cover),
          );
        } catch (_) {}
      } else if (tag == 'kabe' || tag == 'medine' || tag == 'cami') {
        final asset = tag == 'kabe'
            ? 'assets/kabe_banner.jpg'
            : (tag == 'medine' ? 'assets/medine_banner.jpg' : 'assets/cami_banner.jpg');
        gorsel = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(asset, height: 148, width: double.infinity, fit: BoxFit.cover),
        );
      } else if (tag.startsWith('https://')) {
        gorsel = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            tag,
            height: 156,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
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

  Widget _mesajBalonu(_CamiMesaj m, ColorScheme cs, bool isDark) {
    final balonRenk = m.benden
        ? (isDark ? const Color(0xFF0E4D3E) : const Color(0xFF0B6B54))
        : (isDark ? const Color(0xFF13221D) : cs.surfaceContainerHighest);
    final metinRenk = m.benden ? Colors.white : cs.onSurface;
    final altRenk =
        m.benden ? Colors.white70 : cs.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            m.benden ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!m.benden) ...[
            CircleAvatar(
              radius: 15,
              backgroundColor: _avatarRengi(m.gonderen),
              child: Text(
                m.gonderen.isNotEmpty ? m.gonderen[0].toUpperCase() : 'C',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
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
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                      decoration: BoxDecoration(
                        color: m.benden
                            ? balonRenk
                            : (isDark ? const Color(0xFF132A24) : balonRenk),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(m.benden ? 18 : 4),
                          bottomRight: Radius.circular(m.benden ? 4 : 18),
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
                          if (!m.benden)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.gonderen,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: cs.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.primary.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      m.rol,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: cs.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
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
                              Text(
                                m.saat,
                                style: TextStyle(fontSize: 10.5, color: altRenk),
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
                            onTap: () => setState(() => _yanitlanan = m),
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
                                child: Text(
                                  '${e.key} ${e.value}',
                                  style: const TextStyle(fontSize: 11.5),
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
