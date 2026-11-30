import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_app_info.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_event.dart';
import 'package:jikgwan/features/usage_metrics/domain/repositories/usage_event_repository.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_route_observer.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_tracker.dart';

class _MemoryRepository implements UsageEventRepository {
  final events = <UsageEvent>[];
  var flushes = 0;

  @override
  void enqueue(UsageEvent event) => events.add(event);

  @override
  int get pendingCount => events.length;

  @override
  Future<Result<int>> flush() async {
    flushes++;
    return Ok(events.length);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MemoryRepository repository;
  late UsageTracker tracker;

  setUp(() {
    repository = _MemoryRepository();
    var id = 0;
    tracker = UsageTracker(
      repository: repository,
      appInfo: const UsageAppInfo(
        appVersion: '2.0.1',
        platform: 'android',
        osVersion: '14',
      ),
      installId: 'install',
      newId: () => 'id-${id++}',
      now: () => DateTime.utc(2026, 11, 30, 8),
    );
  });

  List<String> screens() => [
    for (final e in repository.events)
      if (e.eventType == UsageEventType.screen) '${e.previousRoute}>${e.name}',
  ];

  test('tab switches and detail screens become screen events', () {
    tracker
      ..tab('home')
      ..tab('home') // 같은 탭을 다시 눌러도 한 번만
      ..tab('players')
      ..screen('playerDetail')
      ..returnToTab();

    expect(screens(), [
      'null>home',
      'home>players',
      'players>playerDetail',
      'playerDetail>players',
    ]);
    final event = repository.events.last;
    expect(event.route, 'players');
    expect(event.installId, 'install');
    expect(event.sessionId, 'id-0');
    expect(event.appVersion, '2.0.1');
  });

  test('actions and errors carry the current screen', () {
    tracker
      ..tab('home')
      ..action('attendance_check', {'gameId': 'g1', 'source': 'summary'})
      ..error('api_error', message: 'HTTP 502', statusCode: 502, path: '/x');

    final action = repository.events[1];
    expect(action.eventType, UsageEventType.action);
    expect(action.route, 'home');
    expect(action.params, {'gameId': 'g1', 'source': 'summary'});
    final error = repository.events[2];
    expect(error.eventType, UsageEventType.error);
    expect(error.params, {
      'message': 'HTTP 502',
      'statusCode': 502,
      'path': '/x',
    });
  });

  test('long error messages are cut to 200 characters', () {
    tracker.error('flutter_error', message: 'x' * 500);

    expect(
      (repository.events.single.params!['message']! as String).length,
      200,
    );
  });

  test('start records app_start once and sends right away', () async {
    tracker
      ..start()
      ..start();
    await Future<void>.delayed(Duration.zero);

    expect(repository.events.single.eventType, UsageEventType.start);
    expect(repository.events.single.name, 'app_start');
    expect(repository.flushes, 1);
    tracker.dispose();
  });

  test('disabled tracker records nothing', () {
    UsageTracker.disabled()
      ..tab('home')
      ..action('x');
    expect(repository.events, isEmpty);
  });

  group('UsageRouteObserver', () {
    PageRoute<void> page(String? name) => PageRouteBuilder<void>(
      settings: RouteSettings(name: name),
      pageBuilder: (_, _, _) => const SizedBox(),
    );

    test('counts pages, returns to the tab, ignores sheets', () {
      final observer = UsageRouteObserver(tracker);
      final shell = page(null);
      final detail = page('teamDetail');
      final sheet = RawDialogRoute<void>(
        pageBuilder: (_, _, _) => const SizedBox(),
      );

      tracker.tab('teams');
      observer
        ..didPush(shell, null)
        ..didPush(detail, shell)
        ..didPush(sheet, detail)
        ..didPop(sheet, detail)
        ..didPop(detail, shell);

      expect(screens(), ['null>teams', 'teams>teamDetail', 'teamDetail>teams']);
    });
  });
}
