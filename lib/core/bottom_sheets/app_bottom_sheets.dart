import 'package:traffic_tangle/core/bottom_sheets/bottom_sheet_handler.dart';

/// Projedeki tüm bottom sheet'lerin tek giriş noktası.
/// Yeni sheet: `bottom_sheets/widgets/` altına UI yaz -> buraya metod ekle.
final class AppBottomSheets extends BottomSheetHandler {
  AppBottomSheets._init();

  static final AppBottomSheets _instance = AppBottomSheets._init();
  static AppBottomSheets get instance => _instance;
}
