import 'firebase_canli_servisi.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'guncelleme_servisi.dart';

/// Uygulama içi beklenmeyen hataları gizlilik dostu şekilde cihazda kaydeder
/// ve kullanıcının Ayarlar'daki "Hata Bildir" düğmesiyle geliştiriciye (Aspar)
/// tek dokunuşla gönderebilmesini sağlar. Kişisel veri veya API anahtarı içermez.
class HataRaporServisi {
  static const _logKey = 'huzur_vakti_crash_logs_v1';
  static const _maxKayit = 20;

  static void baslat() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      kaydet(
        'FlutterError',
        details.exceptionAsString(),
        details.stack?.toString() ?? '',
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      kaydet('PlatformError', error.toString(), stack.toString());
      return false;
    };
  }

  static Future<void> kaydet(
    String tur,
    String mesaj,
    String yigin,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mevcutRaw = prefs.getString(_logKey);
      final liste = mevcutRaw != null
          ? (jsonDecode(mevcutRaw) as List<dynamic>)
              .map((e) => e.toString())
              .toList()
          : <String>[];
      final kisaYigin = yigin.length > 280 ? yigin.substring(0, 280) : yigin;
      final satir =
          '[${DateTime.now().toIso8601String()}] ($tur) $mesaj\n$kisaYigin';
      liste.insert(0, satir);
      if (liste.length > _maxKayit) {
        liste.removeRange(_maxKayit, liste.length);
      }
      await prefs.setString(_logKey, jsonEncode(liste));
    } catch (_) {}
  }

  static Future<List<String>> kayitlariOku() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_logKey);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => e.toString())
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> temizle() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_logKey);
  }

  static Future<void> hataBildirDialogGoster(BuildContext context) async {
    final aciklamaCtrl = TextEditingController();
    final loglar = await kayitlariOku();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          6,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bug_report_rounded,
                  color: Theme.of(ctx).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Hata Bildir & Geri Bildirim',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Karşılaştığınız sorunu kısaca yazın. Rapor yalnızca uygulama sürümü ve teknik hata kayıtlarını içerir; kişisel verileriniz eklenmez.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: aciklamaCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Ne oldu? (örn. ekran adı, yapılan işlem)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Sürüm: v${GuncellemeServisi.mevcutSurum} (Build ${GuncellemeServisi.mevcutBuild}) • Kayıtlı teknik log: ${loglar.length} adet',
                style: Theme.of(ctx).textTheme.labelSmall,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (loglar.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await temizle();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Logları Temizle'),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () async {
                    final aciklama = aciklamaCtrl.text.trim().isEmpty
                        ? '(Kullanıcı açıklaması eklenmedi)'
                        : aciklamaCtrl.text.trim();
                    final sonLoglar = loglar.take(5).join('\n---\n');
                    final rapor =
                        'Huzur Vakti Hata Raporu (Aspar)\n'
                        'Sürüm: v${GuncellemeServisi.mevcutSurum}+${GuncellemeServisi.mevcutBuild}\n'
                        'Tarih: ${DateTime.now().toIso8601String()}\n'
                        'Açıklama: $aciklama\n\n'
                        'Son Teknik Kayıtlar:\n'
                        '${sonLoglar.isEmpty ? "Kayıtlı çökme yok." : sonLoglar}';
                    final bulutaGitti = await FirebaseCanliServisi.geriBildirimGonder(
                      aciklama: aciklama,
                      surum: 'v${GuncellemeServisi.mevcutSurum}+${GuncellemeServisi.mevcutBuild}',
                      sonLoglar: loglar,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (bulutaGitti) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Geri bildiriminiz geliştiriciye doğrudan iletildi. Teşekkürler!'),
                          ),
                        );
                      }
                    } else {
                      await SharePlus.instance.share(
                        ShareParams(
                          text: rapor,
                          subject: 'Huzur Vakti v${GuncellemeServisi.mevcutSurum} Hata Raporu',
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Raporu Gönder'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
