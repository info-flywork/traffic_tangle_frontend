import 'dart:async';

import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';
import 'package:traffic_tangle/data/model/task/task_status.dart';

/// Uzun işin takibi (skill: long-running-jobs): iş bitene kadar artan aralıkla
/// sorar (1 sn → 2 sn → 3 sn, en fazla 5 sn) ve her değişikliği yayınlar;
/// bitince (done / failed) akış kapanır. Dinleyen kalmayınca sormayı bırakır.
// AR-28: canlı durum — her soru taze olmalı, önbelleğe alınmaz
// (iş bitince durur)
class TaskRepository {
  TaskRepository(
    this._networkManager, {
    Future<void> Function(Duration)? wait,
  }) : _wait = wait ?? Future<void>.delayed;

  final NetworkManager _networkManager;
  final Future<void> Function(Duration) _wait;

  Stream<TaskStatus> watch(String id) async* {
    TaskStatus? last;
    for (var i = 0; ; i++) {
      final s = await _networkManager.send<TaskStatus>(
        path: '/jobs/$id',
        method: RequestType.get,
        parserModel: TaskStatus.fromJson,
      );
      if (s == null) throw NetworkException.emptyResponse();
      if (s != last) yield s;
      last = s;
      if (s.isFinished) return;
      await _wait(Duration(seconds: (i + 1).clamp(1, 5)));
    }
  }
}
