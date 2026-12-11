import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class GuncellemeServisi {
  static const int mevcutBuild = 2; // pubspec.yaml: 1.1.0+2
  static const String mevcutSurum = '1.1.0';
  static const String versionJsonUrl =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/version.json';

  static Future<void> kontrolEt(
    BuildContext context, {
    bool manuel = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!manuel) {
        final sonKontrol = prefs.getInt('son_guncelleme_kontrol') ?? 0;
        final simdi = DateTime.now().millisecondsSinceEpoch;
        // Otomatik kontrolde 6 saatte bir sor
        if (simdi - sonKontrol < const Duration(hours: 6).inMilliseconds) {
          return;
        }
        await prefs.setInt('son_guncelleme_kontrol', simdi);
      }

      final res = await http
          .get(Uri.parse('$versionJsonUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) {
        if (manuel && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Güncelleme sunucusuna şu an ulaşılamadı.')),
          );
        }
        return;
      }

      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final yeniBuild = (data['build'] as num?)?.toInt() ?? 0;
      final yeniSurum = (data['version'] as String?) ?? '';
      final notlar = (data['notes'] as String?) ?? 'Yeni özellikler ve iyileştirmeler hazır.';
      final indirUrl = (data['url'] as String?) ??
          'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/indir.html';

      if (!context.mounted) return;

      if (yeniBuild > mevcutBuild) {
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: [
                const Icon(Icons.system_update, color: Color(0xFF0B5D4B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Yeni Güncelleme (v$yeniSurum)'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Huzur Vakti için yeni sürüm yayınlandı.',
                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(notlar, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 10),
                Text(
                  'Güncelleme mevcut kayıtlarınızı (kaza, hatim, zikir) silmeden üzerine kurulur.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Sonra'),
              ),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse(indirUrl);
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.download),
                label: const Text('Güncellemeyi İndir'),
              ),
            ],
          ),
        );
      } else if (manuel) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Uygulamanız güncel (v$mevcutSurum).'),
          ),
        );
      }
    } catch (_) {
      if (manuel && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İnternet bağlantınızı kontrol edin.')),
        );
      }
    }
  }
}
