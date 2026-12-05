import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_environment.dart';

UsageEnvironment _env({
  bool debug = false,
  bool emulator = false,
  bool testLab = false,
  bool force = false,
}) => UsageEnvironment(
  isDebugBuild: debug,
  isEmulator: emulator,
  isTestLab: testLab,
  forceCollect: force,
);

void main() {
  test('real device release build collects usage', () {
    expect(_env().collectsUsage, isTrue);
  });

  test('debug build, emulator, or Test Lab does not collect usage', () {
    expect(_env(debug: true).collectsUsage, isFalse);
    expect(_env(emulator: true).collectsUsage, isFalse);
    expect(_env(testLab: true).collectsUsage, isFalse);
  });

  test('forceCollect keeps collecting in a test environment (emulator QA)', () {
    expect(
      _env(
        debug: true,
        emulator: true,
        testLab: true,
        force: true,
      ).collectsUsage,
      isTrue,
    );
  });
}
