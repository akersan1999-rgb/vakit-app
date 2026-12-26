# Diyanet API Ara Sunucusu — Telefondan 5 Dakikada Kurulum Rehberi

Bu yöntemle Diyanet API kullanıcı adı ve şifren **hiçbir zaman APK'nın içine girmez**; ücretsiz Cloudflare sunucusunda şifreli olarak saklanır.

## Adım 1: Diyanet API Başvurusu
1. Telefon tarayıcısından `awqatsalah.diyanet.gov.tr` adresine girip geliştirici hesabı (e-posta + şifre) oluştur veya mevcut bilgilerini hazırla.

## Adım 2: Ücretsiz Cloudflare Hesabı & Worker Açma (Telefondan)
1. Telefon tarayıcısında `dash.cloudflare.com` adresine girip ücretsiz hesap aç.
2. Sol menüden **Workers & Pages** → **Create** → **Create Worker** düğmesine dokun.
3. Worker adını örneğin `huzur-vakti-diyanet` yap ve **Deploy** de.

## Adım 3: Kodu Yapıştırma
1. Açılan sayfada **Edit code** düğmesine bas.
2. Ekrandaki örnek kodu tamamen silip `cloudflare-worker/worker.js` dosyasının içindeki kodun tamamını yapıştır.
3. Sağ üstten **Deploy** düğmesine bas.

## Adım 4: Şifreleri Güvenli Olarak Ekleme (Secrets)
1. Worker sayfasında **Settings** → **Variables and Secrets** → **Add** de.
2. **Type** olarak **Secret** seç:
   - Name: `DIYANET_EMAIL` → Value: Diyanet API e-posta adresin
3. Bir tane daha **Secret** ekle:
   - Name: `DIYANET_PASSWORD` → Value: Diyanet API şifren
4. **Deploy** de.

## Adım 5: Uygulamaya Bağlama
1. Worker adresini kopyala (örnek: `https://huzur-vakti-diyanet.SENINADIN.workers.dev/vakitler`).
2. Tarayıcıda `.../health` açıp `"secretsConfigured": true` yazdığını gör.
3. Telefondaki **Huzur Vakti → Ayarlar → Vakit Kaynağı & Diyanet Sunucusu** bölümüne bu adresi ve ilçe kodunu (örnek: Bandırma `9268`) girip **30 Günlük Vakitleri Güncelle** düğmesine bas.
4. Artık Ana Ekran, Bildirimler, Widget ve Saat Modu tek kaynaktan (30 günlük çevrimdışı önbellekle) beslenir.
