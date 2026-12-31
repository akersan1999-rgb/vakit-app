import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_canli_servisi.dart';
import 'moderasyon_servisi.dart';
import 'hata_rapor_servisi.dart';
import 'tema.dart';
import 'sure_isimleri.dart';
import 'tecvid_rehberi_ekrani.dart';
import 'gunun_sozleri.dart';
import 'yonetici_paneli_ekrani.dart';

/// Kişiselleştirilebilir Kullanıcı Profili & Hesap Sayfası:
/// - Avatar rengi / simgesi, kullanıcı adı, kısa not ve isteğe bağlı cinsiyet
/// - Baş Yönetici ve Alt Yönetici için doğrudan Yönetici Paneli erişimi
/// - Kişisel Dua Defteri ve ibadet istatistik özeti
/// - Otomatik Akşam Koyu Tema (güneş batınca koyu tema) seçeneği
class ProfilEkrani extends StatefulWidget {
  final VoidCallback? onTemaDegisti;
  const ProfilEkrani({super.key, this.onTemaDegisti});

  @override
  State<ProfilEkrani> createState() => _ProfilEkraniState();
}

class _ProfilEkraniState extends State<ProfilEkrani> {
  final TextEditingController _adCtrl = TextEditingController();
  final TextEditingController _bioCtrl = TextEditingController();
  String _cinsiyet = 'belirtilmedi'; // 'belirtilmedi' | 'erkek' | 'hanim'
  int _avatarRenkIndex = 0;
  int _kapakIndex = 0;
  String _avatarGorsel = '';
  static const _kapaklar = ['assets/kabe_banner.jpg', 'assets/medine_banner.jpg', 'assets/cami_banner.jpg'];
  String _rol = 'cemaat';
  bool _yazmaIzni = false;
  bool _otomatikAksamKoyu = false;
  int _toplamZikir = 0;
  int _sonMushafSayfa = 1;
  int _yasinKalinanAyet = 1;
  int _elifBaYuzde = 0;
  int _elifBaEnIyiTest = 0;
  int _toplamTavaf = 0;
  int _seriGun = 0;
  int _bugunKilinanSayi = 0;
  int _toplamKaza = 0;
  String _telefon = '';
  bool _telefonDogrulandi = false;
  List<String> _katilinanCamiler = [];
  List<String> _duaDefteri = [];

  static const _avatarRenkleri = [
    Color(0xFF0B5D4B),
    Color(0xFFC59B27),
    Color(0xFF1D4ED8),
    Color(0xFF7C3AED),
    Color(0xFFBE185D),
    Color(0xFF0F766E),
  ];

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  @override
  void dispose() {
    _adCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    final aktifU = FirebaseAuth.instance.currentUser;
    if (aktifU != null && !aktifU.isAnonymous) {
      try {
        await aktifU.reload().timeout(const Duration(seconds: 4));
      } catch (_) {}
      await FirebaseCanliServisi.bulutVerileriniGeriYukle();
    }
    final p = await SharedPreferences.getInstance();
    final profil = await FirebaseCanliServisi.kullaniciProfiliGetir();
    final rawDefter = p.getString('kisisel_dua_defteri_v1');
    List<String> defter = [];
    if (rawDefter != null && rawDefter.isNotEmpty) {
      try {
        defter = (jsonDecode(rawDefter) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _adCtrl.text = (profil?['kullaniciAdi'] ??
              p.getString('cami_forum_kullanici_adi_v1') ??
              'Misafir')
          .toString();
      _bioCtrl.text = p.getString('profil_bio_v1') ?? '';
      _cinsiyet = (profil?['cinsiyet'] ??
              p.getString('profil_cinsiyet_v1') ??
              'belirtilmedi')
          .toString();
      _avatarRenkIndex =
          (p.getInt('profil_avatar_renk_v1') ?? 0).clamp(0, _avatarRenkleri.length - 1);
      _rol = (profil?['rol'] ?? 'cemaat').toString();
      _yazmaIzni = profil?['yazmaIzni'] == true;
      _otomatikAksamKoyu = p.getBool('oto_koyu_gunes_bati') ?? false;
      _toplamZikir = p.getInt('zikir_toplam') ?? 0;
      _sonMushafSayfa = p.getInt('mushaf_son_sayfa') ?? 1;
    _yasinKalinanAyet = p.getInt('yasin_kalinan_ayet_v1') ?? 1;
    final ebHarf = (p.getStringList('elifba_ogrenilen_harfler_v1') ?? []).length;
    final ebDers = (p.getStringList('elifba_tamamlanan_dersler_v1') ?? []).length;
    _elifBaYuzde = (((ebHarf + ebDers) / 43.0).clamp(0.0, 1.0) * 100).round();
    _elifBaEnIyiTest = p.getInt('elifba_quiz_en_iyi_v1') ?? 0;
      _toplamTavaf = p.getInt('tavaf_toplam_v1') ?? 0;
      _seriGun = p.getInt('namaz_seri_gun') ?? 0;
      final bugunDt = DateTime.now();
      final bugunKey =
          '${bugunDt.year}-${bugunDt.month.toString().padLeft(2, '0')}-${bugunDt.day.toString().padLeft(2, '0')}';
      _bugunKilinanSayi = (p.getStringList('namaz_takip_$bugunKey') ?? []).length;
      int kazaTop = 0;
      for (final kk in ['kaza_sabah', 'kaza_ogle', 'kaza_ikindi', 'kaza_aksam', 'kaza_yatsi', 'kaza_vitir']) {
        kazaTop += p.getInt(kk) ?? 0;
      }
      _toplamKaza = kazaTop;
      final authTel = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
      _telefonDogrulandi = (profil?['telefonDogrulandi'] == true) || authTel.isNotEmpty;
      _telefon = _telefonDogrulandi
          ? (authTel.isNotEmpty ? authTel : (profil?['telefon'] ?? '').toString())
          : '';
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final bulutCamiler = (profil?['katilinanCamiler'] is List)
          ? (profil!['katilinanCamiler'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : <String>[];
      _katilinanCamiler = uid.isEmpty
          ? []
          : (bulutCamiler.isNotEmpty
              ? bulutCamiler
              : (p.getStringList('cami_forum_katilinanlar_v2_$uid') ?? []));
      _kapakIndex = (p.getInt('profil_kapak_index') ?? 0).clamp(0, _kapaklar.length - 1);
      _avatarGorsel = p.getString('profil_avatar_gorsel') ?? '';
      _duaDefteri = defter;
    });
  }

  Future<void> _profiliKaydet() async {
    final ad = _adCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
    if (ad.isNotEmpty) {
      final adKontrol = ModerasyonServisi.kontrolEt(ad, hizKontrolu: false);
      if (!adKontrol.izinli) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFFB91C1C),
              content: Text(adKontrol.sebep ?? 'Görünen isim topluluk kurallarına aykırı.'),
            ),
          );
        }
        return;
      }
    }
    if (bio.isNotEmpty) {
      final bioKontrol = ModerasyonServisi.kontrolEt(bio, hizKontrolu: false);
      if (!bioKontrol.izinli) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFFB91C1C),
              content: Text(bioKontrol.sebep ?? 'Profil notu topluluk kurallarına aykırı.'),
            ),
          );
        }
        return;
      }
    }
    final p = await SharedPreferences.getInstance();
    if (ad.isNotEmpty) {
      await p.setString('cami_forum_kullanici_adi_v1', ad);
    }
    await p.setString('profil_bio_v1', bio);
    await p.setString('profil_cinsiyet_v1', _cinsiyet);
    await p.setInt('profil_avatar_renk_v1', _avatarRenkIndex);
    await FirebaseCanliServisi.kullaniciProfiliKaydet(
      kullaniciAdi: ad.isEmpty ? 'Üye' : ad,
      cinsiyet: _cinsiyet,
      cinsiyetGuncelle: true,
    );
    await FirebaseCanliServisi.bulutVerileriniYedekle();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil bilgileriniz kaydedildi ve buluta yedeklendi.')),
    );
  }

  Future<void> _duaNotuEkle() async {
    final ctrl = TextEditingController();
    final eklenen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_stories_rounded, color: Color(0xFFE5C158), size: 22),
                SizedBox(width: 10),
                Text(
                  'Dua Defterime Yeni Not',
                  style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 4,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Özel duanızı veya hatırlatma notunuzu buraya yazın...',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Vazgeç'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE5C158),
                      foregroundColor: const Color(0xFF071A15),
                    ),
                    onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (eklenen != null && eklenen.isNotEmpty) {
      setState(() => _duaDefteri.insert(0, eklenen));
      final p = await SharedPreferences.getInstance();
      await p.setString('kisisel_dua_defteri_v1', jsonEncode(_duaDefteri));
    }
  }

  Future<void> _telefonSmsDogrulamaSheetAc() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SMS telefon doğrulaması için önce e-posta hesabınızla giriş yapın.'),
        ),
      );
      return;
    }

    final telCtrl = TextEditingController(text: _telefon.replaceFirst('+90', '0'));
    final kodCtrl = TextEditingController();
    String? verificationId;
    bool smsGonderildi = false;
    bool islemde = false;
    String? hataMesaji;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sCtx) => StatefulBuilder(
        builder: (sCtx, setSheet) {
          Future<void> basariylaKaydet(String e164Tel) async {
            final p = await SharedPreferences.getInstance();
            await p.setString('profil_telefon_v1', e164Tel);
            await FirebaseCanliServisi.kullaniciProfiliKaydet(
              kullaniciAdi: _adCtrl.text.trim().isEmpty ? 'Üye' : _adCtrl.text.trim(),
              cinsiyet: _cinsiyet,
              telefon: e164Tel,
              telefonDogrulandi: true,
            );
            if (mounted) {
              setState(() {
                _telefon = e164Tel;
                _telefonDogrulandi = true;
              });
            }
            if (sCtx.mounted) Navigator.pop(sCtx);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Telefon numaranız SMS ile doğrulandı ve güvenle kaydedildi.'),
                ),
              );
            }
          }

          Future<void> smsKoduGonder() async {
            final e164 = FirebaseCanliServisi.turkiyeTelefonNormalize(telCtrl.text);
            if (e164 == null) {
              setSheet(() => hataMesaji = 'Geçerli bir Türkiye cep numarası girin (örn. 05XX XXX XX XX).');
              return;
            }
            setSheet(() {
              islemde = true;
              hataMesaji = null;
            });
            try {
              await FirebaseAuth.instance.verifyPhoneNumber(
                phoneNumber: e164,
                timeout: const Duration(seconds: 60),
                verificationCompleted: (PhoneAuthCredential cred) async {
                  try {
                    await user.updatePhoneNumber(cred);
                    await basariylaKaydet(e164);
                  } catch (e) {
                    if (sCtx.mounted) {
                      setSheet(() {
                        islemde = false;
                        hataMesaji = 'Otomatik doğrulama tamamlanamadı: $e';
                      });
                    }
                  }
                },
                verificationFailed: (FirebaseAuthException e) {
                  if (!sCtx.mounted) return;
                  String msg = 'SMS doğrulaması başlatılamadı (${e.code}).';
                  if (e.code == 'invalid-phone-number') {
                    msg = 'Telefon numarası geçersiz. Lütfen 05XX XXX XX XX formatında girin.';
                  } else if (e.code == 'too-many-requests') {
                    msg = 'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar deneyin.';
                  } else if (e.code == 'billing-not-enabled' || e.code == 'operation-not-allowed') {
                    msg = 'Firebase Console üzerinde SMS Telefon Doğrulaması (Phone Auth) etkinleştirilmelidir. Onaysız kayıt yapılmadı.';
                  } else if (e.code == 'missing-client-identifier' || e.code == 'app-not-authorized') {
                    msg = 'Uygulama SHA-1/SHA-256 doğrulaması Firebase projesine eklenmelidir. Onaysız kayıt yapılmadı.';
                  }
                  setSheet(() {
                    islemde = false;
                    hataMesaji = msg;
                  });
                },
                codeSent: (String verId, int? resendToken) {
                  if (!sCtx.mounted) return;
                  setSheet(() {
                    verificationId = verId;
                    smsGonderildi = true;
                    islemde = false;
                    hataMesaji = null;
                  });
                },
                codeAutoRetrievalTimeout: (String verId) {
                  verificationId = verId;
                },
              );
            } catch (e) {
              if (sCtx.mounted) {
                setSheet(() {
                  islemde = false;
                  hataMesaji = 'SMS gönderilirken hata oluştu. Onaysız numara kaydedilmedi.';
                });
              }
            }
          }

          Future<void> koduDogrula() async {
            final kod = kodCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
            final e164 = FirebaseCanliServisi.turkiyeTelefonNormalize(telCtrl.text);
            if (verificationId == null || e164 == null) return;
            if (kod.length != 6) {
              setSheet(() => hataMesaji = 'Lütfen SMS ile gelen 6 haneli doğrulama kodunu girin.');
              return;
            }
            setSheet(() {
              islemde = true;
              hataMesaji = null;
            });
            try {
              final cred = PhoneAuthProvider.credential(
                verificationId: verificationId!,
                smsCode: kod,
              );
              try {
                await user.updatePhoneNumber(cred);
              } on FirebaseAuthException catch (e) {
                if (e.code == 'provider-already-linked' || e.code == 'credential-already-in-use') {
                  rethrow;
                }
                await user.linkWithCredential(cred);
              }
              await basariylaKaydet(e164);
            } on FirebaseAuthException catch (e) {
              if (!sCtx.mounted) return;
              setSheet(() {
                islemde = false;
                hataMesaji = e.code == 'invalid-verification-code'
                    ? 'Girilen 6 haneli SMS kodu hatalı. Lütfen kontrol edin.'
                    : 'Kod doğrulanamadı (${e.code}). Numara kaydedilmedi.';
              });
            } catch (_) {
              if (sCtx.mounted) {
                setSheet(() {
                  islemde = false;
                  hataMesaji = 'Doğrulama başarısız oldu. Numara kaydedilmedi.';
                });
              }
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(sCtx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sms_rounded, color: HuzurTema.altinParlak),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        smsGonderildi
                            ? '6 Haneli SMS Kodunu Girin'
                            : 'SMS ile Telefon Doğrulama',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  smsGonderildi
                      ? 'Telefonunuza gelen 6 haneli doğrulama kodunu girin. Onay tamamlanmadan numara kaydedilmez.'
                      : 'Cami Forumu güvenliği için telefon numaranız SMS kodu ile doğrulanır. Numaranız forumda asla paylaşılmaz.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(sCtx).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                if (!smsGonderildi)
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Cep Telefonu',
                      hintText: '05XX XXX XX XX',
                      prefixIcon: Icon(Icons.phone_android_rounded),
                    ),
                  )
                else
                  TextField(
                    controller: kodCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'SMS Doğrulama Kodu',
                      hintText: '••••••',
                      counterText: '',
                    ),
                  ),
                if (hataMesaji != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFB91C1C).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      hataMesaji!,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (smsGonderildi)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: islemde
                              ? null
                              : () => setSheet(() {
                                    smsGonderildi = false;
                                    hataMesaji = null;
                                  }),
                          child: const Text('Numarayı Değiştir'),
                        ),
                      ),
                    if (smsGonderildi) const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: HuzurTema.altinParlak,
                          foregroundColor: HuzurTema.geceZemin,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: islemde
                            ? null
                            : (smsGonderildi ? koduDogrula : smsKoduGonder),
                        icon: islemde
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(smsGonderildi ? Icons.verified_rounded : Icons.send_rounded, size: 18),
                        label: Text(
                          smsGonderildi ? 'Kodu Doğrula & Kaydet' : 'SMS Kodu Gönder',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;
    final eposta = (user != null && !user.isAnonymous) ? (user.email ?? '') : '';
    final yoneticiMi = _rol == 'bas_yonetici' ||
        _rol == 'yonetici' ||
        FirebaseCanliServisi.kurucuMu(eposta);
    final basHarf =
        _adCtrl.text.trim().isNotEmpty ? _adCtrl.text.trim()[0].toUpperCase() : 'H';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.verified_user_rounded, size: 19, color: Color(0xFFE5C158)),
            const SizedBox(width: 8),
            Text(
              DilServisi.t('profil_baslik'),
              style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.2),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Birleşik Öğrenme İlerlemesi, Kaydedilenler & Hızlı Ayarlar (Dil / Tema)
          HuzurKart(
            vurgulu: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.school_rounded, size: 18, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        DilServisi.t('ogrenme_ilerlemesi'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(
                      'Elif Bâ %$_elifBaYuzde',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cs.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _elifBaYuzde / 100.0,
                    minHeight: 7,
                    backgroundColor: cs.primary.withValues(alpha: 0.14),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.auto_stories_rounded, size: 16),
                      label: Text('${DilServisi.t('menu_yasin')} • $_yasinKalinanAyet. Ayet',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const YasinEkrani()));
                        if (mounted) await _yukle();
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.school_rounded, size: 16),
                      label: Text('${DilServisi.t('menu_elifba')} • Test $_elifBaEnIyiTest/10',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const ElifBaEkrani()));
                        if (mounted) await _yukle();
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.bookmark_rounded, size: 16),
                      label: Text("Kur'an • S.$_sonMushafSayfa",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.menu_book_rounded, size: 16),
                      label: Text(DilServisi.t('menu_hadisler'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HadislerEkrani()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  DilServisi.t('hizli_ayarlar'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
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
                          label: Text(item.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          selected: aktifDil == item.$1,
                          onSelected: (_) async {
                            await DilServisi.degistir(item.$1);
                            if (mounted) setState(() {});
                          },
                        ),
                      ActionChip(
                        avatar: Icon(koyu ? Icons.light_mode_rounded : Icons.dark_mode_rounded, size: 16),
                        label: Text(
                          DilServisi.t('tema_modu'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => widget.onTemaDegisti?.call(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (user == null || user.isAnonymous) ...[
            HuzurKart(
              vurgulu: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E7A61).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          color: Color(0xFF0E7A61),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Huzur Vakti Üyeliği',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Camilerinizi, zikirlerinizi ve dua notlarınızı bulutta güvenle saklamak için ücretsiz üye olun.',
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const UyelikEkrani(baslangicKayitModu: true),
                              ),
                            );
                            if (ok == true && mounted) await _yukle();
                          },
                          icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                          label: const Text('Üyelik Oluştur'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const UyelikEkrani(baslangicKayitModu: false),
                              ),
                            );
                            if (ok == true && mounted) await _yukle();
                          },
                          icon: const Icon(Icons.login_rounded, size: 18),
                          label: const Text('Giriş Yap'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          // Gizlilik & İsteğe Bağlı Üyelik Bilgilendirme Kartı
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: koyu ? cs.surfaceContainerLow : const Color(0xFFF3EFE4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: HuzurTema.altin.withValues(alpha: koyu ? 0.32 : 0.42),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(Icons.privacy_tip_rounded, size: 18, color: Color(0xFFE5C158)),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Üyelik yalnızca Cami Forumu ve isteğe bağlı bulut yedeği içindir. Vakitler, Kur\'an, Dualar, Kıble ve Kaza araçlarını hiç hesap açmadan ve veri paylaşmadan kullanabilirsiniz.',
                    style: TextStyle(
                      fontSize: 11.8,
                      height: 1.38,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Üst Profil Başlık Kartı (Tek Bütün Kesintisiz Zümrüt-Altın Tasarım)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: koyu ? 0.36 : 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: HuzurTema.altin.withValues(alpha: 0.58),
                width: 1.3,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(_kapaklar[_kapakIndex], fit: BoxFit.cover),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF061C16).withValues(alpha: 0.56),
                          const Color(0xFF07221B).withValues(alpha: 0.86),
                          const Color(0xFF051813).withValues(alpha: 0.96),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final yeni = (_kapakIndex + 1) % _kapaklar.length;
                      setState(() => _kapakIndex = yeni);
                      final p = await SharedPreferences.getInstance();
                      await p.setInt('profil_kapak_index', yeni);
                      FirebaseCanliServisi.bulutVerileriniYedekle();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: HuzurTema.altinParlak.withValues(alpha: 0.5)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wallpaper_rounded, size: 14, color: Color(0xFFE5C158)),
                          SizedBox(width: 4),
                          Text(
                            'Kapak',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                      GestureDetector(
                        onTap: () async {
                          final sec = await showModalBottomSheet<String>(
                            context: context,
                            showDragHandle: true,
                            builder: (ctx) => Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Profil Görseli Seçin',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      ActionChip(
                                        avatar: const Icon(Icons.photo_library_rounded, size: 16),
                                        label: const Text('Galeriden Seç'),
                                        onPressed: () async {
                                          try {
                                            final picked = await ImagePicker().pickImage(
                                              source: ImageSource.gallery,
                                              maxWidth: 512,
                                              imageQuality: 78,
                                            );
                                            if (picked != null) {
                                              final dir = await getApplicationDocumentsDirectory();
                                              final hedef = File('${dir.path}/profil_avatar.jpg');
                                              await File(picked.path).copy(hedef.path);
                                              await FileImage(hedef).evict();
                                              if (ctx.mounted) Navigator.pop(ctx, 'file:${hedef.path}');
                                            }
                                          } catch (_) {}
                                        },
                                      ),
                                      ActionChip(
                                        label: const Text('Harf Avatar'),
                                        onPressed: () => Navigator.pop(ctx, ''),
                                      ),
                                      ActionChip(
                                        label: const Text('Kâbe'),
                                        onPressed: () => Navigator.pop(ctx, 'assets/kabe_banner.jpg'),
                                      ),
                                      ActionChip(
                                        label: const Text('Medine'),
                                        onPressed: () => Navigator.pop(ctx, 'assets/medine_banner.jpg'),
                                      ),
                                      ActionChip(
                                        label: const Text('Camii'),
                                        onPressed: () => Navigator.pop(ctx, 'assets/cami_banner.jpg'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (sec != null) {
                            setState(() => _avatarGorsel = sec);
                            final p = await SharedPreferences.getInstance();
                            await p.setString('profil_avatar_gorsel', sec);
                            FirebaseCanliServisi.bulutVerileriniYedekle();
                          }
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.8),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFFF3D478), Color(0xFFB8891F)],
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 36,
                                backgroundColor: _avatarRenkleri[_avatarRenkIndex],
                                backgroundImage: (_avatarGorsel.startsWith('file:') && File(_avatarGorsel.substring(5)).existsSync())
                                    ? FileImage(File(_avatarGorsel.substring(5))) as ImageProvider
                                    : (_avatarGorsel.startsWith('assets/')
                                        ? AssetImage(_avatarGorsel) as ImageProvider
                                        : (_avatarGorsel.startsWith('https://')
                                            ? NetworkImage(_avatarGorsel)
                                            : null)),
                                child: _avatarGorsel.isEmpty
                                    ? Text(
                                        basHarf,
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5C158),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF061813), width: 2),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 13,
                                  color: Color(0xFF061813),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'السَّلَامُ عَلَيْكُمْ',
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFFE5C158),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _adCtrl.text.trim().isEmpty ? 'Misafir Kullanıcı' : _adCtrl.text.trim(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      if (eposta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          eposta,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE5C158).withValues(alpha: 0.55)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              yoneticiMi ? Icons.verified_user_rounded : Icons.person_rounded,
                              size: 15,
                              color: const Color(0xFFE5C158),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _rol == 'bas_yonetici'
                                  ? 'Üst Yönetici'
                                  : (_rol == 'yonetici'
                                      ? 'Alt Yönetici'
                                      : (_yazmaIzni ? 'Onaylı Üye' : 'Üye')),
                              style: const TextStyle(
                                color: Color(0xFFFFE599),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_avatarGorsel.isEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_avatarRenkleri.length, (i) {
                            final secili = _avatarRenkIndex == i;
                            return GestureDetector(
                              onTap: () => setState(() => _avatarRenkIndex = i),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: secili ? 24 : 18,
                                height: secili ? 24 : 18,
                                decoration: BoxDecoration(
                                  color: _avatarRenkleri[i],
                                  shape: BoxShape.circle,
                                  border: secili
                                      ? Border.all(color: HuzurTema.altinParlak, width: 2.2)
                                      : Border.all(color: Colors.white.withValues(alpha: 0.35)),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                )
                ),
              ],
            )
            ),
          ),

          // Yetkili Yönetici / Alt Yönetici — İnce & Sade Giriş Şeridi
          if (yoneticiMi) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const YoneticiPaneliEkrani()),
                  ),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0B3D2E), Color(0xFF13503E)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: HuzurTema.altinParlak.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: HuzurTema.altinParlak,
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _rol == 'bas_yonetici'
                                ? 'Üst Yönetici Paneli'
                                : 'Yetkili Yönetici Paneli',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: HuzurTema.altinParlak,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 10),
          // Tek Satır Sade İbadet Özeti
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0E231D) : const Color(0xFFFDFBF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: HuzurTema.altinParlak.withValues(alpha: isDark ? 0.22 : 0.35),
              ),
            ),
            child: Row(
              children: [
                _kompaktStat(context, Icons.fingerprint, '$_toplamZikir', 'Zikir'),
                _dikeyAyrac(cs),
                _kompaktStat(context, Icons.menu_book_rounded, 'S.$_sonMushafSayfa', 'Mushaf'),
                _dikeyAyrac(cs),
                _kompaktStat(context, Icons.loop_rounded, '$_toplamTavaf', 'Tavaf'),
                _dikeyAyrac(cs),
                _kompaktStat(context, Icons.local_fire_department_rounded, '$_seriGun g', 'Seri'),
              ],
            ),
          ),

          const SizedBox(height: 10),
          // Günlük 5 Vakit & Kademeli Manevi Rozetler (Emekle Kazanılan Sistem)
          Builder(
            builder: (context) {
              final rozetler = _kademeliRozetler();
              final acikSayisi = rozetler.where((r) => r.seviye > 0).length;
              return Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0E231D) : const Color(0xFFFDFBF5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: HuzurTema.altinParlak.withValues(alpha: isDark ? 0.24 : 0.36),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.nights_stay_rounded, color: Color(0xFFE5C158), size: 17),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Günlük 5 Vakit',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                        ),
                        Text(
                          '$_bugunKilinanSayi / 5',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (_bugunKilinanSayi / 5).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: cs.surfaceContainerHighest,
                        color: const Color(0xFFE5C158),
                      ),
                    ),
                    if (_toplamKaza > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Kaza takibi: $_toplamKaza vakit',
                        style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Text(
                          'Manevi Rozetler ($acikSayisi/${rozetler.length})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => _rozetlerDetaySheetAc(rozetler),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Hedefler',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE5C158),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, size: 15, color: Color(0xFFE5C158)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: rozetler.map((r) {
                        final renk = r.seviye == 3
                            ? const Color(0xFFFFD54F)
                            : (r.seviye == 2
                                ? const Color(0xFFCBD5E1)
                                : (r.seviye == 1
                                    ? const Color(0xFFD99B66)
                                    : cs.onSurfaceVariant.withValues(alpha: 0.45)));
                        return GestureDetector(
                          onTap: () => _rozetlerDetaySheetAc(rozetler),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: r.seviye > 0
                                          ? renk.withValues(alpha: 0.16)
                                          : cs.surfaceContainerHighest.withValues(alpha: 0.45),
                                      border: Border.all(
                                        color: r.seviye > 0
                                            ? renk.withValues(alpha: 0.85)
                                            : cs.outlineVariant.withValues(alpha: 0.30),
                                        width: r.seviye > 0 ? 1.4 : 1.0,
                                      ),
                                    ),
                                    child: Icon(r.ikon, size: 18, color: renk),
                                  ),
                                  if (r.seviye == 0)
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF0A1915) : Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.lock_rounded,
                                          size: 10,
                                          color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.kisaAd,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: r.seviye > 0 ? FontWeight.w700 : FontWeight.w500,
                                  color: r.seviye > 0 ? cs.onSurface : cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 10),
          // Hesap Bilgilerim — Sade Açılır/Kapanır Kart (Ekranı Şişirmez)
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0E231D) : const Color(0xFFFDFBF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: HuzurTema.altinParlak.withValues(alpha: isDark ? 0.22 : 0.34),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Material(
                type: MaterialType.transparency,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    leading: const Icon(Icons.manage_accounts_rounded, color: Color(0xFFE5C158), size: 20),
                    title: const Text(
                      'Hesap Bilgilerim',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      '${_adCtrl.text.trim().isEmpty ? "İsimsiz" : _adCtrl.text.trim()} • Düzenlemek için dokun',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                    ),
                    children: [
                      const SizedBox(height: 6),
                      TextField(
                        controller: _adCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Görünen Ad / Kullanıcı Adı',
                          prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _bioCtrl,
                        maxLines: 1,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Hakkımda / Mahalle (İsteğe Bağlı)',
                          prefixIcon: Icon(Icons.edit_note_rounded, size: 19),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: const [
                          ButtonSegment(value: 'belirtilmedi', label: Text('Belirtme', style: TextStyle(fontSize: 12))),
                          ButtonSegment(value: 'erkek', label: Text('Erkek', style: TextStyle(fontSize: 12))),
                          ButtonSegment(value: 'hanim', label: Text('Hanım', style: TextStyle(fontSize: 12))),
                        ],
                        selected: {_cinsiyet},
                        onSelectionChanged: (v) => setState(() => _cinsiyet = v.first),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: _otomatikAksamKoyu,
                        onChanged: (v) async {
                          setState(() => _otomatikAksamKoyu = v);
                          final p = await SharedPreferences.getInstance();
                          await p.setBool('oto_koyu_gunes_bati', v);
                          FirebaseCanliServisi.bulutVerileriniYedekle();
                          widget.onTemaDegisti?.call();
                        },
                        title: const Text(
                          'Akşam Otomatik Koyu Tema',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _profiliKaydet,
                          icon: const Icon(Icons.save_rounded, size: 18),
                          label: const Text('Kaydet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),
          // Üyelik, Doğrulama & Gizlilik Kartı
          HuzurKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: cs.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Doğrulama & Gizlilik Durumu',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    (user != null && !user.isAnonymous && user.emailVerified)
                        ? Icons.check_circle_rounded
                        : Icons.pending_rounded,
                    color: (user != null && !user.isAnonymous && user.emailVerified)
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                  title: const Text('E-posta Doğrulaması'),
                  subtitle: Text(
                    eposta.isEmpty
                        ? 'Henüz giriş yapılmadı'
                        : (user?.emailVerified == true
                            ? 'Doğrulandı (Forumda gizli tutulur)'
                            : 'Gelen kutunuzdaki doğrulama linkine tıklayın'),
                  ),
                  trailing: (user != null && !user.isAnonymous && !user.emailVerified)
                      ? TextButton(
                          onPressed: () async {
                            try {
                              await user.sendEmailVerification();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Doğrulama bağlantısı e-posta adresinize gönderildi.'),
                                  ),
                                );
                              }
                            } catch (_) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Lütfen biraz bekleyip tekrar deneyin.'),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Link Gönder'),
                        )
                      : null,
                ),
                const Divider(height: 1),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    Icons.security_rounded,
                    color: Color(0xFF16A34A),
                  ),
                  title: Text('Ekran Görüntüsü (SS) Koruması'),
                  subtitle: Text(
                    'Cami Forumu içinde ekran görüntüsü ve kayıt otomatik engellenir',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    (yoneticiMi || _yazmaIzni)
                        ? Icons.how_to_reg_rounded
                        : Icons.hourglass_top_rounded,
                    color: (yoneticiMi || _yazmaIzni)
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                  title: const Text('Cami Forumu Üyelik Onayı'),
                  subtitle: Text(
                    _rol == 'bas_yonetici'
                        ? 'Üst Yönetici (Tam Yetkili)'
                        : _rol == 'yonetici'
                            ? 'Alt Yönetici (Forum Yetkilisi)'
                            : _yazmaIzni
                                ? 'Alt Yönetici tarafından kabul edildi • Tüm kanallar açık'
                                : 'Duyurular kanalı açık • Diğer kanallar için yönetici onayı bekleniyor',
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Gizlilik Garantisi: E-posta bilginiz yalnızca doğrulama amaçlıdır; Cami Forumu\'nda yalnızca Kullanıcı Adınız görünür.',
                    style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          // Katıldığım Camiler Özeti
          HuzurKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.mosque_rounded, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Üye Olduğum Camiler (${_katilinanCamiler.length}/5)',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_katilinanCamiler.isEmpty)
                  Text(
                    'Henüz bir cami topluluğuna üye olmadınız. Cami Forumu üzerinden GPS bölgenizdeki en fazla 5 camiye üye olabilirsiniz.',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _katilinanCamiler.map((c) {
                      return Chip(
                        avatar: const Icon(Icons.mosque_rounded, size: 15),
                        label: Text(c, style: const TextStyle(fontSize: 12)),
                        onDeleted: () async {
                          setState(() => _katilinanCamiler.remove(c));
                          final p = await SharedPreferences.getInstance();
                          final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                          if (uid.isNotEmpty) {
                            await p.setStringList('cami_forum_katilinanlar_v2_$uid', _katilinanCamiler);
                          }
                          await FirebaseCanliServisi.kullaniciCamileriKaydet(_katilinanCamiler);
                        },
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          // Kişisel Dua Defterim
          HuzurKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_stories_rounded, color: cs.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Kişisel Dua Defterim',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _duaNotuEkle,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Ekle'),
                    ),
                  ],
                ),
                if (_duaDefteri.isEmpty)
                  Text(
                    'Kendi özel dualarınızı ve notlarınızı burada güvenle saklayabilirsiniz.',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                  )
                else
                  ...List.generate(_duaDefteri.length, (i) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_duaDefteri[i]),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        onPressed: () async {
                          setState(() => _duaDefteri.removeAt(i));
                          final p = await SharedPreferences.getInstance();
                          await p.setString(
                            'kisisel_dua_defteri_v1',
                            jsonEncode(_duaDefteri),
                          );
                          await FirebaseCanliServisi.bulutVerileriniYedekle();
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),

          const SizedBox(height: 14),
          // Resmi İletişim & Geri Bildirim
          HuzurKart(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.email_outlined, color: cs.primary),
                  title: const Text('Resmi İletişim'),
                  subtitle: const Text('aspardeveloper@gmail.com'),
                  trailing: IconButton(
                    tooltip: 'Kopyala',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () {
                      Clipboard.setData(
                        const ClipboardData(text: 'aspardeveloper@gmail.com'),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('aspardeveloper@gmail.com kopyalandı.'),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.bug_report_outlined, color: cs.primary),
                  title: const Text('Geri Bildirim / Hata Bildir'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => HataRaporServisi.hataBildirDialogGoster(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.gavel_rounded, color: cs.primary),
                  title: const Text('Kullanım Koşulları & KVKK Metni'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => UyelikEkrani.sozlesmeDialogGoster(context),
                ),
              ],
            ),
          ),
          if (user != null && !user.isAnonymous) ...[
            const SizedBox(height: 14),
            HuzurKart(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Hesap Güvenliği & Kapatma',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Oturumu kapattığınızda verileriniz buluta yedeklenir; tekrar giriş yaptığınızda tüm camileriniz, zikirleriniz, kaza ve dua notlarınız geri gelir. Yalnızca "Hesabı Sil" derseniz tüm kayıtlar kalıcı olarak silinir.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await FirebaseCanliServisi.bulutVerileriniYedekle();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Tüm camileriniz, zikirleriniz ve kayıtlarınız buluta yedeklendi.'
                                  : 'Yedekleme yapılamadı. İnternet bağlantınızı kontrol edin.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                    label: const Text('Verilerimi Şimdi Buluta Yedekle'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final eskiUid = FirebaseAuth.instance.currentUser?.uid;
                            await FirebaseCanliServisi.bulutVerileriniYedekle();
                            await FirebaseAuth.instance.signOut();
                            await FirebaseCanliServisi.yerelHesapOnbelleginiTemizle(
                              eskiUid: eskiUid,
                            );
                            await FirebaseCanliServisi.baslat();
                            if (!mounted) return;
                            await _yukle();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Verileriniz buluta yedeklendi ve oturum kapatıldı. Tekrar giriş yaptığınızda tüm kayıtlarınız geri gelecektir.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Oturumu Kapat'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            side: BorderSide(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.55),
                            ),
                            backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () async {
                            final aktifKullanici = FirebaseAuth.instance.currentUser;
                            final sifreGerekli = aktifKullanici != null &&
                                !aktifKullanici.isAnonymous &&
                                (aktifKullanici.email ?? '').isNotEmpty;
                            final sifreCtrl = TextEditingController();
                            final sonuc = await showDialog<String?>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                title: const Row(
                                  children: [
                                    Icon(Icons.person_remove_rounded, color: Color(0xFFEF4444)),
                                    SizedBox(width: 8),
                                    Text('Hesabı Kalıcı Sil'),
                                  ],
                                ),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Üyelik hesabınız, bulut yedeğiniz ve tüm profil kayıtlarınız kalıcı olarak silinecek. Bu işlem geri alınamaz.',
                                      style: TextStyle(fontSize: 13.5, height: 1.45),
                                    ),
                                    if (sifreGerekli) ...[
                                      const SizedBox(height: 14),
                                      TextField(
                                        controller: sifreCtrl,
                                        obscureText: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Güvenlik için mevcut şifreniz',
                                          prefixIcon: Icon(Icons.lock_outline_rounded, size: 18),
                                          border: OutlineInputBorder(),
                                          isDense: true,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx, null),
                                    child: const Text('Vazgeç'),
                                  ),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC2626),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () {
                                      if (sifreGerekli && sifreCtrl.text.trim().isEmpty) {
                                        ScaffoldMessenger.of(dCtx).showSnackBar(
                                          const SnackBar(
                                            content: Text('Lütfen mevcut şifrenizi girin.'),
                                          ),
                                        );
                                        return;
                                      }
                                      Navigator.pop(dCtx, sifreGerekli ? sifreCtrl.text.trim() : '__OK__');
                                    },
                                    icon: const Icon(Icons.verified_user_outlined, size: 16),
                                    label: const Text('Doğrula ve Sil'),
                                  ),
                                ],
                              ),
                            );
                            sifreCtrl.dispose();
                            if (sonuc == null) return;
                            final eskiUid = FirebaseAuth.instance.currentUser?.uid;
                            final hata = await FirebaseCanliServisi.hesabiKaliciSil(
                              sifre: sonuc == '__OK__' ? null : sonuc,
                            );
                            if (hata == null) {
                              await FirebaseCanliServisi.yerelHesapOnbelleginiTemizle(
                                eskiUid: eskiUid,
                              );
                              await FirebaseCanliServisi.baslat();
                              if (!mounted) return;
                              await _yukle();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Hesabınız ve tüm bulut kayıtlarınız kalıcı olarak silindi.'),
                                  ),
                                );
                              }
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(hata)),
                              );
                            }
                          },
                          icon: const Icon(Icons.person_remove_rounded, size: 18),
                          label: const Text('Hesabı Sil'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dikeyAyrac(ColorScheme cs) => Container(
        width: 1,
        height: 28,
        color: cs.outlineVariant.withValues(alpha: 0.35),
      );

  Widget _kompaktStat(BuildContext context, IconData ikon, String deger, String etiket) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 16, color: const Color(0xFFE5C158)),
          const SizedBox(height: 3),
          Text(
            deger,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          Text(
            etiket,
            style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  List<_RozetDurum> _kademeliRozetler() {
    return [
      _RozetDurum(
        ad: 'Namaz İstikrarı',
        kisaAd: 'Namaz',
        ikon: Icons.local_fire_department_rounded,
        mevcut: _seriGun,
        bronz: 7,
        gumus: 21,
        altin: 40,
        birim: 'gün seri',
      ),
      _RozetDurum(
        ad: 'Zikir Ehli',
        kisaAd: 'Zikir',
        ikon: Icons.fingerprint,
        mevcut: _toplamZikir,
        bronz: 1000,
        gumus: 5000,
        altin: 10000,
        birim: 'zikir',
      ),
      _RozetDurum(
        ad: "Kur'an Dostu",
        kisaAd: "Kur'an",
        ikon: Icons.menu_book_rounded,
        mevcut: _sonMushafSayfa > 1 ? _sonMushafSayfa : 0,
        bronz: 20,
        gumus: 100,
        altin: 604,
        birim: 'sayfa',
      ),
      _RozetDurum(
        ad: 'Tavaf & Umre',
        kisaAd: 'Tavaf',
        ikon: Icons.loop_rounded,
        mevcut: _toplamTavaf,
        bronz: 3,
        gumus: 10,
        altin: 25,
        birim: 'tavaf',
      ),
      _RozetDurum(
        ad: 'Cami Gönüllüsü',
        kisaAd: 'Cami',
        ikon: Icons.mosque_rounded,
        mevcut: _katilinanCamiler.length,
        bronz: 2,
        gumus: 4,
        altin: 7,
        birim: 'cami',
      ),
      _RozetDurum(
        ad: 'Dua Defteri',
        kisaAd: 'Dua',
        ikon: Icons.auto_stories_rounded,
        mevcut: _duaDefteri.length,
        bronz: 5,
        gumus: 15,
        altin: 30,
        birim: 'dua',
      ),
    ];
  }

  void _rozetlerDetaySheetAc(List<_RozetDurum> rozetler) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.workspace_premium_rounded, color: Color(0xFFE5C158), size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Manevi Rozetler & Hedefler',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Rozetler düzenli ibadetle kademeli (Bronz → Gümüş → Altın) açılır.',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              ...rozetler.map((r) {
                final seviyeAd = r.seviye == 3
                    ? 'Altın'
                    : (r.seviye == 2 ? 'Gümüş' : (r.seviye == 1 ? 'Bronz' : 'Kilitli'));
                final renk = r.seviye == 3
                    ? const Color(0xFFFFD54F)
                    : (r.seviye == 2
                        ? const Color(0xFFCBD5E1)
                        : (r.seviye == 1 ? const Color(0xFFD99B66) : cs.onSurfaceVariant));
                final hedef = r.sonrakiHedef;
                final oran = hedef > 0 ? (r.mevcut / hedef).clamp(0.0, 1.0) : 1.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: renk.withValues(alpha: 0.16),
                        child: Icon(r.ikon, size: 17, color: renk),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.ad,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                ),
                                Text(
                                  '$seviyeAd • ${r.mevcut}/$hedef ${r.birim}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: renk,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: oran,
                                minHeight: 5,
                                backgroundColor: cs.surfaceContainerHighest,
                                color: r.seviye > 0 ? renk : const Color(0xFFE5C158),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rozetChip(BuildContext context, String ad, IconData ikon, bool acik) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: acik
            ? const Color(0xFFE5C158).withValues(alpha: 0.16)
            : cs.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: acik
              ? const Color(0xFFE5C158).withValues(alpha: 0.65)
              : cs.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ikon,
            size: 14,
            color: acik ? const Color(0xFFE5C158) : cs.onSurfaceVariant,
          ),
          const SizedBox(width: 5),
          Text(
            ad,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: acik ? FontWeight.w800 : FontWeight.w500,
              color: acik ? cs.onSurface : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statKutu(
    BuildContext context,
    String etiket,
    String deger,
    IconData ikon,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: HuzurKart(
        child: Column(
          children: [
            Icon(ikon, color: cs.primary, size: 22),
            const SizedBox(height: 4),
            Text(
              deger,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Text(
              etiket,
              style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
/// Tam ekran, sade ve güvenli Huzur Vakti Üyelik Kaydı & Giriş Sayfası.
/// Kullanım Koşulları + 6698 sayılı KVKK Aydınlatma Metni + Şifre Sıfırlama + E-posta Doğrulama + Bulut Geri Yükleme içerir.
class UyelikEkrani extends StatefulWidget {
  final bool baslangicKayitModu;
  const UyelikEkrani({super.key, this.baslangicKayitModu = true});

  static const String kullanimKosullariMetni = '''
HUZUR VAKTİ KULLANIM KOŞULLARI, CAMİ FORUMU SÖZLEŞMESİ VE KVKK AYDINLATMA METNİ

Son Güncelleme: 29 Aralık 2026
Uygulama & Veri Sorumlusu: Aspar — Huzur Vakti (Resmî İletişim: aspardeveloper@gmail.com)

1. HİZMETİN NİTELİĞİ VE TARAFLAR
Huzur Vakti; tamamen ücretsiz ve reklamsız bir İslami yaşam, namaz vakitleri, Kur'an-ı Kerim ve mahalle cami topluluğu uygulamasıdır. Cami Forumu'na üye olan veya forumu kullanan her kullanıcı işbu sözleşmenin tüm maddelerini peşinen kabul etmiş sayılır.

2. BULUT ALTYAPISI VE VERİ GÜVENLİĞİ (GOOGLE FİREBASE)
• Üyelik kimlik doğrulaması, profil kayıtları, forum mesajları, şikâyet ve moderasyon kayıtları; Google LLC tarafından sağlanan Google Firebase / Cloud Firestore bulut altyapısı üzerinde şifreli HTTPS/TLS bağlantılarıyla saklanır.
• Google LLC bu kapsamda teknik bulut barındırma altyapısını sağlar; uygulamanın içerik yönetimi ve veri sorumluluğu Aspar'a aittir.
• Verileriniz hiçbir koşulda reklam şirketlerine satılmaz veya ticari amaçla üçüncü kişilere aktarılmaz.

3. KESİN YASAK İÇERİKLER VE SIFIR TOLERANS KURALLARI
Cami Forumu yalnızca mahalle cami duyuruları, ibadet dayanışması ve seviyeli dini paylaşım içindir. Aşağıdaki içerik ve faaliyetler KESİNLİKLE YASAKTIR:
• Her türlü tarikat, izinsiz oluşum, örgütlenme, gizli toplantı çağrısı veya Telegram, WhatsApp, Discord, Signal vb. harici grup/kanal davet linkleri;
• IBAN, Papara, kripto cüzdan adresi paylaşımı, izinsiz bağış/yardım/para toplama, ticari reklam, bahis ve dolandırıcılık girişimleri;
• Türkiye Cumhuriyeti Kanunları (TCK ve 5651 sayılı Kanun) kapsamında suç teşkil eden her türlü paylaşım: terör veya suç örgütü propagandası, halkı kin ve düşmanlığa tahrik, nefret söylemi, tehdit, hakaret, küfür, +18/müstehcen içerik, çocukların güvenliğini tehlikeye atan paylaşımlar;
• Siyasi propaganda, mezhep/grup çatışması körükleyici ifadeler ve başkalarına ait kişisel verilerin (T.C. kimlik, telefon, adres, fotoğraf vb.) izinsiz ifşası.

4. HUKUKİ VE CEZAİ SORUMLULUK (5651 SAYILI KANUN)
• Cami Forumu'nda paylaşılan her mesaj, yorum ve içerikten hukuki ve cezai olarak YALNIZCA paylaşımı yapan kullanıcı bizzat sorumludur.
• Geliştirici (Aspar) ve yöneticiler, kullanıcıların hukuka aykırı beyanlarından sorumlu tutulamaz; kural dışı içerikleri önceden bildirim yapmaksızın derhâl kaldırma hakkını saklı tutar.
• Suç şüphesi taşıyan, kamu güvenliğini tehdit eden veya ağır hukuk ihlali içeren durumlarda ve Türkiye Cumhuriyeti yargı organları, Cumhuriyet Başsavcılıkları, BTK veya yetkili kolluk kuvvetlerinin usulüne uygun resmî taleplerinde; ilgili hesap, zaman damgası ve içerik kayıtları yasal zorunluluk gereği yetkili makamlarla paylaşılabilir.

5. DENETİM, 3 AŞAMALI İHTAR VE KALICI ENGELLEME (BAN)
• Sistem otomatik güvenlik filtreleri ve yetkili moderatörler tarafından denetlenir.
• Kural ihlalinde kullanıcıya resmî uyarı (ihtar) bildirimi gönderilir; tekrarı hâlinde 3. ihtarda hesap otomatik olarak kalıcı banlanır ve forum erişimi kapatılır. Ağır ihlallerde (suç, dolandırıcılık, izinsiz örgütlenme vb.) ihtar beklenmeksizin hesap anında kalıcı olarak kapatılır.
• Forum ekranında mahremiyet gereği ekran görüntüsü/ekran kaydı engeli uygulanır ve özel mesajlaşma (DM) kapalıdır.

6. 6698 SAYILI KVKK AYDINLATMA METNİ VE HAKLARINIZ
• İşlenen Veriler: E-posta adresi, görünen ad, katılınan camiler, forum mesajları, moderasyon/ihtar kayıtları ve isteğe bağlı bulut ibadet yedeği.
• Haklarınız: 6698 sayılı KVKK'nın 11. maddesi gereğince verilerinize erişme, düzeltme ve kalıcı olarak silinmesini talep etme hakkına sahipsiniz. Uygulama içinden Profilim > Hesabı Sil adımından veya aspardeveloper@gmail.com adresine başvurarak hesabınızı ve tüm kayıtlarınızı kalıcı olarak sildirebilirsiniz (yasal saklama yükümlülüğü doğuran adli kayıtlar hariç).
''';

  static Future<void> sozlesmeDialogGoster(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.gavel_rounded, color: Color(0xFF0E7A61), size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kullanım Koşulları & KVKK',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: const SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              kullanimKosullariMetni,
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Okudum, Kapat'),
          ),
        ],
      ),
    );
  }

  @override
  State<UyelikEkrani> createState() => _UyelikEkraniState();
}

class _UyelikEkraniState extends State<UyelikEkrani> {
  late bool _kayitModu;
  final _adCtrl = TextEditingController();
  final _epostaCtrl = TextEditingController();
  final _sifreCtrl = TextEditingController();
  final _sifreTekrarCtrl = TextEditingController();

  bool _sifreGizli = true;
  bool _sozlesmeOnay = false;
  bool _islemde = false;
  bool _dogrulamaBekliyor = false;
  String? _hataMesaji;
  String? _bilgiMesaji;

  @override
  void initState() {
    super.initState();
    _kayitModu = widget.baslangicKayitModu;
    final u = FirebaseAuth.instance.currentUser;
    if (u != null && !u.isAnonymous && !u.emailVerified) {
      _epostaCtrl.text = u.email ?? '';
      _dogrulamaBekliyor = true;
      _bilgiMesaji =
          'Doğrulama bağlantısı ${u.email ?? "e-posta"} adresine gönderildi. Gelen kutunuzu (veya spam/gereksiz klasörünü) kontrol edip bağlantıya tıkladıktan sonra aşağıdan onaylayın.';
    }
  }

  @override
  void dispose() {
    _adCtrl.dispose();
    _epostaCtrl.dispose();
    _sifreCtrl.dispose();
    _sifreTekrarCtrl.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    final ad = _adCtrl.text.trim();
    final mail = _epostaCtrl.text.trim();
    final sifre = _sifreCtrl.text.trim();
    final sifreTekrar = _sifreTekrarCtrl.text.trim();

    if (_kayitModu && ad.length < 3) {
      setState(() => _hataMesaji = 'Lütfen en az 3 harfli bir ad soyad veya görünen isim girin.');
      return;
    }
    if (_kayitModu) {
      final adKontrol = ModerasyonServisi.kontrolEt(ad, hizKontrolu: false);
      if (!adKontrol.izinli) {
        setState(() => _hataMesaji = adKontrol.sebep ?? 'Seçilen isim topluluk kurallarına aykırı.');
        return;
      }
    }
    if (!mail.contains('@') || !mail.contains('.')) {
      setState(() => _hataMesaji = 'Lütfen geçerli bir e-posta adresi girin.');
      return;
    }
    if (sifre.length < 6) {
      setState(() => _hataMesaji = 'Şifreniz en az 6 karakter olmalıdır.');
      return;
    }
    if (_kayitModu && sifre != sifreTekrar) {
      setState(() => _hataMesaji = 'Girdiğiniz şifreler birbiriyle eşleşmiyor.');
      return;
    }
    if (_kayitModu && !_sozlesmeOnay) {
      setState(() => _hataMesaji = 'Üyelik oluşturmak için Kullanım Koşulları ve KVKK metnini onaylamalısınız.');
      return;
    }

    setState(() {
      _islemde = true;
      _hataMesaji = null;
      _bilgiMesaji = null;
    });

    try {
      if (!FirebaseCanliServisi.hazir) {
        await FirebaseCanliServisi.baslat();
      }
      UserCredential cred;
      if (_kayitModu) {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: mail,
          password: sifre,
        );
        await FirebaseAuth.instance.setLanguageCode('tr');
      await cred.user?.sendEmailVerification();
        await FirebaseCanliServisi.kullaniciProfiliKaydet(
          kullaniciAdi: ad,
          cinsiyet: 'belirtilmedi',
        );
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cami_forum_kullanici_adi_v1', ad);
        await prefs.setBool('cami_forum_kvkk_v1', true);
        await FirebaseCanliServisi.bulutVerileriniYedekle();
        if (mounted) {
          setState(() {
            _dogrulamaBekliyor = true;
            _bilgiMesaji =
                'Üyeliğiniz oluşturuldu! Doğrulama bağlantısı $mail adresine gönderildi. Bağlantıya tıkladıktan sonra "Doğrulamayı Kontrol Et" düğmesine basın.';
          });
        }
      } else {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: mail,
          password: sifre,
        );
        await FirebaseCanliServisi.bulutVerileriniGeriYukle();
        if (cred.user?.emailVerified == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Hoş geldiniz! Hesabınız ve bulut kayıtlarınız geri yüklendi.'),
              ),
            );
            Navigator.pop(context, true);
          }
        } else {
          if (mounted) {
            setState(() {
              _dogrulamaBekliyor = true;
              _bilgiMesaji =
                  'Giriş yapıldı ancak e-posta adresiniz henüz doğrulanmamış. $mail gelen kutusundaki doğrulama bağlantısına tıklayıp aşağıdan kontrol edin.';
            });
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _hataMesaji = FirebaseCanliServisi.turkceHata(e));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _hataMesaji = FirebaseCanliServisi.turkceHata(e));
      }
    } finally {
      if (mounted) setState(() => _islemde = false);
    }
  }

  Future<void> _dogrulamaKontrolEt() async {
    setState(() {
      _islemde = true;
      _hataMesaji = null;
    });
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final u = FirebaseAuth.instance.currentUser;
      if (u != null) {
        try {
          await u.getIdToken(true);
        } catch (_) {}
      }
      if (u != null && u.emailVerified) {
        try {
          await FirebaseFirestore.instance
              .collection('kullanicilar')
              .doc(u.uid)
              .set({'epostaDogrulandi': true}, SetOptions(merge: true));
        } catch (_) {}
        await FirebaseCanliServisi.bulutVerileriniGeriYukle();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('E-posta doğrulandı! Hesabınız kullanıma hazır.'),
            ),
          );
          Navigator.pop(context, true);
        }
      } else if (mounted) {
        setState(() {
          _hataMesaji =
              'E-posta henüz doğrulanmamış görünüyor. Gelen kutunuzdaki bağlantıya tıkladıktan birkaç saniye sonra tekrar deneyin.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _hataMesaji = FirebaseCanliServisi.turkceHata(e));
    } finally {
      if (mounted) setState(() => _islemde = false);
    }
  }

  Future<void> _sifremiUnuttum() async {
    final mail = _epostaCtrl.text.trim().toLowerCase();
    if (!mail.contains('@') || !mail.contains('.')) {
      setState(() => _hataMesaji = 'Şifre sıfırlama bağlantısı için önce e-posta adresinizi yazın.');
      return;
    }
    setState(() {
      _islemde = true;
      _hataMesaji = null;
    });
    try {
      await FirebaseAuth.instance.setLanguageCode('tr');
      await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
      if (mounted) {
        setState(() {
          _bilgiMesaji =
              'Türkçe şifre sıfırlama bağlantısı $mail adresine gönderildi. Gelen kutunuzda görünmezse Gereksiz (Spam) klasörünü de kontrol edin.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _hataMesaji = FirebaseCanliServisi.turkceHata(e));
    } finally {
      if (mounted) setState(() => _islemde = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _kayitModu ? 'Üyelik Oluştur' : 'Giriş Yap',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            // Üst Karşılama Kartı
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF0B3B2E), Color(0xFF134E3D)]
                      : const [Color(0xFF0E6B53), Color(0xFF14876A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.mosque_rounded, color: Color(0xFFE5C158), size: 28),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Huzur Vakti Üyelik',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tamamen ücretsiz ve reklamsız. Üye olduğunuz camiler, zikirleriniz, kaza namazlarınız ve dua notlarınız bulutta güvenle saklanır.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Giriş / Yeni Hesap Seçici
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _kayitModu = true;
                        _hataMesaji = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: _kayitModu ? cs.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Yeni Hesap Oluştur',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: _kayitModu ? cs.onPrimary : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _kayitModu = false;
                        _hataMesaji = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: !_kayitModu ? cs.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Giriş Yap',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: !_kayitModu ? cs.onPrimary : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (_hataMesaji != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFB91C1C).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFB91C1C).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _hataMesaji!,
                        style: const TextStyle(fontSize: 12.5, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (_bilgiMesaji != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E7A61).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF0E7A61).withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.mark_email_read_rounded, color: Color(0xFF0E7A61), size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _bilgiMesaji!,
                            style: const TextStyle(fontSize: 12.5, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                    if (_dogrulamaBekliyor) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _islemde ? null : _dogrulamaKontrolEt,
                              icon: const Icon(Icons.verified_rounded, size: 18),
                              label: const Text('Doğrulamayı Kontrol Et'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _islemde
                                ? null
                                : () async {
                                    try {
                                      await FirebaseAuth.instance.currentUser
                                          ?.sendEmailVerification();
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Doğrulama bağlantısı tekrar gönderildi.'),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        setState(() => _hataMesaji =
                                            FirebaseCanliServisi.turkceHata(e));
                                      }
                                    }
                                  },
                            child: const Text('Tekrar Gönder'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (_kayitModu) ...[
              TextField(
                controller: _adCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Ad Soyad / Görünen İsim',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              controller: _epostaCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'E-posta Adresi',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _sifreCtrl,
              obscureText: _sifreGizli,
              decoration: InputDecoration(
                labelText: 'Şifre (en az 6 karakter)',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(
                    _sifreGizli
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _sifreGizli = !_sifreGizli),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),

            if (_kayitModu) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _sifreTekrarCtrl,
                obscureText: _sifreGizli,
                decoration: InputDecoration(
                  labelText: 'Şifre Tekrar',
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _sozlesmeOnay
                        ? cs.primary.withValues(alpha: 0.6)
                        : cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckboxListTile(
                      value: _sozlesmeOnay,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Kullanım Koşulları, Topluluk Kuralları ve 6698 sayılı KVKK Aydınlatma Metnini okudum, onaylıyorum.',
                        style: TextStyle(fontSize: 12.5, height: 1.35),
                      ),
                      onChanged: (v) => setState(() => _sozlesmeOnay = v ?? false),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => UyelikEkrani.sozlesmeDialogGoster(context),
                        icon: const Icon(Icons.article_outlined, size: 17),
                        label: const Text('Sözleşme & KVKK Metnini Oku'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _islemde ? null : _sifremiUnuttum,
                  child: const Text('Şifremi Unuttum'),
                ),
              ),
            ],

            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _islemde ? null : _gonder,
                icon: _islemde
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(_kayitModu ? Icons.how_to_reg_rounded : Icons.login_rounded),
                label: Text(
                  _kayitModu ? 'Üyelik Oluştur & E-posta Doğrula' : 'Giriş Yap',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RozetDurum {
  final String ad;
  final String kisaAd;
  final IconData ikon;
  final int mevcut;
  final int bronz;
  final int gumus;
  final int altin;
  final String birim;

  const _RozetDurum({
    required this.ad,
    required this.kisaAd,
    required this.ikon,
    required this.mevcut,
    required this.bronz,
    required this.gumus,
    required this.altin,
    required this.birim,
  });

  int get seviye {
    if (mevcut >= altin) return 3;
    if (mevcut >= gumus) return 2;
    if (mevcut >= bronz) return 1;
    return 0;
  }

  int get sonrakiHedef {
    if (mevcut < bronz) return bronz;
    if (mevcut < gumus) return gumus;
    return altin;
  }
}
