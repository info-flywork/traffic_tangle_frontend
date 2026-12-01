import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/router/app_router.dart';
import 'package:traffic_tangle/core/theme/app_theme.dart';
import 'package:traffic_tangle/core/utils/app_scroll_behavior.dart';
import 'package:traffic_tangle/core/widgets/app_offline_banner.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      scrollBehavior: const AppScrollBehavior(),
      builder: (context, child) => AppOfflineBanner(
        text: LocaleKeys.common_offline.tr(),
        child: child ?? const SizedBox.shrink(),
      ),
      theme: AppTheme.lightTheme,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}
