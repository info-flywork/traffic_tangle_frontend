import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/core/widgets/app_skeleton.dart';
import 'package:traffic_tangle/core/widgets/app_state_switcher.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';
import 'package:url_launcher/url_launcher.dart';

part 'mixin/settings_view_mixin.dart';
part 'widgets/settings_loaded_body.dart';
part 'widgets/settings_skeleton_body.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> with SettingsViewMixin {
  final ValueListenable<bool> _noAds = getIt.isRegistered<NoAdsStore>()
      ? getIt<NoAdsStore>().active
      : ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<SettingsBloc, SettingsState>(
        listener: onStateChanged,
        builder: (context, state) {
          // AR-30: durumlar arasında yumuşak geçiş; ilk yüklemede iskelet
          return AppStateSwitcher(
            child: switch (state) {
              SettingsLoading() => const SettingsSkeletonBody(),
              // "Gizlilik seçenekleri" yalnız rıza formu gerekli bölgede
              // "Gizlilik seçenekleri" yalnız rıza formu gerekli bölgede;
              // "Reklamları Kaldır" yalnız reklamlar açıkken görünür.
              SettingsLoaded() => ValueListenableBuilder<bool>(
                valueListenable: AppAds.instance.privacyOptionsRequired,
                builder: (context, privacyOptions, _) =>
                    ValueListenableBuilder<bool>(
                      valueListenable: _noAds,
                      builder: (context, noAds, _) => SettingsLoadedBody(
                        state: state,
                        onClose: onClose,
                        onSoundToggle: onSoundToggle,
                        onMusicToggle: onMusicToggle,
                        onVibrationToggle: onVibrationToggle,
                        onPrivacyTap: onPrivacyTap,
                        onSupportTap: onSupportTap,
                        onRestoreTap: onRestoreTap,
                        onRemoveAdsTap: noAds ? null : onRemoveAdsTap,
                        onPrivacyOptionsTap: privacyOptions
                            ? onPrivacyOptionsTap
                            : null,
                      ),
                    ),
              ),
            },
          );
        },
      ),
    );
  }
}
