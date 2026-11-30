import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/usage_metrics/data/datasources/usage_event_local_data_source.dart';
import 'package:jikgwan/features/usage_metrics/data/datasources/usage_event_remote_data_source.dart';
import 'package:jikgwan/features/usage_metrics/data/models/usage_event_model.dart';
import 'package:jikgwan/features/usage_metrics/data/repositories/usage_event_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'usage_event_test_helpers.dart';

class _FakeNetwork implements NetworkInfo {
  bool connected = true;

  @override
  Future<bool> get isConnected async => connected;
}

class _FakeRemote implements UsageEventRemoteDataSource {
  final batches = <List<String>>[];
  Exception? error;

  @override
  Future<void> send(List<UsageEventModel> events) async {
    batches.add([for (final e in events) e.eventId]);
    final error = this.error;
    if (error != null) throw error;
  }
}

void main() {
  late SharedPreferences preferences;
  late _FakeRemote remote;
  late _FakeNetwork network;
  final now = DateTime.utc(2026, 11, 30, 9);

  UsageEventRepositoryImpl build() => UsageEventRepositoryImpl(
    local: UsageEventLocalDataSourceImpl(preferences),
    remote: remote,
    networkInfo: network,
    now: () => now,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    remote = _FakeRemote();
    network = _FakeNetwork();
  });

  test('keeps queued events on the device across restarts', () async {
    build()
      ..enqueue(usageEvent('a'))
      ..enqueue(usageEvent('b'));
    await Future<void>.delayed(Duration.zero);

    expect(build().pendingCount, 2);
  });

  test('drops the oldest events beyond the queue limit', () async {
    final repository = build();
    for (var i = 0; i < UsageEventRepositoryImpl.maxQueueSize + 3; i++) {
      repository.enqueue(usageEvent('e$i'));
    }

    expect(repository.pendingCount, UsageEventRepositoryImpl.maxQueueSize);
    await repository.flush();
    expect(remote.batches.first.first, 'e3');
  });

  test('sends in batches of 100 and empties the queue', () async {
    final repository = build();
    for (var i = 0; i < 250; i++) {
      repository.enqueue(usageEvent('e$i'));
    }

    final result = await repository.flush();

    expect((result as Ok<int>).value, 250);
    expect(remote.batches.map((b) => b.length), [100, 100, 50]);
    expect(repository.pendingCount, 0);
  });

  test('keeps events for the next try when the server fails', () async {
    remote.error = const ServerException();
    final repository = build()..enqueue(usageEvent('a'));

    final result = await repository.flush();

    expect((result as Err).failure, isA<ServerFailure>());
    expect(repository.pendingCount, 1);
  });

  test('drops a batch the server rejects as invalid', () async {
    remote.error = const InvalidRequestException();
    final repository = build()..enqueue(usageEvent('a'));

    await repository.flush();

    expect(repository.pendingCount, 0);
  });

  test('does not send while offline', () async {
    network.connected = false;
    final repository = build()..enqueue(usageEvent('a'));

    final result = await repository.flush();

    expect((result as Err).failure, isA<NetworkFailure>());
    expect(remote.batches, isEmpty);
    expect(repository.pendingCount, 1);
  });

  test('drops events older than 7 days before sending', () async {
    final repository = build()
      ..enqueue(usageEvent('old', occurredAt: DateTime.utc(2026, 11, 20)))
      ..enqueue(usageEvent('new'));

    await repository.flush();

    expect(remote.batches.single, ['new']);
  });

  test('overlapping flushes send each event once', () async {
    final repository = build()..enqueue(usageEvent('a'));

    await Future.wait([repository.flush(), repository.flush()]);

    expect(remote.batches, hasLength(1));
  });

  test('install id is created once and reused', () {
    final local = UsageEventLocalDataSourceImpl(preferences);
    var created = 0;
    String create() => 'id-${++created}';

    expect(local.installId(create), 'id-1');
    expect(local.installId(create), 'id-1');
  });
}
