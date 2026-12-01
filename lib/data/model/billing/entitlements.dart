import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'entitlements.g.dart';

/// GET /me/entitlements ve POST /billing/sync yanıtı (backend şablonu) —
/// premium durumu SUNUCUDAN.
@JsonSerializable()
class Entitlements extends Equatable implements BaseModel<Entitlements> {
  const Entitlements({this.isPremium, this.entitlements});

  factory Entitlements.fromJson(Map<String, dynamic> json) =>
      _$EntitlementsFromJson(json);

  static const none = Entitlements(isPremium: false, entitlements: []);

  final bool? isPremium;
  final List<EntitlementItem>? entitlements;

  bool get premium => isPremium ?? false;

  /// Etkin entitlement kimlikleri.
  List<String> get active => [
    for (final e in entitlements ?? const <EntitlementItem>[])
      if (e.id?.isNotEmpty ?? false) e.id!,
  ];

  @override
  Entitlements fromJson(Map<String, dynamic> json) =>
      Entitlements.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$EntitlementsToJson(this);

  @override
  List<Object?> get props => [premium, active];
}

@JsonSerializable()
class EntitlementItem extends Equatable implements BaseModel<EntitlementItem> {
  const EntitlementItem({this.id, this.expiresAt});

  factory EntitlementItem.fromJson(Map<String, dynamic> json) =>
      _$EntitlementItemFromJson(json);

  final String? id;
  final DateTime? expiresAt;

  @override
  EntitlementItem fromJson(Map<String, dynamic> json) =>
      EntitlementItem.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$EntitlementItemToJson(this);

  @override
  List<Object?> get props => [id, expiresAt];
}
