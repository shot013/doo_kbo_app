import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/usage_metrics/data/datasources/usage_environment_data_source.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_environment.dart';

Future<bool> _yes() async => true;
Future<bool> _no() async => false;
Future<bool> _fails() async => throw Exception('platform error');

void main() {
  test('real device release build is not a test environment', () async {
    final env = await loadUsageEnvironment(
      isDebugBuild: false,
      forceCollect: false,
      isPhysicalDevice: _yes,
      isTestLab: _no,
    );

    expect(
      env,
      const UsageEnvironment(
        isDebugBuild: false,
        isEmulator: false,
        isTestLab: false,
      ),
    );
    expect(env.collectsUsage, isTrue);
  });

  test('emulator and Test Lab device are detected', () async {
    final emulator = await loadUsageEnvironment(
      isDebugBuild: false,
      forceCollect: false,
      isPhysicalDevice: _no,
      isTestLab: _no,
    );
    final testLab = await loadUsageEnvironment(
      isDebugBuild: false,
      forceCollect: false,
      isPhysicalDevice: _yes,
      isTestLab: _yes,
    );

    expect(emulator.isEmulator, isTrue);
    expect(emulator.collectsUsage, isFalse);
    expect(testLab.isTestLab, isTrue);
    expect(testLab.collectsUsage, isFalse);
  });

  test('a failed check counts as a real user so usage is still sent', () async {
    final env = await loadUsageEnvironment(
      isDebugBuild: false,
      forceCollect: false,
      isPhysicalDevice: _fails,
      isTestLab: _fails,
    );

    expect(env.isEmulator, isFalse);
    expect(env.isTestLab, isFalse);
    expect(env.collectsUsage, isTrue);
  });
}
