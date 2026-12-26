# Huzur Vakti — Yayın Kalitesi Yol Haritası (`YAPILACAKLAR.md`)

- [x] **Bölüm 1 — İnceleme ve Hata Düzeltme:** Bellek sızıntıları (`StreamSubscription`), `mounted` korumaları, `DateTime.tryParse`, Watch `INTERNET` izni, kullanılmayan `material_ui` temizliği.
- [x] **Bölüm 2 — Vakitler ve Bildirim:** Cloudflare Worker Diyanet API ara sunucusu (`cloudflare-worker/`), tek vakit kaynağı (`DiyanetVakitServisi`), 30 günlük çevrimdışı önbellek, 10 günlük planlama (`gun < 10`), vakit bazlı ses/hatırlatma ve pil kısıtlaması rehberi.
- [/] **Bölüm 8 — Test ve Ekran Görüntüsü (GitHub Actions):** `test_ve_ekran_goruntusu.yml`, `test/widget_test.dart`, `integration_test/ekran_goruntusu_test.dart` eklendi. *Not: GitHub Actions yeşil yanıp ekran görüntüleri incelenene kadar açık kalır.*
- [x] **Bölüm 4 — Kur'an:** Quran.com API v4 kelime zamanlama motoru (`kuran_gelismis_servisi.dart`), çevrimdışı sure indirme, okuma hızı, tekrar, yer imi ve 30 cüz hatim takibi.
- [x] **Bölüm 3 — Tasarım:** Tek merkezli `tema.dart` (Zümrüt + Altın + Krem, koyu tema, vakte göre canlı gökyüzü, Selçuklu geometrik desenleri, yumuşak animasyonlu `HuzurKart`).
- [x] **Bölüm 5 — Yeni Özellikler:** `ramazan_ve_ibadet_ekrani.dart` (Ramazan sahur/iftar, 30 günlük imsakiye, mukabele, namaz takibi/seri, kaza planlayıcı, Cuma hatırlatması, Seyahat/Seferî modu) ve `yedekleme_servisi.dart` (JSON yedekleme & geri yükleme).
- [x] **Bölüm 7 — Saat (Wear OS):** `MainActivity.kt` içine `RemoteActivityHelper` (saatte Play Store açma) + Wearable Data Layer (`/huzur_vakti/vakitler`) senkronizasyonu, `wear_senkron_servisi.dart`, `HuzurVaktiWearServices.kt` ve `PLAY_CONSOLE_SAAT_ADIMLARI.md`.
- [x] **Bölüm 6 — Cami Forumu:** `1453` PIN tamamen kaldırıldı (`--dart-define=TEST_MODE=true`), Firebase `firestore.rules`, `storage.rules`, sunucu taraflı küfür filtresi + FCM + KVKK hesap silme (`firebase-backend/functions/index.js`) ve `FIREBASE_KURULUM_REHBERI.md` eklendi.
