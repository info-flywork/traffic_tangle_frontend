import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/dialogs/app_dialogs.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/core/widgets/app_error_state.dart';
import 'package:traffic_tangle/core/widgets/app_lives.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/core/widgets/app_skeleton.dart';
import 'package:traffic_tangle/core/widgets/app_state_switcher.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_bloc.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_event.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_state.dart';

part 'mixin/section_select_view_mixin.dart';
part 'widgets/section_select_error_body.dart';
part 'widgets/section_select_loaded_body.dart';
part 'widgets/section_select_skeleton_body.dart';

class SectionSelectView extends StatefulWidget {
  const SectionSelectView({super.key});

  @override
  State<SectionSelectView> createState() => _SectionSelectViewState();
}

class _SectionSelectViewState extends State<SectionSelectView>
    with SectionSelectViewMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<SectionSelectBloc, SectionSelectState>(
        listener: onStateChanged,
        builder: (context, state) {
          // AR-30: durumlar arasında yumuşak geçiş; ilk yüklemede iskelet
          return AppStateSwitcher(
            child: switch (state) {
              SectionSelectLoading() => const SectionSelectSkeletonBody(),
              SectionSelectLoaded() => SectionSelectLoadedBody(
                state: state,
                onLevelTap: onLevelTap,
              ),
              SectionSelectError() => SectionSelectErrorBody(onRetry: onRetry),
            },
          );
        },
      ),
    );
  }
}
