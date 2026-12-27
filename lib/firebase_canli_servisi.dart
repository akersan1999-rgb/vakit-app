import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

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

  /// Cami Forumu mesajını doğrudan Firestore'a yazar.
  static Future<bool> camiMesajiGonder({
    required String camiAdi,
    required String yazarAd,
    required String metin,
    String kategori = 'Sohbet',
    String bolum = 'genel',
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
        'metin': metin,
        'kategori': kategori,
        'durum': 'yayinda',
        'istemciMs': DateTime.now().millisecondsSinceEpoch,
        'tarih': FieldValue.serverTimestamp(),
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
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final data = <String, dynamic>{};
      if (rol != null) data['rol'] = rol;
      if (yazmaIzni != null) data['yazmaIzni'] = yazmaIzni;
      if (susturuldu != null) data['susturuldu'] = susturuldu;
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

  /// Baş Yöneticilik yetkisini seçilen kullanıcıya devreder (eski Baş Yönetici Alt Yönetici olur).
  static Future<bool> basYoneticilikDevret({required String hedefUid}) async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (!hazir || u == null || u.uid == hedefUid) return false;
      final batch = FirebaseFirestore.instance.batch();
      final col = FirebaseFirestore.instance.collection('kullanicilar');
      batch.update(col.doc(hedefUid), {
        'rol': 'bas_yonetici',
        'yazmaIzni': true,
        'susturuldu': false,
      });
      batch.update(col.doc(u.uid), {
        'rol': 'yonetici',
      });
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Cami Forumu mesajına canlı kalp/tepki (❤️, 🤲, 👍, 🕌) ekler veya kaldırır.
  static Future<bool> mesajTepkiGuncelle({
    required String docYol,
    required String emoji,
    required bool ekle,
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir || docYol.isEmpty) return false;
      await FirebaseFirestore.instance.doc(docYol).set(
        {
          'tepkiler': {emoji: FieldValue.increment(ekle ? 1 : -1)},
        },
        SetOptions(merge: true),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının Firestore profilini ve Firebase Auth hesabını kalıcı olarak siler.
  static Future<String?> hesabiKaliciSil() async {
    try {
      if (!hazir) await baslat();
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || u.isAnonymous) return 'Aktif bir üyelik hesabı bulunamadı.';
      try {
        await FirebaseFirestore.instance
            .collection('kullanicilar')
            .doc(u.uid)
            .delete();
      } catch (_) {}
      await u.delete();
      return null; // null = başarıyla silindi
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return 'Güvenlik gereği hesabı silmeden önce oturumu kapatıp yeniden giriş yapmanız gerekiyor.';
      }
      return e.message ?? 'Hesap silinirken hata oluştu.';
    } catch (e) {
      return 'Hesap silinemedi: $e';
    }
  }
}
