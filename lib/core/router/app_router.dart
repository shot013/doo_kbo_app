import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ask_record/presentation/screens/ask_record_screen.dart';
import '../../features/attendance/presentation/screens/add_attendance_screen.dart';
import '../../features/attendance/presentation/screens/my_attendance_screen.dart';
import '../../features/example/presentation/screens/example_screen.dart';
import '../../features/game/domain/entities/game.dart';
import '../../features/game/presentation/screens/game_detail_screen.dart';
import '../../features/game/presentation/screens/game_list_screen.dart';
import '../../features/game/presentation/screens/game_preview_screen.dart';
import '../../features/game_summary/presentation/screens/game_summary_screen.dart';
import '../../features/home/presentation/screens/home_body.dart';
import '../../features/main/presentation/screens/main_shell.dart';
import '../../features/player/presentation/screens/player_detail_screen.dart';
import '../../features/player/presentation/screens/player_section.dart';
import '../../features/player_movement/presentation/screens/player_movements_screen.dart';
import '../../features/record/presentation/screens/record_section.dart';
import '../../features/standing/presentation/screens/standing_section.dart';
import '../../features/team/presentation/screens/team_detail_screen.dart';
import '../../features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import '../../features/usage_metrics/presentation/usage_route_observer.dart';

/// 루트 내비게이터. 진입 차단 팝업([EntryNoticeGate])을 모든 화면 위에 띄울 때 쓴다.
final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    observers: [
      _RouteLoggingObserver(),
      UsageRouteObserver(ref.read(usageTrackerProvider)),
      // 위젯 테스트는 main()을 거치지 않아 Firebase.initializeApp()이 호출되지
      // 않는다. Firebase.apps로 초기화 여부를 확인해 테스트 환경에서는
      // observer를 아예 추가하지 않는다.
      if (Firebase.apps.isNotEmpty) ...[
        FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
        _CrashlyticsBreadcrumbObserver(),
      ],
    ],
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: 'home',
                builder: (context, state) => const HomeBody(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: MyAttendanceScreen.routePath,
                name: MyAttendanceScreen.routeName,
                builder: (context, state) =>
                    const _LegacyTabPadding(child: MyAttendanceScreen()),
                routes: [
                  // 경기 추가는 하단 탭 없이 전체 화면으로 연다.
                  GoRoute(
                    parentNavigatorKey: rootNavigatorKey,
                    path: AddAttendanceScreen.routePath,
                    name: AddAttendanceScreen.routeName,
                    builder: (context, state) => const AddAttendanceScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/standings',
                name: 'standings',
                builder: (context, state) =>
                    const _LegacyTabPadding(child: StandingSection()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                name: 'records',
                builder: (context, state) =>
                    const _LegacyTabPadding(child: RecordSection()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/players',
                name: 'players',
                builder: (context, state) =>
                    const _LegacyTabPadding(child: PlayerSection()),
              ),
            ],
          ),
        ],
      ),
      // 기록 질문은 다섯 탭 공통 앱바의 버튼에서 하단 탭 없이 연다. 탭 밖에 두어
      // 뒤로 가기가 들어온 탭으로 돌아간다 (KAN-171).
      GoRoute(
        path: AskRecordScreen.routePath,
        name: AskRecordScreen.routeName,
        builder: (context, state) => const AskRecordScreen(),
      ),
      GoRoute(
        path: ExampleScreen.routePath,
        name: ExampleScreen.routeName,
        builder: (context, state) => const ExampleScreen(),
      ),
      GoRoute(
        path: GameListScreen.routePath,
        name: GameListScreen.routeName,
        builder: (context, state) => const GameListScreen(),
      ),
      GoRoute(
        path: GameDetailScreen.routePath,
        name: GameDetailScreen.routeName,
        builder: (context, state) =>
            GameDetailScreen(gameId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: GamePreviewScreen.routePath,
        name: GamePreviewScreen.routeName,
        builder: (context, state) => GamePreviewScreen(
          gameId: state.pathParameters['id']!,
          matchup: _gamePreviewMatchupFromExtra(state.extra),
        ),
      ),
      GoRoute(
        path: GameSummaryScreen.routePath,
        name: GameSummaryScreen.routeName,
        builder: (context, state) => GameSummaryScreen(
          initialGameId: state.uri.queryParameters['gameId'],
          date: state.uri.queryParameters['date'],
        ),
      ),
      GoRoute(
        path: PlayerMovementsScreen.routePath,
        name: PlayerMovementsScreen.routeName,
        builder: (context, state) => PlayerMovementsScreen(
          initialTeamCode: state.uri.queryParameters['team'],
        ),
      ),
      GoRoute(
        path: TeamDetailScreen.routePath,
        name: TeamDetailScreen.routeName,
        builder: (context, state) =>
            TeamDetailScreen(teamCode: state.pathParameters['code']!),
      ),
      GoRoute(
        path: PlayerDetailScreen.routePath,
        name: PlayerDetailScreen.routeName,
        builder: (context, state) =>
            PlayerDetailScreen(playerId: state.pathParameters['id']!),
      ),
    ],
  );
});

/// "오늘의 경기" 카드는 [Game]을 `extra`로 넘기므로 여기서 [GamePreviewMatchup]을
/// 뽑아낸다. 아니면(딥링크 등) null을 반환해 위쪽 면을 비워 둔다.
/// "최근 경기 결과" 카드는 프리뷰 대신 경기 요약을 연다 (KAN-5).
GamePreviewMatchup? _gamePreviewMatchupFromExtra(Object? extra) {
  if (extra is Game) {
    return (
      homeTeamCode: extra.homeTeamCode,
      homeTeamVisibleName: extra.homeTeamVisibleName,
      awayTeamCode: extra.awayTeamCode,
      awayTeamVisibleName: extra.awayTeamVisibleName,
      headLabel: extra.previewHeadLabel,
      startTime: extra.startTimeOrEmpty,
    );
  }
  return null;
}

/// 페이지(라우트)가 바뀔 때마다 콘솔에 로그를 남긴다.
class _RouteLoggingObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _log('push', from: previousRoute, to: route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _log('pop', from: route, to: previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _log('replace', from: oldRoute, to: newRoute);
  }

  void _log(
    String action, {
    required Route<dynamic>? from,
    required Route<dynamic>? to,
  }) {
    debugPrint(
      '[route] $action: ${from?.settings.name ?? '(none)'} -> ${to?.settings.name ?? '(none)'}',
    );
  }
}

/// 화면 이동마다 Crashlytics 로그에 네비게이션 브레드크럼을 남긴다.
/// 크래시가 나면 리포트에 이 로그들이 함께 첨부되어, 크래시 직전까지
/// 사용자가 어떤 경로로 이동했는지(라우트 스택) 재구성할 수 있다.
class _CrashlyticsBreadcrumbObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _log('push', from: previousRoute, to: route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _log('pop', from: route, to: previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _log('replace', from: oldRoute, to: newRoute);
  }

  void _log(
    String action, {
    required Route<dynamic>? from,
    required Route<dynamic>? to,
  }) {
    FirebaseCrashlytics.instance.log(
      'nav $action: ${from?.settings.name ?? '(none)'} -> ${to?.settings.name ?? '(none)'}',
    );
  }
}

/// 위쪽 면으로 아직 옮기지 않은 탭의 바깥 여백 (KAN-179 개편 중에만 쓴다).
class _LegacyTabPadding extends StatelessWidget {
  const _LegacyTabPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: child,
    );
  }
}
