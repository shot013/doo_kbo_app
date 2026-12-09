import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/home/presentation/widgets/home_footer.dart';
import 'package:jikgwan/features/usage_metrics/domain/entities/usage_app_info.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';

Widget _wrap(UsageAppInfo? appInfo) => ProviderScope(
  overrides: [usageAppInfoProvider.overrideWithValue(appInfo)],
  child: const MaterialApp(home: Scaffold(body: HomeFooter())),
);

void main() {
  testWidgets('shows the privacy policy link and the app version', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const UsageAppInfo(
          appVersion: '2.3.3',
          platform: 'android',
          osVersion: '16',
        ),
      ),
    );

    expect(find.text('개인정보처리방침'), findsOneWidget);
    expect(find.text(' · 버전 2.3.3'), findsOneWidget);
  });

  testWidgets('shows only the link when the version is unknown', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(null));

    expect(find.text('개인정보처리방침'), findsOneWidget);
    expect(find.textContaining('버전'), findsNothing);
  });
}
