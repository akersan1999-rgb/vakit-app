import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final ciktiKlasoru = Directory('build/screenshots');
  if (!ciktiKlasoru.existsSync()) {
    ciktiKlasoru.createSync(recursive: true);
  }

  await integrationDriver(
    onScreenshot: (
      String screenshotName,
      List<int> screenshotBytes, [
      Map<String, Object?>? args,
    ]) async {
      final dosya = File('${ciktiKlasoru.path}/$screenshotName.png');
      dosya.parent.createSync(recursive: true);
      dosya.writeAsBytesSync(screenshotBytes);
      return true;
    },
  );
}
