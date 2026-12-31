import 'dart:convert';
import 'package:flutter/material.dart';
import 'tema.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_canli_servisi.dart';
import 'moderasyon_servisi.dart';
import 'sehirler.dart';

/// Geliştirici (Aspar) için uygulama içi canlı Yönetici Paneli.
/// Firebase Firestore üzerinden geri bildirimleri, tüm cami forum mesajlarını
/// ve şikayet kayıtlarını gerçek zamanlı olarak görüntüler ve yönetir.
class YoneticiPaneliEkrani extends StatefulWidget {
  const YoneticiPaneliEkrani({super.key});

  @override
  State<YoneticiPaneliEkrani> createState() => _YoneticiPaneliEkraniState();
}

class _YoneticiPaneliEkraniState extends State<YoneticiPaneliEkrani>
    {
  String _bildirimFiltre = 'Tümü';
  bool _baglaniyor = true;
  bool _yetkili = false;
  String _benimRol = 'cemaat';
  Map<String, bool> _altYetkiler = {
    'uyeler': true,
    'forum': true,
    'sikayetler': true,
    'duyuruFoto': true,
  };
  String _yetkiliBolge = '';
  String _yetkiliCami = '';
  String _uyeArama = '';
  final TextEditingController _uyeAramaCtrl = TextEditingController();
  String _forumArama = '';
  final TextEditingController _forumAramaCtrl = TextEditingController();
  String _forumFiltre = 'Tümü';
  String _filtreIl = '';
  String _filtreIlce = '';
  String _filtreCami = '';
  String _durumFiltre = 'Tümü';

  String _trNorm(String v) {
    return v
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .trim();
  }
  bool _girisYapiliyor = false;
  String? _girisHatasi;
  final TextEditingController _epostaCtrl = TextEditingController();
  final TextEditingController _sifreCtrl = TextEditingController();

  late final Stream<List<Map<String, dynamic>>> _geriBildirimStream =
      FirebaseCanliServisi.tumGeriBildirimlerAkisi();
  late final Stream<List<Map<String, dynamic>>> _forumStream =
      FirebaseCanliServisi.tumForumMesajlariAkisi();
  late final Stream<List<Map<String, dynamic>>> _sikayetStream =
      FirebaseCanliServisi.tumSikayetlerAkisi();
  late final Stream<List<Map<String, dynamic>>> _kullanicilarStream =
      FirebaseCanliServisi.tumKullanicilarAkisi();

  @override
  void initState() {
    super.initState();
    _hazirla();
  }

  Future<void> _hazirla() async {
    await FirebaseCanliServisi.baslat();
    final user = FirebaseAuth.instance.currentUser;
    bool izinli = false;
    String rol = 'cemaat';
    if (user != null && !user.isAnonymous && (user.email?.isNotEmpty ?? false)) {
      final profil = await FirebaseCanliServisi.kullaniciProfiliGetir();
      rol = (profil?['rol'] ?? (FirebaseCanliServisi.kurucuMu(user.email) ? 'bas_yonetici' : 'cemaat')).toString();
      _yetkiliCami = (profil?['yetkiliCami'] ?? '').toString().trim();
      _yetkiliBolge = (profil?['yetkiliBolge'] ?? '').toString().trim();
      if (profil?['altYetkiler'] is Map) {
        final rawY = profil!['altYetkiler'] as Map;
        _altYetkiler = {
          'uyeler': rawY['uyeler'] != false,
          'forum': rawY['forum'] != false,
          'sikayetler': rawY['sikayetler'] != false,
        };
      }
      izinli = rol == 'bas_yonetici' || rol == 'yonetici';
    }
    if (mounted) {
      setState(() {
        _yetkili = izinli;
        _benimRol = rol;
        _baglaniyor = false;
      });
    }
  }

  Future<void> _yoneticiGirisYap() async {
    final eposta = _epostaCtrl.text.trim();
    final sifre = _sifreCtrl.text.trim();
    if (eposta.isEmpty || sifre.isEmpty) {
      setState(() => _girisHatasi = 'E-posta ve şifrenizi girin.');
      return;
    }
    setState(() {
      _girisYapiliyor = true;
      _girisHatasi = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: eposta,
        password: sifre,
      );
      final profil = await FirebaseCanliServisi.kullaniciProfiliGetir();
      final rol = (profil?['rol'] ??
              (FirebaseCanliServisi.kurucuMu(eposta) ? 'bas_yonetici' : 'cemaat'))
          .toString();
      final izinli = rol == 'bas_yonetici' || rol == 'yonetici';
      _yetkiliCami = (profil?['yetkiliCami'] ?? '').toString().trim();
      _yetkiliBolge = (profil?['yetkiliBolge'] ?? '').toString().trim();
      if (profil?['altYetkiler'] is Map) {
        final rawY = profil!['altYetkiler'] as Map;
        _altYetkiler = {
          'uyeler': rawY['uyeler'] != false,
          'forum': rawY['forum'] != false,
          'sikayetler': rawY['sikayetler'] != false,
        };
      }
      if (mounted) {
        setState(() {
          _yetkili = izinli;
          _benimRol = rol;
          _girisYapiliyor = false;
          if (!izinli) {
            _girisHatasi =
                'Bu hesap yönetici yetkisine sahip değil. Yalnızca Üst Yönetici ve yetkilendirdiği alt yöneticiler girebilir.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _girisHatasi = FirebaseCanliServisi.turkceHata(e);
          _girisYapiliyor = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _epostaCtrl.dispose();
    _uyeAramaCtrl.dispose();
    _forumAramaCtrl.dispose();
    _sifreCtrl.dispose();
    super.dispose();
  }

  String _tarihFormatla(dynamic hamTarih, dynamic istemciMs) {
    try {
      if (hamTarih is String && hamTarih.isNotEmpty) {
        final dt = DateTime.tryParse(hamTarih);
        if (dt != null) {
          return DateFormat('dd.MM.yyyy HH:mm').format(dt.toLocal());
        }
      }
      if (istemciMs is int) {
        final dt = DateTime.fromMillisecondsSinceEpoch(istemciMs);
        return DateFormat('dd.MM.yyyy HH:mm').format(dt);
      }
    } catch (_) {}
    return 'Az önce';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final basYonetici = _benimRol == 'bas_yonetici';

    final altSekmeList = <(Tab, Widget)>[
      if (_altYetkiler['uyeler'] != false)
        (const Tab(icon: Icon(Icons.people_alt_rounded, size: 18), text: 'Üyeler'), _uyelerVeYetkilerSekmesi(cs, isDark)),
      if (_altYetkiler['forum'] != false)
        (const Tab(icon: Icon(Icons.forum_rounded, size: 18), text: 'Forum'), _forumMesajlariSekmesi(cs, isDark)),
      if (_altYetkiler['sikayetler'] != false)
        (const Tab(icon: Icon(Icons.flag_rounded, size: 18), text: 'Şikayet'), _sikayetlerSekmesi(cs, isDark)),
    ];
    if (altSekmeList.isEmpty) {
      altSekmeList.add((const Tab(icon: Icon(Icons.forum_rounded, size: 18), text: 'Forum'), _forumMesajlariSekmesi(cs, isDark)));
    }

    return DefaultTabController(
      key: ValueKey('$_benimRol-${altSekmeList.length}'),
      length: basYonetici ? 5 : altSekmeList.length,
      child: Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              basYonetici ? 'Üst Yönetici Paneli' : 'Alt Yönetici Paneli',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            Text(
              basYonetici
                  ? 'Tam Sistem Kontrolü • Bildirim, Forum, Bakım & Yetkiler'
                  : (_yetkiliBolge.isNotEmpty ? 'Bölge: $_yetkiliBolge' : 'Yetkilendirilen Ekranlar'),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          if (_yetkili)
            IconButton(
              tooltip: 'Yönetici Özel Sohbeti',
              onPressed: () => _yoneticiSohbetSheet(cs, isDark),
              icon: const Icon(Icons.mark_chat_unread_rounded, color: Color(0xFFF5CF6B)),
            ),
          if (basYonetici)
            IconButton(
              tooltip: 'Forumu Aç / Kapat (Bakım Modu)',
              onPressed: _forumDurumDialog,
              icon: const Icon(Icons.power_settings_new_rounded, color: Color(0xFFF5CF6B)),
            ),
          IconButton(
            tooltip: 'Yeniden Bağlan',
            onPressed: () {
              setState(() => _baglaniyor = true);
              _hazirla();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: !_yetkili
            ? null
            : TabBar(
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                unselectedLabelStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
                tabs: basYonetici
                    ? const [
                        Tab(icon: Icon(Icons.analytics_rounded, size: 17), text: 'İzleme'),
                        Tab(icon: Icon(Icons.notifications_active_rounded, size: 17), text: 'Bildirim'),
                        Tab(icon: Icon(Icons.forum_rounded, size: 17), text: 'Forum'),
                        Tab(icon: Icon(Icons.flag_rounded, size: 17), text: 'Şikayet'),
                        Tab(icon: Icon(Icons.admin_panel_settings_rounded, size: 17), text: 'Üyeler'),
                      ]
                    : altSekmeList.map((e) => e.$1).toList(),
              ),
      ),
      body: _baglaniyor
          ? const Center(child: CircularProgressIndicator())
          : !FirebaseCanliServisi.hazir
              ? _baglantiYokKarti(cs)
              : !_yetkili
                  ? _yoneticiGirisEkrani(cs, isDark)
                  : Column(
                      children: [
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: HuzurTema.anaGradyan(),
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: (_benimRol == 'bas_yonetici'
                                      ? const Color(0xFFE5C158)
                                      : const Color(0xFF34D399))
                                  .withValues(alpha: 0.48),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: (_benimRol == 'bas_yonetici'
                                          ? const Color(0xFFE5C158)
                                          : const Color(0xFF34D399))
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _benimRol == 'bas_yonetici'
                                      ? Icons.workspace_premium_rounded
                                      : Icons.shield_rounded,
                                  color: _benimRol == 'bas_yonetici'
                                      ? const Color(0xFFE5C158)
                                      : const Color(0xFF34D399),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _benimRol == 'bas_yonetici'
                                          ? 'Üst Yönetici • Tam Sistem Yetkisi'
                                          : 'Alt Yönetici • Forum & Moderasyon',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _benimRol == 'bas_yonetici'
                                          ? 'Tüm sistem bildirimleri, forum ve yönetici atamaları kontrolünüzdedir.'
                                          : 'Yalnızca forum mesajları, şikayetler ve üye yazma izinlerini yönetebilirsiniz.',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.78),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            children: basYonetici
                                ? [
                                    _izlemeMerkeziSekmesi(cs, isDark),
                                    _geriBildirimlerSekmesi(cs, isDark),
                                    _forumMesajlariSekmesi(cs, isDark),
                                    _sikayetlerSekmesi(cs, isDark),
                                    _uyelerVeYetkilerSekmesi(cs, isDark),
                                  ]
                                : altSekmeList.map((e) => e.$2).toList(),
                          ),
                        ),
                      ],
                    ),
      ),
    );
  }


  Widget _yoneticiGirisEkrani(ColorScheme cs, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF152420) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.admin_panel_settings_rounded,
                size: 48,
                color: Color(0xFFF0C75E),
              ),
              const SizedBox(height: 12),
              const Text(
                'Sadece Yönetici Girişi',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Bu panel yalnızca Firebase Console üzerinde tanımladığınız yönetici hesabıyla açılır.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _epostaCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Yönetici E-posta',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sifreCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Şifre',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
              if (_girisHatasi != null) ...[
                const SizedBox(height: 10),
                Text(
                  _girisHatasi!,
                  style: TextStyle(color: cs.error, fontSize: 12.5),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _girisYapiliyor ? null : _yoneticiGirisYap,
                icon: _girisYapiliyor
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login_rounded),
                label: const Text('Panele Gir'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baglantiYokKarti(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 48, color: cs.error),
              const SizedBox(height: 12),
              const Text(
                'Firebase bağlantısı kurulamadı',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'İnternet bağlantınızı kontrol edip tekrar deneyin.',
                style: TextStyle(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  setState(() => _baglaniyor = true);
                  _hazirla();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _geriBildirimlerSekmesi(ColorScheme cs, bool isDark) {
    if (_benimRol != 'bas_yonetici') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132621) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_person_rounded,
                  size: 46,
                  color: Color(0xFFE5C158),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Yalnızca Üst Yöneticiye Açık',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sistem geri bildirimleri ve genel uygulama yönetimi yalnızca Üst Yönetici tarafından kontrol edilir. Alt Yöneticiler sadece Forum, Şikayet ve Üye yazma izinleri sekmelerinde yetkilidir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _geriBildirimStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Bildirimler okunurken hata oluştu:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final tumListe = snapshot.data ?? [];
        final yeniSayisi =
            tumListe.where((e) => (e['durum'] ?? 'yeni') == 'yeni').length;
        final cozulduSayisi =
            tumListe.where((e) => e['durum'] == 'cozuldu').length;

        final filtreli = tumListe.where((e) {
          final durum = (e['durum'] ?? 'yeni').toString();
          if (_bildirimFiltre == 'Yeni') return durum == 'yeni';
          if (_bildirimFiltre == 'Çözüldü') return durum == 'cozuldu';
          return true;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            Row(
              children: [
                _ozetKutucuk(
                  'Toplam',
                  tumListe.length.toString(),
                  const Color(0xFF0D5C4A),
                ),
                const SizedBox(width: 8),
                _ozetKutucuk(
                  'Yeni',
                  yeniSayisi.toString(),
                  const Color(0xFFD97706),
                ),
                const SizedBox(width: 8),
                _ozetKutucuk(
                  'Çözüldü',
                  cozulduSayisi.toString(),
                  const Color(0xFF15803D),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: ['Tümü', 'Yeni', 'Çözüldü'].map((f) {
                return ChoiceChip(
                  label: Text(f),
                  selected: _bildirimFiltre == f,
                  onSelected: (_) => setState(() => _bildirimFiltre = f),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            if (filtreli.isEmpty)
              _bosDurum(
                Icons.inbox_rounded,
                'Henüz geri bildirim yok',
                'Kullanıcılar Ayarlar > Hata Bildir bölümünden yazdıkça anında burada görünür.',
              )
            else
              ...filtreli.map((item) => _bildirimKarti(item, cs, isDark)),
          ],
        );
      },
    );
  }

  Widget _bildirimKarti(
    Map<String, dynamic> item,
    ColorScheme cs,
    bool isDark,
  ) {
    final id = (item['id'] ?? '').toString();
    final durum = (item['durum'] ?? 'yeni').toString();
    final cozuldu = durum == 'cozuldu';
    final surum = (item['surum'] ?? '-').toString();
    final aciklama = (item['aciklama'] ?? '').toString();
    final onemli = item['onemli'] == true;
    final eposta = (item['eposta'] ?? '').toString().trim();
    final tarih = _tarihFormatla(item['istemciTarih'], null);
    final loglar = (item['loglar'] is List)
        ? (item['loglar'] as List).map((e) => e.toString()).toList()
        : <String>[];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF152420) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cozuldu
              ? const Color(0xFF15803D).withValues(alpha: 0.35)
              : const Color(0xFFD97706).withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (cozuldu
                            ? const Color(0xFF15803D)
                            : const Color(0xFFD97706))
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    cozuldu ? 'ÇÖZÜLDÜ' : 'YENİ',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: cozuldu
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFD97706),
                    ),
                  ),
                ),
                if (onemli) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'ÖNEMLİ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Text(
                  surum,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  tarih,
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              aciklama.isEmpty ? '(Açıklama yok)' : aciklama,
              style: const TextStyle(fontSize: 14.5, height: 1.4),
            ),
            if (loglar.isNotEmpty) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Teknik Kayıtlar (${loglar.length})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(
                      loglar.join('\n---\n'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () async {
                    await FirebaseCanliServisi.geriBildirimDurumGuncelle(
                      id,
                      cozuldu ? 'yeni' : 'cozuldu',
                    );
                  },
                  icon: Icon(
                    cozuldu ? Icons.undo_rounded : Icons.check_circle_rounded,
                    size: 18,
                  ),
                  label: Text(cozuldu ? 'Yeniden Aç' : 'Çözüldü'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Sil',
                  onPressed: () => FirebaseCanliServisi.geriBildirimSil(id),
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _forumMesajlariSekmesi(ColorScheme cs, bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Column(
            children: [
              TextField(
                controller: _forumAramaCtrl,
                onChanged: (v) => setState(() => _forumArama = v),
                decoration: InputDecoration(
                  hintText: 'Mesaj, kullanıcı adı veya cami ara...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: _forumArama.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 17),
                          onPressed: () {
                            _forumAramaCtrl.clear();
                            setState(() => _forumArama = '');
                          },
                        )
                      : null,
                  isDense: true,
                  filled: true,
                  fillColor: isDark ? cs.surfaceContainerLow : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ('Tümü', Icons.forum_rounded, cs.primary),
                    ('Şüpheli', Icons.gpp_bad_rounded, const Color(0xFFDC2626)),
                    ('Görselli', Icons.image_rounded, const Color(0xFFD97706)),
                    ('Gizli', Icons.visibility_off_rounded, const Color(0xFF64748B)),
                  ].map((f) {
                    final sec = _forumFiltre == f.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(f.$2, size: 14, color: sec ? f.$3 : cs.onSurfaceVariant),
                        label: Text(
                          f.$1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: sec ? FontWeight.w800 : FontWeight.w600,
                            color: sec ? f.$3 : cs.onSurfaceVariant,
                          ),
                        ),
                        selected: sec,
                        selectedColor: f.$3.withValues(alpha: 0.18),
                        onSelected: (_) => setState(() => _forumFiltre = f.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _forumStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Forum mesajları okunurken hata oluştu:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                );
              }
              final tum = snapshot.data ?? [];
              final q = _trNorm(_forumArama);
              final liste = tum.where((m) {
                final metin = (m['metin'] ?? '').toString();
                final yazar = (m['yazarAd'] ?? '').toString();
                final cami = (m['camiAdi'] ?? '').toString();
                final engelli = (m['durum'] ?? 'yayinda') == 'engellendi';
                final supheli = !ModerasyonServisi.kontrolEt(metin, hizKontrolu: false).izinli;
                final gorselli = metin.contains('[GORSEL:') || metin.contains('http');
                if (_forumFiltre == 'Şüpheli' && !supheli) return false;
                if (_forumFiltre == 'Görselli' && !gorselli) return false;
                if (_forumFiltre == 'Gizli' && !engelli) return false;
                if (q.isNotEmpty) {
                  if (!_trNorm('$metin $yazar $cami').contains(q)) return false;
                }
                return true;
              }).toList();

              if (liste.isEmpty) {
                return _bosDurum(
                  Icons.forum_outlined,
                  'Filtreye uyan forum mesajı yok',
                  'Arama veya filtre seçimini değiştirerek diğer mesajları görebilirsiniz.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                itemCount: liste.length,
                itemBuilder: (context, i) {
                  final m = liste[i];
                  final yol = (m['yol'] ?? '').toString();
                  final durum = (m['durum'] ?? 'yayinda').toString();
                  final engelli = durum == 'engellendi';
                  final camiAdi = (m['camiAdi'] ?? 'Cami').toString();
                  final kategori = (m['kategori'] ?? 'Sohbet').toString();
                  final yazar = (m['yazarAd'] ?? 'Üye').toString();
                  final yazarUid = (m['yazarUid'] ?? m['uid'] ?? '').toString();
                  final metin = (m['metin'] ?? '').toString();
                  final tarih = _tarihFormatla(null, m['istemciMs']);
                  final modSonuc = ModerasyonServisi.kontrolEt(metin, hizKontrolu: false);
                  final supheli = !modSonuc.izinli;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13231F) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: supheli
                            ? const Color(0xFFDC2626).withValues(alpha: 0.65)
                            : (engelli
                                ? cs.error.withValues(alpha: 0.45)
                                : cs.outlineVariant.withValues(alpha: 0.4)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.mosque_rounded, size: 13, color: Color(0xFFE5C158)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '$camiAdi • $kategori',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (supheli)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626).withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'ŞÜPHELİ',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                            Text(
                              tarih,
                              style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          yazar,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFE5C158),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          metin,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: engelli ? cs.onSurfaceVariant : cs.onSurface,
                            decoration: engelli ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (yazarUid.isNotEmpty)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: const Color(0xFFEA580C),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                ),
                                onPressed: () async {
                                  final onay = await _onayDialogu(
                                    baslik: 'Üyeyi Sustur / Banla',
                                    mesaj: '$yazar kullanıcısının forum yazma yetkisi kapatılsın mı?',
                                    onayMetni: 'Sustur / Banla',
                                    tehlikeli: true,
                                  );
                                  if (onay == true) {
                                    await FirebaseCanliServisi.kullaniciYetkiGuncelle(
                                      uid: yazarUid,
                                      susturuldu: true,
                                    );
                                    if (yol.isNotEmpty) {
                                      await FirebaseCanliServisi.mesajDurumGuncelle(yol, 'engellendi');
                                    }
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('$yazar susturuldu ve mesajı gizlendi.')),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.block_rounded, size: 14),
                                label: const Text('Banla'),
                              ),
                            if (yol.isNotEmpty)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                                onPressed: () => FirebaseCanliServisi.mesajDurumGuncelle(
                                  yol,
                                  engelli ? 'yayinda' : 'engellendi',
                                ),
                                icon: Icon(
                                  engelli ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                  size: 14,
                                ),
                                label: Text(engelli ? 'Göster' : 'Gizle'),
                              ),
                            if (yol.isNotEmpty)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: cs.error,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                                onPressed: () => FirebaseCanliServisi.mesajSil(yol),
                                icon: const Icon(Icons.delete_outline_rounded, size: 14),
                                label: const Text('Sil'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sikayetlerSekmesi(ColorScheme cs, bool isDark) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _sikayetStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final liste = snapshot.data ?? [];
        if (liste.isEmpty) {
          return _bosDurum(
            Icons.verified_user_rounded,
            'Açık şikayet yok',
            'Kullanıcılardan bildirilen bir forum şikayeti bulunduğunda burada görünür.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          itemCount: liste.length,
          itemBuilder: (context, i) {
            final s = liste[i];
            final id = (s['id'] ?? '').toString();
            final camiAdi = (s['camiAdi'] ?? '-').toString();
            final sebep = (s['sebep'] ?? '-').toString();
            final mesajMetni = (s['mesajMetni'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF152420) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cs.error.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$camiAdi • Sebep: $sebep',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: cs.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(mesajMetni, style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => FirebaseCanliServisi.sikayetSil(id),
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: const Text('İncelendi / Kapat'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _ozetKutucuk(String baslik, String deger, Color renk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: renk.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: renk.withValues(alpha: 0.42), width: 1.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              deger,
              style: TextStyle(
                color: renk,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                baslik,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: renk.withValues(alpha: 0.92),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bosDurum(IconData ikon, String baslik, String alt) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.withValues(alpha: 0.12),
            ),
            child: Icon(ikon, size: 32, color: Colors.grey.withValues(alpha: 0.72)),
          ),
          const SizedBox(height: 10),
          Text(
            baslik,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            alt,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _uyelerVeYetkilerSekmesi(ColorScheme cs, bool isDark) {
    final benimUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final basYonetici = _benimRol == 'bas_yonetici';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: TextField(
            controller: _uyeAramaCtrl,
            onChanged: (v) => setState(() => _uyeArama = v),
            decoration: InputDecoration(
              hintText: 'Üye adı, e-posta, il, ilçe veya cami ara...',
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              suffixIcon: _uyeArama.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 17),
                      onPressed: () {
                        _uyeAramaCtrl.clear();
                        setState(() => _uyeArama = '');
                      },
                    )
                  : null,
              isDense: true,
              filled: true,
              fillColor: isDark ? cs.surfaceContainerLow : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
              ),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _kullanicilarStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final hamUyeler = snapshot.data ?? [];
              final Map<String, Map<String, dynamic>> tekilHarita = {};
              int oncelik(Map<String, dynamic> k) {
                final r = (k['rol'] ?? 'cemaat').toString();
                if (r == 'bas_yonetici') return 3;
                if (r == 'yonetici') return 2;
                return k['yazmaIzni'] == true ? 1 : 0;
              }

              for (final k in hamUyeler) {
                final ep = (k['eposta'] ?? '').toString().trim().toLowerCase();
                final anahtar = ep.isEmpty ? (k['uid'] ?? '').toString() : ep;
                final mevcut = tekilHarita[anahtar];
                if (mevcut == null || oncelik(k) > oncelik(mevcut)) {
                  tekilHarita[anahtar] = k;
                }
              }
              final tumUyeler = tekilHarita.values.toList();
              final yetkiliListe = basYonetici
                  ? tumUyeler
                  : tumUyeler.where((k) {
                      if ((k['rol'] ?? 'cemaat').toString() != 'cemaat') return false;
                      if (_yetkiliCami.isEmpty) return false;
                      final camiler = (k['katilinanCamiler'] is List)
                          ? (k['katilinanCamiler'] as List).map((e) => e.toString().toLowerCase()).toList()
                          : <String>[];
                      return camiler.contains(_yetkiliCami.toLowerCase());
                    }).toList();

              final mevcutIllerSet = <String>{};
              final mevcutIlcelerSet = <String>{};
              final mevcutCamilerSet = <String>{};
              for (final k in yetkiliListe) {
                for (final key in ['yetkiliIl', 'sehir', 'il']) {
                  final v = (k[key] ?? '').toString().trim();
                  if (v.isNotEmpty) mevcutIllerSet.add(v);
                }
                for (final key in ['yetkiliIlce', 'ilce']) {
                  final v = (k[key] ?? '').toString().trim();
                  if (v.isNotEmpty) mevcutIlcelerSet.add(v);
                }
                for (final key in ['yetkiliCami', 'cami']) {
                  final v = (k[key] ?? '').toString().trim();
                  if (v.isNotEmpty) mevcutCamilerSet.add(v);
                }
                if (k['katilinanCamiler'] is List) {
                  for (final c in (k['katilinanCamiler'] as List)) {
                    final sC = c.toString().trim();
                    if (sC.isNotEmpty) mevcutCamilerSet.add(sC);
                  }
                }
              }
              // Grup veya üye olmasa bile Türkiye'nin tüm 81 ili ve ilçeleri her zaman listelensin
              for (final s in turkiyeSehirleri) {
                if (s.il.isEmpty) {
                  mevcutIllerSet.add(s.ad);
                } else {
                  mevcutIllerSet.add(s.il);
                  mevcutIlcelerSet.add(s.ad);
                }
              }
              final mevcutIller = mevcutIllerSet.toList()..sort();
              final mevcutIlceler = mevcutIlcelerSet.toList()..sort();
              final siraliCamiler = mevcutCamilerSet.toList()..sort();

              final aktifSayi = yetkiliListe.where((k) => k['susturuldu'] != true && ((k['ihtarSayisi'] as num?)?.toInt() ?? 0) < 3).length;
              final ihtarliSayi = yetkiliListe.where((k) => ((k['ihtarSayisi'] as num?)?.toInt() ?? 0) > 0 && ((k['ihtarSayisi'] as num?)?.toInt() ?? 0) < 3).length;
              final susturulanSayi = yetkiliListe.where((k) => k['susturuldu'] == true && ((k['ihtarSayisi'] as num?)?.toInt() ?? 0) < 3).length;
              final banliSayi = yetkiliListe.where((k) => ((k['ihtarSayisi'] as num?)?.toInt() ?? 0) >= 3 || k['banli'] == true).length;
              final yoneticiSayi = yetkiliListe.where((k) => (k['rol'] ?? 'cemaat') != 'cemaat').length;

              final q = _trNorm(_uyeArama);
              final uyeler = yetkiliListe.where((k) {
                final iht = (k['ihtarSayisi'] as num?)?.toInt() ?? 0;
                final sust = k['susturuldu'] == true;
                final ban = iht >= 3 || k['banli'] == true;
                final r = (k['rol'] ?? 'cemaat').toString();
                if (_durumFiltre == 'Aktif' && (sust || ban)) return false;
                if (_durumFiltre == 'İhtarlı' && (iht <= 0 || ban)) return false;
                if (_durumFiltre == 'Susturulan' && (!sust || ban)) return false;
                if (_durumFiltre == 'Banlı' && !ban) return false;
                if (_durumFiltre == 'Yöneticiler' && r == 'cemaat') return false;

                final uIller = [
                  (k['yetkiliIl'] ?? '').toString(),
                  (k['sehir'] ?? '').toString(),
                  (k['il'] ?? '').toString(),
                ].map(_trNorm).where((e) => e.isNotEmpty).toList();
                final uIlceler = [
                  (k['yetkiliIlce'] ?? '').toString(),
                  (k['ilce'] ?? '').toString(),
                ].map(_trNorm).where((e) => e.isNotEmpty).toList();
                final uCamiler = <String>[
                  _trNorm((k['yetkiliCami'] ?? '').toString()),
                  _trNorm((k['cami'] ?? '').toString()),
                  if (k['katilinanCamiler'] is List)
                    ...(k['katilinanCamiler'] as List).map((e) => _trNorm(e.toString())),
                ].where((e) => e.isNotEmpty).toList();

                if (_filtreIl.isNotEmpty && !uIller.contains(_trNorm(_filtreIl))) return false;
                if (_filtreIlce.isNotEmpty && !uIlceler.contains(_trNorm(_filtreIlce))) return false;
                if (_filtreCami.isNotEmpty && !uCamiler.contains(_trNorm(_filtreCami))) return false;
                if (q.isNotEmpty) {
                  final birlesik = _trNorm([
                    k['kullaniciAdi'] ?? '',
                    k['eposta'] ?? '',
                    k['hakkinda'] ?? '',
                    ...uIller,
                    ...uIlceler,
                    ...uCamiler,
                  ].join(' '));
                  if (!birlesik.contains(q)) return false;
                }
                return true;
              }).toList();

              final aktifKonumSay = (_filtreIl.isNotEmpty ? 1 : 0) +
                  (_filtreIlce.isNotEmpty ? 1 : 0) +
                  (_filtreCami.isNotEmpty ? 1 : 0);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (basYonetici)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  Icons.tune_rounded,
                                  size: 14,
                                  color: aktifKonumSay > 0 ? const Color(0xFFE5C158) : cs.primary,
                                ),
                                label: Text(
                                  aktifKonumSay > 0 ? 'Bölge ($aktifKonumSay)' : 'İl / Cami',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                                onPressed: () => _bolgeCamiFiltreSheet(
                                  cs,
                                  isDark,
                                  mevcutIller,
                                  mevcutIlceler,
                                  siraliCamiler,
                                ),
                              ),
                            ),
                          ...[
                            ('Tümü', 'Tümü (${yetkiliListe.length})', cs.primary),
                            ('Aktif', 'Aktif ($aktifSayi)', const Color(0xFF15803D)),
                            ('İhtarlı', 'İhtarlı ($ihtarliSayi)', const Color(0xFFD97706)),
                            ('Susturulan', 'Susturulan ($susturulanSayi)', const Color(0xFFEA580C)),
                            ('Banlı', 'Banlı ($banliSayi)', const Color(0xFFDC2626)),
                            ('Yöneticiler', 'Yönetici ($yoneticiSayi)', const Color(0xFF0D5C4A)),
                          ].map((item) {
                            final secili = _durumFiltre == item.$1;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                labelPadding: const EdgeInsets.symmetric(horizontal: 5),
                                selected: secili,
                                selectedColor: item.$3.withValues(alpha: 0.22),
                                label: Text(
                                  item.$2,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
                                    color: secili ? item.$3 : cs.onSurfaceVariant,
                                  ),
                                ),
                                onSelected: (_) => setState(() => _durumFiltre = item.$1),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: uyeler.isEmpty
                        ? _bosDurum(
                            Icons.filter_list_off_rounded,
                            'Bu filtreye uyan üye bulunamadı',
                            'Aramayı veya İl/Cami filtresini temizleyerek tüm üyeleri görebilirsiniz.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
                            itemCount: uyeler.length,
                            itemBuilder: (context, idx) {
                              final u = uyeler[idx];
                              final uid = (u['uid'] ?? '').toString();
                              final ad = (u['kullaniciAdi'] ?? 'Üye').toString();
                              final eposta = (u['eposta'] ?? '').toString();
                              final rol = (u['rol'] ?? 'cemaat').toString();
                              final susturuldu = u['susturuldu'] == true;
                              final ihtar = (u['ihtarSayisi'] as num?)?.toInt() ?? 0;
                              final camiSay = u['katilinanCamiler'] is List
                                  ? (u['katilinanCamiler'] as List).length
                                  : 0;
                              final kendim = uid == benimUid;
                              final rolEtiketi = rol == 'bas_yonetici'
                                  ? 'ÜST YÖNETİCİ'
                                  : (rol == 'yonetici' ? 'ALT YÖNETİCİ' : 'ÜYE');
                              final rolRenk = rol == 'bas_yonetici'
                                  ? const Color(0xFFE5C158)
                                  : (rol == 'yonetici'
                                      ? const Color(0xFF34D399)
                                      : cs.onSurfaceVariant);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF13231F) : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: susturuldu
                                        ? Colors.redAccent.withValues(alpha: 0.5)
                                        : cs.outlineVariant.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  leading: CircleAvatar(
                                    radius: 17,
                                    backgroundColor: rolRenk.withValues(alpha: 0.16),
                                    child: Icon(
                                      rol == 'bas_yonetici'
                                          ? Icons.workspace_premium_rounded
                                          : (rol == 'yonetici'
                                              ? Icons.shield_rounded
                                              : Icons.person_rounded),
                                      color: rolRenk,
                                      size: 18,
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '$ad${kendim ? " (Siz)" : ""}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: rolRenk.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          rolEtiketi,
                                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: rolRenk),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '$eposta • ${susturuldu ? "Susturuldu" : "Aktif"} • İhtar $ihtar/3 • Cami $camiSay',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                  ),
                                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                                  onTap: () => _uyeYonetSheet(u, cs, isDark, basYonetici, kendim),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _uyeYonetSheet(
    Map<String, dynamic> u,
    ColorScheme cs,
    bool isDark,
    bool basYonetici,
    bool kendim,
  ) async {
    final uid = (u['uid'] ?? '').toString();
    final ad = (u['kullaniciAdi'] ?? 'Üye').toString();
    final eposta = (u['eposta'] ?? '').toString();
    final rol = (u['rol'] ?? 'cemaat').toString();
    final yazma = u['yazmaIzni'] == true;
    final susturuldu = u['susturuldu'] == true;
    final ihtar = (u['ihtarSayisi'] as num?)?.toInt() ?? 0;
    final hedefBas = rol == 'bas_yonetici';

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: isDark ? const Color(0xFF0E1D19) : Colors.white,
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
              Text(ad, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(
                '$eposta • İhtar: $ihtar/3 • ${susturuldu ? "Susturuldu" : "Aktif"}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              if (kendim || hedefBas)
                Text(
                  'Kurucu / Üst Yönetici hesabı korumalıdır.',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                )
              else ...[
                ListTile(
                  dense: true,
                  leading: Icon(yazma ? Icons.check_circle_rounded : Icons.person_add_alt_1_rounded, color: const Color(0xFF22C55E)),
                  title: Text(yazma ? 'Üye Kabul Edildi (Yazma İzni Açık)' : 'Üyeyi Kabul Et (Yazma İzni Ver)'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await FirebaseCanliServisi.kullaniciYetkiGuncelle(uid: uid, yazmaIzni: !yazma);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
                  title: Text('Resmi İhtar Gönder ($ihtar/3)'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await FirebaseCanliServisi.ihtarGonder(
                      uid: uid,
                      sebep: 'Topluluk kurallarına aykırı paylaşım nedeniyle resmi ihtar.',
                      mevcutIhtar: ihtar,
                    );
                  },
                ),
                ListTile(
                  dense: true,
                  leading: Icon(susturuldu ? Icons.volume_up_rounded : Icons.block_rounded, color: Colors.redAccent),
                  title: Text(susturuldu ? 'Susturmayı / Banı Kaldır' : 'Üyeyi Sustur / Banla'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final onay = await _onayDialogu(
                      baslik: susturuldu ? 'Susturmayı Kaldır' : 'Üyeyi Sustur / Banla',
                      mesaj: '$ad kullanıcısı için bu işlem uygulansın mı?',
                      onayMetni: susturuldu ? 'Kaldır' : 'Sustur',
                      tehlikeli: !susturuldu,
                    );
                    if (onay == true) {
                      await FirebaseCanliServisi.kullaniciYetkiGuncelle(uid: uid, susturuldu: !susturuldu);
                    }
                  },
                ),
                if (basYonetici) ...[
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.shield_rounded, color: Color(0xFFE5C158)),
                    title: Text(rol == 'yonetici' ? 'Alt Yönetici Yetkisini Al' : 'Alt Yönetici Yap'),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final onay = await _onayDialogu(
                        baslik: rol == 'yonetici' ? 'Yetkiyi Al' : 'Alt Yönetici Yap',
                        mesaj: '$ad kullanıcısının rolü güncellensin mi?',
                        onayMetni: 'Onayla',
                        tehlikeli: rol == 'yonetici',
                      );
                      if (onay == true) {
                        await FirebaseCanliServisi.kullaniciYetkiGuncelle(
                          uid: uid,
                          rol: rol == 'yonetici' ? 'cemaat' : 'yonetici',
                        );
                      }
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_city_rounded, color: Color(0xFF34D399)),
                    title: const Text('Bölge & Yetki Ayarla'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _altYoneticiBolgeYetkiDialog(
                        uid: uid,
                        ad: ad,
                        mevcutIl: (u['yetkiliIl'] ?? '').toString(),
                        mevcutIlce: (u['yetkiliIlce'] ?? '').toString(),
                        mevcutCami: (u['yetkiliCami'] ?? '').toString(),
                        mevcutYetkiler: u['altYetkiler'] is Map
                            ? Map<String, dynamic>.from(u['altYetkiler'] as Map)
                            : const {},
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _onayDialogu({
    required String baslik,
    required String mesaj,
    required String onayMetni,
    bool tehlikeli = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              tehlikeli ? Icons.warning_amber_rounded : Icons.verified_user_rounded,
              color: tehlikeli ? const Color(0xFFDC2626) : const Color(0xFF0D5C4A),
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(baslik, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ],
        ),
        content: Text(mesaj, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tehlikeli ? const Color(0xFFDC2626) : const Color(0xFF0D5C4A),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(onayMetni),
          ),
        ],
      ),
    );
  }

  Widget _izlemeMerkeziSekmesi(ColorScheme cs, bool isDark) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _kullanicilarStream,
      builder: (context, uyeSnap) {
        final uyeler = uyeSnap.data ?? [];
        final toplamUye = uyeler.length;
        final yoneticiSay = uyeler.where((u) => (u['rol'] ?? 'cemaat') != 'cemaat').length;
        final banliSay = uyeler.where((u) => ((u['ihtarSayisi'] as num?)?.toInt() ?? 0) >= 3 || u['banli'] == true).length;
        final susturulanSay = uyeler.where((u) => u['susturuldu'] == true && ((u['ihtarSayisi'] as num?)?.toInt() ?? 0) < 3).length;
        final ihtarliSay = uyeler.where((u) => ((u['ihtarSayisi'] as num?)?.toInt() ?? 0) > 0 && ((u['ihtarSayisi'] as num?)?.toInt() ?? 0) < 3).length;
        final aktifSay = (toplamUye - banliSay - susturulanSay).clamp(0, toplamUye);

        final Map<String, int> camiSayac = {};
        final Map<String, int> ilSayac = {};
        for (final u in uyeler) {
          final il = (u['yetkiliIl'] ?? '').toString().trim();
          if (il.isNotEmpty) ilSayac[il] = (ilSayac[il] ?? 0) + 1;
          if (u['katilinanCamiler'] is List) {
            for (final c in (u['katilinanCamiler'] as List)) {
              final s = c.toString().trim();
              if (s.isNotEmpty) camiSayac[s] = (camiSayac[s] ?? 0) + 1;
            }
          }
        }
        final topCamiler = camiSayac.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final topIller = ilSayac.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final maxCami = topCamiler.isNotEmpty ? topCamiler.first.value : 1;

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _geriBildirimStream,
          builder: (context, fbSnap) {
            final bildirimSay = (fbSnap.data ?? []).length;
            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: _sikayetStream,
              builder: (context, sikSnap) {
                final sikayetSay = (sikSnap.data ?? []).length;
                final toplamBelge = toplamUye + bildirimSay + sikayetSay;
                final sparkOran = (toplamBelge / 50000).clamp(0.01, 1.0);
                final kartRenk = isDark ? const Color(0xFF132520) : Colors.white;
                final kenar = const Color(0xFFE5C158).withValues(alpha: 0.35);

                Widget barSatir(String ad, int deger, int maks, Color renk) {
                  final oran = maks > 0 ? (deger / maks).clamp(0.04, 1.0) : 0.04;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                ad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              '$deger',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: renk),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: oran,
                            minHeight: 7,
                            backgroundColor: renk.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation<Color>(renk),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                  children: [
                    Row(
                      children: [
                        _ozetKutucuk('Toplam Üye', '$toplamUye', const Color(0xFF0D5C4A)),
                        const SizedBox(width: 8),
                        _ozetKutucuk('Aktif', '$aktifSay', const Color(0xFF15803D)),
                        const SizedBox(width: 8),
                        _ozetKutucuk('Yönetici', '$yoneticiSay', const Color(0xFFB45309)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _ozetKutucuk('İhtarlı', '$ihtarliSay', const Color(0xFFD97706)),
                        const SizedBox(width: 8),
                        _ozetKutucuk('Susturulan', '$susturulanSay', const Color(0xFFEA580C)),
                        const SizedBox(width: 8),
                        _ozetKutucuk('Banlı', '$banliSay', const Color(0xFFDC2626)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kartRenk,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kenar),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.mosque_rounded, size: 18, color: Color(0xFFE5C158)),
                              SizedBox(width: 8),
                              Text('En Aktif Camiler & Üye Dağılımı', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (topCamiler.isEmpty)
                            Text('Henüz camiye katılan üye kaydı yok.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))
                          else
                            ...topCamiler.take(6).map((e) => barSatir(e.key, e.value, maxCami, const Color(0xFF0D7A5F))),
                          if (topIller.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: topIller.take(6).map((e) => Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              )).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kartRenk,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kenar),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.storage_rounded, size: 18, color: Color(0xFFE5C158)),
                              SizedBox(width: 8),
                              Text('Veritabanı & Spark Kota İzleme', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          barSatir('Üye Kayıtları (kullanicilar)', toplamUye, (toplamBelge == 0 ? 1 : toplamBelge), const Color(0xFF0D7A5F)),
                          barSatir('Geri Bildirimler', bildirimSay, (toplamBelge == 0 ? 1 : toplamBelge), const Color(0xFFD97706)),
                          barSatir('Şikayet Kayıtları', sikayetSay, (toplamBelge == 0 ? 1 : toplamBelge), const Color(0xFFDC2626)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Ücretsiz Spark Günlük Kapasite Kullanımı', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              Text('%${(sparkOran * 100).toStringAsFixed(1)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Color(0xFF15803D))),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: sparkOran,
                              minHeight: 8,
                              backgroundColor: const Color(0xFF15803D).withValues(alpha: 0.14),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF15803D)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Builder(
                            builder: (_) {
                              final tahminiKb = (toplamBelge * 2.2);
                              final depoOran = (tahminiKb / (1024 * 1024)).clamp(0.002, 1.0);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Tahmini Depolama Doluluk (1 GB Spark)',
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        '${tahminiKb.toStringAsFixed(1)} KB / 1 GB',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFE5C158),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: depoOran,
                                      minHeight: 7,
                                      backgroundColor: const Color(0xFFE5C158).withValues(alpha: 0.16),
                                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE5C158)),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Toplam canlı belge: $toplamBelge • Üye, şikayet ve bildirim verileri anlık izlenir.',
                                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kartRenk,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kenar),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.verified_user_rounded, size: 18, color: Color(0xFFE5C158)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sistem Güvenlik Kalkanı (6 Katman Aktif)',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...[
                            ('AndroidManifest Sızıntı Koruması', 'allowBackup=false • Yalnızca şifreli HTTPS trafiği'),
                            ('Kurucu & Yetki Kilidi', 'Üst Yönetici rolü dışarıdan atanamaz, yalnızca kurucuya kilitli'),
                            ('Anti-Sızıntı / Link & IBAN Filtresi', 'Telegram, WhatsApp, Discord, IBAN, Papara ve kripto engeli'),
                            ('3 İhtar Otomatik Ban & Spam Kalkanı', 'Kural ihlalinde otomatik kısıtlama ve hız sınırı'),
                            ('64-Bit Yedek Bütünlük Koruması', 'Bozuk veya değiştirilmiş yedekler mevcut veriyi ezemez'),
                            ('Firestore UID İzolasyonu', 'Her üye yalnızca kendi kaydına erişir; yönetici sohbeti korumalı'),
                          ].map((k) => Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF22C55E)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(k.$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                          Text(k.$2, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E).withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'AKTİF',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF22C55E),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _ihtarDialogAc({
    required String uid,
    required String ad,
    required int mevcutIhtar,
  }) async {
    final sebepCtrl = TextEditingController(
      text: 'Forum kurallarına aykırı paylaşım tespit edildi. Tekrarı halinde erişiminiz geçici veya kalıcı olarak engellenecektir.',
    );
    const hazirSebepler = [
      'Üslup ve saygı kurallarına uyulması gerekmektedir.',
      'Duyurular kanalı yalnızca resmi cami duyuruları içindir.',
      'Konu dışı, reklam veya link paylaşımı yasaktır.',
      'Tarikat / izinsiz örgütlenme veya bağış toplama kesinlikle yasaktır.',
    ];
    await showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
            const SizedBox(width: 8),
            Expanded(child: Text('İhtar Gönder • $ad (${mevcutIhtar + 1}/3)')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Üye foruma girdiğinde bu resmi ihtar ekranına düşer. 3. ihtarda otomatik 24 saat susturma uygulanır.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: hazirSebepler
                    .map((s) => ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(s, style: const TextStyle(fontSize: 11)),
                          onPressed: () => sebepCtrl.text =
                              '$s Tekrarı halinde forum erişiminiz engellenecektir.',
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sebepCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'İhtar Mesajı',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
            onPressed: () async {
              final ok = await FirebaseCanliServisi.ihtarGonder(
                uid: uid,
                sebep: sebepCtrl.text.trim(),
                mevcutIhtar: mevcutIhtar,
              );
              if (dCtx.mounted) Navigator.pop(dCtx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? (mevcutIhtar + 1 >= 3
                              ? '$ad için 3. ihtar gönderildi ve 24 saat otomatik susturuldu.'
                              : '$ad kullanıcısına resmi ihtar (${mevcutIhtar + 1}/3) gönderildi.')
                          : 'İhtar gönderilemedi.',
                    ),
                  ),
                );
              }
            },
            child: const Text('İhtar Gönder'),
          ),
        ],
      ),
    );
    sebepCtrl.dispose();
  }

  Future<void> _forumDurumDialog() async {
    bool aktif = true;
    final msgCtrl = TextEditingController();
    try {
      final mevcut = await FirebaseCanliServisi.forumDurumGetir();
      aktif = mevcut['forumAktif'] != false;
      msgCtrl.text = (mevcut['bakimMesaji'] ?? '').toString();
    } catch (_) {
      aktif = true;
    }
    if (!mounted) {
      msgCtrl.dispose();
      return;
    }
    await showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.power_settings_new_rounded, color: Color(0xFFE5C158)),
              SizedBox(width: 8),
              Expanded(child: Text('Cami Forumu Yayını')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(aktif ? 'Forum Yayında (Açık)' : 'Forum Bakım Modunda (Kapalı)'),
                subtitle: const Text('Kapattığınızda yalnızca Üst Yöneticiler görebilir.'),
                value: aktif,
                onChanged: (v) => setD(() => aktif = v),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: msgCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Bakım / İyileştirme Mesajı (İsteğe Bağlı)',
                  hintText: 'İyileştirme çalışması nedeniyle kısa süreliğine kapalıyız...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Vazgeç')),
            FilledButton(
              onPressed: () async {
                final ok = await FirebaseCanliServisi.forumDurumGuncelle(
                  forumAktif: aktif,
                  bakimMesaji: msgCtrl.text.trim(),
                );
                if (dCtx.mounted) Navigator.pop(dCtx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: ok ? const Color(0xFF0E6B4F) : const Color(0xFFB91C1C),
                      duration: Duration(seconds: ok ? 3 : 6),
                      content: Text(
                        ok
                            ? (aktif
                                ? 'Cami Forumu tekrar yayına açıldı.'
                                : 'Cami Forumu bakım / güncelleme moduna alındı. Üyeler "Yakında Açılacak" ekranını görecek.')
                            : (FirebaseCanliServisi.sonForumDurumHatasi ??
                                'Forum durumu kaydedilemedi.'),
                      ),
                    ),
                  );
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    msgCtrl.dispose();
  }

  Future<void> _altYoneticiBolgeYetkiDialog({
    required String uid,
    required String ad,
    required String mevcutIl,
    required String mevcutIlce,
    required String mevcutCami,
    required Map<String, dynamic> mevcutYetkiler,
  }) async {
    final ilCtrl = TextEditingController(text: mevcutIl);
    final ilceCtrl = TextEditingController(text: mevcutIlce);
    String seciliCami = mevcutCami.trim();
    bool yUyeler = mevcutYetkiler['uyeler'] != false;
    bool yForum = mevcutYetkiler['forum'] != false;
    bool ySikayet = mevcutYetkiler['sikayetler'] != false;
    bool yFoto = mevcutYetkiler['duyuruFoto'] != false;
    bool camiAraniyor = false;
    String? camiAramaNotu;
    final prefs = await SharedPreferences.getInstance();
    List<String> dogrulanmisCamiler = List<String>.from(
      prefs.getStringList('gps_camiler_v1') ?? const [],
    );
    if (seciliCami.isNotEmpty && !dogrulanmisCamiler.contains(seciliCami)) {
      dogrulanmisCamiler.insert(0, seciliCami);
    }

    Future<void> haritadanCamileriGetir(void Function(void Function()) setD) async {
      final il = ilCtrl.text.trim();
      final ilce = ilceCtrl.text.trim();
      if (il.isEmpty && ilce.isEmpty) {
        setD(() => camiAramaNotu = 'Önce İl veya İlçe yazıp haritadan doğrulayın.');
        return;
      }
      setD(() {
        camiAraniyor = true;
        camiAramaNotu = null;
      });
      try {
        final sorgu = Uri.encodeComponent('cami $ilce $il Türkiye'.trim());
        final res = await http
            .get(
              Uri.parse(
                'https://nominatim.openstreetmap.org/search?format=json&q=$sorgu&limit=25',
              ),
              headers: const {
                'User-Agent': 'HuzurVakti/10.17 (aspardeveloper@gmail.com)',
              },
            )
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final liste = jsonDecode(utf8.decode(res.bodyBytes)) as List? ?? [];
          final bulunan = <String>[];
          for (final item in liste) {
            final adParcasi = (item['display_name'] ?? '').toString().split(',').first.trim();
            if (adParcasi.isNotEmpty && !bulunan.contains(adParcasi)) {
              bulunan.add(adParcasi);
            }
          }
          setD(() {
            if (bulunan.isNotEmpty) {
              dogrulanmisCamiler = bulunan;
              if (seciliCami.isNotEmpty && !dogrulanmisCamiler.contains(seciliCami)) {
                dogrulanmisCamiler.insert(0, seciliCami);
              }
              camiAramaNotu = 'Haritada doğrulanmış ${bulunan.length} cami listelendi.';
            } else {
              camiAramaNotu = 'Bu bölgede haritada kayıtlı cami dönmedi. İl/ilçe adını kontrol edin.';
            }
          });
        }
      } catch (_) {
        setD(() => camiAramaNotu = 'Harita bağlantısı zaman aşımına uğradı. Tekrar deneyin.');
      } finally {
        setD(() => camiAraniyor = false);
      }
    }

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Alt Yönetici • $ad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: ilCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Yetkili İl (örn. Balıkesir)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ilceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Yetkili İlçe (örn. Bandırma)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: camiAraniyor ? null : () => haritadanCamileriGetir(setD),
                  icon: camiAraniyor
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.map_rounded, size: 17),
                  label: const Text('Haritadan Doğrulanmış Camileri Getir'),
                ),
                if (camiAramaNotu != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    camiAramaNotu!,
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFFE5C158)),
                  ),
                ],
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: seciliCami.isEmpty ? '' : (dogrulanmisCamiler.contains(seciliCami) ? seciliCami : ''),
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Doğrulanmış Yetkili Cami Seçin',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('İlçe Geneli (Tüm Doğrulanmış Camiler)'),
                    ),
                    ...dogrulanmisCamiler.map(
                      (c) => DropdownMenuItem<String>(
                        value: c,
                        child: Text(c, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setD(() => seciliCami = v ?? ''),
                ),
                const Divider(height: 20),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Üyeler Sayfasını Görebilsin'),
                  value: yUyeler,
                  onChanged: (v) => setD(() => yUyeler = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Forum Moderasyonu (Sil / Sabitle)'),
                  value: yForum,
                  onChanged: (v) => setD(() => yForum = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Şikayet Kutusunu Görebilsin'),
                  value: ySikayet,
                  onChanged: (v) => setD(() => ySikayet = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cami Duyurusu & Fotoğraf Paylaşımı'),
                  value: yFoto,
                  onChanged: (v) => setD(() => yFoto = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Vazgeç')),
            FilledButton(
              onPressed: () async {
                await FirebaseCanliServisi.altYoneticiYetkiKaydet(
                  hedefUid: uid,
                  yetkiliIl: ilCtrl.text.trim(),
                  yetkiliIlce: ilceCtrl.text.trim(),
                  yetkiliCami: seciliCami,
                  altYetkiler: {
                    'uyeler': yUyeler,
                    'forum': yForum,
                    'sikayetler': ySikayet,
                    'duyuruFoto': yFoto,
                  },
                );
                if (dCtx.mounted) Navigator.pop(dCtx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$ad için bölge ve ekran yetkileri kaydedildi.')),
                  );
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    ilCtrl.dispose();
    ilceCtrl.dispose();
  }


  Future<void> _bolgeCamiFiltreSheet(
    ColorScheme cs,
    bool isDark,
    List<String> iller,
    List<String> ilceler,
    List<String> camiler,
  ) async {
    String geciciIl = _filtreIl;
    String geciciIlce = _filtreIlce;
    String geciciCami = _filtreCami;
    String bolgeArama = '';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: isDark ? const Color(0xFF0E1D19) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mosque_rounded, color: Color(0xFFE5C158), size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'İl, İlçe & Sistemdeki Camiler',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setM(() {
                          geciciIl = '';
                          geciciIlce = '';
                          geciciCami = '';
                        });
                      },
                      child: const Text('Sıfırla'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    hintText: 'İl veya ilçe ara (81 il hazır)...',
                    isDense: true,
                  ),
                  onChanged: (v) => setM(() => bolgeArama = v.trim()),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (_) {
                    final qN = _trNorm(bolgeArama);
                    final filtreliIller = qN.isEmpty
                        ? iller
                        : iller.where((i) => _trNorm(i).contains(qN)).toList();
                    final seciliIlIlceleri = geciciIl.isNotEmpty
                        ? turkiyeSehirleri
                            .where((s) => _trNorm(s.il) == _trNorm(geciciIl))
                            .map((s) => s.ad)
                            .toSet()
                        : <String>{};
                    final gosterilenIlceler = (geciciIl.isNotEmpty
                            ? <String>{...seciliIlIlceleri, ...ilceler.where((x) => seciliIlIlceleri.isEmpty || seciliIlIlceleri.contains(x))}
                            : ilceler.toSet())
                        .where((i) => qN.isEmpty || _trNorm(i).contains(qN))
                        .toList()
                      ..sort();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('İller (${filtreliIller.length})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 160),
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: filtreliIller.map((il) {
                                final sec = geciciIl == il;
                                return ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(il, style: const TextStyle(fontSize: 12)),
                                  selected: sec,
                                  onSelected: (v) => setM(() {
                                    geciciIl = v ? il : '';
                                    geciciIlce = '';
                                  }),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          geciciIl.isNotEmpty
                              ? '$geciciIl İlçeleri (${gosterilenIlceler.length})'
                              : 'İlçeler (${gosterilenIlceler.length})',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 160),
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: gosterilenIlceler.map((ilce) {
                                final sec = geciciIlce == ilce;
                                return ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(ilce, style: const TextStyle(fontSize: 12)),
                                  selected: sec,
                                  onSelected: (v) => setM(() => geciciIlce = v ? ilce : ''),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text('Sistemde Bulunan Camiler (${camiler.length})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
                const SizedBox(height: 6),
                camiler.isEmpty
                    ? Text('Henüz kayıtlı cami bulunamadı.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))
                    : Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: camiler.map((cm) {
                          final sec = geciciCami == cm;
                          return ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(cm, style: const TextStyle(fontSize: 12)),
                            selected: sec,
                            onSelected: (v) => setM(() => geciciCami = v ? cm : ''),
                          );
                        }).toList(),
                      ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _filtreIl = geciciIl;
                      _filtreIlce = geciciIlce;
                      _filtreCami = geciciCami;
                    });
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Filtreyi Uygula'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _yoneticiSohbetSheet(ColorScheme cs, bool isDark) async {
    final msgCtrl = TextEditingController();
    final benimUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final benimAd = FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty == true
        ? FirebaseAuth.instance.currentUser!.displayName!
        : (_benimRol == 'bas_yonetici' ? 'Üst Yönetici' : 'Alt Yönetici');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: isDark ? const Color(0xFF0C1A16) : const Color(0xFFF7FBF9),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 14,
          right: 14,
          top: 4,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 14,
        ),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.72,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shield_rounded, color: Color(0xFFE5C158), size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Üst & Alt Yönetici Özel Sohbeti',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Yalnızca yetkili yöneticiler görebilir ve yazabilir',
                          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: FirebaseCanliServisi.yoneticiSohbetAkisi(),
                  builder: (context, snap) {
                    final liste = snap.data ?? const [];
                    if (liste.isEmpty) {
                      return Center(
                        child: Text(
                          'Henüz yönetici mesajı yok.\nEkip içi koordinasyon için ilk mesajı yazabilirsiniz.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                        ),
                      );
                    }
                    return ListView.builder(
                      reverse: true,
                      itemCount: liste.length,
                      itemBuilder: (context, i) {
                        final m = liste[i];
                        final benim = (m['uid'] ?? '').toString() == benimUid;
                        final bas = (m['rol'] ?? '') == 'bas_yonetici';
                        final ad = (m['gonderenAd'] ?? 'Yönetici').toString();
                        final metin = (m['metin'] ?? '').toString();
                        final docId = (m['id'] ?? '').toString();
                        return Align(
                          alignment: benim ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.78),
                            decoration: BoxDecoration(
                              color: benim
                                  ? const Color(0xFF0E4A3A)
                                  : (isDark ? const Color(0xFF152923) : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: (bas ? const Color(0xFFE5C158) : cs.outlineVariant)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$ad • ${bas ? "Üst Yönetici" : "Alt Yönetici"}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: bas ? const Color(0xFFE5C158) : const Color(0xFF34D399),
                                      ),
                                    ),
                                    if (_benimRol == 'bas_yonetici' && docId.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () => FirebaseCanliServisi.yoneticiSohbetMesajSil(docId),
                                        child: const Icon(Icons.delete_outline_rounded, size: 14, color: Colors.redAccent),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  metin,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: benim ? Colors.white : cs.onSurface,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: msgCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: 'Yönetici ekibine mesaj yaz...',
                        isDense: true,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF142822) : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final t = msgCtrl.text.trim();
                      if (t.isEmpty) return;
                      msgCtrl.clear();
                      await FirebaseCanliServisi.yoneticiSohbetGonder(
                        metin: t,
                        gonderenAd: benimAd,
                        rol: _benimRol,
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0B5D4B),
                      padding: const EdgeInsets.all(13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Icon(Icons.send_rounded, color: Color(0xFFE5C158), size: 19),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    msgCtrl.dispose();
  }
}
