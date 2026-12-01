import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'sync_result.g.dart';

/// POST /auth/sync yanıtı (backend şablonu): `{ user: { id, … }, created }`.
/// `user.id` = backend kullanıcı kimliği — RevenueCat app_user_id ve OneSignal
/// external_id budur.
@JsonSerializable()
class SyncResult extends Equatable implements BaseModel<SyncResult> {
  const SyncResult({this.user, this.created});

  factory SyncResult.fromJson(Map<String, dynamic> json) =>
      _$SyncResultFromJson(json);

  final SyncUser? user;
  final bool? created;

  String get userId => user?.id ?? '';
  bool get isNew => created ?? false;

  @override
  SyncResult fromJson(Map<String, dynamic> json) => SyncResult.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$SyncResultToJson(this);

  @override
  List<Object?> get props => [user, created];
}

@JsonSerializable()
class SyncUser extends Equatable implements BaseModel<SyncUser> {
  const SyncUser({this.id, this.locale});

  factory SyncUser.fromJson(Map<String, dynamic> json) =>
      _$SyncUserFromJson(json);

  final String? id;
  final String? locale;

  @override
  SyncUser fromJson(Map<String, dynamic> json) => SyncUser.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$SyncUserToJson(this);

  @override
  List<Object?> get props => [id, locale];
}
