// Recebe os prints do integration_test/app_test.dart e os grava em capturas/.
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (nome, bytes, [argumentos]) async {
    final arquivo = File('capturas/$nome.png');
    await arquivo.create(recursive: true);
    await arquivo.writeAsBytes(bytes);
    return true;
  },
);
