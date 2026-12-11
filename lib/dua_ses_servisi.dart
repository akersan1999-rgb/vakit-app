import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Dualar ve Namaz Duaları için sesli okuma servisi.
/// Kur'an ayeti olan dualarda stüdyo Mishary Alafasy tilaveti,
/// diğer dualarda çevrimdışı yerel Arapça seslendirme kullanır.
class DuaSesServisi {
  static const _channel = MethodChannel('com.ersanak.huzurvakti/widget');
  static final AudioPlayer _player = AudioPlayer();
  static String? _calanId;

  static String? get calanId => _calanId;

  /// Bilinen Kur'an duaları için AlQuran Cloud global ayet numaraları
  static int? _kuranAyetNoBul(String baslik) {
    final b = baslik.toLowerCase();
    if (b.contains('âyetel') || b.contains('ayetel')) return 262; // Bakara 255
    if (b.contains('rabbenâ âtinâ') || b.contains('rabbena atina')) return 208; // Bakara 201
    if (b.contains('rabbenâğfirlî') || b.contains('rabbenagfirli')) return 1791; // İbrahim 41
    if (b.contains('fâtiha') || b.contains('fatiha')) return 1;
    if (b.contains('ihlâs') || b.contains('ihlas')) return 6222;
    if (b.contains('felak')) return 6226;
    if (b.contains('nâs') || b.contains('nas suresi')) return 6231;
    if (b.contains('inşirah') || b.contains('insirah')) return 6091;
    if (b.contains('yûnus') || b.contains('yunus')) return 2570; // Enbiya 87
    return null;
  }

  static Future<bool> calVeyaDurdur({
    required String id,
    required String baslik,
    required String arapca,
    VoidCallback? onBitti,
  }) async {
    if (_calanId == id) {
      await durdur();
      return false;
    }
    await durdur();
    _calanId = id;

    final ayetNo = _kuranAyetNoBul(baslik);
    if (ayetNo != null) {
      try {
        _player.onPlayerComplete.first.then((_) {
          if (_calanId == id) {
            _calanId = null;
            onBitti?.call();
          }
        });
        await _player.play(
          UrlSource(
            'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$ayetNo.mp3',
          ),
        );
        return true;
      } catch (_) {
        // İnternet yoksa çevrimdışı Arapça TTS'e düş
      }
    }

    if (arapca.trim().isNotEmpty) {
      try {
        await _channel.invokeMethod('speakArabic', {'text': arapca});
        return true;
      } catch (_) {}
    }
    _calanId = null;
    return false;
  }

  static Future<void> durdur() async {
    _calanId = null;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _channel.invokeMethod('stopSpeak');
    } catch (_) {}
  }
}
