import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/attendance/presentation/widgets/attendance_snack_bar.dart';

void main() {
  testWidgets('attendance snack bar closes by itself', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAttendanceSnackBar(
                context,
                message: attendanceAddedMessage,
                actionLabel: '보기',
                onAction: () {},
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    expect(find.text(attendanceAddedMessage), findsOneWidget);
    expect(find.text('보기'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(attendanceAddedMessage), findsNothing);
  });
}
