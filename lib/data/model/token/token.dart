import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'token.g.dart';

@JsonSerializable()
class Token extends Equatable implements BaseModel<Token> {
  const Token({this.accessToken, this.refreshToken});

  factory Token.fromJson(Map<String, dynamic> json) => _$TokenFromJson(json);

  final String? accessToken;
  final String? refreshToken;

  @override
  Token fromJson(Map<String, dynamic> json) => Token.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$TokenToJson(this);

  @override
  List<Object?> get props => [accessToken, refreshToken];
}
