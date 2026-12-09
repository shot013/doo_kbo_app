import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/entities/usage_app_info.dart';

/// 앱 버전과 OS 버전을 플랫폼에서 읽는다. 실패하면 알 수 없는 값으로 둔다.
Future<UsageAppInfo> loadUsageAppInfo() async {
  final platform = defaultTargetPlatform == TargetPlatform.iOS
      ? 'ios'
      : 'android';
  var appVersion = UsageAppInfo.unknownVersion;
  String? osVersion;
  try {
    appVersion = (await PackageInfo.fromPlatform()).version;
  } catch (error) {
    debugPrint('[usage] 앱 버전을 읽지 못했습니다: $error');
  }
  try {
    final deviceInfo = DeviceInfoPlugin();
    osVersion = platform == 'ios'
        ? (await deviceInfo.iosInfo).systemVersion
        : (await deviceInfo.androidInfo).version.release;
  } catch (error) {
    debugPrint('[usage] OS 버전을 읽지 못했습니다: $error');
  }
  return UsageAppInfo(
    appVersion: appVersion,
    platform: platform,
    osVersion: osVersion,
  );
}
