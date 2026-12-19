import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/entry_notice/presentation/widgets/entry_notice_gate.dart';
import 'features/favorite_team/presentation/providers/favorite_team_providers.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // 위쪽 면과 강조색은 MY팀 색, 없으면 남보라 (KAN-179).
    final myTeam = ref.watch(favoriteTeamCodeProvider).value;

    return MaterialApp.router(
      title: 'JIKGWAN',
      theme: AppTheme.light(myTeam),
      themeMode: ThemeMode.light,
      // MY팀을 읽기 전 첫 프레임의 남보라가 팀 색으로 번지듯 바뀌어 보이지 않게
      // 바로 바꾼다.
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
      builder: (context, child) => EntryNoticeGate(
        navigatorKey: rootNavigatorKey,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
