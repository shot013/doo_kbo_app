import 'package:flutter/material.dart';

/// 플로팅 [AppBottomNav]에 스크롤 콘텐츠 마지막 줄이 가려지지 않도록
/// 목록 맨 아래에 넣는 여백입니다.
class BottomNavSpacer extends StatelessWidget {
  const BottomNavSpacer({super.key});

  // 탭 바 높이(약 66) + 화면 아래 여백(16) + 여유.
  static const double height = 96;

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: height);
  }
}
