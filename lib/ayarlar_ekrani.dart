import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';

class SehirSecenek {
  final String ad;
  final double lat;
  final double lng;
  const SehirSecenek(this.ad, this.lat, this.lng);
}

class AyarlarEkrani extends StatefulWidget {
  final bool koyuMod;
  final VoidCallback onTemaDegistir;
  final String mevcutSehir;
  final void Function(String ad, double lat, double lng) onSehirSecildi;

  const AyarlarEkrani({
    super.key,
    required this.koyuMod,
    required this.onTemaDegistir,
    required this.mevcutSehir,
    required this.onSehirSecildi,
  });

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  static const _sehirler = [
    SehirSecenek('İstanbul', 41.0082, 28.9784),
    SehirSecenek('Ankara', 39.9334, 32.8597),
    SehirSecenek('İzmir', 38.4237, 27.1428),
    SehirSecenek('Bursa', 40.1885, 29.0610),
    SehirSecenek('Balıkesir', 39.6484, 27.8826),
    SehirSecenek('Antalya', 36.8969, 30.7133),
    SehirSecenek('Konya', 37.8746, 32.4932),
    SehirSecenek('Adana', 37.0000, 35.3213),
    SehirSecenek('Gaziantep', 37.0662, 37.3833),
    SehirSecenek('Kayseri', 38.7312, 35.4787),
    SehirSecenek('Samsun', 41.2867, 36.3300),
    SehirSecenek('Trabzon', 41.0027, 39.7168),
    SehirSecenek('Erzurum', 39.9055, 41.2658),
    SehirSecenek('Diyarbakır', 37.9144, 40.2306),
    SehirSecenek('Şanlıurfa', 37.1674, 38.7955),
    SehirSecenek('Kocaeli', 40.8533, 29.8815),
    SehirSecenek('Mersin', 36.8121, 34.6415),
    SehirSecenek('Eskişehir', 39.7667, 30.5256),
  ];

  bool _bildirimAktif = true;
  int _onceDakika = 0;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 0;
    });
  }

  void _sehirSeciciAc() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: _sehirler.length,
        itemBuilder: (_, i) {
          final s = _sehirler[i];
          return ListTile(
            leading: const Icon(Icons.location_city),
            title: Text(s.ad),
            onTap: () {
              widget.onSehirSecildi(s.ad, s.lat, s.lng);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Şehir ${s.ad} olarak ayarlandı.')),
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar & Hakkında'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Görünüm', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            color: cs.surfaceContainerHighest,
            child: SwitchListTile(
              secondary: Icon(widget.koyuMod ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Koyu Tema'),
              subtitle: const Text('Gece kullanımı için göz yormayan görünüm'),
              value: widget.koyuMod,
              onChanged: (_) => widget.onTemaDegistir(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Konum & Bildirimler', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            color: cs.surfaceContainerHighest,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Manuel Şehir Seç'),
                  subtitle: Text('Mevcut: ${widget.mevcutSehir}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _sehirSeciciAc,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Vakit Bildirimleri'),
                  value: _bildirimAktif,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('bildirim_aktif', v);
                    setState(() => _bildirimAktif = v);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    children: [0, 5, 10, 15, 30].map((dk) {
                      return ChoiceChip(
                        label: Text(dk == 0 ? 'Vaktinde' : '$dk dk önce'),
                        selected: _onceDakika == dk,
                        onSelected: (_) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt('bildirim_once_dk', dk);
                          setState(() => _onceDakika = dk);
                        },
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        await BildirimServisi.testBildirimiPlanla();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('5 saniye içinde test bildirimi gelecek.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.notifications_active),
                      label: const Text('Test Bildirimi Gönder (5 sn)'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: cs.secondaryContainer.withValues(alpha: 0.5),
            child: const ListTile(
              leading: Icon(Icons.battery_saver),
              title: Text('Bildirim Güvenilirliği İpucu'),
              subtitle: Text(
                'Xiaomi, Samsung ve Huawei cihazlarda bildirimlerin gecikmemesi için Ayarlar > Uygulamalar > Huzur Vakti > Pil kısmından "Kısıtlama Yok" seçeneğini açmanız önerilir.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Uygulama & Geliştirici', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.mosque, color: Color(0xFFFFD54F)),
                    SizedBox(width: 8),
                    Text(
                      'Huzur Vakti  •  v1.0',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  'Tasarım ve Geliştirme: Ersan Ak',
                  style: TextStyle(
                    color: Color(0xFFE8D5A3),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Bu uygulama; reklam baskısı olmadan, sade, hızlı ve güvenilir bir ibadet yardımcısı sunmak amacıyla Ersan Ak tarafından tasarlanmış ve geliştirilmiştir.',
                  style: TextStyle(color: Colors.white, height: 1.4),
                ),
                SizedBox(height: 10),
                Text(
                  'Vakitler Türkiye / Diyanet hesaplama yöntemiyle cihazınızda internetsiz hesaplanır. Konum bilginiz yalnızca vakit, kıble ve cami mesafesi için cihazda kullanılır.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
