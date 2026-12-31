import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'firebase_canli_servisi.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';
import 'diyanet_vakit_servisi.dart';
import 'yedekleme_servisi.dart';
import 'wear_senkron_servisi.dart';
import 'ramazan_ve_ibadet_ekrani.dart';
import 'guncelleme_servisi.dart';
import 'hata_rapor_servisi.dart';
import 'main.dart';
import 'kuran_ekrani.dart';
import 'ozel_gun_tema.dart';
import 'tema.dart';
import 'saat_modu_ekrani.dart';
import 'sehirler.dart';

class AyarlarEkrani extends StatefulWidget {
  final bool koyuMod;
  final VoidCallback onTemaDegistir;
  final String mevcutSehir;
  final double lat;
  final double lng;
  final void Function(String ad, double lat, double lng) onSehirSecildi;

  const AyarlarEkrani({
    super.key,
    required this.koyuMod,
    required this.onTemaDegistir,
    required this.mevcutSehir,
    this.lat = 40.3522,
    this.lng = 27.9767,
    required this.onSehirSecildi,
  });

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  bool _bildirimAktif = true;
  bool _otoGunesKoyu = true;
  bool _forumBildirimMesaj = true;
  bool _forumBildirimYanit = true;
  bool _filtreCinsel = true;
  bool _filtreSiyaset = true;
  bool _filtreFinansLink = true;
  bool _filtreKufur = true;
  List<String> _ekYasakliKelimeler = [];
  bool _filtreYuklendi = false;
  int _onceDakika = 10;
  bool _ozelSes = true;
  String _sesProfili = 'ezan_bildirim';
  bool _sabitBildirim = false;
  final Map<String, bool> _vakitBildirim = {
    'imsak': true,
    'gunes': false,
    'ogle': true,
    'ikindi': true,
    'aksam': true,
    'yatsi': true,
  };
  String _kariKodu = 'ar.alafasy';
  String _temaOnizleme = 'oto';
  bool _buyukYaziModu = false;
  bool _cocukModu = false;
  bool _animasyonlarAktif = true;

  @override
  void initState() {
    super.initState();
    _yukle();
    _ustYoneticiFiltreYukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _otoGunesKoyu = prefs.getBool('oto_koyu_gunes_bati') ?? true;
      _forumBildirimMesaj = prefs.getBool('forum_bildirim_mesaj') ?? true;
      _forumBildirimYanit = prefs.getBool('forum_bildirim_yanit') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 10;
      _ozelSes = prefs.getBool('bildirim_ozel_ses') ?? true;
      _sesProfili = prefs.getString('bildirim_ses_profili') ?? 'ezan_bildirim';
      _sabitBildirim = prefs.getBool('sabit_vakit_bildirimi') ?? false;
      _vakitBildirim['imsak'] = prefs.getBool('bildirim_vakit_imsak') ?? true;
      _vakitBildirim['gunes'] = prefs.getBool('bildirim_vakit_gunes') ?? false;
      _vakitBildirim['ogle'] = prefs.getBool('bildirim_vakit_ogle') ?? true;
      _vakitBildirim['ikindi'] = prefs.getBool('bildirim_vakit_ikindi') ?? true;
      _vakitBildirim['aksam'] = prefs.getBool('bildirim_vakit_aksam') ?? true;
      _vakitBildirim['yatsi'] = prefs.getBool('bildirim_vakit_yatsi') ?? true;
      _kariKodu = prefs.getString('kuran_kari_kodu') ?? 'ar.alafasy';
      _temaOnizleme = prefs.getString('ozel_gun_tema_onizleme') ?? 'oto';
      _buyukYaziModu = prefs.getBool('buyuk_yazi_modu') ?? false;
      _cocukModu = prefs.getBool('cocuk_modu') ?? false;
      _animasyonlarAktif = prefs.getBool('animasyonlar_aktif_v1') ?? true;
    });
  }

  static const _temaSecenekleri = [
    ('oto', 'Otomatik (Takvime Göre Değişir)'),
    ('ramazan', 'Ramazan-ı Şerif (Hilal & Fenerler)'),
    ('kadir', 'Kadir Gecesi (Gece & Yıldızlar)'),
    ('kandil', 'Kandil Gecesi (Altın Kandiller)'),
    ('bayram', 'Ramazan / Kurban Bayramı (Bordo & Altın)'),
    ('cuma', 'Hayırlı Cumalar (Zümrüt & Kubbe)'),
  ];

  String _temaAdiBul(String kod) {
    return _temaSecenekleri
        .firstWhere((e) => e.$1 == kod, orElse: () => _temaSecenekleri.first)
        .$2;
  }

  void _ozelGunTemaSeciciGoster() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Text(
              'Özel Gün & Gece Atmosferi',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          ..._temaSecenekleri.map((t) {
            final secili = t.$1 == _temaOnizleme;
            return ListTile(
              leading: Icon(
                secili ? Icons.check_circle : Icons.nights_stay_outlined,
                color: secili ? Theme.of(context).colorScheme.primary : null,
              ),
              title: Text(t.$2),
              onTap: () async {
                await OzelGunTemaStili.onizlemeKoduKaydet(t.$1);
                if (mounted) setState(() => _temaOnizleme = t.$1);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            );
          }),
        ],
      ),
    );
  }

  String _kariAdiBul(String kod) {
    return kariler
        .firstWhere((e) => e.$1 == kod, orElse: () => kariler.first)
        .$2;
  }

  void _kariSeciciGoster() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Text(
              'Varsayılan Kur\'an Kârisi (Okuyucu)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          ...kariler.map((k) {
            final secili = k.$1 == _kariKodu;
            return ListTile(
              leading: Icon(
                secili ? Icons.check_circle : Icons.record_voice_over_outlined,
                color: secili ? Theme.of(context).colorScheme.primary : null,
              ),
              title: Text(k.$2),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('kuran_kari_kodu', k.$1);
                if (mounted) setState(() => _kariKodu = k.$1);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            );
          }),
        ],
      ),
    );
  }


  Future<void> _diyanetSunucuAyarDialogu() async {
    final urlCtrl = TextEditingController(text: await DiyanetVakitServisi.proxyUrlOku());
    final ilceCtrl = TextEditingController(text: await DiyanetVakitServisi.ilceKoduOku());
    final sonGunc = await DiyanetVakitServisi.sonGuncellemeOku();
    if (!mounted) {
      urlCtrl.dispose();
      ilceCtrl.dispose();
      return;
    }

    await showModalBottomSheet<void>(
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Diyanet API Ara Sunucusu (30 Günlük Önbellek)',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Şifreleriniz APK içinde değil, kendi Cloudflare Worker sunucunuzda saklanır. Boş bırakılırsa çevrimdışı Türkiye hesaplaması kullanılır.'
              '${sonGunc.isNotEmpty ? "\nSon güncelleme: $sonGunc" : ""}',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Cloudflare Worker Adresi',
                hintText: 'https://huzur-vakti-diyanet.kullanici.workers.dev/vakitler',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ilceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Diyanet İlçe Kodu (örn: Bandırma = 9268)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () async {
                    await DiyanetVakitServisi.onbellegiTemizle();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Önbellek temizlendi; çevrimdışı hesaba geçildi.')),
                      );
                    }
                  },
                  child: const Text('Önbelleği Sil'),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () async {
                    await DiyanetVakitServisi.sunucuAyarlariniKaydet(
                      proxyUrl: urlCtrl.text,
                      ilceKodu: ilceCtrl.text,
                    );
                    final (ok, msg) = await DiyanetVakitServisi.aylikVakitleriGuncelle();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? '✓ \$msg' : msg)),
                      );
                    }
                  },
                  icon: const Icon(Icons.cloud_download_rounded, size: 18),
                  label: const Text('Kaydet & Güncelle'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    urlCtrl.dispose();
    ilceCtrl.dispose();
  }

  Future<void> _vakitBazliSesDialogu() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    const vakitler = [
      ('imsak', 'İmsak'),
      ('gunes', 'Güneş'),
      ('ogle', 'Öğle'),
      ('ikindi', 'İkindi'),
      ('aksam', 'Akşam'),
      ('yatsi', 'Yatsı'),
    ];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              const Text(
                'Her Vakit İçin Ayrı Ses & Hatırlatma',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...vakitler.map((v) {
                final (kod, ad) = v;
                final ses = prefs.getString('bildirim_ses_\$kod') ?? _sesProfili;
                final once = prefs.getInt('bildirim_once_\$kod') ?? _onceDakika;
                return Card(
                  clipBehavior: Clip.antiAlias,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ad, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: BildirimServisi.sesProfilleri.any((e) => e.$1 == ses)
                                    ? ses
                                    : 'ezan_bildirim',
                                items: BildirimServisi.sesProfilleri
                                    .map((p) => DropdownMenuItem(
                                          value: p.$1,
                                          child: Text(p.$2, overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await prefs.setString('bildirim_ses_\$kod', val);
                                  setM(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<int>(
                              value: [0, 5, 10, 15, 30].contains(once) ? once : 10,
                              items: const [0, 5, 10, 15, 30]
                                  .map((d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(d == 0 ? 'Önce yok' : '\$d dk'),
                                      ))
                                  .toList(),
                              onChanged: (val) async {
                                if (val == null) return;
                                await prefs.setInt('bildirim_once_\$kod', val);
                                setM(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _pilRehberiGoster() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
        children: const [
          Text(
            'Pil Kısıtlaması & Bildirim Rehberi',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          ListTile(
            dense: true,
            leading: Icon(Icons.phone_android_rounded),
            title: Text('One UI / Android Pil Ayarları'),
            subtitle: Text('Ayarlar > Uygulamalar > Huzur Vakti > Pil > "Kısıtlanmamış" seçin. Cihaz Bakımı > Uyuyan Uygulamalar listesinde olmadığından emin olun.'),
          ),
          ListTile(
            dense: true,
            leading: Icon(Icons.phone_android_rounded),
            title: Text('Xiaomi / Redmi / POCO (MIUI / HyperOS)'),
            subtitle: Text('Uygulama Bilgisi > Pil Tasarrufu > "Kısıtlama Yok" ve "Otomatik Başlatma" seçeneğini açın.'),
          ),
          ListTile(
            dense: true,
            leading: Icon(Icons.phone_android_rounded),
            title: Text('Huawei / Honor'),
            subtitle: Text('Ayarlar > Pil > Uygulama Başlatma > Huzur Vakti için "Manuel Yönet" açıp tüm 3 anahtarı aktif edin.'),
          ),
          ListTile(
            dense: true,
            leading: Icon(Icons.phone_android_rounded),
            title: Text('Oppo / Realme / OnePlus'),
            subtitle: Text('Uygulama Yönetimi > Huzur Vakti > Pil Kullanımı > "Arka Plan Etkinliğine İzin Ver" açın.'),
          ),
        ],
      ),
    );
  }


  Future<void> _ustYoneticiFiltreYukle() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (!FirebaseCanliServisi.kurucuMu(email)) return;
    final d = await FirebaseCanliServisi.moderasyonAyarlariGetir();
    if (!mounted) return;
    setState(() {
      _filtreCinsel = d['cinsel'] != false;
      _filtreSiyaset = d['siyaset'] != false;
      _filtreFinansLink = d['finansLink'] != false;
      _filtreKufur = d['kufur'] != false;
      _ekYasakliKelimeler = (d['ekKelimeler'] is List)
          ? (d['ekKelimeler'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : [];
      _filtreYuklendi = true;
    });
  }

  Future<void> _ustYoneticiFiltreKaydet() async {
    await FirebaseCanliServisi.moderasyonAyarlariKaydet({
      'cinsel': _filtreCinsel,
      'siyaset': _filtreSiyaset,
      'finansLink': _filtreFinansLink,
      'kufur': _filtreKufur,
      'ekKelimeler': _ekYasakliKelimeler,
    });
  }

  Future<void> _ekKelimeEkleDialog() async {
    final ctrl = TextEditingController();
    final kelime = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Yasaklı Kelime Ekle'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Engellenecek kelime veya ifade...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, ctrl.text.trim()),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (kelime != null && kelime.isNotEmpty) {
      setState(() {
        if (!_ekYasakliKelimeler.contains(kelime.toLowerCase())) {
          _ekYasakliKelimeler.add(kelime.toLowerCase());
        }
      });
      await _ustYoneticiFiltreKaydet();
    }
  }

  Widget _ayarBolumKarti({
    required IconData ikon,
    required String baslik,
    required String altBaslik,
    required Widget icerik,
    bool acikBasla = false,
  }) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: koyu ? const Color(0xFF10241E) : const Color(0xFFFDFBF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5C158).withValues(alpha: koyu ? 0.30 : 0.42),
          width: 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Material(
          type: MaterialType.transparency,
          child: Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
              splashColor: const Color(0xFFE5C158).withValues(alpha: 0.12),
              highlightColor: const Color(0xFFE5C158).withValues(alpha: 0.05),
            ),
            child: ExpansionTile(
              initiallyExpanded: acikBasla,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
              collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
              expansionAnimationStyle: const AnimationStyle(
                duration: Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
              ),
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              childrenPadding: const EdgeInsets.only(bottom: 6),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: const Color(0xFFE5C158).withValues(alpha: 0.16),
            ),
            child: Icon(ikon, size: 19, color: const Color(0xFFE5C158)),
          ),
          title: Text(
            baslik,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            altBaslik,
            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
          ),
              children: [
                Divider(height: 1, color: const Color(0xFFE5C158).withValues(alpha: 0.22)),
                icerik,
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, size: 19, color: Color(0xFFE5C158)),
            SizedBox(width: 8),
            Text('Ayarlar & Hakkında', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ayarBolumKarti(
            ikon: Icons.palette_rounded,
            baslik: 'Görünüm, Tema & Kur\'an',
            altBaslik: 'Koyu mod, 4 İslami palet ve varsayılan Kâri',
            acikBasla: true,
            icerik: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(widget.koyuMod ? Icons.dark_mode : Icons.light_mode),
                  title: const Text('Koyu Tema'),
                  subtitle: const Text('Gece kullanımı için göz yormayan görünüm'),
                  value: widget.koyuMod,
                  onChanged: (_) {
                    setState(() => _otoGunesKoyu = false);
                    widget.onTemaDegistir();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.wb_twilight_rounded),
                  title: const Text('Güneş Batınca Otomatik Koyu Tema'),
                  subtitle: const Text('Akşam ezanıyla koyu, güneş doğunca açık temaya geçer'),
                  value: _otoGunesKoyu,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('oto_koyu_gunes_bati', v);
                    otoGunesKoyuNotifier.value = v;
                    if (v) {
                      final gun = await DiyanetVakitServisi.bugununVakitleriniGetir(
                        lat: widget.lat,
                        lng: widget.lng,
                        tarih: DateTime.now(),
                      );
                      final simdi = DateTime.now();
                      final geceMi = simdi.isAfter(gun.aksam) || simdi.isBefore(gun.gunes);
                      gunesTemaNotifier.value = geceMi ? ThemeMode.dark : ThemeMode.light;
                    }
                    if (!mounted) return;
                    setState(() => _otoGunesKoyu = v);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.record_voice_over_outlined),
                  title: const Text('Varsayılan Kur\'an Kârisi'),
                  subtitle: Text(_kariAdiBul(_kariKodu)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _kariSeciciGoster,
                ),
                const Divider(height: 1),
                ValueListenableBuilder<String>(
                  valueListenable: temaPaletiNotifier,
                  builder: (_, kod, _) {
                    final seciliStil = HuzurTema.temaStilleri.firstWhere(
                      (st) => st.$1 == kod,
                      orElse: () => HuzurTema.temaStilleri.first,
                    );
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: seciliStil.$3,
                        child: const Icon(Icons.palette_rounded, size: 15, color: Color(0xFFE5C158)),
                      ),
                      title: const Text(
                        'Tema Renk Paleti',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('Aktif: ${seciliStil.$2} • Değiştirmek için dokunun'),
                      trailing: const Icon(Icons.keyboard_arrow_down_rounded),
                      onTap: () async {
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        await showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          backgroundColor: isDark ? const Color(0xFF0E1E1A) : Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (ctx) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.palette_rounded, color: Color(0xFFE5C158), size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'İslami Tema Renk Paleti Seçin',
                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ...HuzurTema.temaStilleri.map((st) {
                                    final aktif = st.$1 == kod;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: aktif
                                            ? st.$3.withValues(alpha: 0.16)
                                            : (isDark
                                                ? Colors.white.withValues(alpha: 0.04)
                                                : Colors.black.withValues(alpha: 0.03)),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: aktif
                                              ? const Color(0xFFE5C158)
                                              : Colors.transparent,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          radius: 16,
                                          backgroundColor: st.$3,
                                          child: aktif
                                              ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFFE5C158))
                                              : null,
                                        ),
                                        title: Text(
                                          st.$2,
                                          style: TextStyle(
                                            fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                                          ),
                                        ),
                                        trailing: aktif
                                            ? const Icon(Icons.check_circle_rounded, color: Color(0xFFE5C158))
                                            : const Icon(Icons.chevron_right_rounded, size: 18),
                                        onTap: () async {
                                          temaPaletiNotifier.value = st.$1;
                                          final p = await SharedPreferences.getInstance();
                                          await p.setString('tema_palet_stili_v1', st.$1);
                                          if (ctx.mounted) Navigator.pop(ctx);
                                        },
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.nights_stay_outlined),
                  title: const Text('Özel Gün & Gece Görünümü'),
                  subtitle: Text(_temaAdiBul(_temaOnizleme)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _ozelGunTemaSeciciGoster,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.forum_rounded,
            baslik: 'Cami Forumu Bildirimleri',
            altBaslik: 'Cami duyuruları ve sohbet uyarıları',
            icerik: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.forum_outlined),
                  title: const Text('Yeni Forum Mesajları'),
                  subtitle: const Text('Seçili cami kanalında yeni mesaj düştüğünde bildirim al'),
                  value: _forumBildirimMesaj,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('forum_bildirim_mesaj', v);
                    if (!mounted) return;
                    setState(() => _forumBildirimMesaj = v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.reply_rounded),
                  title: const Text('Mesajıma Yanıt Bildirimi'),
                  subtitle: const Text('Bir kullanıcı mesajını cevapladığında anlık bildirim gönder'),
                  value: _forumBildirimYanit,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('forum_bildirim_yanit', v);
                    if (!mounted) return;
                    setState(() => _forumBildirimYanit = v);
                  },
                ),
              ],
            ),
          ),
          if (FirebaseCanliServisi.kurucuMu(FirebaseAuth.instance.currentUser?.email)) ...[
            const SizedBox(height: 16),
            Text(
              'Güvenlik & Filtreleme Modülü (Yalnızca Üst Yönetici)',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: const Color(0xFFE5C158),
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Card(
              clipBehavior: Clip.antiAlias,
              elevation: 0,
              color: cs.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.shield_rounded, color: Color(0xFFE5C158)),
                    title: const Text('Cinsel / +18 İçerik Filtresi'),
                    subtitle: const Text('Müstehcen ifade ve harf oyunlarını otomatik engeller'),
                    value: _filtreCinsel,
                    onChanged: (v) async {
                      setState(() => _filtreCinsel = v);
                      await _ustYoneticiFiltreKaydet();
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.gavel_rounded, color: Color(0xFFE5C158)),
                    title: const Text('Siyasi Propaganda Filtresi'),
                    subtitle: const Text('Parti, seçim ve ideolojik içerikleri engeller'),
                    value: _filtreSiyaset,
                    onChanged: (v) async {
                      setState(() => _filtreSiyaset = v);
                      await _ustYoneticiFiltreKaydet();
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.money_off_csred_rounded, color: Color(0xFFE5C158)),
                    title: const Text('IBAN / Para / Bahis / Harici Link Filtresi'),
                    subtitle: const Text('Para talebi, kumar ve dış site linklerini engeller'),
                    value: _filtreFinansLink,
                    onChanged: (v) async {
                      setState(() => _filtreFinansLink = v);
                      await _ustYoneticiFiltreKaydet();
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.record_voice_over_rounded, color: Color(0xFFE5C158)),
                    title: const Text('Küfür & Hakaret Filtresi'),
                    subtitle: const Text('Ağır argo ve hakaret içeren mesajları engeller'),
                    value: _filtreKufur,
                    onChanged: (v) async {
                      setState(() => _filtreKufur = v);
                      await _ustYoneticiFiltreKaydet();
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.add_moderator_rounded, color: Color(0xFFE5C158)),
                    title: const Text('Özel Yasaklı Kelime Ekle'),
                    subtitle: Text(
                      _filtreYuklendi
                          ? '${_ekYasakliKelimeler.length} özel kelime aktif (tüm kullanıcılara canlı uygulanır)'
                          : 'Bulut filtresi senkronize ediliyor...',
                    ),
                    trailing: const Icon(Icons.add_circle_outline_rounded),
                    onTap: _ekKelimeEkleDialog,
                  ),
                  if (_ekYasakliKelimeler.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: _ekYasakliKelimeler
                            .map(
                              (k) => InputChip(
                                label: Text(k, style: const TextStyle(fontSize: 12)),
                                onDeleted: () async {
                                  setState(() => _ekYasakliKelimeler.remove(k));
                                  await _ustYoneticiFiltreKaydet();
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.notifications_active_rounded,
            baslik: 'Konum, Ezan & Vakit Bildirimleri',
            altBaslik: 'Ezan sesi, vakit hatırlatmaları ve şehir ayarı',
            acikBasla: true,
            icerik: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Şehir Seç (81 İl — Konum İzinsiz)'),
                  subtitle: Text('Mevcut: ${widget.mevcutSehir}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => sehirSeciciGoster(
                    context: context,
                    mevcutSehir: widget.mevcutSehir,
                    onSehirSecildi: (ad, lat, lng) {
                      widget.onSehirSecildi(ad, lat, lng);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Şehir $ad olarak ayarlandı.')),
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Vakit Bildirimleri'),
                  subtitle: const Text('Vakit girdiğinde sesli uyarı gönderir'),
                  value: _bildirimAktif,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('bildirim_aktif', v);
                    if (!mounted) return;
                    setState(() => _bildirimAktif = v);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.music_note_outlined),
                  title: const Text('Bildirim Sesi Seçimi (5 Ton)'),
                  subtitle: Text(
                    BildirimServisi.sesProfilleri
                        .firstWhere(
                          (e) => e.$1 == _sesProfili,
                          orElse: () => BildirimServisi.sesProfilleri.first,
                        )
                        .$2,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                            child: Text(
                              'Vakit Bildirim Sesi',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          ...BildirimServisi.sesProfilleri.map((p) {
                            final secili = p.$1 == _sesProfili;
                            return ListTile(
                              leading: Icon(
                                secili
                                    ? Icons.check_circle_rounded
                                    : Icons.volume_up_outlined,
                                color: secili
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              title: Text(p.$2),
                              onTap: () async {
                                await BildirimServisi.sesProfiliAyarla(p.$1);
                                if (mounted) {
                                  setState(() {
                                    _sesProfili = p.$1;
                                    _ozelSes = p.$1 != 'sistem';
                                  });
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.lock_clock_outlined),
                  title: const Text('Kilit Ekranı & Sabit Vakit Çubuğu'),
                  subtitle: const Text(
                    'Kilit ekranında ve üst çubukta sıradaki vakti sessizce gösterir',
                  ),
                  value: _sabitBildirim,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('sabit_vakit_bildirimi', v);
                    if (!mounted) return;
                    setState(() => _sabitBildirim = v);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    'Bildirim Alınacak Vakitler:',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: const [
                      ('imsak', 'İmsak'),
                      ('gunes', 'Güneş'),
                      ('ogle', 'Öğle'),
                      ('ikindi', 'İkindi'),
                      ('aksam', 'Akşam'),
                      ('yatsi', 'Yatsı'),
                    ].map((v) {
                      final key = v.$1;
                      final ad = v.$2;
                      return FilterChip(
                        label: Text(ad),
                        selected: _vakitBildirim[key] ?? true,
                        onSelected: (sec) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('bildirim_vakit_$key', sec);
                          if (!mounted) return;
                          setState(() => _vakitBildirim[key] = sec);
                        },
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    'Vakit Çıkışı / Öncesi Hatırlatma:',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    children: [0, 5, 10, 15, 30].map((dk) {
                      return ChoiceChip(
                        label: Text(dk == 0 ? 'Sadece Vaktinde' : '$dk dk önce'),
                        selected: _onceDakika == dk,
                        onSelected: (_) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt('bildirim_once_dk', dk);
                          if (!mounted) return;
                          setState(() => _onceDakika = dk);
                        },
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        await BildirimServisi.testBildirimiPlanla(
                          ozelSes: _ozelSes,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '5 saniye içinde sesli test bildirimi gelecek.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Sesli Test Bildirimi Gönder (5 sn)'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            elevation: 0,
            color: cs.secondaryContainer.withValues(alpha: 0.5),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('Her Vakit İçin Ayrı Ses & Hatırlatma'),
                  subtitle: const Text(
                    'İmsak, Öğle, İkindi, Akşam ve Yatsı için farklı ses ve dakika ayarla',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _vakitBazliSesDialogu,
                ),

                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.battery_saver),
                  title: const Text('Pil Kısıtlaması Rehberi (Arka Plan İzni)'),
                  subtitle: const Text(
                    'Telefon yeniden başlatılınca ve arka planda bildirimlerin gecikmemesi için',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pilRehberiGoster,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.language_rounded,
            baslik: DilServisi.t('dil_secimi'),
            altBaslik: DilServisi.t('dil_alt'),
            icerik: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: ValueListenableBuilder<String>(
                valueListenable: dilNotifier,
                builder: (context, aktifDil, _) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in const [
                      ('tr', 'Türkçe'),
                      ('en', 'English'),
                      ('ar', 'العربية'),
                    ])
                      ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                        selected: aktifDil == item.$1,
                        onSelected: (_) async {
                          await DilServisi.degistir(item.$1);
                          if (mounted) setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.accessibility_new_rounded,
            baslik: 'Erişilebilirlik & Çocuk Modu',
            altBaslik: 'Çocuk güvenliği, yazı ve kullanım kolaylığı',
            icerik: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.text_increase_rounded),
                  title: const Text('Büyük Yazı / Sade Mod'),
                  subtitle: const Text(
                    'Daha rahat okuma için tüm yazıları %22 büyütür.',
                  ),
                  value: _buyukYaziModu,
                  onChanged: (v) async {
                    setState(() => _buyukYaziModu = v);
                    buyukYaziModuNotifier.value = v;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('buyuk_yazi_modu', v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.child_care_rounded),
                  title: const Text('Çocuk Modu'),
                  subtitle: const Text(
                    'Çocuk hikayelerini, namaz öğrenimini ve sade içerikleri öne çıkarır.',
                  ),
                  value: _cocukModu,
                  onChanged: (v) async {
                    setState(() => _cocukModu = v);
                    cocukModuNotifier.value = v;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('cocuk_modu', v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.auto_awesome_rounded),
                  title: const Text('Animasyonlar & Kar Efekti'),
                  subtitle: const Text(
                    'Eski telefonlarda pil ve hız için kapatılabilir.',
                  ),
                  value: _animasyonlarAktif,
                  onChanged: (v) async {
                    setState(() => _animasyonlarAktif = v);
                    animasyonlarAktifNotifier.value = v;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('animasyonlar_aktif_v1', v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.watch_rounded,
            baslik: 'Akıllı Saat (Wear OS)',
            altBaslik: 'Saat eşleştirme ve bilekten vakit takibi',
            icerik: ListTile(
              leading: const Icon(Icons.watch_rounded),
              title: const Text('Wear OS Akıllı Saat & Saat Modu'),
              subtitle: const Text(
                'Wear OS saat APK indir, bildirim eşleme ve gece başucu AMOLED kadranı',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SaatModuEkrani(
                    lat: widget.lat,
                    lng: widget.lng,
                    sehirAdi: widget.mevcutSehir,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ayarBolumKarti(
            ikon: Icons.system_update_rounded,
            baslik: 'Uygulama & Güncelleme',
            altBaslik: 'Sürüm denetimi ve yeni paket kontrolü',
            icerik: ListTile(
              leading: const Icon(Icons.system_update_outlined),
              title: const Text('Güncellemeleri Kontrol Et'),
              subtitle: const Text('Mevcut sürüm: v${GuncellemeServisi.mevcutSurum}'),
              trailing: const Icon(Icons.refresh),
              onTap: () => GuncellemeServisi.kontrolEt(context, manuel: true),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            elevation: 0,
            color: cs.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Hata Bildir'),
              subtitle: const Text(
                'Karşılaştığınız sorunu ve teknik hata kaydını geliştiriciye gönderin',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => HataRaporServisi.hataBildirDialogGoster(context),
            ),
          ),

          const SizedBox(height: 12),
          Container(
              padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.mosque, color: Color(0xFFFFD54F)),
                    SizedBox(width: 8),
                    Text(
                      'Huzur Vakti  •  v${GuncellemeServisi.mevcutSurum}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  'Kurucu ve Düzenleyen: Aspar • İletişim: aspardeveloper@gmail.com',
                  style: TextStyle(
                    color: Color(0xFFE8D5A3),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Bu uygulama; reklam baskısı olmadan, sade, hızlı ve güvenilir bir ibadet yardımcısı sunmak amacıyla Aspar tarafından tasarlanmış ve geliştirilmiştir.',
                  style: TextStyle(color: Colors.white, height: 1.4),
                ),
                SizedBox(height: 10),
                Text(
                  'Vakitler Türkiye / Diyanet hesaplama yöntemiyle hesaplanır ve imsakiye internetten günlük olarak yenilenir. Konum bilginiz yalnızca vakit, kıble ve cami mesafesi için cihazda kullanılır.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
          ),
          ),
        ],
      ),
    );
  }

  Future<void> _yedeklemeDialogu() async {
    final yedekJson = await YedeklemeServisi.yedekOlustur();
    if (!mounted) return;
    final geriCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yedekleme ve Geri Yükleme'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tüm kaza, hatim, namaz serisi, yer imleri ve ayarlarınız JSON yedeğine aktarılır.',
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () {
                  SharePlus.instance.share(ShareParams(text: yedekJson, subject: 'Huzur Vakti Yedek'));
                },
                icon: const Icon(Icons.backup),
                label: const Text('Yedeği Paylaş / Kaydet'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: geriCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Geri Yükle (JSON yapıştır)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          FilledButton(
            onPressed: () async {
              final (ok, msg) = await YedeklemeServisi.yedekGeriYukle(geriCtrl.text);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
              }
              if (ok && mounted) setState(() {});
            },
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
    geriCtrl.dispose();
  }

  Future<void> _saattePlayStoreAc() async {
    final acildi = await WearSenkronServisi.saattePlayStoreAc();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          acildi
              ? 'Eşli Wear OS saatinde Play Store açıldı.'
              : 'Eşli Wear OS saati bulunamadı. İndirme sayfasından manuel kurabilirsiniz.',
        ),
      ),
    );
  }

}
