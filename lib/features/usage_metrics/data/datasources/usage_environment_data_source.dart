import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/usage_environment.dart';

/// android/app/src/main/kotlin/.../MainActivity.kt와 같은 이름이어야 한다.
const _testEnvironmentChannel = MethodChannel(
  'com.doosic.doo_kbo_app/test_environment',
);

/// `--dart-define=FORCE_USAGE_METRICS=true`로 빌드하면 테스트 환경이어도 보낸다.
const _forceUsageMetrics = bool.fromEnvironment('FORCE_USAGE_METRICS');

/// 앱 시작 때 한 번, 테스트 환경인지 확인한다 (KAN-146).
/// 확인이 실패한 항목은 "테스트 환경 아님"으로 둔다(실사용자 지표를 잃지 않게).
Future<UsageEnvironment> loadUsageEnvironment({
  bool isDebugBuild = kDebugMode,
  bool forceCollect = _forceUsageMetrics,
  Future<bool> Function() isPhysicalDevice = _isPhysicalDevice,
  Future<bool> Function() isTestLab = _isTestLab,
}) async {
  return UsageEnvironment(
    isDebugBuild: isDebugBuild,
    isEmulator: await _detect('에뮬레이터', () async => !await isPhysicalDevice()),
    isTestLab: await _detect('Test Lab', isTestLab),
    forceCollect: forceCollect,
  );
}

Future<bool> _detect(String label, Future<bool> Function() check) async {
  try {
    return await check();
  } catch (error) {
    debugPrint('[usage] $label 여부를 확인하지 못했습니다: $error');
    return false;
  }
}

Future<bool> _isPhysicalDevice() async {
  final deviceInfo = DeviceInfoPlugin();
  return defaultTargetPlatform == TargetPlatform.iOS
      ? (await deviceInfo.iosInfo).isPhysicalDevice
      : (await deviceInfo.androidInfo).isPhysicalDevice;
}

/// Firebase 안내 방식: Settings.System `firebase.test.lab` 값이 "true"인지 본다.
/// https://firebase.google.com/docs/test-lab/android/android-studio
Future<bool> _isTestLab() async {
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  return await _testEnvironmentChannel.invokeMethod<bool>('isTestLab') ?? false;
}
