import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ForumGonderi {
  final String id;
  final String cami;
  final String yazar;
  final String kategori;
  final String baslik;
  final String icerik;
  final String zaman;
  final List<String> yorumlar;

  _ForumGonderi({
    required this.id,
    required this.cami,
    required this.yazar,
    required this.kategori,
    required this.baslik,
    required this.icerik,
    required this.zaman,
    required this.yorumlar,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'cami': cami,
        'yazar': yazar,
        'kategori': kategori,
        'baslik': baslik,
        'icerik': icerik,
        'zaman': zaman,
        'yorumlar': yorumlar,
      };

  factory _ForumGonderi.fromJson(Map<String, dynamic> m) => _ForumGonderi(
        id: (m['id'] ?? '').toString(),
        cami: (m['cami'] ?? '').toString(),
        yazar: (m['yazar'] ?? '').toString(),
        kategori: (m['kategori'] ?? 'Genel').toString(),
        baslik: (m['baslik'] ?? '').toString(),
        icerik: (m['icerik'] ?? '').toString(),
        zaman: (m['zaman'] ?? '').toString(),
        yorumlar: (m['yorumlar'] as List? ?? []).map((e) => e.toString()).toList(),
      );
}

class CamiForumEkrani extends StatefulWidget {
  final String sehirAdi;
  const CamiForumEkrani({super.key, this.sehirAdi = 'Mahalle Camii'});

  @override
  State<CamiForumEkrani> createState() => _CamiForumEkraniState();
}

class _CamiForumEkraniState extends State<CamiForumEkrani> {
  static const _devKey = 'cami_forum_dev_mode_v1';
  static const _postsKey = 'cami_forum_test_posts_v1';

  bool _testModuAcik = false;
  int _gizliDokunma = 0;
  String _seciliKategori = 'Tümü';
  List<_ForumGonderi> _gonderiler = [];

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final dev = prefs.getBool(_devKey) ?? false;
    final raw = prefs.getString(_postsKey);
    List<_ForumGonderi> liste;
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      liste = decoded
          .whereType<Map<String, dynamic>>()
          .map(_ForumGonderi.fromJson)
          .toList();
    } else {
      liste = [
        _ForumGonderi(
          id: 'ornek_1',
          cami: '${widget.sehirAdi} Merkez Camii',
          yazar: 'Aspar (Geliştirici)',
          kategori: 'Duyuru',
          baslik: 'Sabah Namazı Buluşması & Çorba İkramı',
          icerik:
              'Bu Pazar sabah namazı sonrası avlumuzda cemaatimizle sıcak çorba ikramı ve kısa sohbet yapılacaktır. Tüm komşularımız davetlidir.',
          zaman: 'Test Verisi • Bugün',
          yorumlar: [
            'Allah kabul etsin, inşallah orada olacağız.',
          ],
        ),
        _ForumGonderi(
          id: 'ornek_2',
          cami: '${widget.sehirAdi} Yeni Camii',
          yazar: 'Cemaat Üyesi',
          kategori: 'Mukabele',
          baslik: 'İkindi Sonrası Mukabele Halkası',
          icerik:
              'Her gün ikindi namazından 30 dakika önce tecvidli mukabele okunmaktadır. Yeni katılmak isteyen kardeşlerimiz doğrudan gelebilir.',
          zaman: 'Test Verisi • Dün',
          yorumlar: [],
        ),
      ];
    }
    if (mounted) {
      setState(() {
        _testModuAcik = dev;
        _gonderiler = liste;
      });
    }
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_devKey, _testModuAcik);
    await prefs.setString(
      _postsKey,
      jsonEncode(_gonderiler.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _rozetDokun() async {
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
              labelText: 'Geliştirici PIN',
              hintText: 'Test PIN girin',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim() == '1453'),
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

  Future<void> _yeniKonuAc() async {
    final camiCtrl = TextEditingController(text: '${widget.sehirAdi} Merkez Camii');
    final baslikCtrl = TextEditingController();
    final icerikCtrl = TextEditingController();
    String kat = 'Sohbet';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Yeni Cami Forum Konusu (Test)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: camiCtrl,
                  decoration: const InputDecoration(labelText: 'Cami Adı'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: kat,
                  items: const ['Duyuru', 'Mukabele', 'Sohbet', 'Yardımlaşma']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setD(() => kat = v);
                  },
                  decoration: const InputDecoration(labelText: 'Kategori'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: baslikCtrl,
                  decoration: const InputDecoration(labelText: 'Başlık'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: icerikCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Mesajınız'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yayınla'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && baslikCtrl.text.trim().isNotEmpty) {
      setState(() {
        _gonderiler.insert(
          0,
          _ForumGonderi(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            cami: camiCtrl.text.trim().isEmpty
                ? '${widget.sehirAdi} Camii'
                : camiCtrl.text.trim(),
            yazar: 'Aspar (Test)',
            kategori: kat,
            baslik: baslikCtrl.text.trim(),
            icerik: icerikCtrl.text.trim(),
            zaman: 'Az önce',
            yorumlar: [],
          ),
        );
      });
      await _kaydet();
    }
  }

  Future<void> _yorumEkle(_ForumGonderi g) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yorum Ekle (Test)'),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: const InputDecoration(hintText: 'Cemaate yanıt yazın...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gönder'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() => g.yorumlar.add(ctrl.text.trim()));
      await _kaydet();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (!_testModuAcik) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cami Cemaati Forumu'),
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
                    'Cami Cemaati Forumu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Mahallenizdeki cami cemaatiyle güvenle haberleşebileceğiniz, duyuru ve mukabele buluşmalarını paylaşabileceğiniz topluluk alanı hazırlanıyor.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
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
              'Cami Duyuruları & Programlar',
              'Teravih, kandil özel programları, sabah namazı buluşmaları ve ders saatleri.',
            ),
            _ozellikSatiri(
              context,
              Icons.groups_rounded,
              'Cemaat Sohbet & Mukabele Halkaları',
              'Aynı camiyi kullanan komşularla hatim paylaşımı ve istişare odaları.',
            ),
            _ozellikSatiri(
              context,
              Icons.volunteer_activism_rounded,
              'Mahalle Hayır & Yardımlaşma Panosu',
              'İhtiyaç sahipleri ve hayır organizasyonları için doğrulanmış dayanışma duyuruları.',
            ),
          ],
        ),
      );
    }

    final liste = _seciliKategori == 'Tümü'
        ? _gonderiler
        : _gonderiler.where((g) => g.kategori == _seciliKategori).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cami Forumu (Test Modu)'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Test Modunu Kilitle',
            onPressed: () async {
              setState(() => _testModuAcik = false);
              await _kaydet();
            },
            icon: const Icon(Icons.lock_outline_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _yeniKonuAc,
        icon: const Icon(Icons.add_comment_rounded),
        label: const Text('Yeni Konu'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFD97706).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFD97706).withValues(alpha: 0.5),
              ),
            ),
            child: const Text(
              'Geliştirici Test Modu aktif — normal kullanıcılar yalnızca "Çok Yakında" ekranını görür.',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: ['Tümü', 'Duyuru', 'Mukabele', 'Sohbet', 'Yardımlaşma']
                  .map(
                    (k) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(k),
                        selected: _seciliKategori == k,
                        onSelected: (_) => setState(() => _seciliKategori = k),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 80),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final g = liste[idx];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.mosque_rounded, size: 16, color: cs.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              g.cami,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(g.kategori, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        g.baslik,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(g.icerik, style: const TextStyle(height: 1.45)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '${g.yazar} • ${g.zaman}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _yorumEkle(g),
                            icon: const Icon(Icons.reply_rounded, size: 16),
                            label: Text('Yanıtla (${g.yorumlar.length})'),
                          ),
                        ],
                      ),
                      if (g.yorumlar.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        ...g.yorumlar.map(
                          (y) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: cs.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('• $y', style: const TextStyle(fontSize: 13)),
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
