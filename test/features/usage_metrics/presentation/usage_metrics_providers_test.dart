import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_app_info.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_environment.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_event.dart';
import 'package:jikgwan/features/usage_metrics/domain/repositories/usage_event_repository.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryRepository implements UsageEventRepository {
  final events = <UsageEvent>[];

  @override
  void enqueue(UsageEvent event) => events.add(event);

  @override
  int get pendingCount => events.length;

  @override
  Future<Result<int>> flush() async => Ok(events.length);
}

const _appInfo = UsageAppInfo(
  appVersion: '2.3.2',
  platform: 'android',
  osVersion: '16',
);

void main() {
  late SharedPreferences sharedPreferences;
  late _MemoryRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
    repository = _MemoryRepository();
  });

  ProviderContainer container(UsageEnvironment environment) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        usageEventRepositoryProvider.overrideWithValue(repository),
        usageAppInfoProvider.overrideWithValue(_appInfo),
        usageEnvironmentProvider.overrideWithValue(environment),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('test environment creates and sends no usage events', () {
    for (final environment in const [
      UsageEnvironment(isDebugBuild: true, isEmulator: false, isTestLab: false),
      UsageEnvironment(isDebugBuild: false, isEmulator: true, isTestLab: false),
      UsageEnvironment(isDebugBuild: false, isEmulator: false, isTestLab: true),
    ]) {
      final tracker = container(environment).read(usageTrackerProvider);
      tracker
        ..tab('home')
        ..action('favorite_team_set')
        ..error('api_error', message: 'HTTP 504', statusCode: 504);

      expect(tracker.isEnabled, isFalse, reason: '$environment');
    }
    expect(repository.events, isEmpty);
  });

  test('real user keeps collecting usage events', () {
    final tracker = container(
      const UsageEnvironment(
        isDebugBuild: false,
        isEmulator: false,
        isTestLab: false,
      ),
    ).read(usageTrackerProvider);
    tracker.tab('home');

    expect(tracker.isEnabled, isTrue);
    expect(repository.events.map((e) => e.name), ['home']);
  });

  test('forceCollect keeps collecting on an emulator (MET QA)', () {
    final tracker = container(
      const UsageEnvironment(
        isDebugBuild: true,
        isEmulator: true,
        isTestLab: false,
        forceCollect: true,
      ),
    ).read(usageTrackerProvider);
    tracker.tab('home');

    expect(tracker.isEnabled, isTrue);
    expect(repository.events, hasLength(1));
  });
}
