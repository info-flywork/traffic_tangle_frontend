import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/data/model/task/task_status.dart';
import 'package:traffic_tangle/domain/task/task_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.bodies);
  final List<String> bodies;
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    bodies[calls++],
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
  @override
  void close({bool force = false}) {}
}

String _task(String status, String? stage, int progress) =>
    '{"status":"success","data":{"id":"t1","status":"$status",'
    '"stage":${stage == null ? null : '"$stage"'},"progress":$progress}}';

void main() {
  test(
    'uzun iş: değişen her durumu yayınlar, bitince sormayı bırakır',
    () async {
      final server = _Server([
        _task('running', 'reading', 10),
        _task('running', 'reading', 10),
        _task('running', 'analyzing', 60),
        _task('done', null, 100),
      ]);
      final dio = Dio(BaseOptions(baseUrl: 'http://x'))
        ..httpClientAdapter = server;
      final waits = <Duration>[];
      final repo = TaskRepository(
        NetworkManager(dio),
        wait: (d) async => waits.add(d),
      );
      final seen = await repo.watch('t1').toList();
      expect(seen.map((s) => (s.stage, s.progress)), [
        ('reading', 10),
        ('analyzing', 60),
        (null, 100),
      ]);
      expect(seen.last.isFinished, isTrue);
      expect(server.calls, 4);
      expect(waits, const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 3),
      ]);
    },
  );

  test('TaskStatus snake_case okur', () {
    final s = TaskStatus.fromJson(const {
      'id': 'a',
      'eta_s': 20,
      'status': 'queued',
    });
    expect(s.etaS, 20);
  });
}
