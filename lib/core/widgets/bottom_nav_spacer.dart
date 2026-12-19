import 'package:flutter/material.dart';

/// 스크롤 목록 맨 아래 여백. 탭 바가 화면 아래에 붙어(KAN-179) 목록을 가리지
/// 않으므로 마지막 카드의 그림자가 보일 만큼만 둔다.
class BottomNavSpacer extends StatelessWidget {
  const BottomNavSpacer({super.key});

  static const double height = 24;

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: height);
  }
}
