import 'package:flutter/widgets.dart';

import 'usage_tracker.dart';

/// 최상위 화면 이동을 화면 진입 이벤트로 남긴다. 이름이 없는 페이지는 하단 탭
/// 셸이므로 지금 탭으로 센다. 바텀시트·다이얼로그(페이지가 아닌 라우트)는 세지 않는다.
class UsageRouteObserver extends NavigatorObserver {
  UsageRouteObserver(this._tracker);

  final UsageTracker _tracker;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _enter(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is PageRoute && previousRoute != null) _enter(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) _enter(newRoute);
  }

  void _enter(Route<dynamic> route) {
    if (route is! PageRoute) return;
    final name = route.settings.name;
    if (name == null) {
      _tracker.returnToTab();
    } else {
      _tracker.screen(name);
    }
  }
}
