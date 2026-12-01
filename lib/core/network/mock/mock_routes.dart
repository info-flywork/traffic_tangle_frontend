/// Mock endpoint kayıtları: `'<METHOD> <path>'` -> `assets/mock/<dosya>.json`
///
/// Üretildi: tools/integrate.py — elle düzenleme yerine manifest'i güncelle.
/// `MOCK_SCENARIO=empty` iken önce `<dosya>.empty.json` aranır.
const Map<String, String> mockRoutes = {
  'POST /auth/sync': 'assets/mock/auth_sync.json',
  'GET /me/entitlements': 'assets/mock/entitlements.json',
  'POST /billing/sync': 'assets/mock/entitlements.json',
  'POST /auth/device': 'assets/mock/auth_device.json',
  'POST /auth/refresh': 'assets/mock/auth_refresh.json',
  'GET /me/bootstrap': 'assets/mock/me_bootstrap.json',
  'GET /me/progress': 'assets/mock/me_progress.json',
  'PATCH /me/progress': 'assets/mock/me_progress.json',
  'POST /levels/:number/complete': 'assets/mock/level_complete.json',
  'POST /wallet/spend': 'assets/mock/wallet_spend.json',
  'POST /boosters/:type/use': 'assets/mock/booster_use.json',
  'GET /city/next-building': 'assets/mock/city_next_building.json',
  'POST /buildings/:id/renew': 'assets/mock/building_renew.json',
  'GET /jobs/:id': 'assets/mock/task_status.json',
  'POST /media': 'assets/mock/media_upload.json',
  'DELETE /media/:id': 'assets/mock/ok.json',
};
