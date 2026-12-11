import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';
import 'guncelleme_servisi.dart';
import 'sehirler.dart';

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
  bool _bildirimAktif = true;
  int _onceDakika = 10;
  bool _ozelSes = true;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bildirimAktif = prefs.getBool('bildirim_aktif') ?? true;
      _onceDakika = prefs.getInt('bildirim_once_dk') ?? 10;
      _ozelSes = prefs.getBool('bildirim_ozel_ses') ?? true;
    });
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Şehir Seç (81 İl — Konum İzinsiz)'),
                  subtitle: Text('Mevcut: ${widget.mevcutSehir}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => sehirSeciciGoster(
                    context: context,
                    mevcutSehir: widget.mevcutSehir,
                    onSehirSecildi: (ad, lat, lng) {
                      widget.onSehirSecildi(ad, lat, lng);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Şehir $ad olarak ayarlandı.')),
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Vakit Bildirimleri'),
                  subtitle: const Text('Vakit girdiğinde sesli uyarı gönderir'),
                  value: _bildirimAktif,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('bildirim_aktif', v);
                    setState(() => _bildirimAktif = v);
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.music_note_outlined),
                  title: const Text('Özel Huzur Bildirim Sesi'),
                  subtitle: Text(
                    _ozelSes
                        ? 'Yumuşak özel bildirim tonu aktif'
                        : 'Telefonun varsayılan bildirim sesi aktif',
                  ),
                  value: _ozelSes,
                  onChanged: (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('bildirim_ozel_ses', v);
                    setState(() => _ozelSes = v);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    'Vakit Çıkışı / Öncesi Hatırlatma:',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    children: [0, 5, 10, 15, 30].map((dk) {
                      return ChoiceChip(
                        label: Text(dk == 0 ? 'Sadece Vaktinde' : '$dk dk önce'),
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
                        await BildirimServisi.testBildirimiPlanla(
                          ozelSes: _ozelSes,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '5 saniye içinde sesli test bildirimi gelecek.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Sesli Test Bildirimi Gönder (5 sn)'),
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
                'Xiaomi, Samsung ve Huawei cihazlarda bildirimlerin gecikmemesi ve sesin çalması için Ayarlar > Uygulamalar > Huzur Vakti > Pil kısmından "Kısıtlama Yok" seçeneğini açmanız önerilir.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Uygulama & Güncelleme', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            color: cs.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.system_update_outlined),
              title: const Text('Güncellemeleri Kontrol Et'),
              subtitle: const Text('Mevcut sürüm: v${GuncellemeServisi.mevcutSurum}'),
              trailing: const Icon(Icons.refresh),
              onTap: () => GuncellemeServisi.kontrolEt(context, manuel: true),
            ),
          ),
          const SizedBox(height: 12),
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
                      'Huzur Vakti  •  v1.1',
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
