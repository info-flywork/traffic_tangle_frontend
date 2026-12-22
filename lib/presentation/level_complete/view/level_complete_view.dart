import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_lives.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_state_switcher.dart';
import 'package:traffic_tangle/core/widgets/world_background.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_bloc.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_event.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_state.dart';

part 'mixin/level_complete_view_mixin.dart';
part 'widgets/level_complete_animating_body.dart';
part 'widgets/level_complete_result_card.dart';
part 'widgets/level_complete_skeleton_body.dart';

class LevelCompleteView extends StatefulWidget {
  const LevelCompleteView({super.key});

  @override
  State<LevelCompleteView> createState() => _LevelCompleteViewState();
}

class _LevelCompleteViewState extends State<LevelCompleteView>
    with LevelCompleteViewMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<LevelCompleteBloc, LevelCompleteState>(
        listener: onStateChanged,
        builder: (context, state) {
          // AR-30: durumlar arasında yumuşak geçiş; ilk yüklemede iskelet
          return AppStateSwitcher(
            child: switch (state) {
              LevelCompleteInitial() => const LevelCompleteSkeletonBody(),
              // Animasyon → hazır aynı kart: aynı tip + key ile yerinde
              // güncellenir; giriş animasyonu ve geçiş iki kez oynamaz.
              LevelCompleteAnimating() => LevelCompleteAnimatingBody(
                key: const ValueKey('result'),
                state: state,
              ),
              LevelCompleteReady() => LevelCompleteAnimatingBody.ready(
                key: const ValueKey('result'),
                state: state,
              ),
            },
          );
        },
      ),
    );
  }
}
