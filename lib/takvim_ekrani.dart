import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'gunun_sozleri.dart';
import 'paylasim_karti.dart';

class TakvimEkrani extends StatelessWidget {
  final double lat;
  final double lng;
  final String sehirAdi;

  const TakvimEkrani({
    super.key,
    required this.lat,
    required this.lng,
    required this.sehirAdi,
  });

  static const _trAylar = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const _trGunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static String hicriTarih(DateTime d) {
    const aylar = [
      'Muharrem',
      'Safer',
      'Rebiülevvel',
      'Rebiülahir',
      'Cemaziyelevvel',
      'Cemaziyelahir',
      'Recep',
      'Şaban',
      'Ramazan',
      'Şevval',
      'Zilkade',
      'Zilhicce',
    ];
    final jd = ((1461 * (d.year + 4800 + ((d.month - 14) ~/ 12))) ~/ 4) +
        ((367 * (d.month - 2 - 12 * ((d.month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((d.year + 4900 + ((d.month - 14) ~/ 12)) ~/ 100)) ~/ 4) +
        d.day -
        32075;
    int l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final ay = (24 * l) ~/ 709;
    final gun = l - (709 * ay) ~/ 24;
    final yil = 30 * n + j - 30;
    return '$gun ${aylar[(ay - 1).clamp(0, 11)]} $yil';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final simdi = DateTime.now();
    final coordinates = Coordinates(lat, lng);
    final params = CalculationMethod.turkey.getParameters();
    final bugunVakit = PrayerTimes.today(coordinates, params);
    final saatFmt = DateFormat('HH:mm');

    final yilinGunu = simdi.difference(DateTime(simdi.year, 1, 1)).inDays;
    final (soz, kaynak) = gununSozleri[yilinGunu % gununSozleri.length];
    final hicri = hicriTarih(simdi);

    final aylikGunler = List.generate(30, (i) {
      final d = DateTime(simdi.year, simdi.month, simdi.day).add(Duration(days: i));
      final pt = PrayerTimes(coordinates, DateComponents.from(d), params);
      return (d, pt);
    });

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Takvim & İmsakiye'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.today), text: 'Takvim Yaprağı'),
              Tab(icon: Icon(Icons.table_chart_outlined), text: '30 Günlük İmsakiye'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Günlük Takvim Yaprağı
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF152420)
                        : const Color(0xFFFAF5E8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFC59B27).withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0B5D4B), Color(0xFF062E25)],
                          ),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_trAylar[simdi.month - 1]} ${simdi.year}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              hicri,
                              style: const TextStyle(
                                color: Color(0xFFF0C75E),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              '${simdi.day}',
                              style: TextStyle(
                                fontSize: 64,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _trGunler[simdi.weekday - 1],
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sehirAdi,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            Divider(
                              color: const Color(0xFFC59B27).withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                ('İmsak', saatFmt.format(bugunVakit.fajr)),
                                ('Güneş', saatFmt.format(bugunVakit.sunrise)),
                                ('Öğle', saatFmt.format(bugunVakit.dhuhr)),
                                ('İkindi', saatFmt.format(bugunVakit.asr)),
                                ('Akşam', saatFmt.format(bugunVakit.maghrib)),
                                ('Yatsı', saatFmt.format(bugunVakit.isha)),
                              ].map((v) {
                                return Container(
                                  width: 96,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primaryContainer.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        v.$1,
                                        style: Theme.of(context).textTheme.labelSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        v.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Divider(
                              color: const Color(0xFFC59B27).withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '“$soz”',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(height: 1.5),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '— $kaynak',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                paylasimKartiGoster(
                                  context: context,
                                  kategori:
                                      '${simdi.day} ${_trAylar[simdi.month - 1]} • $hicri',
                                  metin: soz,
                                  kaynak: kaynak,
                                );
                              },
                              icon: const Icon(Icons.share),
                              label: const Text('Günün Yaprağını Kart Olarak Paylaş'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // TAB 2: 30 Günlük İmsakiye
            Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: cs.primaryContainer.withValues(alpha: 0.5),
                  child: Text(
                    '$sehirAdi için 30 Günlük Namaz Vakitleri (Diyanet Yöntemi)',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: const [
                      SizedBox(
                        width: 58,
                        child: Text('Tarih', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Expanded(child: Text('İmsak', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(child: Text('Güneş', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(child: Text('Öğle', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(child: Text('İkindi', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(child: Text('Akşam', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(child: Text('Yatsı', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: aylikGunler.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final (d, pt) = aylikGunler[i];
                      final bugun = i == 0;
                      return Container(
                        color: bugun ? cs.primaryContainer.withValues(alpha: 0.45) : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 58,
                              child: Text(
                                DateFormat('dd.MM').format(d),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: bugun ? FontWeight.bold : FontWeight.w500,
                                  color: bugun ? cs.primary : null,
                                ),
                              ),
                            ),
                            Expanded(child: Text(saatFmt.format(pt.fajr), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                            Expanded(child: Text(saatFmt.format(pt.sunrise), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                            Expanded(child: Text(saatFmt.format(pt.dhuhr), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                            Expanded(child: Text(saatFmt.format(pt.asr), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                            Expanded(child: Text(saatFmt.format(pt.maghrib), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                            Expanded(child: Text(saatFmt.format(pt.isha), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
