import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'task_status.g.dart';

/// Uzun işin durumu (şablon — GET /jobs/:id, BE-29).
@JsonSerializable()
class TaskStatus extends Equatable implements BaseModel<TaskStatus> {
  const TaskStatus({
    required this.id,
    this.kind = '',
    this.status = 'queued',
    this.stage,
    this.progress = 0,
    this.etaS,
    this.result,
    this.error,
  });

  factory TaskStatus.fromJson(Map<String, dynamic> json) =>
      _$TaskStatusFromJson(json);

  final String id;
  final String kind;

  /// queued | running | done | failed
  final String status;

  /// İşin bildirdiği aşama anahtarı (ör. `reading`) — ekran kendi dilinde
  /// gösterir.
  final String? stage;
  final int progress;
  final int? etaS;
  final Map<String, dynamic>? result;
  final String? error;

  bool get isFinished => status == 'done' || status == 'failed';

  @override
  TaskStatus fromJson(Map<String, dynamic> json) => TaskStatus.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$TaskStatusToJson(this);

  @override
  List<Object?> get props => [id, status, stage, progress, etaS, error];
}
