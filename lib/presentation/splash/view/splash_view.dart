import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_fit_body.dart';
import 'package:traffic_tangle/core/widgets/app_state_switcher.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_state.dart';

part 'mixin/splash_view_mixin.dart';
part 'widgets/splash_animating_body.dart';
part 'widgets/splash_ready_body.dart';
part 'widgets/splash_skeleton_body.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SplashViewMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<SplashBloc, SplashState>(
        listener: onStateChanged,
        builder: (context, state) {
          // AR-30: durumlar arasında yumuşak geçiş; ilk yüklemede iskelet
          return AppStateSwitcher(
            child: switch (state) {
              SplashInitial() => const SplashSkeletonBody(),
              SplashAnimating() => const SplashAnimatingBody(),
              SplashReady() => const SplashReadyBody(),
            },
          );
        },
      ),
    );
  }
}
