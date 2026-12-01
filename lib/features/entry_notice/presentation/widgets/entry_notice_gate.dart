import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/entry_notice.dart';
import '../providers/entry_notice_providers.dart';
import 'entry_notice_dialog.dart';

/// 앱 전체를 감싸 진입 차단 공지를 확인하고 팝업을 띄운다 (정책서 4.6).
///
/// 홈 화면은 그대로 그리면서 앱을 켤 때와 백그라운드에서 돌아올 때 서버에 묻고,
/// 공지가 오면 [navigatorKey]의 내비게이터 위에 닫을 수 없는 팝업을 올린다.
/// 떠 있는 동안 공지가 바뀌면 내용이 바뀌고, 없어지면 팝업을 닫는다.
class EntryNoticeGate extends ConsumerStatefulWidget {
  const EntryNoticeGate({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  ConsumerState<EntryNoticeGate> createState() => _EntryNoticeGateState();
}

class _EntryNoticeGateState extends ConsumerState<EntryNoticeGate> {
  late final AppLifecycleListener _lifecycleListener;
  Route<void>? _dialogRoute;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  void _check() {
    unawaited(ref.read(entryNoticeProvider.notifier).check());
  }

  void _onNoticeChanged(EntryNotice? previous, EntryNotice? next) {
    if (next == null) {
      _closeDialog();
      return;
    }
    if (previous != next) {
      ref.read(entryNoticeAnalyticsProvider).shown(next);
    }
    // go_router가 아래 페이지를 바꾸며 팝업을 함께 걷어 낸 경우에도 다시 띄운다.
    if (_dialogRoute?.isActive != true) _openDialog();
  }

  void _openDialog() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: _NoticeDialogHost()),
    );
    _dialogRoute = route;
    unawaited(navigator.push(route));
  }

  void _closeDialog() {
    final route = _dialogRoute;
    _dialogRoute = null;
    if (route == null || !route.isActive) return;
    route.navigator?.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<EntryNotice?>(entryNoticeProvider, _onNoticeChanged);
    return widget.child;
  }
}

/// 지금 공지를 지켜보며 팝업 내용을 그리고, 확인을 처리한다.
class _NoticeDialogHost extends ConsumerStatefulWidget {
  const _NoticeDialogHost();

  @override
  ConsumerState<_NoticeDialogHost> createState() => _NoticeDialogHostState();
}

class _NoticeDialogHostState extends ConsumerState<_NoticeDialogHost> {
  bool _confirming = false;

  Future<void> _confirm(EntryNotice notice) async {
    // 두 번 눌려 스토어가 두 번 열리지 않게 막는 화면 상태다.
    setState(() => _confirming = true);
    final analytics = ref.read(entryNoticeAnalyticsProvider);
    final actions = ref.read(entryNoticeActionsProvider);
    analytics.confirmed(notice);
    try {
      await analytics.flush().timeout(const Duration(seconds: 1));
    } on TimeoutException {
      // 못 보낸 이벤트는 기기 큐에 남아 다음 실행 때 보낸다.
    }
    if (notice.opensStore) await actions.openStore();
    await actions.exitApp();
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(entryNoticeProvider);
    // 공지가 없어지면 게이트가 이 팝업을 닫는다. 닫히는 사이 한 프레임은 비워 둔다.
    if (notice == null) return const SizedBox.shrink();
    return EntryNoticeDialog(
      notice: notice,
      onConfirm: _confirming ? null : () => unawaited(_confirm(notice)),
    );
  }
}
