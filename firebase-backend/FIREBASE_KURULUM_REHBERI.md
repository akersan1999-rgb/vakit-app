# Cami Forumu — Firebase Kurulum ve Özel Test APK Rehberi

Bu rehber, Cami Forumu'nu gerçek zamanlı sunucuya (Firebase Auth + Firestore + Storage + Cloud Functions) bağlamak ve geliştirici test modunu PIN (`1453`) yerine yalnızca sana özel derleme bayrağıyla açmak için hazırlanmıştır.

## 1. Firebase Projesi Oluşturma (Ücretsiz Spark / Blaze)
1. [console.firebase.google.com](https://console.firebase.google.com) adresinde **Huzur Vakti** adında proje oluştur.
2. **Android Uygulaması Ekle** bölümüne paket adını gir: `com.ersanak.huzurvakti`.
3. İndirilen `google-services.json` dosyasını `android/app/google-services.json` yoluna koy (**APK içine açık şifre veya admin anahtarı ekleme**).
4. **Authentication** → E-posta/Şifre ve Google ile Giriş yöntemlerini etkinleştir.
5. **Firestore Database** ve **Storage** servislerini Avrupa (`europe-west3` veya `eur3`) bölgesinde başlat.

## 2. Güvenlik Kuralları ve Sunucu Taraflı Küfür Filtresi
`firebase-backend/` klasöründeki dosyaları dağıt:
- `firestore.rules` → Firestore → Rules sekmesine yapıştırıp **Publish** et.
- `storage.rules` → Storage → Rules sekmesine yapıştırıp **Publish** et.
- `functions/index.js` → `firebase deploy --only functions` komutuyla sunucu taraflı küfür filtresi, FCM bildirim ve KVKK hesap silme fonksiyonlarını yayınla.

## 3. Yalnızca Sana Özel Test APK'sı (`1453` PIN Kaldırıldı)
Kodda hiçbir sabit PIN veya gizli şifre yoktur. Test modunu yalnızca kendi test APK'nda açmak için derleme sırasında şu bayrağı kullan:

```bash
flutter build apk --release --dart-define=TEST_MODE=true
```

Normal yayın APK/AAB derlemelerinde `TEST_MODE` otomatik olarak `false` olur ve test arayüzü tamamen gizlenir.
