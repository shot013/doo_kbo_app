import 'package:equatable/equatable.dart';

/// 앱이 테스트 환경에서 실행 중인지 판별한 결과 (KAN-146).
/// 테스트 환경이면 자체 서버 사용 지표를 만들지도 보내지도 않는다.
class UsageEnvironment extends Equatable {
  const UsageEnvironment({
    required this.isDebugBuild,
    required this.isEmulator,
    required this.isTestLab,
    this.forceCollect = false,
  });

  /// 디버그 빌드(`flutter run` 기본).
  final bool isDebugBuild;

  /// 에뮬레이터·시뮬레이터.
  final bool isEmulator;

  /// Firebase Test Lab 기기(Play 사전 출시 테스트 포함).
  final bool isTestLab;

  /// 에뮬레이터 QA(MET)처럼 테스트 환경에서도 지표 전송을 확인해야 할 때 켠다.
  final bool forceCollect;

  bool get isTestEnvironment => isDebugBuild || isEmulator || isTestLab;

  bool get collectsUsage => forceCollect || !isTestEnvironment;

  /// 릴리스 빌드에서도 로그에 판별 값이 보이게 한다.
  @override
  bool get stringify => true;

  @override
  List<Object?> get props => [
    isDebugBuild,
    isEmulator,
    isTestLab,
    forceCollect,
  ];
}
