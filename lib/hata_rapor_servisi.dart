import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_canli_servisi.dart';
import 'guncelleme_servisi.dart';
import 'moderasyon_servisi.dart';

/// Uygulama içi beklenmeyen hataları gizlilik dostu şekilde cihazda kaydeder
/// ve kullanıcının Ayarlar'daki "Hata Bildir" düğmesiyle geliştiriciye (Aspar)
/// tek dokunuşla gönderebilmesini sağlar. Küfür/argo engellenir; önemli taleplerde
/// isteğe bağlı/zorunlu geri dönüş e-postası alınabilir.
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
    final epostaCtrl = TextEditingController();
    final loglar = await kayitlariOku();
    if (!context.mounted) return;

    bool onemliTalep = false;
    String? uyariMetni;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            6,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.support_agent_rounded,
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
                  'Saygılı ve yapıcı bildirimleriniz doğrudan geliştiriciye iletilir. Argo, küfür ve saygısız ifadeler otomatik engellenir.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: aciklamaCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Ne oldu? (örn. ekran adı, öneri, hata)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: onemliTalep,
                  onChanged: (v) => setModalState(() {
                    onemliTalep = v;
                    uyariMetni = null;
                  }),
                  title: const Text(
                    'Önemli / Güncelleme Talebi',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Geri dönüş beklediğiniz önemli taleplerde e-posta adresinizi ekleyin.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                if (onemliTalep) ...[
                  const SizedBox(height: 6),
                  TextField(
                    controller: epostaCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-posta Adresiniz (Zorunlu)',
                      hintText: 'ornek@eposta.com',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                if (uyariMetni != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      uyariMetni!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.onErrorContainer,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Sürüm: v${GuncellemeServisi.mevcutSurum} (Build ${GuncellemeServisi.mevcutBuild}) • Teknik kayıt: ${loglar.length} adet\nResmi İletişim: aspardeveloper@gmail.com',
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
                        final ham = aciklamaCtrl.text.trim();
                        if (ham.length < 4) {
                          setModalState(() {
                            uyariMetni =
                                'Lütfen bildiriminizi en az birkaç kelimeyle açıklayın.';
                          });
                          return;
                        }
                        final mod = ModerasyonServisi.kontrolEt(
                          ham,
                          hizKontrolu: false,
                        );
                        if (!mod.izinli) {
                          setModalState(() {
                            uyariMetni = mod.sebep ??
                                'Geri bildirimlerde saygı ve ahlak kurallarına uyulması zorunludur.';
                          });
                          return;
                        }
                        final eposta = epostaCtrl.text.trim();
                        if (onemliTalep) {
                          final gecerliMail =
                              RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(eposta);
                          if (!gecerliMail) {
                            setModalState(() {
                              uyariMetni =
                                  'Önemli talepler için geçerli bir e-posta adresi girmelisiniz.';
                            });
                            return;
                          }
                        }

                        final sonLoglar = loglar.take(5).join('\n---\n');
                        final rapor =
                            'Huzur Vakti Hata Raporu (Aspar)\n'
                            'Sürüm: v${GuncellemeServisi.mevcutSurum}+${GuncellemeServisi.mevcutBuild}\n'
                            'Önemli: ${onemliTalep ? "Evet ($eposta)" : "Hayır"}\n'
                            'Tarih: ${DateTime.now().toIso8601String()}\n'
                            'Açıklama: $ham\n\n'
                            'Son Teknik Kayıtlar:\n'
                            '${sonLoglar.isEmpty ? "Kayıtlı çökme yok." : sonLoglar}';

                        final bulutaGitti =
                            await FirebaseCanliServisi.geriBildirimGonder(
                          aciklama: ham,
                          surum:
                              'v${GuncellemeServisi.mevcutSurum}+${GuncellemeServisi.mevcutBuild}',
                          sonLoglar: loglar,
                          onemli: onemliTalep,
                          eposta: onemliTalep ? eposta : '',
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (bulutaGitti) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Geri bildiriminiz geliştiriciye doğrudan iletildi. Teşekkürler!',
                                ),
                              ),
                            );
                          }
                        } else {
                          await SharePlus.instance.share(
                            ShareParams(
                              text: rapor,
                              subject:
                                  'Huzur Vakti v${GuncellemeServisi.mevcutSurum} Hata Raporu',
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
        ),
      ),
    );
  }
}
