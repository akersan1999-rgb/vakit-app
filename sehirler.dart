import 'package:flutter/material.dart';

class SehirSecenek {
  final String ad;
  final double lat;
  final double lng;
  const SehirSecenek(this.ad, this.lat, this.lng);
}

const List<SehirSecenek> turkiyeSehirleri = [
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
  SehirSecenek('Bandırma (Balıkesir)', 40.3522, 27.9767),
  SehirSecenek('Bartın', 41.6344, 32.3375),
  SehirSecenek('Batman', 37.8812, 41.1351),
  SehirSecenek('Bayburt', 40.2552, 40.2249),
  SehirSecenek('Bilecik', 40.1451, 29.9799),
  SehirSecenek('Bingöl', 38.8855, 40.4966),
  SehirSecenek('Bitlis', 38.4006, 42.1095),
  SehirSecenek('Bolu', 40.7392, 31.6089),
  SehirSecenek('Burdur', 37.7203, 30.2908),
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
  SehirSecenek('Erzurum', 39.9055, 41.2658),
  SehirSecenek('Eskişehir', 39.7667, 30.5256),
  SehirSecenek('Gaziantep', 37.0662, 37.3833),
  SehirSecenek('Giresun', 40.9128, 38.3895),
  SehirSecenek('Gümüşhane', 40.4603, 39.4814),
  SehirSecenek('Hakkâri', 37.5833, 43.7333),
  SehirSecenek('Hatay', 36.2028, 36.1604),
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
];

String _trNorm(String s) {
  return s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u');
}

Future<void> sehirSeciciGoster({
  required BuildContext context,
  required String mevcutSehir,
  required void Function(String ad, double lat, double lng) onSehirSecildi,
}) async {
  String arama = '';
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final q = _trNorm(arama.trim());
        final filtreli = turkiyeSehirleri
            .where((s) => q.isEmpty || _trNorm(s.ad).contains(q))
            .toList();

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) => Column(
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
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Şehir Seçin (Konum İzni Gerekmez)',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'İl veya ilçe ara (örn. Balıkesir, İstanbul)...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        isDense: true,
                      ),
                      onChanged: (v) => setModalState(() => arama = v),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: filtreli.length,
                  itemBuilder: (_, i) {
                    final s = filtreli[i];
                    final secili = mevcutSehir == s.ad;
                    return ListTile(
                      leading: Icon(
                        secili ? Icons.check_circle : Icons.location_city,
                        color: secili ? Theme.of(ctx).colorScheme.primary : null,
                      ),
                      title: Text(
                        s.ad,
                        style: TextStyle(
                          fontWeight:
                              secili ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      onTap: () {
                        onSehirSecildi(s.ad, s.lat, s.lng);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
