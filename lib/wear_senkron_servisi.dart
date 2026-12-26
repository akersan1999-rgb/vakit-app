import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'diyanet_vakit_servisi.dart';

/// Telefon uygulamasından eşli Wear OS saatine Play Store kurulum isteği
/// (`RemoteActivityHelper`) ve ortak vakit verisi (Wearable Data Layer) gönderir.
class WearSenkronServisi {
  static const _kanal = MethodChannel('com.ersanak.huzurvakti/wear');
  static const String wearPackageId = 'com.ersanak.huzurvakti.wear';

  /// Eşli Wear OS saatinde doğrudan Play Store uygulama sayfasını açar.
  static Future<bool> saattePlayStoreAc() async {
    try {
      final sonuc = await _kanal.invokeMethod<bool>(
        'saattePlayStoreAc',
        {'packageId': wearPackageId},
      );
      return sonuc == true;
    } catch (_) {
      return false;
    }
  }

  /// Telefonun tek vakit kaynağı (`DiyanetVakitServisi`) verisini saate iletir.
  static Future<bool> saateVakitleriGonder({
    required String sehirAdi,
    required GunlukVakitKaydi kayit,
  }) async {
    try {
      final fmt = DateFormat('HH:mm');
      final payload = jsonEncode({
        'sehir': sehirAdi,
        'tarih': kayit.tarihAnahtari,
        'kaynak': kayit.kaynak,
        'imsak': fmt.format(kayit.imsak),
        'gunes': fmt.format(kayit.gunes),
        'ogle': fmt.format(kayit.ogle),
        'ikindi': fmt.format(kayit.ikindi),
        'aksam': fmt.format(kayit.aksam),
        'yatsi': fmt.format(kayit.yatsi),
      });
      final sonuc = await _kanal.invokeMethod<bool>(
        'saateVakitGonder',
        {'payload': payload},
      );
      return sonuc == true;
    } catch (_) {
      return false;
    }
  }
}
