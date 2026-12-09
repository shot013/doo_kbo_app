import 'package:equatable/equatable.dart';

/// 이벤트마다 붙이는 앱·기기 정보. 버전별, OS별 분포와 오류 분석용이다.
class UsageAppInfo extends Equatable {
  const UsageAppInfo({
    required this.appVersion,
    required this.platform,
    required this.osVersion,
  });

  /// 플랫폼에서 버전을 읽지 못했을 때의 [appVersion].
  static const unknownVersion = 'unknown';

  /// 버전 이름 (예: 2.0.1). 빌드 번호는 넣지 않는다.
  final String appVersion;

  /// 화면에 보일 버전. 읽지 못했으면 null (홈 맨 아래 방침 줄, KAN-152 A1).
  String? get visibleVersion =>
      appVersion == unknownVersion ? null : appVersion;

  /// `android` 또는 `ios`.
  final String platform;
  final String? osVersion;

  @override
  List<Object?> get props => [appVersion, platform, osVersion];
}
