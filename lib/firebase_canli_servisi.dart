import 'dart:math' as math;
import 'moderasyon_servisi.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Huzur Vakti canlı Firebase servisi (Cami Forumu + Geri Bildirim / Hata Raporları + Yönetici Paneli).
/// Tüm veriler Firebase Console -> Firestore Database üzerinden ve uygulama içi Yönetici Paneli'nden canlı izlenir:
/// - `geri_bildirimler`: Uygulama içi hata ve öneri bildirimleri
/// - `camiler/{camiId}/mesajlar`: Gerçek zamanlı Cami Forumu mesajları
/// - `sikayetler`: Kullanıcı şikayet kayıtları
class FirebaseCanliServisi {
  static bool get hazir => Firebase.apps.isNotEmpty;

  /// Kullanıcının gerçek (anonim olmayan) ve e-postası doğrulanmış hesabı var mı?
  static bool get dogrulanmisKullanici {
    if (!hazir) return false;
    final u = FirebaseAuth.instance.currentUser;
    return u != null && !u.isAnonymous && u.emailVerified;
  }

  static String? get kullaniciEposta {
    if (!hazir) return null;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return null;
    return u.email;
  }

  static Future<void> baslat() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      try {
        await FirebaseAuth.instance.setLanguageCode('tr');
      } catch (_) {}
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
    } catch (_) {
      // Çevrimdışı veya test ortamında uygulamanın açılışını engellemez.
    }
  }

  static String _slug(String camiAdi) {
    final s = camiAdi
        .toLowerCase()
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return s.isEmpty ? 'genel_cami' : s;
  }

  /// Kullanıcı geri bildirimini doğrudan Firestore `geri_bildirimler` koleksiyonuna kaydeder.
  static Future<bool> geriBildirimGonder({
    required String aciklama,
    required String surum,
    required List<String> sonLoglar,
    bool onemli = false,
    String eposta = '',
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonim';
      await FirebaseFirestore.instance.collection('geri_bildirimler').add({
        'uid': uid,
        'surum': surum,
        'aciklama': aciklama,
        'onemli': onemli,
        'eposta': eposta.trim(),
        'loglar': sonLoglar.take(5).toList(),
        'durum': 'yeni',
        'tarih': FieldValue.serverTimestamp(),
        'istemciTarih': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Yönetici için tüm geri bildirimlerin canlı akışı (en yeniden eskiye).
  static Stream<List<Map<String, dynamic>>> tumGeriBildirimlerAkisi() {
    if (!hazir) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('geri_bildirimler')
        .orderBy('istemciTarih', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(),
        );
  }

  /// Geri bildirim durumunu günceller ('yeni' | 'cozuldu').
  static Future<bool> geriBildirimDurumGuncelle(
    String docId,
    String durum,
  ) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      await FirebaseFirestore.instance
          .collection('geri_bildirimler')
          .doc(docId)
          .update({'durum': durum});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Geri bildirim kaydını siler.
  static Future<bool> geriBildirimSil(String docId) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      await FirebaseFirestore.instance
          .collection('geri_bildirimler')
          .doc(docId)
          .delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Seçili cami odasının canlı mesaj akışını döndürür.
  static Stream<List<Map<String, dynamic>>> camiMesajlariAkisi(
    String camiAdi, {
    String bolum = 'genel',
  }) {
    if (!hazir) return const Stream.empty();
    final camiId = _slug(camiAdi);
    return FirebaseFirestore.instance
        .collection('camiler')
        .doc(camiId)
        .collection('mesajlar')
        .orderBy('istemciMs', descending: false)
        .limitToLast(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, 'yol': d.reference.path, ...d.data()})
              .where((m) => m['durum'] != 'engellendi')
              .toList(),
        );
  }

  /// Yönetici için TÜM cami odalarındaki mesajların canlı akışı.
  static Stream<List<Map<String, dynamic>>> tumForumMesajlariAkisi() {
    if (!hazir) return const Stream.empty();
    return FirebaseFirestore.instance
        .collectionGroup('mesajlar')
        .orderBy('istemciMs', descending: true)
        .limit(120)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, 'yol': d.reference.path, ...d.data()})
              .toList(),
        );
  }

  /// Cami Forumu mesajını doğrudan Firestore'a yazar (yanıt ve rol bilgisi dahil).
  static Future<bool> camiMesajiGonder({
    required String camiAdi,
    required String yazarAd,
    required String metin,
    String kategori = 'Sohbet',
    String bolum = 'genel',
    String yazarRol = 'Üye',
    String? yanitYazar,
    String? yanitOzet,
    String? yanitHedefUid,
    String? yazarAvatar,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonim';
      final temizBolum = bolum;
      final camiId = _slug(camiAdi);
      await FirebaseFirestore.instance
          .collection('camiler')
          .doc(camiId)
          .collection('mesajlar')
          .add({
        'camiAdi': camiAdi,
        'bolum': temizBolum,
        'yazarUid': uid,
        'yazarAd': yazarAd,
        'yazarRol': yazarRol,
        'metin': metin,
        'kategori': kategori,
        if (yanitYazar != null && yanitYazar.isNotEmpty) 'yanitYazar': yanitYazar,
        if (yanitOzet != null && yanitOzet.isNotEmpty) 'yanitOzet': yanitOzet,
        if (yanitHedefUid != null && yanitHedefUid.isNotEmpty)
          'yanitHedefUid': yanitHedefUid,
        if (yazarAvatar != null && yazarAvatar.startsWith('assets/'))
          'yazarAvatar': yazarAvatar,
        'duzenlendi': false,
        'sabitlendi': false,
        'durum': 'yayinda',
        'istemciMs': DateTime.now().millisecondsSinceEpoch,
        'tarih': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının kendi mesajını düzenler ve `duzenlendi: true` olarak işaretler.
  static Future<bool> mesajDuzenle({
    required String docYol,
    required String yeniMetin,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir || docYol.isEmpty || yeniMetin.trim().isEmpty) return false;
      await FirebaseFirestore.instance.doc(docYol).update({
        'metin': yeniMetin.trim(),
        'duzenlendi': true,
        'duzenlenmeMs': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Yönetici tarafından önemli mesajı kanalın üstüne sabitler veya sabitlemeyi kaldırır.
  static Future<bool> mesajSabitle({
    required String docYol,
    required bool sabitlendi,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir || docYol.isEmpty) return false;
      await FirebaseFirestore.instance.doc(docYol).update({
        'sabitlendi': sabitlendi,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Yönetici için mesaj durumunu günceller ('yayinda' | 'engellendi').
  static Future<bool> mesajDurumGuncelle(String docYol, String durum) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      await FirebaseFirestore.instance.doc(docYol).update({'durum': durum});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Yönetici için forum mesajını kalıcı olarak siler.
  static Future<bool> mesajSil(String docYol) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      await FirebaseFirestore.instance.doc(docYol).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Mesaj şikayetini Firestore `sikayetler` koleksiyonuna kaydeder.
  static Future<bool> sikayetGonder({
    required String camiAdi,
    required String mesajMetni,
    required String sebep,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonim';
      await FirebaseFirestore.instance.collection('sikayetler').add({
        'bildirenUid': uid,
        'camiAdi': camiAdi,
        'mesajMetni': mesajMetni,
        'sebep': sebep,
        'istemciTarih': DateTime.now().toIso8601String(),
        'tarih': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Yönetici için tüm şikayet kayıtlarının canlı akışı.
  static Stream<List<Map<String, dynamic>>> tumSikayetlerAkisi() {
    if (!hazir) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('sikayetler')
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(),
        );
  }

  /// Yönetici için şikayet kaydını siler/kapatır.
  static Future<bool> sikayetSil(String docId) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      await FirebaseFirestore.instance
          .collection('sikayetler')
          .doc(docId)
          .delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kurucu / Baş Yönetici e-postaları (ilk yetkilendirme ve devir desteği)
  static const Set<String> _kurucuEpostalar = {
    'akersan1999@gmail.com',
    'aspardeveloper@gmail.com',
  };

  static bool kurucuMu(String? eposta) {
    if (eposta == null) return false;
    return _kurucuEpostalar.contains(eposta.trim().toLowerCase());
  }

  /// Yeni kayıt veya giriş sonrası kullanıcının Firestore `kullanicilar/{uid}` profilini oluşturur.
  /// Mevcut bir kayıtta kilitli `cinsiyet`, `rol`, `yazmaIzni` ve `susturuldu` alanlarını ASLA ezmez!
  /// Tüm Firebase ve ağ hatalarını kullanıcıya anlaşılır Türkçe mesaja çevirir.
  static String turkceHata(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'E-posta adresi geçersiz görünüyor. Lütfen kontrol edin.';
        case 'user-not-found':
          return 'Bu e-posta adresiyle kayıtlı bir hesap bulunamadı.';
        case 'wrong-password':
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
          return 'E-posta adresi veya şifre hatalı. Lütfen tekrar deneyin.';
        case 'email-already-in-use':
          return 'Bu e-posta adresi zaten kayıtlı. Giriş Yap sekmesini kullanın.';
        case 'weak-password':
          return 'Şifre çok zayıf. En az 6 karakterli daha güçlü bir şifre belirleyin.';
        case 'user-disabled':
          return 'Bu hesap yönetici tarafından devre dışı bırakılmış.';
        case 'too-many-requests':
          return 'Çok fazla deneme yapıldı. Lütfen birkaç dakika bekleyip tekrar deneyin.';
        case 'network-request-failed':
          return 'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip tekrar deneyin.';
        case 'requires-recent-login':
          return 'Güvenlik gereği bu işlem için oturumu kapatıp yeniden giriş yapmanız gerekiyor.';
        case 'operation-not-allowed':
          return 'Bu giriş yöntemi şu an sunucuda aktif değil.';
        default:
          return 'Giriş veya doğrulama işlemi tamamlanamadı. Lütfen bilgilerinizi kontrol edin.';
      }
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Bu işlem için yetkiniz bulunmuyor.';
        case 'unavailable':
          return 'Sunucuya şu an ulaşılamıyor. İnternet bağlantınızı kontrol edin.';
        case 'not-found':
          return 'İstenen kayıt bulunamadı.';
        default:
          return 'Sunucu bağlantısında bir sorun oluştu. Lütfen tekrar deneyin.';
      }
    }
    return 'Bağlantı sırasında beklenmeyen bir sorun oluştu. Lütfen internetinizi kontrol edip tekrar deneyin.';
  }

  /// Kullanıcının katıldığı cami listesini kendi Firestore profiline kaydeder (hesaplar arası karışmaz).
  static Future<void> kullaniciCamileriKaydet(List<String> camiler) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return;
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .set({'katilinanCamiler': camiler}, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Türkiye cep telefonu numarasını +905XXXXXXXXX (E.164) biçimine çevirir; geçersizse null döner.
  static String? turkiyeTelefonNormalize(String ham) {
    var rakam = ham.replaceAll(RegExp(r'[^0-9]'), '');
    if (rakam.startsWith('0090')) rakam = rakam.substring(4);
    if (rakam.startsWith('90') && rakam.length == 12) rakam = rakam.substring(2);
    if (rakam.startsWith('0') && rakam.length == 11) rakam = rakam.substring(1);
    if (rakam.length == 10 && rakam.startsWith('5')) {
      return '+90$rakam';
    }
    return null;
  }

  static Future<Map<String, dynamic>?> kullaniciProfiliKaydet({
    required String kullaniciAdi,
    required String cinsiyet,
    bool cinsiyetGuncelle = false,
    String? telefon,
    bool telefonDogrulandi = false,
  }) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return null;
      final ref =
          FirebaseFirestore.instance.collection('kullanicilar').doc(u.uid);
      final snap = await ref.get();
      final temizCinsiyet = (cinsiyet == 'hanim' || cinsiyet == 'erkek')
          ? cinsiyet
          : 'belirtilmedi';
      final eposta = (u.email ?? '').trim().toLowerCase();
      final temizTel = (telefon ?? '').trim();

      if (snap.exists && snap.data() != null) {
        final mevcut = snap.data()!;
        await ref.update({
          if (kullaniciAdi.trim().isNotEmpty) 'kullaniciAdi': kullaniciAdi.trim(),
          if (cinsiyetGuncelle) 'cinsiyet': temizCinsiyet,
          if (telefonDogrulandi && temizTel.isNotEmpty) 'telefon': temizTel,
          if (telefonDogrulandi && temizTel.isNotEmpty) 'telefonDogrulandi': true,
          'sonGirisMs': DateTime.now().millisecondsSinceEpoch,
        });
        return {
          'uid': u.uid,
          ...mevcut,
          if (cinsiyetGuncelle) 'cinsiyet': temizCinsiyet,
          if (telefonDogrulandi && temizTel.isNotEmpty) 'telefon': temizTel,
          if (telefonDogrulandi && temizTel.isNotEmpty) 'telefonDogrulandi': true,
        };
      }

      final kurucu = kurucuMu(eposta);
      final yeni = <String, dynamic>{
        'uid': u.uid,
        'kullaniciAdi': kullaniciAdi.trim().isEmpty ? 'Üye' : kullaniciAdi.trim(),
        'eposta': eposta,
        'telefon': telefonDogrulandi ? temizTel : '',
        'telefonDogrulandi': telefonDogrulandi && temizTel.isNotEmpty,
        'cinsiyet': temizCinsiyet,
        'rol': kurucu ? 'bas_yonetici' : 'cemaat',
        'yazmaIzni': kurucu, // Üyeler yönetici onayı olmadan ASLA giremez ve yazamaz!
        'susturuldu': false,
        'kayitMs': DateTime.now().millisecondsSinceEpoch,
        'sonGirisMs': DateTime.now().millisecondsSinceEpoch,
      };
      await ref.set(yeni);
      return yeni;
    } catch (_) {
      return null;
    }
  }

  /// Mevcut kullanıcının profilini tek seferlik okur (kurucu ise otomatik oluşturur).
  static Future<Map<String, dynamic>?> kullaniciProfiliGetir() async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return null;
      final ref =
          FirebaseFirestore.instance.collection('kullanicilar').doc(u.uid);
      final snap = await ref.get();
      if (snap.exists && snap.data() != null) {
        return {'uid': u.uid, ...snap.data()!};
      }
      final eposta = (u.email ?? '').trim().toLowerCase();
      if (kurucuMu(eposta)) {
        return await kullaniciProfiliKaydet(
          kullaniciAdi: 'Aspar',
          cinsiyet: 'erkek',
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Mevcut kullanıcının canlı profil & yetki akışı.
  static Stream<Map<String, dynamic>?> kullaniciProfiliAkisi() {
    if (!hazir) return const Stream.empty();
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('kullanicilar')
        .doc(u.uid)
        .snapshots()
        .map((d) => d.exists && d.data() != null ? {'uid': d.id, ...d.data()!} : null);
  }

  /// Yönetici Paneli için tüm kayıtlı üyelerin canlı listesi.
  static Stream<List<Map<String, dynamic>>> tumKullanicilarAkisi() {
    if (!hazir) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('kullanicilar')
        .orderBy('kayitMs', descending: true)
        .limit(200)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => {'uid': d.id, ...d.data()}).toList(),
        );
  }

  /// Baş Yönetici veya Alt Yönetici tarafından üyenin yazma izni, susturma veya rolünü günceller.
  static Future<bool> kullaniciYetkiGuncelle({
    required String uid,
    String? rol,
    bool? yazmaIzni,
    bool? susturuldu,
    String? yetkiliCami,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final data = <String, dynamic>{};
      if (rol == 'bas_yonetici') return false;
      if (rol != null) data['rol'] = rol;
      if (yazmaIzni != null) data['yazmaIzni'] = yazmaIzni;
      if (susturuldu != null) data['susturuldu'] = susturuldu;
      if (yetkiliCami != null) data['yetkiliCami'] = yetkiliCami.trim();
      if (data.isEmpty) return true;
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .update(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Baş Yöneticilik yalnızca 2 kurucu hesaba (aspardeveloper@gmail.com & akersan1999@gmail.com) kilitlidir.
  static Future<bool> basYoneticilikDevret({required String hedefUid}) async {
    return false;
  }

  /// Alt Yönetici için il / ilçe / cami kapsamı ve ekran görüntüleme yetkilerini kaydeder.
  static Future<bool> altYoneticiYetkiKaydet({
    required String hedefUid,
    required String yetkiliIl,
    required String yetkiliIlce,
    required String yetkiliCami,
    required Map<String, bool> altYetkiler,
  }) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || !kurucuMu(u.email)) return false;
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(hedefUid)
          .set({
        'rol': 'yonetici',
        'yazmaIzni': true,
        'susturuldu': false,
        'yetkiliIl': yetkiliIl.trim(),
        'yetkiliIlce': yetkiliIlce.trim(),
        'yetkiliCami': yetkiliCami.trim(),
        'altYetkiler': altYetkiler,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Global Forum Açık / Bakımda durum akışı (sistem_ayarlari/forum)
  static Stream<Map<String, dynamic>> forumDurumAkisi() {
    if (!hazir) {
      return Stream.value({'forumAktif': true, 'bakimMesaji': ''});
    }
    return FirebaseFirestore.instance
        .collection('sistem_ayarlari')
        .doc('forum')
        .snapshots()
        .map((snap) => snap.data() ?? {'forumAktif': true, 'bakimMesaji': ''});
  }

  /// Üyeye resmi ihtar/uyarı gönderir. 3. ihtarda otomatik 24 saat susturma uygulanır.
  static Future<bool> ihtarGonder({
    required String uid,
    required String sebep,
    required int mevcutIhtar,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir || uid.isEmpty) return false;
      final yeniSayi = mevcutIhtar + 1;
      final otomatikSustur = yeniSayi >= 3;
      final veri = <String, dynamic>{
        'ihtarSayisi': yeniSayi,
        'sonIhtarMesaji': sebep.trim(),
        'sonIhtarMs': DateTime.now().millisecondsSinceEpoch,
        'ihtarOkundu': false,
      };
      if (otomatikSustur) {
        veri['susturuldu'] = true;
        veri['yasakBitisMs'] =
            DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch;
      }
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .set(veri, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> ihtarOkunduIsaretle() async {
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return;
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .set({'ihtarOkundu': true}, SetOptions(merge: true));
    } catch (_) {}
  }

  static String? sonForumDurumHatasi;

  static Future<Map<String, dynamic>> forumDurumGetir() async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return {'forumAktif': true, 'bakimMesaji': ''};
      final snap = await FirebaseFirestore.instance
          .collection('sistem_ayarlari')
          .doc('forum')
          .get()
          .timeout(const Duration(seconds: 6));
      return snap.data() ?? {'forumAktif': true, 'bakimMesaji': ''};
    } catch (_) {
      return {'forumAktif': true, 'bakimMesaji': ''};
    }
  }

  static Future<bool> forumDurumGuncelle({
    required bool forumAktif,
    required String bakimMesaji,
  }) async {
    sonForumDurumHatasi = null;
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir) {
        sonForumDurumHatasi = 'Firebase bağlantısı başlatılamadı.';
        return false;
      }
      if (u == null || !kurucuMu(u.email)) {
        sonForumDurumHatasi = 'Bu işlem yalnızca Üst Yönetici hesaplarına açıktır.';
        return false;
      }
      await FirebaseFirestore.instance
          .collection('sistem_ayarlari')
          .doc('forum')
          .set({
        'forumAktif': forumAktif,
        'bakimMesaji': bakimMesaji.trim(),
        'guncelleyen': u.email ?? '',
        'guncellemeMs': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 8));
      return true;
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED')) {
        sonForumDurumHatasi =
            'Firestore yazma izni reddedildi. Firebase Console > Firestore > Rules bölümüne güncel firestore.rules dosyasını yapıştırıp Publish edin.';
      } else {
        sonForumDurumHatasi = 'Forum durumu kaydedilemedi: $msg';
      }
      return false;
    }
  }

  /// Üst Yönetici içerik filtreleme modülü ayarlarını Firestore'dan yükler ve ModerasyonServisi'ne uygular.
  static Future<Map<String, dynamic>> moderasyonAyarlariGetir() async {
    final varsayilan = <String, dynamic>{
      'cinsel': true,
      'siyaset': true,
      'finansLink': true,
      'kufur': true,
      'ekKelimeler': <String>[],
    };
    try {
      if (!hazir) await baslat();
      if (!hazir) return varsayilan;
      final snap = await FirebaseFirestore.instance
          .collection('sistem_ayarlari')
          .doc('moderasyon')
          .get();
      if (snap.exists && snap.data() != null) {
        final d = {...varsayilan, ...snap.data()!};
        ModerasyonServisi.ayarlariUygula(d);
        return d;
      }
    } catch (_) {}
    return varsayilan;
  }

  static Future<bool> moderasyonAyarlariKaydet(Map<String, dynamic> ayarlar) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || !kurucuMu(u.email)) return false;
      await FirebaseFirestore.instance
          .collection('sistem_ayarlari')
          .doc('moderasyon')
          .set({
        ...ayarlar,
        'guncelleyen': u.email ?? '',
        'guncellemeMs': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      ModerasyonServisi.ayarlariUygula(ayarlar);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Cami Forumu mesaj/fotoğraf tepkisi: her kullanıcı (UID) bir emoji için EN FAZLA 1 KEZ beğenebilir;
  /// tekrar dokunduğunda beğenisini geri çeker (sürekli artma hatası kesin çözüldü).
  static Future<bool> mesajTepkiGuncelle({
    required String docYol,
    required String emoji,
    required bool ekle,
  }) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || docYol.isEmpty || u == null || u.isAnonymous) return false;
      final ref = FirebaseFirestore.instance.doc(docYol);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final data = snap.data() ?? <String, dynamic>{};
        final verenMap = <String, List<String>>{};
        final hamVeren = data['tepkiVerenler'];
        if (hamVeren is Map) {
          hamVeren.forEach((k, v) {
            if (v is List) {
              verenMap[k.toString()] = v.map((e) => e.toString()).toSet().toList();
            }
          });
        }
        final liste = verenMap[emoji] ?? <String>[];
        if (liste.contains(u.uid)) {
          liste.remove(u.uid);
        } else {
          liste.add(u.uid);
        }
        verenMap[emoji] = liste;
        final yeniSayilar = <String, int>{};
        verenMap.forEach((k, v) {
          if (v.isNotEmpty) yeniSayilar[k] = v.length;
        });
        tx.set(
          ref,
          {
            'tepkiVerenler': verenMap,
            'tepkiler': yeniSayilar,
          },
          SetOptions(merge: true),
        );
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının kişisel ilerleme ve ayarlarını (camiler, dua defteri, zikir, kaza, seri, mushaf, profil)
  /// Firestore `kullanicilar/{uid}` belgesine bulut yedeği olarak kaydeder.
  /// Böylece kullanıcı "Oturumu Kapat" dese bile tekrar giriş yaptığında tüm verileri geri gelir.
  static bool _kisiselAnahtarMi(String k) {
    const sabitler = {
      'cami_forum_kullanici_adi_v1',
      'cami_forum_secili_cami_v3',
      'cami_forum_kvkk_v1',
      'cami_forum_engellenenler_v1',
      'profil_bio_v1',
      'profil_cinsiyet_v1',
      'profil_avatar_renk_v1',
      'profil_kapak_index',
      'profil_avatar_gorsel',
      'kisisel_dua_defteri_v1',
      'zikir_toplam',
      'zikir_ozel_listesi_v1',
      'zikir_hedef',
      'zikir_sayac',
      'zikir_secili_ad',
      'zikir_tesbih_tema',
      'mushaf_son_sayfa',
      'tavaf_toplam_v1',
      'namaz_seri_gun',
      'namaz_seri_son_tarih',
      'tema_palet_stili_v1',
      'koyu_tema',
      'oto_koyu_gunes_bati',
      'ozel_gun_tema_onizleme',
    };
    if (sabitler.contains(k)) return true;
    const onekler = [
      'kaza_',
      'namaz_takip_',
      'kuran_yer_imi',
      'hatim_',
      'favori_dua',
    ];
    return onekler.any((o) => k.startsWith(o));
  }

  static Future<bool> bulutVerileriniYedekle() async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return false;
      final prefs = await SharedPreferences.getInstance();
      final bulutVeri = <String, dynamic>{};
      for (final k in prefs.getKeys()) {
        if (!_kisiselAnahtarMi(k)) continue;
        final val = prefs.get(k);
        if (val is bool || val is int || val is double || val is String) {
          bulutVeri[k] = val;
        } else if (val is List<String>) {
          bulutVeri[k] = val;
        }
      }
      final camiler = prefs.getStringList('cami_forum_katilinanlar_v2_${u.uid}');
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .set({
        'bulutVeri': bulutVeri,
        if (camiler != null) 'katilinanCamiler': camiler,
        'bulutYedekMs': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının Firestore'daki profil ve kişisel verilerini (camiler, zikir, kaza, seri, dua defteri, mushaf)
  /// cihaza geri yükler. Oturum kapatılıp tekrar açıldığında veriler kaybolmaz.
  static Future<bool> bulutVerileriniGeriYukle({bool zorla = false}) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return false;
      final snap = await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .get();
      if (!snap.exists || snap.data() == null) return false;
      final data = snap.data()!;
      final prefs = await SharedPreferences.getInstance();

      if (data['katilinanCamiler'] is List) {
        final camiler = (data['katilinanCamiler'] as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList();
        await prefs.setStringList('cami_forum_katilinanlar_v2_${u.uid}', camiler);
      }
      final ad = (data['kullaniciAdi'] ?? '').toString().trim();
      if (ad.isNotEmpty) {
        await prefs.setString('cami_forum_kullanici_adi_v1', ad);
      }
      final cinsiyet = (data['cinsiyet'] ?? '').toString().trim();
      if (cinsiyet.isNotEmpty) {
        await prefs.setString('profil_cinsiyet_v1', cinsiyet);
      }
      final rol = (data['rol'] ?? 'cemaat').toString();
      await prefs.setString('cami_forum_rol_v1', rol);
      await prefs.setBool(
        'cami_forum_yazma_izni_v1',
        data['yazmaIzni'] == true || rol == 'bas_yonetici' || rol == 'yonetici',
      );
      await prefs.setBool('cami_forum_susturuldu_v1', data['susturuldu'] == true);

      final rawBulut = data['bulutVeri'];
      if (rawBulut is Map) {
        const artanSayaclar = {
          'zikir_toplam',
          'tavaf_toplam_v1',
          'namaz_seri_gun',
          'mushaf_son_sayfa',
        };
        for (final entry in rawBulut.entries) {
          final k = entry.key.toString();
          final v = entry.value;
          final yereldeVar = prefs.containsKey(k);
          // İlerleme sayaçlarında her zaman büyük olanı koru — yerel ilerleme asla geri sarılmaz!
          if (artanSayaclar.contains(k) && v is int) {
            final mevcut = prefs.getInt(k) ?? 0;
            await prefs.setInt(k, math.max(mevcut, v));
            continue;
          }
          // Zorunlu geri yükleme (yeni giriş) değilse ve cihazda güncel kayıt varsa üzerine yazma
          if (!zorla && yereldeVar) continue;
          if (v is bool) {
            await prefs.setBool(k, v);
          } else if (v is int) {
            await prefs.setInt(k, v);
          } else if (v is double) {
            await prefs.setDouble(k, v);
          } else if (v is String) {
            await prefs.setString(k, v);
          } else if (v is List) {
            await prefs.setStringList(k, v.map((e) => e.toString()).toList());
          }
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Oturum kapatılırken veya hesap silinirken cihazdaki eski hesaba ait önbelleği tamamen temizler.
  /// Böylece başka bir hesapla giriş yapıldığında önceki hesabın verileri görünmez.
  static Future<void> yerelHesapOnbelleginiTemizle({String? eskiUid}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final silinecekler = <String>{
        'cami_forum_katilinanlar_v1',
        'cami_forum_secili_cami_v3',
        'cami_forum_kullanici_adi_v1',
        'cami_forum_rol_v1',
        'cami_forum_yazma_izni_v1',
        'cami_forum_susturuldu_v1',
        'cami_forum_bolum_v1',
        'cami_forum_kvkk_v1',
        'cami_forum_engellenenler_v1',
        'profil_ad_v1',
        'profil_not_v1',
        'profil_bio_v1',
        'profil_cinsiyet_v1',
        'profil_telefon_v1',
        'profil_avatar_renk_v1',
        'profil_kapak_index',
        'profil_avatar_gorsel',
        'kisisel_dua_defteri_v1',
        'zikir_toplam',
        'zikir_ozel_listesi_v1',
        'zikir_hedef',
        'zikir_sayac',
        'zikir_secili_ad',
        'zikir_tesbih_tema',
        'mushaf_son_sayfa',
        'tavaf_toplam_v1',
        'namaz_seri_gun',
        'namaz_seri_son_tarih',
      };
      if (eskiUid != null && eskiUid.isNotEmpty) {
        silinecekler.add('cami_forum_katilinanlar_v2_$eskiUid');
      }
      for (final k in prefs.getKeys()) {
        if (_kisiselAnahtarMi(k) || k.startsWith('cami_forum_katilinanlar_v2_')) {
          silinecekler.add(k);
        }
      }
      for (final k in silinecekler) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  /// Tekrarlanan küfür/kural ihlali sonucunda otomatik ban veya kalıcı forum kilidini Firestore'a yazar.
  static Future<void> otomatikBanKaydet({
    required int ihlalSayisi,
    required int yasakBitisMs,
    required bool kaliciBan,
    required String sonSebep,
  }) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || u.isAnonymous) return;
      final veri = <String, dynamic>{
        'ihlalSayisi': ihlalSayisi,
        'yasakBitisMs': yasakBitisMs,
        'kaliciBan': kaliciBan,
        'sonIhlalSebebi': sonSebep,
        'sonIhlalZamani': FieldValue.serverTimestamp(),
      };
      if (kaliciBan) {
        veri['susturuldu'] = true;
      }
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .set(veri, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Kullanıcının Firestore profilini ve Firebase Auth hesabını kalıcı olarak siler.
  /// Şifre verilirse yeniden kimlik doğrulaması (reauthenticate) yaparak "oturumu kapat" hatasını önler.
  static Future<String?> hesabiKaliciSil({String? sifre}) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || u.isAnonymous) return 'Aktif bir üyelik hesabı bulunamadı.';
      final email = (u.email ?? '').trim();
      final parola = (sifre ?? '').trim();
      if (email.isNotEmpty && parola.isNotEmpty) {
        final cred = EmailAuthProvider.credential(
          email: email,
          password: parola,
        );
        await u.reauthenticateWithCredential(cred);
      }
      try {
        await FirebaseFirestore.instance
            .collection('kullanicilar')
            .doc(u.uid)
            .delete();
      } catch (_) {}
      await u.delete();
      return null; // null = başarıyla silindi
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Girdiğiniz şifre hatalı. Lütfen mevcut şifrenizi doğru girin.';
      }
      if (e.code == 'requires-recent-login') {
        return 'Güvenlik doğrulaması için lütfen mevcut şifrenizi girerek tekrar deneyin.';
      }
      return turkceHata(e);
    } catch (e) {
      return turkceHata(e);
    }
  }

  /// Üst ve Alt Yöneticilerin kendi aralarında güvenli biçimde haberleştiği özel sohbet akışı.
  static Stream<List<Map<String, dynamic>>> yoneticiSohbetAkisi() {
    if (!hazir) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('yonetici_sohbet')
        .orderBy('olusturulmaMs', descending: true)
        .limit(80)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final m = Map<String, dynamic>.from(d.data());
              m['id'] = d.id;
              return m;
            }).toList());
  }

  /// Yönetici özel sohbetine mesaj gönderir (yalnızca bas_yonetici veya yonetici).
  static Future<bool> yoneticiSohbetGonder({
    required String metin,
    required String gonderenAd,
    required String rol,
  }) async {
    try {
      final temiz = metin.trim();
      if (temiz.isEmpty || temiz.length > 1000) return false;
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return false;
      if (rol != 'bas_yonetici' && rol != 'yonetici' && !kurucuMu(u.email)) {
        return false;
      }
      await FirebaseFirestore.instance.collection('yonetici_sohbet').add({
        'uid': u.uid,
        'eposta': u.email ?? '',
        'gonderenAd': gonderenAd.trim().isEmpty ? 'Yönetici' : gonderenAd.trim(),
        'rol': kurucuMu(u.email) ? 'bas_yonetici' : rol,
        'metin': temiz,
        'olusturulmaMs': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Üst Yönetici için yönetici sohbet mesajı silme.
  static Future<bool> yoneticiSohbetMesajSil(String docId) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || !kurucuMu(u.email)) return false;
      await FirebaseFirestore.instance
          .collection('yonetici_sohbet')
          .doc(docId)
          .delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Giriş yapmış kullanıcının günlük namaz serisini kendi Firestore profiline eşitler.
  /// Giriş yapmış kullanıcının şehir/ilçe bilgisini profil belgesine sessizce eşitler (Yönetici il/ilçe araması için).
  static Future<void> kullaniciSehirGuncelle(String sehir) async {
    try {
      final temiz = sehir.trim();
      if (temiz.isEmpty || !hazir) return;
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || u.isAnonymous) return;
      await FirebaseFirestore.instance.collection('kullanicilar').doc(u.uid).set({
        'sehir': temiz,
        'sonAktif': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<void> namazSeriBulutaKaydet({
    required int seriGun,
    required int bugunKilinan,
  }) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.isAnonymous) return;
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(u.uid)
          .set({
        'namazSeriGun': seriGun,
        'bugunKilinanVakit': bugunKilinan,
        'sonSeriGuncellemeMs': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}
