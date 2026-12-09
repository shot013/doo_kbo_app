abstract final class AppConstants {
  static const String _baseUrlOverride = String.fromEnvironment('BASE_URL');

  /// 운영 서버 앞의 CloudFront 주소(HTTPS, 2.0.1부터). 앱에 고정되므로 이 배포를
  /// 지우거나 새로 만들지 않는다. 2.0.0 이하는 기존 http://15.164.113.221:3651을
  /// 계속 쓰므로 서버는 두 주소를 함께 받는다 (KAN-44, 정책서 6.1).
  static const String productionBaseUrl =
      'https://dd4ur987mn56u.cloudfront.net';

  /// 로컬 서버로 테스트하려면 `--dart-define=BASE_URL=http://<PC-IP>:3651`로 덮어쓴다.
  static String get baseUrl {
    if (_baseUrlOverride.isNotEmpty) {
      return _baseUrlOverride;
    }
    return productionBaseUrl;
  }

  /// Play 스토어의 앱 id (`android/app/build.gradle.kts`의 applicationId).
  /// 강제 업데이트 공지에서 스토어의 앱 페이지를 열 때 쓴다.
  static const String androidPackageName = 'com.kbo.app';

  /// Play Console에 등록한 개인정보처리방침 (앱 저장소 gh-pages의 index.html).
  /// 홈 맨 아래 방침 줄에서 바깥 브라우저로 연다 (KAN-152 A1).
  static const String privacyPolicyUrl =
      'https://shot013.github.io/doo_kbo_app/';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}
