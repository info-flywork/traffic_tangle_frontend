import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';
import 'package:traffic_tangle/data/model/media/media_asset.dart';

/// Görsel yükleme (skill: media-pipeline). Fotoğrafı ekran seçer
/// (`image_picker`, `maxWidth: 1600, imageQuality: 80` — telefonda küçültülür,
/// 4–8 MB yerine ~300–500 KB gider); bu repository yükler. Dönen `id`
/// uygulamanın kendi kaydına bağlanır (ör. PATCH /me { avatar_media_id }).
class MediaRepository {
  MediaRepository(this._networkManager);

  final NetworkManager _networkManager;

  /// `kind`: uygulamanın klasörü içindeki alt klasör (avatars, posts, chats…).
  Future<MediaAsset> upload(
    String filePath, {
    String kind = 'images',
    void Function(double progress)? onProgress,
  }) => _networkManager.upload<MediaAsset>(
    path: '/media',
    filePath: filePath,
    fields: {'kind': kind},
    parserModel: MediaAsset.fromJson,
    onProgress: onProgress,
  );

  Future<void> delete(String id) =>
      _networkManager.sendVoid(path: '/media/$id', method: RequestType.delete);
}
