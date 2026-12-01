import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/app.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/init/app_init.dart';
import 'package:traffic_tangle/core/integrations/integrations.dart';
import 'package:traffic_tangle/core/router/app_router.dart';
import 'package:traffic_tangle/core/store/background_services.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';

Future<void> main() async {
  await AppInit.initialize();
  configureDependencies();
  // Yalnızca kayıtlı cihaz oturumunu okur (ağ yok)
  await Integrations.initialize(useMock: StringConstants.useMock);
  runApp(
    EasyLocalization(
      supportedLocales: AppInit.supportedLocales,
      fallbackLocale: AppInit.fallbackLocale,
      path: AppInit.translationsPath,
      child: const App(),
    ),
  );
  // İlk kareden sonra, paralel: RevenueCat + yerel bildirimler, yerel depo
  // tazeleyici + bekleyen değişiklik kuyruğu
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      Integrations.initializeDeferred(useMock: StringConstants.useMock),
    );
    startBackgroundServices(
      overlayContext: () => rootNavigatorKey.currentContext,
    );
  });
}
