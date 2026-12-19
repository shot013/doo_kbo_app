import 'package:flutter/material.dart';

/// 앱 전역 팔레트 "Material 3 쿨톤" (KAN-179, 3.0.0). 값과 쓰는 곳은 확정 예상도
/// `figma-sample/app-redesign-m3/full/10-tokens.png`를 따른다.
///
/// 바탕·카드·글자는 쿨톤으로 고정하고, 위쪽 면(hero)과 강조색만 MY팀 색으로
/// 바뀐다(`HeroColors`). 팀 색은 [teamHero]/[teamAccent]/[teamSoft]에 둔다.
abstract final class AppColors {
  // ── 바탕 ────────────────────────────────────────────────
  static const Color background = Color(0xFFF3F3FA);
  static const Color surface = Color(0xFFFFFFFF);

  /// 카드 안 회색 칸, 보조 버튼 바탕.
  static const Color surfaceHigh = Color(0xFFECECF3);

  /// 묶음 버튼(세그먼트) 바탕.
  static const Color track = Color(0xFFE8E8F3);

  /// 구분선, 칩 테두리.
  static const Color line = Color(0xFFE6E6F0);
  static const Color border = line;

  /// 불러오는 중 자리 표시.
  static const Color skeleton = Color(0xFFE6E6F0);

  // ── 글자 ────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1B1B23);
  static const Color textMuted = Color(0xFF6E6E86);
  static const Color textFaint = Color(0xFFA3A3B8);

  // ── 뜻이 있는 색 ─────────────────────────────────────────
  /// 남음(잔류·재계약).
  static const Color green = Color(0xFF1B7F47);
  static const Color greenSoft = Color(0xFFE2F3E8);

  /// 나감(이적).
  static const Color amber = Color(0xFF946200);
  static const Color amberSoft = Color(0xFFFBF0D8);

  /// 들어옴(영입·트레이드).
  static const Color blue = Color(0xFF2F55C4);
  static const Color blueSoft = Color(0xFFE3E9FB);

  /// 그 밖(은퇴·방출·전체 보기), 무승부.
  static const Color gray = Color(0xFF5F5F75);
  static const Color graySoft = Color(0xFFECECF3);

  /// 진행 중 경기 점.
  static const Color live = Color(0xFF1FB866);

  /// 알림 바(스낵바) 바탕·글자·버튼.
  static const Color inverse = Color(0xFF2E2E3A);
  static const Color onInverse = Color(0xFFF2F1FA);
  static const Color inverseAccent = Color(0xFFC2C0FF);

  /// 카드 그림자 (0 6 20, #34328C 8%).
  static const Color shadow = Color(0x1434328C);

  /// 묶음 버튼의 고른 칸 그림자 (0 2 6, #34328C 10%).
  static const Color segmentShadow = Color(0x1A34328C);

  /// 하단 탭 바 그림자 (0 -4 16, #34328C 6%).
  static const Color navShadow = Color(0x0F34328C);

  /// 팝업·시트 뒤를 가리는 막.
  static const Color scrim = Color(0x661B1B23);

  /// 앱 로고 "직관" 뒤 점 (흰 글자 위쪽 면에서만, 진한 글자 면에서는 글자색).
  static const Color brand = Color(0xFFFFC94A);

  // ── MY팀이 없을 때 (남보라) ──────────────────────────────
  static const Color heroDefault = Color(0xFF5B57E8);
  static const Color accent = Color(0xFF413BCF);
  static const Color accentSoft = Color(0xFFE9E8FF);
  static const Color onAccentSoft = Color(0xFF3A36B8);
  static const Color onAccent = Color(0xFFFFFFFF);

  // ── 이전 이름 (화면 개편이 끝나면 지운다) ───────────────────
  static const Color retain = amber;
  static const Color retainSoft = amberSoft;
  static const Color info = blue;
  static const Color infoSoft = blueSoft;
  static const Color mutedSoft = graySoft;
  static const Color textMutedOnTint = gray;
  static const Color chartOpponent = textFaint;

  // ── 10개 구단 (Material Color Utilities로 계산, KT는 검정) ──
  /// 위쪽 면 색.
  static const Map<String, Color> teamHero = {
    'LG': Color(0xFFC30452),
    'OB': Color(0xFF1A1748),
    'HT': Color(0xFFEA0029),
    'SS': Color(0xFF074CA1),
    'LT': Color(0xFF041E42),
    'HH': Color(0xFFFF6600),
    'SK': Color(0xFFCE0E2D),
    'NC': Color(0xFF315288),
    'KT': Color(0xFF231F20),
    'WO': Color(0xFF820024),
  };

  /// 강조색 (버튼, 선택, 승).
  static const Map<String, Color> teamAccent = {
    'LG': Color(0xFF97003E),
    'OB': Color(0xFF020024),
    'HT': Color(0xFFBB001F),
    'SS': Color(0xFF003678),
    'LT': Color(0xFF000616),
    'HH': Color(0xFFA33E00),
    'SK': Color(0xFFA3001F),
    'NC': Color(0xFF153B6F),
    'KT': Color(0xFF0A0708),
    'WO': Color(0xFF590016),
  };

  /// 옅은 강조 (선택된 칩·탭 바탕).
  static const Map<String, Color> teamSoft = {
    'LG': Color(0xFFFFD9DE),
    'OB': Color(0xFFE3DFFF),
    'HT': Color(0xFFFFDAD7),
    'SS': Color(0xFFD8E2FF),
    'LT': Color(0xFFD7E2FF),
    'HH': Color(0xFFFFDBCD),
    'SK': Color(0xFFFFDAD8),
    'NC': Color(0xFFD7E3FF),
    'KT': Color(0xFFE9E0E1),
    'WO': Color(0xFFFFDADB),
  };
}
