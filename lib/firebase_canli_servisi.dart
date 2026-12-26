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
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonim';
      await FirebaseFirestore.instance.collection('geri_bildirimler').add({
        'uid': uid,
        'surum': surum,
        'aciklama': aciklama,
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
  static Stream<List<Map<String, dynamic>>> camiMesajlariAkisi(String camiAdi) {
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
  }) async {
    try {
      if (!hazir) await baslat();
      if (!hazir) return false;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonim';
      final camiId = _slug(camiAdi);
      await FirebaseFirestore.instance
          .collection('camiler')
          .doc(camiId)
          .collection('mesajlar')
          .add({
        'camiAdi': camiAdi,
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
}
