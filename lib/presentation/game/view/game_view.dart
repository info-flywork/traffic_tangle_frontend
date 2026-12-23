import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data' show Float32List;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/gestures.dart' show DragStartBehavior, kPanSlop;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/physics.dart' as fsp;
import 'package:flutter_scene/scene.dart' as fs;
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart' as rp;
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/game/board_geometry.dart';
import 'package:traffic_tangle/core/game/bus_sprites.dart';
import 'package:traffic_tangle/core/game/drag_motion.dart';
import 'package:traffic_tangle/core/game/drag_path.dart';
import 'package:traffic_tangle/core/game/level_clock_controller.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/core/widgets/app_error_state.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/core/widgets/app_skeleton.dart';
import 'package:traffic_tangle/core/widgets/app_state_switcher.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/snake_route.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:vector_math/vector_math.dart' as vm;
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'widgets/candy_booster.dart';

part 'mixin/game_view_mixin.dart';
part 'widgets/game_board_area.dart';
part 'widgets/game_puzzle.dart';
part 'widgets/game_bus3d.dart';
part 'widgets/game_board_car.dart';
part 'widgets/game_board_hand.dart';
part 'widgets/game_car_overlay.dart';
part 'widgets/game_car_sprite.dart';
part 'widgets/game_color_dot.dart';
part 'widgets/game_color_picker.dart';
part 'widgets/game_error_body.dart';
part 'widgets/game_exit_fx.dart';
part 'widgets/game_gate_tile.dart';
part 'widgets/game_goal_bits.dart';
part 'widgets/game_goal_panel.dart';
part 'widgets/game_modal_card.dart';
part 'widgets/game_modal_hint.dart';
part 'widgets/game_modal_out_of.dart';
part 'widgets/game_modal_paused.dart';
part 'widgets/game_modal_reset_confirm.dart';
part 'widgets/game_modal_resume_offer.dart';
part 'widgets/game_ready_body.dart';
part 'widgets/game_ready_column.dart';
part 'widgets/game_skeleton_body.dart';
part 'widgets/game_skip_row.dart';
part 'widgets/game_snake.dart';
part 'widgets/game_tip.dart';
part 'widgets/game_tip_texts.dart';
part 'widgets/game_tool_bar.dart';
part 'widgets/game_tool_bar_items.dart';
part 'widgets/game_urgency.dart';

class GameView extends StatefulWidget {
  const GameView({super.key});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView>
    with TickerProviderStateMixin, WidgetsBindingObserver, GameViewMixin {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => onBack(),
      child: Scaffold(
        body: BlocConsumer<GameBloc, GameState>(
          listener: onStateChanged,
          builder: (context, state) {
            // AR-30: durumlar arasında yumuşak geçiş; ilk yüklemede iskelet
            return AppStateSwitcher(
              child: switch (state) {
                GameLoading() => const GameSkeletonBody(),
                final GameReady s => GameReadyBody(
                  key: const ValueKey('ready'),
                  state: s,
                  clock: clock,
                  onSettings: onSettings,
                ),
                GameError() => GameErrorBody(onRetry: onRetry),
              },
            );
          },
        ),
      ),
    );
  }
}
