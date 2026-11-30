import 'package:equatable/equatable.dart';

/// 이벤트마다 붙이는 앱·기기 정보. 버전별, OS별 분포와 오류 분석용이다.
class UsageAppInfo extends Equatable {
  const UsageAppInfo({
    required this.appVersion,
    required this.platform,
    required this.osVersion,
  });

  /// 버전 이름 (예: 2.0.1). 빌드 번호는 넣지 않는다.
  final String appVersion;

  /// `android` 또는 `ios`.
  final String platform;
  final String? osVersion;

  @override
  List<Object?> get props => [appVersion, platform, osVersion];
}
