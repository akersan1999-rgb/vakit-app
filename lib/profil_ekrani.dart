import 'dart:io';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_canli_servisi.dart';
import 'hata_rapor_servisi.dart';
import 'tema.dart';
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
  int _toplamTavaf = 0;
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
      _otomatikAksamKoyu = p.getBool('otomatik_aksam_koyu_v1') ?? false;
      _toplamZikir = p.getInt('zikir_toplam') ?? 0;
      _sonMushafSayfa = p.getInt('mushaf_son_sayfa') ?? 1;
      _toplamTavaf = p.getInt('tavaf_toplam_v1') ?? 0;
      final authTel = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
      _telefonDogrulandi = (profil?['telefonDogrulandi'] == true) || authTel.isNotEmpty;
      _telefon = _telefonDogrulandi
          ? (authTel.isNotEmpty ? authTel : (profil?['telefon'] ?? '').toString())
          : '';
      _katilinanCamiler = p.getStringList('cami_forum_katilinanlar_v1') ?? [];
      _kapakIndex = (p.getInt('profil_kapak_index') ?? 0).clamp(0, _kapaklar.length - 1);
      _avatarGorsel = p.getString('profil_avatar_gorsel') ?? '';
      _duaDefteri = defter;
    });
  }

  Future<void> _profiliKaydet() async {
    final ad = _adCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil bilgileriniz kaydedildi.')),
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
    final user = FirebaseAuth.instance.currentUser;
    final eposta = (user != null && !user.isAnonymous) ? (user.email ?? '') : '';
    final yoneticiMi = _rol == 'bas_yonetici' ||
        _rol == 'yonetici' ||
        FirebaseCanliServisi.kurucuMu(eposta);
    final basHarf =
        _adCtrl.text.trim().isNotEmpty ? _adCtrl.text.trim()[0].toUpperCase() : 'H';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profilim & Hesabım',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Üst Profil Başlık Kartı (Kapak Görseli + Özelleştirilebilir Profil Fotoğrafı)
          HuzurKart(
            vurgulu: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                      child: SizedBox(
                        height: 108,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(_kapaklar[_kapakIndex], fit: BoxFit.cover),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x22061C16), Color(0xBB061C16)],
                                ),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: IconButton.filledTonal(
                                tooltip: 'Kapak Görselini Değiştir',
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xAA061C16),
                                  foregroundColor: const Color(0xFFE5C158),
                                ),
                                onPressed: () async {
                                  setState(() => _kapakIndex = (_kapakIndex + 1) % _kapaklar.length);
                                  final p = await SharedPreferences.getInstance();
                                  await p.setInt('profil_kapak_index', _kapakIndex);
                                },
                                icon: const Icon(Icons.photo_library_rounded, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -34,
                      child: GestureDetector(
                        onTap: () async {
                          final urlCtrl = TextEditingController(
                            text: _avatarGorsel.startsWith('https://') ? _avatarGorsel : '',
                          );
                          final sec = await showModalBottomSheet<String>(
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
                                    'Profil Görseli Seç',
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
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: urlCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Özel Profil Fotoğrafı URL (https://...)',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, urlCtrl.text.trim()),
                                    child: const Text('Kaydet'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (sec != null) {
                            setState(() => _avatarGorsel = sec);
                            final p = await SharedPreferences.getInstance();
                            await p.setString('profil_avatar_gorsel', sec);
                          }
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFE5C158),
                              ),
                              child: CircleAvatar(
                            radius: 36,
                            backgroundColor: _avatarRenkleri[_avatarRenkIndex],
                            backgroundImage: _avatarGorsel.startsWith('file:')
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
                                      fontSize: 28,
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
                                  border: Border.all(
                                    color: const Color(0xFF071A15),
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 14,
                                  color: Color(0xFF071A15),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 42),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                const SizedBox(height: 10),
                const Text(
                  'السَّلَامُ عَلَيْكُمْ',
                  style: TextStyle(
                    fontSize: 16,
                    color: HuzurTema.altin,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _adCtrl.text.trim().isEmpty ? 'Misafir Kullanıcı' : _adCtrl.text.trim(),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (eposta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    eposta,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(
                      avatar: Icon(
                        yoneticiMi ? Icons.verified_user_rounded : Icons.person_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _rol == 'bas_yonetici'
                            ? 'Baş Yönetici'
                            : (_rol == 'yonetici'
                                ? 'Yetkili Alt Yönetici'
                                : (_yazmaIzni ? 'Onaylı Üye' : 'Cemaat Üyesi')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Avatar renk seçici
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_avatarRenkleri.length, (i) {
                    final secili = _avatarRenkIndex == i;
                    return GestureDetector(
                      onTap: () => setState(() => _avatarRenkIndex = i),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        width: secili ? 28 : 22,
                        height: secili ? 28 : 22,
                        decoration: BoxDecoration(
                          color: _avatarRenkleri[i],
                          shape: BoxShape.circle,
                          border: secili
                              ? Border.all(color: HuzurTema.altinParlak, width: 2.5)
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Yetkili Yönetici / Alt Yönetici Doğrudan Panel Girişi
          if (yoneticiMi) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0B3D2E), Color(0xFF145944)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: HuzurTema.altinParlak.withValues(alpha: 0.6)),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: HuzurTema.altinParlak,
                  size: 30,
                ),
                title: Text(
                  _rol == 'bas_yonetici'
                      ? 'Baş Yönetici Paneli'
                      : 'Yetkili Yönetici Paneli',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  _rol == 'bas_yonetici'
                      ? 'Tüm Sistem, Bildirimler, Forum & Yetkiler'
                      : 'Üye Onayı & Forum Moderasyonu',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: HuzurTema.altinParlak,
                  size: 18,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const YoneticiPaneliEkrani()),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),
          // İbadet İstatistik Özeti
          Row(
            children: [
              _statKutu(context, 'Zikir', '$_toplamZikir', Icons.fingerprint),
              const SizedBox(width: 8),
              _statKutu(context, 'Mushaf', 'S.$_sonMushafSayfa', Icons.menu_book_rounded),
              const SizedBox(width: 8),
              _statKutu(context, 'Tavaf', '$_toplamTavaf', Icons.loop_rounded),
            ],
          ),

          const SizedBox(height: 14),
          // Kişiselleştirme Formu
          HuzurKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Hesap Bilgilerim',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _adCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Görünen Ad / Kullanıcı Adı',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bioCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Hakkımda / Mahalle (İsteğe Bağlı)',
                    prefixIcon: Icon(Icons.edit_note_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cinsiyet (İsteğe Bağlı)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'belirtilmedi', label: Text('Belirtme')),
                    ButtonSegment(value: 'erkek', label: Text('Erkek')),
                    ButtonSegment(value: 'hanim', label: Text('Hanım')),
                  ],
                  selected: {_cinsiyet},
                  onSelectionChanged: (v) => setState(() => _cinsiyet = v.first),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _otomatikAksamKoyu,
                  onChanged: (v) async {
                    setState(() => _otomatikAksamKoyu = v);
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('otomatik_aksam_koyu_v1', v);
                    widget.onTemaDegisti?.call();
                  },
                  title: const Text(
                    'Güneş Batınca Otomatik Koyu Tema',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Akşam vaktinden sonra göz yormayan Zümrüt & Altın gece temasına geçer.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _profiliKaydet,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Profili Kaydet'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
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
                            : 'Doğrulama bekleniyor'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    _telefonDogrulandi
                        ? Icons.verified_rounded
                        : Icons.phone_disabled_rounded,
                    color: _telefonDogrulandi
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                  title: const Text('Telefon Doğrulaması (SMS)'),
                  subtitle: Text(
                    _telefonDogrulandi
                        ? 'SMS ile doğrulandı (Forumda gizli tutulur)'
                        : 'SMS onayı olmadan kaydedilmez • Cami Forumu için zorunlu',
                  ),
                  trailing: TextButton(
                    onPressed: _telefonSmsDogrulamaSheetAc,
                    child: Text(_telefonDogrulandi ? 'Değiştir' : 'Doğrula'),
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
                        ? 'Baş Yönetici (Tam Yetkili)'
                        : _rol == 'yonetici'
                            ? 'Alt Yönetici (Forum Yetkilisi)'
                            : _yazmaIzni
                                ? 'Alt Yönetici tarafından kabul edildi • Tüm kanallar açık'
                                : 'Yönetici onayı bekleniyor • Onay öncesi kanallar kapalıdır',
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
                    'Gizlilik Garantisi: E-posta ve telefon bilgileriniz yalnızca doğrulama amaçlıdır; Cami Forumu\'nda yalnızca Kullanıcı Adınız görünür.',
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
                          await p.setStringList('cami_forum_katilinanlar_v1', _katilinanCamiler);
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
                    'Oturumunuz cihazınızda sabit kalır; dilediğiniz zaman çıkış yapabilir veya hesabınızı kalıcı olarak silebilirsiniz.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            final p = await SharedPreferences.getInstance();
                            await p.remove('cami_forum_rol_v1');
                            await p.remove('cami_forum_yazma_izni_v1');
                            await p.remove('cami_forum_susturuldu_v1');
                            await FirebaseCanliServisi.baslat();
                            if (!mounted) return;
                            await _yukle();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Oturum kapatıldı.'),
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
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFB91C1C),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final onay = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Hesabı Kalıcı Sil'),
                                content: const Text(
                                  'Üyelik hesabınız ve profil kaydınız kalıcı olarak silinecek. Bu işlem geri alınamaz. Devam etmek istiyor musunuz?',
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
                                    child: const Text('Evet, Hesabı Sil'),
                                  ),
                                ],
                              ),
                            );
                            if (onay != true) return;
                            final hata =
                                await FirebaseCanliServisi.hesabiKaliciSil();
                            if (hata == null) {
                              final p = await SharedPreferences.getInstance();
                              await p.remove('cami_forum_kullanici_adi_v1');
                              await p.remove('cami_forum_rol_v1');
                              await p.remove('cami_forum_yazma_izni_v1');
                              await p.remove('cami_forum_susturuldu_v1');
                              await p.remove('profil_bio_v1');
                              await p.remove('profil_cinsiyet_v1');
                              await FirebaseCanliServisi.baslat();
                              if (!mounted) return;
                              await _yukle();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Hesabınız kalıcı olarak silindi.'),
                                  ),
                                );
                              }
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(hata)),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_forever_rounded, size: 18),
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
