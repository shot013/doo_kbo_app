import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';

/// 확인 버튼이 하는 일 (스토어 열기, 앱 종료). 테스트에서 바꿔 끼우려고 나눈다.
abstract interface class EntryNoticeActions {
  /// Play 스토어의 앱 페이지를 연다. 열지 못해도 예외를 던지지 않는다.
  Future<void> openStore();

  /// 앱을 끝낸다.
  Future<void> exitApp();
}

class PlatformEntryNoticeActions implements EntryNoticeActions {
  const PlatformEntryNoticeActions();

  @override
  Future<void> openStore() async {
    const id = AppConstants.androidPackageName;
    // Play 스토어 앱으로 먼저 열고, 없으면 브라우저의 스토어 페이지로 연다.
    final uris = [
      Uri.parse('market://details?id=$id'),
      Uri.parse('https://play.google.com/store/apps/details?id=$id'),
    ];
    for (final uri in uris) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } catch (error) {
        debugPrint('[entry_notice] 스토어를 열지 못했습니다($uri): $error');
      }
    }
  }

  /// Android에서 액티비티를 끝낸다. `exit(0)`은 강제 종료처럼 보여 쓰지 않는다.
  @override
  Future<void> exitApp() => SystemNavigator.pop();
}
