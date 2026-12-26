import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class SehirSecenek {
  final String ad;
  final String il;
  final double lat;
  final double lng;

  const SehirSecenek(this.ad, this.lat, this.lng, {this.il = ''});

  String get tamAd => il.isEmpty || il == ad ? ad : '$ad, $il';
}

/// Türkiye'nin 81 ili ve öne çıkan ilçeleri.
/// Listede olmayan tüm ilçe/beldeler arama kutusundan çevrimiçi (OSM Nominatim) anında bulunur.
const List<SehirSecenek> turkiyeSehirleri = [
  // 81 İl Merkezi
  SehirSecenek('Adana', 37.0000, 35.3213),
  SehirSecenek('Adıyaman', 37.7648, 38.2786),
  SehirSecenek('Afyonkarahisar', 38.7507, 30.5567),
  SehirSecenek('Ağrı', 39.7191, 43.0503),
  SehirSecenek('Aksaray', 38.3687, 34.0370),
  SehirSecenek('Amasya', 40.6499, 35.8353),
  SehirSecenek('Ankara', 39.9334, 32.8597),
  SehirSecenek('Antalya', 36.8969, 30.7133),
  SehirSecenek('Ardahan', 41.1105, 42.7022),
  SehirSecenek('Artvin', 41.1828, 41.8183),
  SehirSecenek('Aydın', 37.8560, 27.8416),
  SehirSecenek('Balıkesir', 39.6484, 27.8826),
  SehirSecenek('Bartın', 41.6344, 32.3375),
  SehirSecenek('Batman', 37.8812, 41.1351),
  SehirSecenek('Bayburt', 40.2552, 40.2249),
  SehirSecenek('Bilecik', 40.1451, 29.9799),
  SehirSecenek('Bingöl', 38.8855, 40.4966),
  SehirSecenek('Bitlis', 38.4006, 42.1095),
  SehirSecenek('Bolu', 40.7392, 31.6089),
  SehirSecenek('Burdur', 37.7204, 30.2908),
  SehirSecenek('Bursa', 40.1885, 29.0610),
  SehirSecenek('Çanakkale', 40.1553, 26.4142),
  SehirSecenek('Çankırı', 40.6013, 33.6134),
  SehirSecenek('Çorum', 40.5506, 34.9556),
  SehirSecenek('Denizli', 37.7765, 29.0864),
  SehirSecenek('Diyarbakır', 37.9144, 40.2306),
  SehirSecenek('Düzce', 40.8438, 31.1565),
  SehirSecenek('Edirne', 41.6771, 26.5557),
  SehirSecenek('Elazığ', 38.6810, 39.2264),
  SehirSecenek('Erzincan', 39.7500, 39.5000),
  SehirSecenek('Erzurum', 39.9000, 41.2700),
  SehirSecenek('Eskişehir', 39.7767, 30.5206),
  SehirSecenek('Gaziantep', 37.0662, 37.3833),
  SehirSecenek('Giresun', 40.9128, 38.3895),
  SehirSecenek('Gümüşhane', 40.4603, 39.4814),
  SehirSecenek('Hakkâri', 37.5833, 43.7333),
  SehirSecenek('Hatay', 36.2023, 36.1613),
  SehirSecenek('Iğdır', 39.9237, 44.0450),
  SehirSecenek('Isparta', 37.7648, 30.5566),
  SehirSecenek('İstanbul', 41.0082, 28.9784),
  SehirSecenek('İzmir', 38.4237, 27.1428),
  SehirSecenek('Kahramanmaraş', 37.5858, 36.9371),
  SehirSecenek('Karabük', 41.2061, 32.6204),
  SehirSecenek('Karaman', 37.1759, 33.2287),
  SehirSecenek('Kars', 40.6013, 43.0975),
  SehirSecenek('Kastamonu', 41.3887, 33.7827),
  SehirSecenek('Kayseri', 38.7312, 35.4787),
  SehirSecenek('Kırıkkale', 39.8468, 33.5153),
  SehirSecenek('Kırklareli', 41.7333, 27.2167),
  SehirSecenek('Kırşehir', 39.1425, 34.1709),
  SehirSecenek('Kilis', 36.7184, 37.1212),
  SehirSecenek('Kocaeli', 40.8533, 29.8815),
  SehirSecenek('Konya', 37.8746, 32.4932),
  SehirSecenek('Kütahya', 39.4167, 29.9833),
  SehirSecenek('Malatya', 38.3552, 38.3095),
  SehirSecenek('Manisa', 38.6191, 27.4289),
  SehirSecenek('Mardin', 37.3212, 40.7245),
  SehirSecenek('Mersin', 36.8121, 34.6415),
  SehirSecenek('Muğla', 37.2153, 28.3636),
  SehirSecenek('Muş', 38.7432, 41.5064),
  SehirSecenek('Nevşehir', 38.6244, 34.7239),
  SehirSecenek('Niğde', 37.9667, 34.6833),
  SehirSecenek('Ordu', 40.9839, 37.8764),
  SehirSecenek('Osmaniye', 37.0742, 36.2478),
  SehirSecenek('Rize', 41.0201, 40.5234),
  SehirSecenek('Sakarya', 40.7569, 30.3781),
  SehirSecenek('Samsun', 41.2867, 36.3300),
  SehirSecenek('Siirt', 37.9333, 41.9500),
  SehirSecenek('Sinop', 42.0231, 35.1531),
  SehirSecenek('Sivas', 39.7477, 37.0179),
  SehirSecenek('Şanlıurfa', 37.1674, 38.7955),
  SehirSecenek('Şırnak', 37.5164, 42.4611),
  SehirSecenek('Tekirdağ', 40.9833, 27.5167),
  SehirSecenek('Tokat', 40.3167, 36.5500),
  SehirSecenek('Trabzon', 41.0027, 39.7168),
  SehirSecenek('Tunceli', 39.1079, 39.5401),
  SehirSecenek('Uşak', 38.6823, 29.4082),
  SehirSecenek('Van', 38.4891, 43.4089),
  SehirSecenek('Yalova', 40.6500, 29.2667),
  SehirSecenek('Yozgat', 39.8181, 34.8147),
  SehirSecenek('Zonguldak', 41.4564, 31.7987),

  // Balıkesir İlçeleri
  SehirSecenek('Bandırma', 40.3522, 27.9767, il: 'Balıkesir'),
  SehirSecenek('Edremit', 39.5961, 27.0244, il: 'Balıkesir'),
  SehirSecenek('Gönen', 40.1049, 27.6539, il: 'Balıkesir'),
  SehirSecenek('Ayvalık', 39.3192, 26.6939, il: 'Balıkesir'),
  SehirSecenek('Burhaniye', 39.5004, 26.9722, il: 'Balıkesir'),
  SehirSecenek('Erdek', 40.3981, 27.7928, il: 'Balıkesir'),
  SehirSecenek('Susurluk', 39.9136, 28.1578, il: 'Balıkesir'),
  SehirSecenek('Bigadiç', 39.3936, 28.1311, il: 'Balıkesir'),
  SehirSecenek('Dursunbey', 39.5878, 28.6228, il: 'Balıkesir'),
  SehirSecenek('Manyas', 40.0458, 27.9708, il: 'Balıkesir'),
  SehirSecenek('Sındırgı', 39.2406, 28.1783, il: 'Balıkesir'),
  SehirSecenek('Havran', 39.5583, 27.0983, il: 'Balıkesir'),
  SehirSecenek('İvrindi', 39.5844, 27.4864, il: 'Balıkesir'),
  SehirSecenek('Altıeylül', 39.6390, 27.8900, il: 'Balıkesir'),
  SehirSecenek('Karesi', 39.6550, 27.8750, il: 'Balıkesir'),

  // İstanbul İlçeleri
  SehirSecenek('Kadıköy', 40.9819, 29.0576, il: 'İstanbul'),
  SehirSecenek('Üsküdar', 41.0234, 29.0152, il: 'İstanbul'),
  SehirSecenek('Fatih', 41.0186, 28.9396, il: 'İstanbul'),
  SehirSecenek('Beşiktaş', 41.0422, 29.0083, il: 'İstanbul'),
  SehirSecenek('Bakırköy', 40.9808, 28.8772, il: 'İstanbul'),
  SehirSecenek('Pendik', 40.8794, 29.2581, il: 'İstanbul'),
  SehirSecenek('Kartal', 40.8997, 29.1936, il: 'İstanbul'),
  SehirSecenek('Maltepe', 40.9357, 29.1551, il: 'İstanbul'),
  SehirSecenek('Ümraniye', 41.0167, 29.1167, il: 'İstanbul'),
  SehirSecenek('Başakşehir', 41.0932, 28.8020, il: 'İstanbul'),
  SehirSecenek('Esenyurt', 41.0343, 28.6801, il: 'İstanbul'),
  SehirSecenek('Beylikdüzü', 41.0011, 28.6419, il: 'İstanbul'),
  SehirSecenek('Bağcılar', 41.0390, 28.8567, il: 'İstanbul'),
  SehirSecenek('Küçükçekmece', 41.0000, 28.7800, il: 'İstanbul'),
  SehirSecenek('Eyüpsultan', 41.0478, 28.9333, il: 'İstanbul'),
  SehirSecenek('Sarıyer', 41.1667, 29.0500, il: 'İstanbul'),
  SehirSecenek('Beykoz', 41.1333, 29.1000, il: 'İstanbul'),
  SehirSecenek('Tuzla', 40.8428, 29.3008, il: 'İstanbul'),
  SehirSecenek('Silivri', 41.0736, 28.2464, il: 'İstanbul'),
  SehirSecenek('Şişli', 41.0602, 28.9877, il: 'İstanbul'),

  // Ankara İlçeleri
  SehirSecenek('Çankaya', 39.9180, 32.8627, il: 'Ankara'),
  SehirSecenek('Keçiören', 39.9800, 32.8650, il: 'Ankara'),
  SehirSecenek('Yenimahalle', 39.9690, 32.8100, il: 'Ankara'),
  SehirSecenek('Mamak', 39.9270, 32.9150, il: 'Ankara'),
  SehirSecenek('Etimesgut', 39.9540, 32.6810, il: 'Ankara'),
  SehirSecenek('Sincan', 39.9740, 32.5810, il: 'Ankara'),
  SehirSecenek('Altındağ', 39.9460, 32.8710, il: 'Ankara'),
  SehirSecenek('Pursaklar', 40.0390, 32.9030, il: 'Ankara'),
  SehirSecenek('Polatlı', 39.5842, 32.1472, il: 'Ankara'),
  SehirSecenek('Gölbaşı', 39.7917, 32.8058, il: 'Ankara'),

  // İzmir İlçeleri
  SehirSecenek('Konak', 38.4189, 27.1287, il: 'İzmir'),
  SehirSecenek('Karşıyaka', 38.4561, 27.1100, il: 'İzmir'),
  SehirSecenek('Bornova', 38.4697, 27.2137, il: 'İzmir'),
  SehirSecenek('Buca', 38.3886, 27.1764, il: 'İzmir'),
  SehirSecenek('Bayraklı', 38.4622, 27.1656, il: 'İzmir'),
  SehirSecenek('Çiğli', 38.4978, 27.0619, il: 'İzmir'),
  SehirSecenek('Torbalı', 38.1519, 27.3622, il: 'İzmir'),
  SehirSecenek('Menemen', 38.6061, 27.0694, il: 'İzmir'),
  SehirSecenek('Ödemiş', 38.2292, 27.9711, il: 'İzmir'),
  SehirSecenek('Bergama', 39.1208, 27.1806, il: 'İzmir'),
  SehirSecenek('Çeşme', 38.3236, 26.3064, il: 'İzmir'),
  SehirSecenek('Aliağa', 38.7994, 26.9708, il: 'İzmir'),

  // Bursa İlçeleri
  SehirSecenek('Osmangazi', 40.2000, 29.0600, il: 'Bursa'),
  SehirSecenek('Nilüfer', 40.2150, 28.9400, il: 'Bursa'),
  SehirSecenek('Yıldırım', 40.1890, 29.1050, il: 'Bursa'),
  SehirSecenek('İnegöl', 40.0781, 29.5133, il: 'Bursa'),
  SehirSecenek('Gemlik', 40.4322, 29.1564, il: 'Bursa'),
  SehirSecenek('Mudanya', 40.3753, 28.8822, il: 'Bursa'),
  SehirSecenek('Mustafakemalpaşa', 40.0353, 28.4117, il: 'Bursa'),
  SehirSecenek('Karacabey', 40.2136, 28.3611, il: 'Bursa'),
  SehirSecenek('Orhangazi', 40.4892, 29.3089, il: 'Bursa'),
  SehirSecenek('İznik', 40.4289, 29.7211, il: 'Bursa'),

  // Diğer Büyük İlçeler
  SehirSecenek('Gebze', 40.8028, 29.4307, il: 'Kocaeli'),
  SehirSecenek('İzmit', 40.7654, 29.9408, il: 'Kocaeli'),
  SehirSecenek('Darıca', 40.7739, 29.4003, il: 'Kocaeli'),
  SehirSecenek('Gölcük', 40.7167, 29.8167, il: 'Kocaeli'),
  SehirSecenek('Alanya', 36.5438, 31.9998, il: 'Antalya'),
  SehirSecenek('Manavgat', 36.7867, 31.4431, il: 'Antalya'),
  SehirSecenek('Muratpaşa', 36.8841, 30.7056, il: 'Antalya'),
  SehirSecenek('Kepez', 36.9333, 30.7167, il: 'Antalya'),
  SehirSecenek('Konyaaltı', 36.8667, 30.6333, il: 'Antalya'),
  SehirSecenek('Tarsus', 36.9167, 34.8833, il: 'Mersin'),
  SehirSecenek('Silifke', 36.3778, 33.9344, il: 'Mersin'),
  SehirSecenek('Erdemli', 36.6050, 34.3083, il: 'Mersin'),
  SehirSecenek('İskenderun', 36.5872, 36.1736, il: 'Hatay'),
  SehirSecenek('Antakya', 36.2023, 36.1613, il: 'Hatay'),
  SehirSecenek('Seyhan', 36.9914, 35.3308, il: 'Adana'),
  SehirSecenek('Çukurova', 37.0500, 35.2833, il: 'Adana'),
  SehirSecenek('Ceyhan', 37.0247, 35.8175, il: 'Adana'),
  SehirSecenek('Çorlu', 41.1592, 27.8000, il: 'Tekirdağ'),
  SehirSecenek('Çerkezköy', 41.2833, 28.0000, il: 'Tekirdağ'),
  SehirSecenek('Süleymanpaşa', 40.9780, 27.5117, il: 'Tekirdağ'),
  SehirSecenek('Biga', 40.2281, 27.2422, il: 'Çanakkale'),
  SehirSecenek('Gelibolu', 40.4103, 26.6708, il: 'Çanakkale'),
  SehirSecenek('Çan', 40.0333, 27.0500, il: 'Çanakkale'),
  SehirSecenek('Keşan', 40.8558, 26.6303, il: 'Edirne'),
  SehirSecenek('Lüleburgaz', 41.4056, 27.3592, il: 'Kırklareli'),
  SehirSecenek('Fethiye', 36.6217, 29.1164, il: 'Muğla'),
  SehirSecenek('Bodrum', 37.0344, 27.4305, il: 'Muğla'),
  SehirSecenek('Marmaris', 36.8550, 28.2742, il: 'Muğla'),
  SehirSecenek('Milas', 37.3167, 27.7833, il: 'Muğla'),
  SehirSecenek('Nazilli', 37.9125, 28.3206, il: 'Aydın'),
  SehirSecenek('Kuşadası', 37.8579, 27.2610, il: 'Aydın'),
  SehirSecenek('Söke', 37.7508, 27.4103, il: 'Aydın'),
  SehirSecenek('Akhisar', 38.9186, 27.8400, il: 'Manisa'),
  SehirSecenek('Turgutlu', 38.4953, 27.6997, il: 'Manisa'),
  SehirSecenek('Salihli', 38.4831, 28.1394, il: 'Manisa'),
  SehirSecenek('Soma', 39.1856, 27.6094, il: 'Manisa'),
  SehirSecenek('Selçuklu', 37.9333, 32.5167, il: 'Konya'),
  SehirSecenek('Meram', 37.8500, 32.4667, il: 'Konya'),
  SehirSecenek('Ereğli', 37.5133, 34.0467, il: 'Konya'),
  SehirSecenek('Akşehir', 38.3575, 31.4164, il: 'Konya'),
  SehirSecenek('Melikgazi', 38.7333, 35.5000, il: 'Kayseri'),
  SehirSecenek('Kocasinan', 38.7500, 35.4667, il: 'Kayseri'),
  SehirSecenek('Şahinbey', 37.0500, 37.3667, il: 'Gaziantep'),
  SehirSecenek('Şehitkamil', 37.0833, 37.3833, il: 'Gaziantep'),
  SehirSecenek('Nizip', 37.0097, 37.7942, il: 'Gaziantep'),
  SehirSecenek('Bafra', 41.5678, 35.9069, il: 'Samsun'),
  SehirSecenek('Çarşamba', 41.1992, 36.7219, il: 'Samsun'),
  SehirSecenek('İlkadım', 41.2867, 36.3300, il: 'Samsun'),
  SehirSecenek('Atakum', 41.3333, 36.2667, il: 'Samsun'),
  SehirSecenek('Akçaabat', 41.0211, 39.5697, il: 'Trabzon'),
  SehirSecenek('Ortahisar', 41.0027, 39.7168, il: 'Trabzon'),
  SehirSecenek('Ünye', 41.1275, 37.2831, il: 'Ordu'),
  SehirSecenek('Fatsa', 41.0272, 37.4997, il: 'Ordu'),
  SehirSecenek('Adapazarı', 40.7806, 30.4033, il: 'Sakarya'),
  SehirSecenek('Serdivan', 40.7611, 30.3542, il: 'Sakarya'),
  SehirSecenek('Hendek', 40.7994, 30.7481, il: 'Sakarya'),
  SehirSecenek('Ereğli (Zonguldak)', 41.2833, 31.4167, il: 'Zonguldak'),
  SehirSecenek('Elbistan', 38.2058, 37.1983, il: 'Kahramanmaraş'),
  SehirSecenek('Siverek', 37.7550, 39.3167, il: 'Şanlıurfa'),
  SehirSecenek('Viranşehir', 37.2353, 39.7631, il: 'Şanlıurfa'),
  SehirSecenek('Kızıltepe', 37.1939, 40.5861, il: 'Mardin'),
  SehirSecenek('Midyat', 37.4167, 41.3667, il: 'Mardin'),
  SehirSecenek('Cizre', 37.3306, 42.1869, il: 'Şırnak'),
  SehirSecenek('Erciş', 39.0311, 43.3597, il: 'Van'),
  SehirSecenek('Doğubayazıt', 39.5469, 44.0842, il: 'Ağrı'),
  SehirSecenek('Tatvan', 38.5019, 42.2819, il: 'Bitlis'),
  SehirSecenek('Odunpazarı', 39.7667, 30.5250, il: 'Eskişehir'),
  SehirSecenek('Tepebaşı', 39.7833, 30.5000, il: 'Eskişehir'),
  SehirSecenek('Pamukkale', 37.7833, 29.0950, il: 'Denizli'),
  SehirSecenek('Merkezefendi', 37.7750, 29.0650, il: 'Denizli'),
];

class KonumServisi {
  static double _mesafeKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Çevrimdışı en yakın il/ilçe adını bulur (asla ham koordinat göstermez).
  static String enYakinYerAdi(double lat, double lng) {
    SehirSecenek enYakin = turkiyeSehirleri.first;
    double minKm = double.infinity;
    for (final s in turkiyeSehirleri) {
      final km = _mesafeKm(lat, lng, s.lat, s.lng);
      if (km < minKm) {
        minKm = km;
        enYakin = s;
      }
    }
    return enYakin.tamAd;
  }

  /// GPS koordinatlarını okunabilir "İlçe, İl" adına çevirir (örn: Bandırma, Balıkesir).
  /// İnternet yoksa çevrimdışı en yakın il/ilçe adını döndürür.
  static Future<String> koordinattanYerAdi(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&accept-language=tr&zoom=12',
      );
      final resp = await http.get(
        uri,
        headers: {'User-Agent': 'HuzurVaktiApp/1.3 (Aspar)'},
      ).timeout(const Duration(seconds: 4));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>?;
        if (addr != null) {
          final ilce = (addr['town'] ??
                  addr['county'] ??
                  addr['city_district'] ??
                  addr['suburb'] ??
                  addr['district'] ??
                  addr['village'] ??
                  '')
              .toString()
              .trim();
          final il = (addr['province'] ??
                  addr['state'] ??
                  addr['city'] ??
                  '')
              .toString()
              .trim();

          if (ilce.isNotEmpty && il.isNotEmpty && ilce.toLowerCase() != il.toLowerCase()) {
            return '$ilce, $il';
          }
          if (il.isNotEmpty) return il;
          if (ilce.isNotEmpty) return ilce;
        }
      }
    } catch (_) {
      // Çevrimdışıysa yerel listeden en yakın yeri kullan
    }
    return enYakinYerAdi(lat, lng);
  }

  /// Türkiye'deki herhangi bir ilçe, belde veya mahalleyi çevrimiçi arar.
  static Future<List<SehirSecenek>> cevrimiciAra(String sorgu) async {
    final temiz = sorgu.trim();
    if (temiz.length < 2) return [];
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': temiz,
        'format': 'json',
        'addressdetails': '1',
        'countrycodes': 'tr',
        'accept-language': 'tr',
        'limit': '8',
      });
      final resp = await http.get(
        uri,
        headers: {'User-Agent': 'HuzurVaktiApp/1.3 (Aspar)'},
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode != 200) return [];
      final liste = jsonDecode(resp.body) as List<dynamic>;
      final sonuclar = <SehirSecenek>[];
      final gorulen = <String>{};

      for (final item in liste) {
        final m = item as Map<String, dynamic>;
        final lat = double.tryParse('${m['lat']}') ?? 0;
        final lng = double.tryParse('${m['lon']}') ?? 0;
        if (lat == 0 && lng == 0) continue;

        final addr = (m['address'] as Map<String, dynamic>?) ?? {};
        final yer = (addr['town'] ??
                addr['county'] ??
                addr['city_district'] ??
                addr['district'] ??
                addr['village'] ??
                addr['city'] ??
                m['name'] ??
                '')
            .toString()
            .trim();
        final il = (addr['province'] ?? addr['state'] ?? addr['city'] ?? '')
            .toString()
            .trim();

        if (yer.isEmpty) continue;
        final anahtar = '${yer.toLowerCase()}|${il.toLowerCase()}';
        if (gorulen.contains(anahtar)) continue;
        gorulen.add(anahtar);
        sonuclar.add(SehirSecenek(yer, lat, lng, il: il == yer ? '' : il));
      }
      return sonuclar;
    } catch (_) {
      return [];
    }
  }
}

Future<void> sehirSeciciGoster({
  required BuildContext context,
  required String mevcutSehir,
  required void Function(String ad, double lat, double lng) onSehirSecildi,
  VoidCallback? onGpsSec,
}) async {
  String arama = '';
  bool cevrimiciAraniyor = false;
  List<SehirSecenek> cevrimiciSonuclar = [];

  String normalize(String s) => s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .replaceAll('ı', 'i')
      .toLowerCase()
      .replaceAll('\u0307', '')
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c');

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final q = normalize(arama.trim());
        final yerel = q.isEmpty
            ? turkiyeSehirleri
            : turkiyeSehirleri
                .where((s) => normalize(s.tamAd).contains(q))
                .toList();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.80,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'İl veya İlçe Seçin',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (onGpsSec != null)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              onGpsSec();
                            },
                            icon: const Icon(Icons.my_location, size: 18),
                            label: const Text('GPS Bul'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      autofocus: false,
                      decoration: InputDecoration(
                        hintText: 'İl veya ilçe yazın (örn: Bandırma, Kadıköy...)',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: arama.trim().length >= 2
                            ? IconButton(
                                tooltip: 'Tüm Türkiye\'de çevrimiçi ara',
                                onPressed: cevrimiciAraniyor
                                    ? null
                                    : () async {
                                        setSheetState(
                                            () => cevrimiciAraniyor = true);
                                        final res =
                                            await KonumServisi.cevrimiciAra(
                                                arama);
                                        if (ctx.mounted) {
                                          setSheetState(() {
                                            cevrimiciSonuclar = res;
                                            cevrimiciAraniyor = false;
                                          });
                                        }
                                      },
                                icon: const Icon(Icons.travel_explore),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onChanged: (v) => setSheetState(() {
                        arama = v;
                        if (v.trim().isEmpty) cevrimiciSonuclar = [];
                      }),
                    ),
                    if (arama.trim().length >= 2) ...[
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: cevrimiciAraniyor
                            ? null
                            : () async {
                                setSheetState(() => cevrimiciAraniyor = true);
                                final res =
                                    await KonumServisi.cevrimiciAra(arama);
                                if (ctx.mounted) {
                                  setSheetState(() {
                                    cevrimiciSonuclar = res;
                                    cevrimiciAraniyor = false;
                                  });
                                }
                              },
                        icon: cevrimiciAraniyor
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.travel_explore, size: 18),
                        label: Text(
                          cevrimiciAraniyor
                              ? 'Tüm ilçe ve beldeler aranıyor...'
                              : '"${arama.trim()}" için tüm ilçe/beldelerde ara',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: [
                    if (cevrimiciSonuclar.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                        child: Text(
                          'Çevrimiçi İlçe / Belde Sonuçları',
                          style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                                color: Theme.of(ctx).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      ...cevrimiciSonuclar.map(
                        (s) => ListTile(
                          leading: Icon(
                            Icons.location_on,
                            color: Theme.of(ctx).colorScheme.primary,
                          ),
                          title: Text(
                            s.ad,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: s.il.isNotEmpty ? Text(s.il) : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            onSehirSecildi(s.tamAd, s.lat, s.lng);
                          },
                        ),
                      ),
                      const Divider(),
                    ],
                    ...yerel.map((s) {
                      final secili = mevcutSehir == s.tamAd;
                      return ListTile(
                        leading: Icon(
                          secili
                              ? Icons.check_circle
                              : (s.il.isEmpty
                                  ? Icons.location_city
                                  : Icons.location_on_outlined),
                          color: secili
                              ? Theme.of(ctx).colorScheme.primary
                              : null,
                        ),
                        title: Text(
                          s.ad,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                secili ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                        subtitle: s.il.isNotEmpty
                            ? Text('${s.il} İlçesi')
                            : const Text('İl Merkezi'),
                        onTap: () {
                          Navigator.pop(ctx);
                          onSehirSecildi(s.tamAd, s.lat, s.lng);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
