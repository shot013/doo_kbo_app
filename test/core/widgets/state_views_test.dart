import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/theme/app_theme.dart';
import 'package:jikgwan/core/widgets/state_views.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('오류면 "~을 불러오지 못했어요"와 다시 시도', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      _wrap(
        ErrorRetryCard(
          error: const ServerFailure(),
          what: '순위',
          onRetry: () => retried++,
        ),
      ),
    );
    expect(find.text('순위를 불러오지 못했어요'), findsOneWidget);
    expect(find.text(ErrorRetryCard.errorBody), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    expect(retried, 1);
  });

  testWidgets('연결이 끊긴 오류면 연결 끊김 문구', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ErrorRetryCard(
          error: const NetworkFailure(),
          what: '경기 정보',
          onRetry: () {},
        ),
      ),
    );
    expect(find.text('인터넷 연결이 끊겼어요'), findsOneWidget);
    expect(find.text('연결된 뒤 다시 시도해 주세요'), findsOneWidget);
  });

  test('받침에 따라 을/를', () {
    expect(ErrorRetryCard.errorTitle('경기 정보'), '경기 정보를 불러오지 못했어요');
    expect(ErrorRetryCard.errorTitle('기록'), '기록을 불러오지 못했어요');
  });
}
