import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/network/api_error_reporter.dart';
import 'core/storage/shared_preferences_provider.dart';
import 'features/usage_metrics/data/datasources/usage_app_info_data_source.dart';
import 'features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'features/usage_metrics/presentation/usage_tracker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final sharedPreferences = await SharedPreferences.getInstance();
  final usageAppInfo = await loadUsageAppInfo();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      usageAppInfoProvider.overrideWithValue(usageAppInfo),
      apiErrorReporterProvider.overrideWith((ref) {
        final tracker = ref.watch(usageTrackerProvider);
        return (error) => _reportApiError(tracker, error);
      }),
    ],
  );
  final usageTracker = container.read(usageTrackerProvider);

  FlutterError.onError = (details) {
    usageTracker.error('flutter_error', message: details.exceptionAsString());
    FirebaseCrashlytics.instance.recordFlutterFatalError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    usageTracker.error('uncaught_error', message: error.toString());
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  usageTracker.start();

  runApp(UncontrolledProviderScope(container: container, child: const App()));
}

/// API 요청 실패를 앱 오류 이벤트로 남긴다. 경로에서 쿼리(검색어 등)는 뺀다.
void _reportApiError(UsageTracker tracker, DioException error) {
  final statusCode = error.response?.statusCode;
  tracker.error(
    'api_error',
    message: statusCode != null ? 'HTTP $statusCode' : error.type.name,
    statusCode: statusCode,
    path: error.requestOptions.uri.path,
  );
}
