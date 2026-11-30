import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// API 요청이 실패할 때마다 불린다. 사용 지표(앱 오류)로 보내려고 main()에서
/// override한다. 기본값은 아무것도 하지 않는다.
final apiErrorReporterProvider = Provider<void Function(DioException error)>(
  (ref) => (_) {},
);

/// 실패한 요청을 [report]에 넘기고 오류는 그대로 흘려보낸다.
class ApiErrorReportInterceptor extends Interceptor {
  ApiErrorReportInterceptor(this.report);

  final void Function(DioException error) report;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    try {
      report(err);
    } catch (_) {
      // 지표 보고 실패가 원래 오류 처리를 바꾸지 않는다.
    }
    handler.next(err);
  }
}
