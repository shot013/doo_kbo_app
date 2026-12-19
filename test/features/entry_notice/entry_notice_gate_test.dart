import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/entry_notice/domain/entities/entry_notice.dart';
import 'package:jikgwan/features/entry_notice/domain/repositories/entry_notice_repository.dart';
import 'package:jikgwan/features/entry_notice/presentation/entry_notice_actions.dart';
import 'package:jikgwan/features/entry_notice/presentation/providers/entry_notice_providers.dart';
import 'package:jikgwan/features/entry_notice/presentation/widgets/entry_notice_gate.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_app_info.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';

/// 다음 응답을 테스트에서 바꿀 수 있는 저장소.
class _FakeRepository implements EntryNoticeRepository {
  Result<EntryNotice?> next = const Ok(null);
  final queries = <(String, String)>[];

  @override
  Future<Result<EntryNotice?>> getActiveNotice({
    required String platform,
    required String appVersion,
  }) async {
    queries.add((platform, appVersion));
    return next;
  }
}

class _FakeActions implements EntryNoticeActions {
  final calls = <String>[];

  @override
  Future<void> openStore() async => calls.add('store');

  @override
  Future<void> exitApp() async => calls.add('exit');
}

class _FakeAnalytics implements EntryNoticeAnalytics {
  final events = <String>[];

  @override
  void shown(EntryNotice notice) => events.add('shown:${notice.id}');

  @override
  void confirmed(EntryNotice notice) => events.add('confirm:${notice.id}');

  @override
  Future<void> flush() async => events.add('flush');
}

final _maintenance = EntryNotice(
  id: 3,
  type: EntryNoticeType.maintenance,
  title: '서버 점검 안내',
  message: '더 안정적인 서비스를 위해 점검하고 있어요.',
  startsAt: DateTime.utc(2026, 12, 2, 17),
  endsAt: DateTime.utc(2026, 12, 2, 21),
);

const _forceUpdate = EntryNotice(
  id: 7,
  type: EntryNoticeType.forceUpdate,
  title: '업데이트가 필요해요',
  message: '새 버전에서만 앱을 이용할 수 있어요.',
);

const _etc = EntryNotice(
  id: 9,
  type: EntryNoticeType.etc,
  title: '서비스 이용 안내',
  message: '잠시 뒤 다시 이용해 주세요.',
);

void main() {
  late _FakeRepository repository;
  late _FakeActions actions;
  late _FakeAnalytics analytics;

  setUp(() {
    repository = _FakeRepository();
    actions = _FakeActions();
    analytics = _FakeAnalytics();
  });

  Future<ProviderContainer> pumpGate(WidgetTester tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final container = ProviderContainer(
      overrides: [
        usageAppInfoProvider.overrideWithValue(
          const UsageAppInfo(
            appVersion: '2.1.0',
            platform: 'android',
            osVersion: '15',
          ),
        ),
        entryNoticeRepositoryProvider.overrideWithValue(repository),
        entryNoticeActionsProvider.overrideWithValue(actions),
        entryNoticeAnalyticsProvider.overrideWithValue(analytics),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          builder: (context, child) =>
              EntryNoticeGate(navigatorKey: navigatorKey, child: child!),
          home: const Scaffold(body: Text('홈 화면')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('opens the app normally without a notice', (tester) async {
    await pumpGate(tester);

    expect(find.text('홈 화면'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(repository.queries, [('android', '2.1.0')]);
  });

  testWidgets('opens the app normally when the check fails', (tester) async {
    repository.next = const Err(ServerFailure());
    await pumpGate(tester);

    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets(
    'blocks with a maintenance popup that outside taps and back cannot close',
    (tester) async {
      repository.next = Ok(_maintenance);
      await pumpGate(tester);

      expect(find.text('서버 점검 안내'), findsOneWidget);
      expect(
        find.text('점검 시간  12월 3일(목) 02:00 ~ 06:00', findRichText: true),
        findsOneWidget,
      );
      expect(analytics.events, ['shown:3']);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('서버 점검 안내'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('서버 점검 안내'), findsOneWidget);

      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(analytics.events, ['shown:3', 'confirm:3', 'flush']);
      expect(actions.calls, ['exit']);
    },
  );

  testWidgets('force update opens the store and then exits', (tester) async {
    repository.next = const Ok(_forceUpdate);
    await pumpGate(tester);

    expect(find.text('업데이트가 필요해요'), findsOneWidget);
    expect(find.textContaining('점검 시간', findRichText: true), findsNothing);
    expect(find.text('확인'), findsNothing);

    await tester.tap(find.text('업데이트'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['store', 'exit']);
  });

  testWidgets('other notices only exit', (tester) async {
    repository.next = const Ok(_etc);
    await pumpGate(tester);

    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['exit']);
  });

  testWidgets('checks again on resume and shows a new notice', (tester) async {
    await pumpGate(tester);
    expect(find.byType(Dialog), findsNothing);

    repository.next = const Ok(_etc);
    await resume(tester);

    expect(repository.queries, hasLength(2));
    expect(find.text('서비스 이용 안내'), findsOneWidget);
  });

  testWidgets('updates the popup when the notice changes on resume', (
    tester,
  ) async {
    repository.next = Ok(_maintenance);
    await pumpGate(tester);

    repository.next = const Ok(_forceUpdate);
    await resume(tester);

    expect(find.text('서버 점검 안내'), findsNothing);
    expect(find.text('업데이트가 필요해요'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(analytics.events, ['shown:3', 'shown:7']);
  });

  testWidgets('closes the popup when the notice is gone on resume', (
    tester,
  ) async {
    repository.next = Ok(_maintenance);
    await pumpGate(tester);

    repository.next = const Ok(null);
    await resume(tester);

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('홈 화면'), findsOneWidget);
  });

  testWidgets('keeps the popup when the check fails on resume', (tester) async {
    repository.next = Ok(_maintenance);
    await pumpGate(tester);

    repository.next = const Err(NetworkFailure());
    await resume(tester);

    expect(find.text('서버 점검 안내'), findsOneWidget);
  });
}
