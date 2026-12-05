package com.doosic.doo_kbo_app

import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 사용 지표를 보내지 않을 테스트 환경 판별 (KAN-146,
        // lib/features/usage_metrics/data/datasources/usage_environment_data_source.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TEST_ENVIRONMENT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Firebase Test Lab(Play 사전 출시 테스트 포함) 기기는 이 값이 "true"다.
                    "isTestLab" -> result.success(
                        Settings.System.getString(contentResolver, "firebase.test.lab") == "true",
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private companion object {
        const val TEST_ENVIRONMENT_CHANNEL = "com.doosic.doo_kbo_app/test_environment"
    }
}
