import 'package:flutter/material.dart';

/// 앱 전역 팔레트 "나이트 게임" (KAN-128). 값과 쓰는 곳은 확정 예상도
/// `figma-sample/theme-redesign-workflow/a-night-game/10-tokens.png`를 따른다.
/// 색의 뜻: accent = 승리·영입·선택, retain = 잔류·점검·D-day,
/// textMuted = 패배·이탈, info = FA 자격·세이브·홀드·동점.
abstract final class AppColors {
  static const Color background = Color(0xFF0A0F1A);
  static const Color surface = Color(0xFF172033);
  static const Color surfaceHigh = Color(0xFF212C42);
  static const Color border = Color(0xFF2E3B55);

  /// 카드·칩의 옅은 테두리 (흰색 7%).
  static const Color line = Color(0x12FFFFFF);
  static const Color textPrimary = Color(0xFFF2F4F7);
  static const Color textMuted = Color(0xFF8B95A7);

  /// 회색 배지(이탈, 방출 등) 안 글자. 옅은 회색 바탕 위 대비를 맞춘 값.
  static const Color textMutedOnTint = Color(0xFF9AA3B4);
  static const Color accent = Color(0xFF34D399);
  static const Color onAccent = Color(0xFF04140C);
  static const Color retain = Color(0xFFF5B83D);
  static const Color info = Color(0xFF60A5FA);

  /// 하단 탭의 지금 탭 알약과 그 위 글자.
  static const Color navActive = Color(0xFFF2F4F7);
  static const Color onNavActive = Color(0xFF0A0F1A);

  /// 하단 탭 바의 그림자 (검정 40%).
  static const Color shadow = Color(0x66000000);

  /// 득점 흐름 그래프의 진 팀 막대.
  static const Color chartOpponent = Color(0xFF6B7890);

  /// 앱 로고의 금색 점.
  static const Color brand = Color(0xFFF5B83D);

  /// 각 색의 연한 배경 (배지, 선택된 행, 아이콘 칸).
  static const Color accentSoft = Color(0x2434D399); // 14%
  static const Color retainSoft = Color(0x24F5B83D); // 14%
  static const Color infoSoft = Color(0x1F60A5FA); // 12%
  static const Color mutedSoft = Color(0x298B95A7); // 16%
}
