const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

const YASAKLI_KOKLER = [
  'amk', 'aq', 'orospu', 'siktir', 'pic', 'yavsak', 'salak', 'aptal', 'gerizekali',
];

function normalizeTr(metin) {
  return String(metin || '')
    .toLowerCase()
    .replace(/[ç]/g, 'c')
    .replace(/[ğ]/g, 'g')
    .replace(/[ıİ]/g, 'i')
    .replace(/[ö]/g, 'o')
    .replace(/[ş]/g, 's')
    .replace(/[ü]/g, 'u')
    .replace(/[4@]/g, 'a')
    .replace(/[3]/g, 'e')
    .replace(/[1!]/g, 'i')
    .replace(/[0]/g, 'o')
    .replace(/[5$]/g, 's')
    .replace(/[^a-z0-9\s]/g, '');
}

function kufurVarMi(metin) {
  const temiz = normalizeTr(metin);
  const kelimeler = temiz.split(/\s+/);
  for (const k of kelimeler) {
    if (YASAKLI_KOKLER.includes(k)) return true;
  }
  const bitisik = temiz.replace(/\s+/g, '');
  return ['orospu', 'siktir', 'gerizekali'].some((y) => bitisik.includes(y));
}

/**
 * 1. Sunucu taraflı küfür filtresi + FCM bildirim tetikleyicisi
 */
exports.mesajModerasyonVeBildirim = onDocumentCreated(
  'camiler/{camiId}/mesajlar/{mesajId}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const data = snap.data();
    const camiId = event.params.camiId;

    if (kufurVarMi(data.metin)) {
      await snap.ref.update({
        durum: 'engellendi',
        metin: '[Bu mesaj topluluk kuralları gereği gizlendi]',
      });
      return;
    }

    await snap.ref.update({ durum: 'yayinda' });

    await admin.messaging().send({
      topic: `cami_${camiId}`,
      notification: {
        title: data.camiAdi || 'Cami Forumu',
        body: `${data.yazarAd || 'Üye'}: ${String(data.metin).slice(0, 90)}`,
      },
    });
  }
);

/**
 * 2. KVKK uyumlu tam hesap ve kişisel veri silme uç noktası
 */
exports.hesabiKaliciSil = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Oturum açmanız gerekiyor.');
  }
  const uid = request.auth.uid;
  await db.collection('kullanicilar').doc(uid).delete();
  await admin.auth().deleteUser(uid);
  return { basarili: true, mesaj: 'Hesabınız ve profil verileriniz kalıcı olarak silindi.' };
});
