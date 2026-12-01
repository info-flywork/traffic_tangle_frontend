// f2f: golden testleri için süre sınırı (widget testlerinde --timeout
// etkisiz; varsayılan 10 dk).
// Sonsuz animasyon / hiç bitmeyen görsel yüklemesi tüm görsel kontrolü bekletmesin.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  if (binding is AutomatedTestWidgetsFlutterBinding) {
    binding.defaultTestTimeout = const Timeout(Duration(minutes: 2));
  }
  await testMain();
}
