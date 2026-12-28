import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_canli_servisi.dart';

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
  bool _girisYapiliyor = false;
  String? _girisHatasi;
  final TextEditingController _epostaCtrl = TextEditingController();
  final TextEditingController _sifreCtrl = TextEditingController();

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
      length: basYonetici ? 4 : altSekmeList.length,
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
                tabs: basYonetici
                    ? const [
                        Tab(icon: Icon(Icons.notifications_active_rounded, size: 18), text: 'Bildirim'),
                        Tab(icon: Icon(Icons.forum_rounded, size: 18), text: 'Forum'),
                        Tab(icon: Icon(Icons.flag_rounded, size: 18), text: 'Şikayet'),
                        Tab(icon: Icon(Icons.admin_panel_settings_rounded, size: 18), text: 'Üyeler'),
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
                          margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _benimRol == 'bas_yonetici'
                                  ? [const Color(0xFF0E3D30), const Color(0xFF195846)]
                                  : [const Color(0xFF122C26), const Color(0xFF183A31)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: (_benimRol == 'bas_yonetici'
                                      ? const Color(0xFFE5C158)
                                      : const Color(0xFF34D399))
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: (_benimRol == 'bas_yonetici'
                                          ? const Color(0xFFE5C158)
                                          : const Color(0xFF34D399))
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _benimRol == 'bas_yonetici'
                                      ? Icons.workspace_premium_rounded
                                      : Icons.shield_rounded,
                                  color: _benimRol == 'bas_yonetici'
                                      ? const Color(0xFFE5C158)
                                      : const Color(0xFF34D399),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _benimRol == 'bas_yonetici'
                                          ? 'Üst Yönetici • Tam Sistem Yetkisi'
                                          : 'Alt Yönetici • Yalnızca Forum Yetkisi',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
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
      stream: FirebaseCanliServisi.tumGeriBildirimlerAkisi(),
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
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: FirebaseCanliServisi.tumForumMesajlariAkisi(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Forum mesajları okunurken hata oluştu.\nİlk kullanımda Firestore Console dizin (index) bağlantısını onaylamak gerekebilir:\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          );
        }
        final liste = snapshot.data ?? [];
        if (liste.isEmpty) {
          return _bosDurum(
            Icons.forum_outlined,
            'Henüz canlı forum mesajı yok',
            'Kullanıcılar Cami Forumu\'na yazdığında tüm odalardan anlık burada listelenir.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          itemCount: liste.length,
          itemBuilder: (context, i) {
            final m = liste[i];
            final yol = (m['yol'] ?? '').toString();
            final durum = (m['durum'] ?? 'yayinda').toString();
            final engelli = durum == 'engellendi';
            final camiAdi = (m['camiAdi'] ?? 'Cami').toString();
            final kategori = (m['kategori'] ?? 'Sohbet').toString();
            final yazar = (m['yazarAd'] ?? 'Üye').toString();
            final metin = (m['metin'] ?? '').toString();
            final tarih = _tarihFormatla(null, m['istemciMs']);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF152420) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: engelli
                      ? cs.error.withValues(alpha: 0.45)
                      : cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.mosque_rounded, size: 15),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '$camiAdi • $kategori',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        tarih,
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    yazar,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    metin,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.38,
                      decoration: engelli ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (_) {
                      final mRol = (m['rol'] ?? '').toString().toLowerCase();
                      final mEposta = (m['yazarEposta'] ?? m['eposta'] ?? '').toString().trim().toLowerCase();
                      final ustYoneticiMesaji = mRol.contains('üst yönetici') ||
                          mRol.contains('ust yonetici') ||
                          mRol.contains('baş yönetici') ||
                          mRol.contains('bas_yonetici') ||
                          FirebaseCanliServisi.kurucuMu(mEposta);
                      final benUstYoneticiyim = _benimRol == 'bas_yonetici';
                      final mudahaleYetkisiVar = benUstYoneticiyim || !ustYoneticiMesaji;

                      if (!mudahaleYetkisiVar) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD4A024).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFD4A024).withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_rounded, size: 13.5, color: Color(0xFFE5C158)),
                              SizedBox(width: 5),
                              Text(
                                'Üst Yönetici Paylaşımı • Korunuyor',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE5C158),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (yol.isNotEmpty)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              onPressed: () => FirebaseCanliServisi.mesajDurumGuncelle(
                                yol,
                                engelli ? 'yayinda' : 'engellendi',
                              ),
                              icon: Icon(
                                engelli
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 15,
                              ),
                              label: Text(engelli ? 'Yayına Al' : 'Gizle'),
                            ),
                          const SizedBox(width: 4),
                          if (yol.isNotEmpty)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: cs.error,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              onPressed: () => FirebaseCanliServisi.mesajSil(yol),
                              icon: const Icon(Icons.delete_outline_rounded, size: 15),
                              label: const Text('Sil'),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sikayetlerSekmesi(ColorScheme cs, bool isDark) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: FirebaseCanliServisi.tumSikayetlerAkisi(),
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
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [renk, renk.withValues(alpha: 0.82)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              deger,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              baslik,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bosDurum(IconData ikon, String baslik, String alt) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Icon(ikon, size: 52, color: Colors.grey.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          Text(
            baslik,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            alt,
            style: const TextStyle(fontSize: 13, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _uyelerVeYetkilerSekmesi(ColorScheme cs, bool isDark) {
    final basYonetici = _benimRol == 'bas_yonetici';
    final benimUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: FirebaseCanliServisi.tumKullanicilarAkisi(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final hamUyeler = snap.data ?? [];
        // Aynı e-posta ile eski/silinmiş oturumdan kalan mükerrer kayıtları tekilleştir
        final Map<String, Map<String, dynamic>> tekilHarita = {};
        int _oncelik(Map<String, dynamic> k) {
          final r = (k['rol'] ?? 'cemaat').toString();
          int p = r == 'bas_yonetici' ? 300 : (r == 'yonetici' ? 200 : 100);
          if (k['yazmaIzni'] == true) p += 20;
          if ((k['uid'] ?? '').toString() == benimUid) p += 50;
          return p;
        }
        for (final k in hamUyeler) {
          final ep = (k['eposta'] ?? '').toString().trim().toLowerCase();
          final anahtar = ep.isEmpty ? (k['uid'] ?? '').toString() : ep;
          final mevcut = tekilHarita[anahtar];
          if (mevcut == null || _oncelik(k) > _oncelik(mevcut)) {
            tekilHarita[anahtar] = k;
          }
        }
        final tumUyeler = tekilHarita.values.toList();
        final uyeler = basYonetici
            ? tumUyeler
            : tumUyeler.where((k) {
                if ((k['rol'] ?? 'cemaat').toString() != 'cemaat') return false;
                if (_yetkiliCami.isEmpty) return false;
                final camiler = (k['katilinanCamiler'] is List)
                    ? (k['katilinanCamiler'] as List).map((e) => e.toString().toLowerCase()).toList()
                    : <String>[];
                return camiler.contains(_yetkiliCami.toLowerCase());
              }).toList();
        if (uyeler.isEmpty) {
          return _bosDurum(
            Icons.people_outline_rounded,
            'Henüz kayıtlı forum üyesi yok',
            'Kullanıcılar Cami Forumu üzerinden üye oldukça burada listelenir; yazma izni, susturma ve yönetici yetkisini buradan verebilirsiniz.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: uyeler.length + 1,
          itemBuilder: (context, idx) {
            if (idx == 0) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  basYonetici
                      ? 'Üst Yönetici olarak giriş yaptınız. Tüm üyeleri görebilir, yazma izni verebilir, susturabilir, Alt Yönetici atayabilir veya Üst Yöneticiliği devredebilirsiniz.'
                      : (_yetkiliCami.isEmpty ? 'Alt Yönetici olarak giriş yaptınız. Üst Yönetici size bir cami atadığında yalnızca o caminin üyelerini ve mesajlarını yönetebilirsiniz.' : 'Yetkili Cami: $_yetkiliCami • Yalnızca bu camiye başvuran üyeleri onaylayabilir ve mesajlarını yönetebilirsiniz.'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              );
            }
            final u = uyeler[idx - 1];
            final uid = (u['uid'] ?? '').toString();
            final ad = (u['kullaniciAdi'] ?? 'Üye').toString();
            final eposta = (u['eposta'] ?? '').toString();
            final cinsiyet = (u['cinsiyet'] ?? 'erkek').toString();
            final rol = (u['rol'] ?? 'cemaat').toString();
            final yazma = u['yazmaIzni'] == true;
            final susturuldu = u['susturuldu'] == true;
            final kendim = uid == benimUid;
            final hedefBas = rol == 'bas_yonetici';

            final rolEtiketi = rol == 'bas_yonetici'
                ? 'ÜST YÖNETİCİ'
                : (rol == 'yonetici' ? 'ALT YÖNETİCİ' : 'ÜYE');
            final rolRenk = rol == 'bas_yonetici'
                ? const Color(0xFFB45309)
                : (rol == 'yonetici'
                    ? const Color(0xFF047857)
                    : cs.onSurfaceVariant);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF152420) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: susturuldu
                      ? Colors.red.withValues(alpha: 0.45)
                      : cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: rolRenk.withValues(alpha: 0.16),
                        child: Icon(
                          cinsiyet == 'hanim'
                              ? Icons.woman_rounded
                              : Icons.man_rounded,
                          color: rolRenk,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$ad${kendim ? " (Siz)" : ""}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              rol == 'bas_yonetici'
                                  ? '$eposta • Tüm Bölümler (Üst Yönetici)'
                                  : (rol == 'yonetici'
                                      ? '$eposta • Yetkili Yönetici'
                                      : '$eposta • ${cinsiyet == "hanim" ? "Hanımlar Bölümü" : "Erkekler Bölümü"}'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: rolRenk.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          rolEtiketi,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: rolRenk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (!hedefBas && !kendim && (basYonetici || rol != 'yonetici'))
                        ActionChip(
                          avatar: Icon(
                            yazma ? Icons.check_circle_rounded : Icons.edit_off_rounded,
                            size: 16,
                            color: yazma ? const Color(0xFF16A34A) : Colors.orange,
                          ),
                          label: Text(
                            yazma ? 'Üye Kabul Edildi' : 'Üyeyi Kabul Et',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () async {
                            await FirebaseCanliServisi.kullaniciYetkiGuncelle(
                              uid: uid,
                              yazmaIzni: !yazma,
                            );
                          },
                        ),
                      if (!hedefBas && !kendim && (basYonetici || rol != 'yonetici'))
                        ActionChip(
                          avatar: Icon(
                            susturuldu
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            size: 16,
                            color: susturuldu ? Colors.red : cs.primary,
                          ),
                          label: Text(
                            susturuldu ? 'Susturmayı Kaldır' : 'Sustur',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () async {
                            await FirebaseCanliServisi.kullaniciYetkiGuncelle(
                              uid: uid,
                              susturuldu: !susturuldu,
                            );
                          },
                        ),
                      if (basYonetici && !hedefBas && !kendim)
                        ActionChip(
                          avatar: Icon(
                            rol == 'yonetici'
                                ? Icons.remove_moderator_rounded
                                : Icons.add_moderator_rounded,
                            size: 16,
                            color: cs.primary,
                          ),
                          label: Text(
                            rol == 'yonetici' ? 'Yetkiyi Al' : 'Alt Yönetici Yap',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () async {
                            final yeniRol =
                                rol == 'yonetici' ? 'cemaat' : 'yonetici';
                            await FirebaseCanliServisi.kullaniciYetkiGuncelle(
                              uid: uid,
                              rol: yeniRol,
                              yazmaIzni: yeniRol == 'yonetici' ? true : yazma,
                            );
                          },
                        ),
                      if (basYonetici && !hedefBas && !kendim)
                        ActionChip(
                          avatar: const Icon(
                            Icons.location_city_rounded,
                            size: 16,
                            color: Color(0xFF0E7A61),
                          ),
                          label: const Text(
                            'Bölge & Yetki Ayarla',
                            style: TextStyle(fontSize: 12),
                          ),
                          onPressed: () => _altYoneticiBolgeYetkiDialog(
                            uid: uid,
                            ad: ad,
                            mevcutIl: (u['yetkiliIl'] ?? '').toString(),
                            mevcutIlce: (u['yetkiliIlce'] ?? '').toString(),
                            mevcutCami: (u['yetkiliCami'] ?? '').toString(),
                            mevcutYetkiler: u['altYetkiler'] is Map
                                ? Map<String, dynamic>.from(u['altYetkiler'] as Map)
                                : const {},
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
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

}
