/**
 * Huzur Vakti — Diyanet Awqat Salah Güvenli Ara Sunucu (Cloudflare Worker)
 * Geliştirici: Aspar
 *
 * GÜVENLİK:
 * - Diyanet API kullanıcı adı ve şifresi ASLA APK içine gömülmez.
 * - Cloudflare Dashboard > Workers > Settings > Variables & Secrets bölümüne
 *   aşağıdaki iki gizli değişken (Secret) eklenir:
 *     1) DIYANET_EMAIL
 *     2) DIYANET_PASSWORD
 *
 * UÇ NOKTALAR:
 * - GET /health                 -> Sunucu durum kontrolü
 * - GET /vakitler?ilce=9268     -> İlgili ilçenin 30 günlük Diyanet vakitleri (JSON)
 */

const DIYANET_BASE = "https://awqatsalah.diyanet.gov.tr";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
  "Content-Type": "application/json; charset=utf-8",
};

function parseTrDate(ddmmyyyy, hhmm) {
  // Örn: "26.12.2026" ve "06:48" -> "2026-12-26T06:48:00"
  const parts = String(ddmmyyyy || "").split(".");
  if (parts.length !== 3) return null;
  const [dd, mm, yyyy] = parts;
  const isoDate = `${yyyy}-${mm.padStart(2, "0")}-${dd.padStart(2, "0")}`;
  if (!hhmm) return isoDate;
  return `${isoDate}T${String(hhmm).trim().slice(0, 5)}:00`;
}

async function getDiyanetToken(env) {
  const res = await fetch(`${DIYANET_BASE}/Auth/Login`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      email: env.DIYANET_EMAIL,
      password: env.DIYANET_PASSWORD,
    }),
  });
  if (!res.ok) {
    throw new Error(`Diyanet giris hatasi: HTTP ${res.status}`);
  }
  const data = await res.json();
  const token = data?.data?.accessToken || data?.accessToken;
  if (!token) throw new Error("Diyanet accessToken alinamadi.");
  return token;
}

export default {
  async fetch(request, env, ctx) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    if (url.pathname === "/health") {
      return new Response(
        JSON.stringify({
          ok: true,
          service: "Huzur Vakti Diyanet Proxy",
          secretsConfigured: Boolean(env.DIYANET_EMAIL && env.DIYANET_PASSWORD),
        }),
        { headers: CORS_HEADERS }
      );
    }

    if (url.pathname === "/vakitler") {
      const ilce = (url.searchParams.get("ilce") || "").trim();
      if (!/^\d{3,6}$/.test(ilce)) {
        return new Response(
          JSON.stringify({ error: "Gecerli bir Diyanet ilce kodu girin (orn: ?ilce=9268)." }),
          { status: 400, headers: CORS_HEADERS }
        );
      }
      if (!env.DIYANET_EMAIL || !env.DIYANET_PASSWORD) {
        return new Response(
          JSON.stringify({ error: "Sunucuda DIYANET_EMAIL / DIYANET_PASSWORD tanimli degil." }),
          { status: 503, headers: CORS_HEADERS }
        );
      }

      // 12 saatlik Cloudflare Edge önbellek
      const cache = caches.default;
      const cacheKey = new Request(`${url.origin}/vakitler?ilce=${ilce}`, request);
      const cached = await cache.match(cacheKey);
      if (cached) return cached;

      try {
        const token = await getDiyanetToken(env);
        const apiRes = await fetch(
          `${DIYANET_BASE}/api/PrayerTime/Monthly/${ilce}`,
          {
            headers: {
              Authorization: `Bearer ${token}`,
              Accept: "application/json",
            },
          }
        );
        if (!apiRes.ok) {
          return new Response(
            JSON.stringify({ error: `Diyanet API hatasi: HTTP ${apiRes.status}` }),
            { status: 502, headers: CORS_HEADERS }
          );
        }

        const raw = await apiRes.json();
        const list = Array.isArray(raw?.data) ? raw.data : Array.isArray(raw) ? raw : [];
        const normalized = [];

        for (const item of list) {
          const tarihStr = item.gregorianDateShort || item.GregorianDateShort;
          const tarih = parseTrDate(tarihStr);
          if (!tarih) continue;
          normalized.push({
            tarih,
            imsak: parseTrDate(tarihStr, item.fajr || item.Fajr),
            gunes: parseTrDate(tarihStr, item.sunrise || item.Sunrise),
            ogle: parseTrDate(tarihStr, item.dhuhr || item.Dhuhr),
            ikindi: parseTrDate(tarihStr, item.asr || item.Asr),
            aksam: parseTrDate(tarihStr, item.maghrib || item.Maghrib),
            yatsi: parseTrDate(tarihStr, item.isha || item.Isha),
            kaynak: "diyanet_onbellek",
          });
        }

        const response = new Response(JSON.stringify(normalized), {
          headers: {
            ...CORS_HEADERS,
            "Cache-Control": "public, max-age=43200",
          },
        });
        ctx.waitUntil(cache.put(cacheKey, response.clone()));
        return response;
      } catch (err) {
        return new Response(
          JSON.stringify({ error: String(err?.message || err) }),
          { status: 500, headers: CORS_HEADERS }
        );
      }
    }

    return new Response(
      JSON.stringify({ error: "Bilinmeyen uc nokta. /health veya /vakitler?ilce=9268 kullanin." }),
      { status: 404, headers: CORS_HEADERS }
    );
  },
};
