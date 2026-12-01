import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

class KibleEkrani extends StatefulWidget {
  const KibleEkrani({super.key});

  @override
  State<KibleEkrani> createState() => _KibleEkraniState();
}

class _KibleEkraniState extends State<KibleEkrani> {
  double _kibleAcisi = Qibla(Coordinates(41.0082, 28.9784)).direction;
  String _konumBilgisi = 'Varsayılan konum (İstanbul)';

  @override
  void initState() {
    super.initState();
    _konumuAl();
  }

  Future<void> _konumuAl() async {
    try {
      final izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.always ||
          izin == LocationPermission.whileInUse) {
        final pos = await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition();
        if (!mounted) return;
        setState(() {
          _kibleAcisi = Qibla(Coordinates(pos.latitude, pos.longitude)).direction;
          _konumBilgisi =
              'GPS: ${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)}';
        });
      }
    } catch (_) {
      // Varsayilan konumla devam et
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kıble Pusulası'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _konumuAl,
            icon: const Icon(Icons.my_location),
            tooltip: 'Konumu güncelle',
          ),
        ],
      ),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (context, snapshot) {
          final pusula = snapshot.data?.heading;

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (pusula == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.explore_off, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      'Bu cihazda pusula sensörü bulunamadı veya okunamadı.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Konumunuz için Kıble açısı: ${_kibleAcisi.toStringAsFixed(1)}°',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            );
          }

          final fark = ((_kibleAcisi - pusula + 540) % 360) - 180;
          final hizali = fark.abs() <= 5;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    hizali ? 'Kıble yönündesiniz' : 'Telefonu oka doğru çevirin',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: hizali ? const Color(0xFF0F6B5B) : cs.onSurface,
                        ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hizali
                          ? cs.primaryContainer
                          : cs.surfaceContainerHighest,
                      border: Border.all(
                        color: hizali ? const Color(0xFF0F6B5B) : cs.outline,
                        width: 4,
                      ),
                    ),
                    child: Center(
                      child: Transform.rotate(
                        angle: fark * math.pi / 180,
                        child: Icon(
                          Icons.navigation,
                          size: 120,
                          color: hizali ? const Color(0xFF0F6B5B) : cs.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Kıble Açısı: ${_kibleAcisi.toStringAsFixed(1)}°  •  Pusula: ${pusula.toStringAsFixed(0)}°',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _konumBilgisi,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Doğru sonuç için telefonu yere paralel tutun ve metal/mıknatıstan uzaklaştırın.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
