// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskStatus _$TaskStatusFromJson(Map<String, dynamic> json) => TaskStatus(
  id: json['id'] as String,
  kind: json['kind'] as String? ?? '',
  status: json['status'] as String? ?? 'queued',
  stage: json['stage'] as String?,
  progress: (json['progress'] as num?)?.toInt() ?? 0,
  etaS: (json['eta_s'] as num?)?.toInt(),
  result: json['result'] as Map<String, dynamic>?,
  error: json['error'] as String?,
);

Map<String, dynamic> _$TaskStatusToJson(TaskStatus instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': instance.kind,
      'status': instance.status,
      'stage': instance.stage,
      'progress': instance.progress,
      'eta_s': instance.etaS,
      'result': instance.result,
      'error': instance.error,
    };
